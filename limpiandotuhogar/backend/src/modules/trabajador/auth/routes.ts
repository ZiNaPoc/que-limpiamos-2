import type { RequestHandler } from "express";

import { authConfig } from "../../../config/auth";
import {
  guardarFotoPerfil,
  urlDeFotoPerfil,
} from "../../../dominio/foto-perfil";
import { clavesDeIntento } from "../../../shared/auth/intentos";
import { hashPassword, verificarPassword } from "../../../shared/auth/password";
import {
  crearControlDeIntentos,
  exigirSinBloqueo,
} from "../../../shared/http/limites";
import { fotosRecibidas } from "../../../shared/http/multipart";
import { AppError } from "../../../shared/errors/AppError";
import { campoDuplicado } from "../../../shared/errors/duplicados";
import {
  correo,
  identificador,
  leerCuerpo,
  passwordIngresada,
  passwordNueva,
  telefono,
  texto,
} from "../../../shared/validation/campos";
import { aTrabajadorDto } from "./dto";
import { trabajadorActual } from "./guard";
import { trabajadorAuthRepository as repo } from "./repository";
import { emitirTokenTrabajador } from "./token";

// ─────────────────────────────────────────────────────────────
// CONTROL DE INTENTOS
// ─────────────────────────────────────────────────────────────

export const intentosTrabajador = crearControlDeIntentos(
  authConfig.limites.intentosGratis,
);

const CORREO_EN_USO = () =>
  new AppError(409, "Ese correo ya está registrado", "CORREO_EN_USO");

const TELEFONO_EN_USO = () =>
  new AppError(409, "Ese teléfono ya está registrado", "TELEFONO_EN_USO");

const CREDENCIALES_INVALIDAS = () =>
  new AppError(
    401,
    "Correo, teléfono o contraseña incorrectos",
    "CREDENCIALES_INVALIDAS",
  );

// ─────────────────────────────────────────────────────────────
// UTILIDADES
// ─────────────────────────────────────────────────────────────

/** DTO del trabajador con la foto convertida en URL temporal. */
async function conFoto(cuenta: Parameters<typeof aTrabajadorDto>[0]) {
  return {
    ...aTrabajadorDto(cuenta),
    foto_url: await urlDeFotoPerfil(cuenta.foto_url),
  };
}

/** Normaliza nombres para comparar con el catálogo de especialidades. */
function normalizarEspecialidad(nombre: string): string {
  return nombre
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .trim()
    .replace(/\s+/g, " ")
    .toLocaleLowerCase("es-MX");
}

/** Lee los nombres de especialidades recibidos desde Flutter. */
function leerNombresEspecialidades(valor: unknown): string[] {
  if (
    !Array.isArray(valor) ||
    valor.length === 0 ||
    !valor.every(
      (nombre): nombre is string =>
        typeof nombre === "string" && nombre.trim().length > 0,
    )
  ) {
    throw new AppError(
      400,
      "Selecciona al menos una especialidad válida.",
      "ESPECIALIDADES_INVALIDAS",
    );
  }

  const nombres = valor.map((nombre) => nombre.trim().replace(/\s+/g, " "));

  const normalizados = nombres.map(normalizarEspecialidad);

  if (new Set(normalizados).size !== normalizados.length) {
    throw new AppError(
      400,
      "No puedes repetir especialidades.",
      "ESPECIALIDADES_DUPLICADAS",
    );
  }

  return nombres;
}

/**
 * Busca las especialidades en el catálogo ACTIVO de la misma BD
 * a la que está conectado Prisma.
 *
 * No depende de mayúsculas, acentos ni espacios repetidos.
 */
async function resolverEspecialidades(nombres: string[]) {
  const catalogo = await repo.listarEspecialidadesActivas();

  const porNombre = new Map(
    catalogo.map((especialidad) => [
      normalizarEspecialidad(especialidad.nombre),
      especialidad,
    ]),
  );

  const encontradas = nombres.map((nombre) =>
    porNombre.get(normalizarEspecialidad(nombre)),
  );

  const faltantes = nombres.filter(
    (_nombre, index) => encontradas[index] === undefined,
  );

  if (faltantes.length > 0) {
    throw new AppError(
      400,
      `No se encontraron estas especialidades: ${faltantes.join(", ")}. Especialidades activas que ve el servidor: ${
        catalogo.map((e) => e.nombre).join(", ") || "(ninguna)"
      }.`,
      "ESPECIALIDADES_NO_VALIDAS",
    );
  }

  return encontradas.filter(
    (especialidad): especialidad is (typeof catalogo)[number] =>
      especialidad !== undefined,
  );
}

/** Convierte minutos desde medianoche a Date para Prisma/MySQL TIME. */
function minutosAFecha(minutos: number): Date {
  return new Date(
    Date.UTC(1970, 0, 1, Math.floor(minutos / 60), minutos % 60, 0),
  );
}

/** Convierte MySQL TIME a minutos desde medianoche. */
function fechaAMinutos(fecha: Date): number {
  return fecha.getUTCHours() * 60 + fecha.getUTCMinutes();
}

/**
 * Valida y convierte el horario de Flutter.
 *
 * Cada día debe tener:
 * weekday: 1 a 7
 * enabled: boolean
 * startMinutes: minutos desde medianoche
 * endMinutes: minutos desde medianoche
 */
function leerHorarios(valor: unknown): {
  dia_semana: number;
  hora_inicio: Date;
  hora_fin: Date;
}[] {
  if (!Array.isArray(valor) || valor.length !== 7) {
    throw new AppError(
      400,
      "Debes enviar los siete días de la semana.",
      "HORARIO_INVALIDO",
    );
  }

  const dias = new Set<number>();

  const horarios: {
    dia_semana: number;
    hora_inicio: Date;
    hora_fin: Date;
  }[] = [];

  for (const item of valor) {
    if (typeof item !== "object" || item === null || Array.isArray(item)) {
      throw new AppError(
        400,
        "Uno de los días del horario no es válido.",
        "HORARIO_INVALIDO",
      );
    }

    const dia = item as Record<string, unknown>;

    const weekday = dia["weekday"];
    const enabled = dia["enabled"];
    const start = dia["startMinutes"];
    const end = dia["endMinutes"];

    if (
      typeof weekday !== "number" ||
      !Number.isInteger(weekday) ||
      weekday < 1 ||
      weekday > 7 ||
      typeof enabled !== "boolean" ||
      typeof start !== "number" ||
      !Number.isInteger(start) ||
      start < 0 ||
      start >= 1440 ||
      typeof end !== "number" ||
      !Number.isInteger(end) ||
      end < 0 ||
      end >= 1440
    ) {
      throw new AppError(
        400,
        "Revisa los días y las horas de tu horario.",
        "HORARIO_INVALIDO",
      );
    }

    if (dias.has(weekday)) {
      throw new AppError(
        400,
        "No puedes repetir días en tu horario.",
        "DIAS_DUPLICADOS",
      );
    }

    dias.add(weekday);

    // Los días desactivados no se guardan en la tabla.
    if (!enabled) continue;

    if (end - start < 60) {
      throw new AppError(
        400,
        "Cada día activo debe tener al menos una hora de duración.",
        "HORARIO_INVALIDO",
      );
    }

    horarios.push({
      dia_semana: weekday,
      hora_inicio: minutosAFecha(start),
      hora_fin: minutosAFecha(end),
    });
  }

  if (dias.size !== 7 || horarios.length === 0) {
    throw new AppError(
      400,
      "Envía los siete días y activa al menos uno.",
      "HORARIO_INVALIDO",
    );
  }

  return horarios;
}

// ─────────────────────────────────────────────────────────────
// REGISTRO
// ─────────────────────────────────────────────────────────────

/**
 * POST /api/trabajador/auth/registro
 *
 * CAMBIO:
 * Ahora guarda las especialidades seleccionadas junto con
 * la creación de la cuenta.
 *
 * El JSON recibido utiliza:
 * especialidades: string[]
 */
export const registro: RequestHandler = async (req, res) => {
  const cuerpo = leerCuerpo(req.body);

  const datos = {
    nombre_completo: texto(cuerpo, "nombre", "El nombre", {
      min: 2,
      max: 120,
    }),
    correo: correo(cuerpo),
    telefono: telefono(cuerpo),
    direccion: texto(cuerpo, "direccion", "La dirección", {
      min: 5,
      max: 255,
    }),
  };

  const password = passwordNueva(cuerpo);

  const nombres = leerNombresEspecialidades(cuerpo["especialidades"]);

  if (await repo.buscarPorCorreo(datos.correo)) {
    throw CORREO_EN_USO();
  }

  if (await repo.buscarPorTelefono(datos.telefono)) {
    throw TELEFONO_EN_USO();
  }

  // Comprueba los nombres contra el catálogo activo.
  const especialidades = await resolverEspecialidades(nombres);

  try {
    const password_hash = await hashPassword(password);

    // Crea trabajador y relaciones en la misma transacción.
    const cuenta = await repo.crearConEspecialidades(
      {
        ...datos,
        password_hash,
      },
      especialidades.map((e) => e.id),
    );

    res.status(201).json({
      token: emitirTokenTrabajador({
        id: cuenta.id,
        password_hash,
      }),
      trabajador: aTrabajadorDto(cuenta),
    });
  } catch (error) {
    const campo = campoDuplicado(error, ["correo", "telefono"] as const);

    if (campo === "correo") throw CORREO_EN_USO();
    if (campo === "telefono") throw TELEFONO_EN_USO();

    throw error;
  }
};

// ─────────────────────────────────────────────────────────────
// LOGIN
// ─────────────────────────────────────────────────────────────

/** POST /api/trabajador/auth/login */
export const login: RequestHandler = async (req, res) => {
  const cuerpo = leerCuerpo(req.body);
  const id = identificador(cuerpo);
  const password = passwordIngresada(cuerpo);

  const cuenta =
    "correo" in id
      ? await repo.buscarPorCorreo(id.correo)
      : await repo.buscarPorTelefono(id.telefono);

  const hash = cuenta?.password_hash ?? null;

  const claves = clavesDeIntento(
    "trabajador",
    id,
    cuenta && hash ? cuenta.id : undefined,
  );

  exigirSinBloqueo(intentosTrabajador, claves, res);

  const passwordOk = await verificarPassword(password, hash);

  if (!cuenta || !hash || !passwordOk) {
    intentosTrabajador.registrarFallo(claves);
    throw CREDENCIALES_INVALIDAS();
  }

  intentosTrabajador.registrarExito(claves);

  res.json({
    token: emitirTokenTrabajador({
      id: cuenta.id,
      password_hash: hash,
    }),
    trabajador: await conFoto(cuenta),
  });
};

// ─────────────────────────────────────────────────────────────
// PERFIL Y FOTO
// ─────────────────────────────────────────────────────────────

/** GET /api/trabajador/auth/me */
export const yo: RequestHandler = async (_req, res) => {
  res.json({
    trabajador: await conFoto(trabajadorActual(res)),
  });
};

/** POST /api/trabajador/auth/foto */
export const subirFoto: RequestHandler = async (req, res) => {
  const cuenta = await guardarFotoPerfil(
    trabajadorActual(res).id,
    fotosRecibidas(req),
  );

  res.json({
    trabajador: await conFoto(cuenta),
  });
};

// ─────────────────────────────────────────────────────────────
// LOGOUT
// ─────────────────────────────────────────────────────────────

/** POST /api/trabajador/auth/logout */
export const logout: RequestHandler = (_req, res) => {
  res.status(204).end();
};

// ─────────────────────────────────────────────────────────────
// CAMBIAR CONTRASEÑA
// ─────────────────────────────────────────────────────────────

/** POST /api/trabajador/auth/cambiar-password */
export const cambiarPassword: RequestHandler = async (req, res) => {
  const cuerpo = leerCuerpo(req.body);

  const actual = passwordIngresada(cuerpo, "password_actual");
  const nueva = passwordNueva(cuerpo, "password_nueva");

  const cuenta = trabajadorActual(res);
  const claves = [`trabajador:cuenta:${cuenta.id}`];

  exigirSinBloqueo(intentosTrabajador, claves, res);

  if (!(await verificarPassword(actual, cuenta.password_hash))) {
    intentosTrabajador.registrarFallo(claves);

    throw new AppError(
      400,
      "La contraseña actual no es correcta",
      "PASSWORD_ACTUAL_INCORRECTA",
    );
  }

  const password_hash = await hashPassword(nueva);

  await repo.actualizarPassword(cuenta.id, password_hash);

  res.json({
    token: emitirTokenTrabajador({
      id: cuenta.id,
      password_hash,
    }),
  });
};

// ─────────────────────────────────────────────────────────────
// CATÁLOGO DE ESPECIALIDADES
// ─────────────────────────────────────────────────────────────

/** GET /api/trabajador/auth/especialidades */
export const listarEspecialidades: RequestHandler = async (_req, res) => {
  const especialidades = await repo.listarEspecialidadesActivas();

  res.json({
    especialidades: especialidades.map((e) => ({
      id: e.id,
      nombre: e.nombre,
    })),
  });
};

// ─────────────────────────────────────────────────────────────
// OBTENER PREFERENCIAS
// ─────────────────────────────────────────────────────────────

/**
 * GET /api/trabajador/auth/preferencias
 *
 * Devuelve:
 * {
 *   specialties: string[],
 *   schedule: DaySchedule[]
 * }
 */
export const obtenerPreferencias: RequestHandler = async (_req, res) => {
  const trabajadorId = trabajadorActual(res).id;

  const preferencias = await repo.obtenerPreferencias(trabajadorId);

  if (!preferencias) {
    throw new AppError(
      404,
      "No se encontró la cuenta del trabajador.",
      "TRABAJADOR_NO_ENCONTRADO",
    );
  }

  const horariosPorDia = new Map(
    preferencias.trabajador_horarios.map((h) => [h.dia_semana, h] as const),
  );

  const schedule = Array.from({ length: 7 }, (_, index) => {
    const weekday = index + 1;
    const horario = horariosPorDia.get(weekday);

    return {
      weekday,
      enabled: horario !== undefined,
      startMinutes: horario ? fechaAMinutos(horario.hora_inicio) : 480,
      endMinutes: horario ? fechaAMinutos(horario.hora_fin) : 1080,
    };
  });

  res.json({
    specialties: preferencias.trabajador_especialidades.map(
      (relacion) => relacion.especialidades.nombre,
    ),
    schedule,
  });
};

// ─────────────────────────────────────────────────────────────
// GUARDAR PREFERENCIAS
// ─────────────────────────────────────────────────────────────

/**
 * PUT /api/trabajador/auth/preferencias
 *
 * IMPORTANTE:
 * Ahora permite enviar:
 *
 * 1. Solo specialties.
 * 2. Solo schedule.
 * 3. specialties y schedule juntos.
 *
 * Cuando solo se envía una parte, la otra se conserva.
 */
export const guardarPreferencias: RequestHandler = async (req, res) => {
  const trabajadorId = trabajadorActual(res).id;
  const cuerpo = leerCuerpo(req.body);

  const tieneEspecialidades = Object.prototype.hasOwnProperty.call(
    cuerpo,
    "specialties",
  );

  const tieneHorario = Object.prototype.hasOwnProperty.call(cuerpo, "schedule");

  if (!tieneEspecialidades && !tieneHorario) {
    throw new AppError(
      400,
      "No recibí especialidades ni horario para guardar.",
      "PREFERENCIAS_VACIAS",
    );
  }

  // Recupera lo que ya está guardado para conservar
  // la parte que no se está actualizando.
  const actuales = await repo.obtenerPreferencias(trabajadorId);

  if (!actuales) {
    throw new AppError(
      404,
      "No se encontró la cuenta del trabajador.",
      "TRABAJADOR_NO_ENCONTRADO",
    );
  }

  // ESPECIALIDADES
  let especialidadIds = actuales.trabajador_especialidades.map(
    (relacion) => relacion.especialidades.id,
  );

  if (tieneEspecialidades) {
    const nombres = leerNombresEspecialidades(cuerpo["specialties"]);

    const especialidades = await resolverEspecialidades(nombres);

    especialidadIds = especialidades.map((e) => e.id);
  }

  // HORARIOS
  let horarios = actuales.trabajador_horarios.map((h) => ({
    dia_semana: h.dia_semana,
    hora_inicio: h.hora_inicio,
    hora_fin: h.hora_fin,
  }));

  if (tieneHorario) {
    horarios = leerHorarios(cuerpo["schedule"]);
  }

  // Ambas partes se guardan juntas conservando la que no cambió.
  await repo.guardarPreferencias(trabajadorId, especialidadIds, horarios);

  res.json({
    mensaje: "Preferencias guardadas correctamente.",
  });
};

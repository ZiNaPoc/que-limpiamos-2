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

//DTO DEL TRABAJADOR CON LA FOTO CONVERTIDA EN URL TEMPORAL
async function conFoto(cuenta: Parameters<typeof aTrabajadorDto>[0]) {
  return {
    ...aTrabajadorDto(cuenta),
    foto_url: await urlDeFotoPerfil(cuenta.foto_url),
  };
}

export const registro: RequestHandler = async (req, res) => {
  const cuerpo = leerCuerpo(req.body);
  const datos = {
    nombre_completo: texto(cuerpo, "nombre", "El nombre", { min: 2, max: 120 }),
    correo: correo(cuerpo),
    telefono: telefono(cuerpo),
    direccion: texto(cuerpo, "direccion", "La dirección", { min: 5, max: 255 }),
  };
  const password = passwordNueva(cuerpo);

  if (await repo.buscarPorCorreo(datos.correo)) throw CORREO_EN_USO();
  if (await repo.buscarPorTelefono(datos.telefono)) throw TELEFONO_EN_USO();

  try {
    const password_hash = await hashPassword(password);
    const cuenta = await repo.crear({ ...datos, password_hash });
    res.status(201).json({
      token: emitirTokenTrabajador({ id: cuenta.id, password_hash }),
      trabajador: aTrabajadorDto(cuenta),
    });
  } catch (error) {
    const campo = campoDuplicado(error, ["correo", "telefono"] as const);
    if (campo === "correo") throw CORREO_EN_USO();
    if (campo === "telefono") throw TELEFONO_EN_USO();
    throw error;
  }
};

/** POST /api/trabajador/auth/login — con correo o teléfono. Sin contraseña asignada no entra. */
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
    token: emitirTokenTrabajador({ id: cuenta.id, password_hash: hash }),
    trabajador: await conFoto(cuenta),
  });
};

/** GET /api/trabajador/auth/me */
export const yo: RequestHandler = async (_req, res) => {
  res.json({ trabajador: await conFoto(trabajadorActual(res)) });
};

/** POST /api/trabajador/auth/foto — sube o reemplaza la foto de perfil. */
export const subirFoto: RequestHandler = async (req, res) => {
  const cuenta = await guardarFotoPerfil(
    trabajadorActual(res).id,
    fotosRecibidas(req),
  );
  res.json({ trabajador: await conFoto(cuenta) });
};

/** POST /api/trabajador/auth/logout — token sin estado (D9-a): la app lo borra. */
export const logout: RequestHandler = (_req, res) => {
  res.status(204).end();
};

/** POST /api/trabajador/auth/cambiar-password — invalida los tokens anteriores y devuelve uno nuevo. */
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
  res.json({ token: emitirTokenTrabajador({ id: cuenta.id, password_hash }) });
};

// ─────────────────────────────────────────────────────────────
// NUEVO: PREFERENCIAS DEL TRABAJADOR
// GET y PUT /api/trabajador/auth/preferencias
// ─────────────────────────────────────────────────────────────

function normalizarEspecialidad(nombre: string): string {
  return nombre
    .normalize("NFD")
    .replace(/\p{Diacritic}/gu, "")
    .trim()
    .toLocaleLowerCase("es-MX");
}

function minutosAFecha(minutos: number): Date {
  const horas = Math.floor(minutos / 60);
  const resto = minutos % 60;

  return new Date(Date.UTC(1970, 0, 1, horas, resto, 0));
}

function fechaAMinutos(fecha: Date): number {
  return fecha.getUTCHours() * 60 + fecha.getUTCMinutes();
}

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

/** GET /api/trabajador/auth/preferencias */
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

  const horariosGuardados = new Map(
    preferencias.trabajador_horarios.map((h) => [h.dia_semana, h]),
  );

  const schedule = Array.from({ length: 7 }, (_, index) => {
    const weekday = index + 1;
    const horario = horariosGuardados.get(weekday);

    return {
      weekday,
      enabled: horario !== undefined,
      startMinutes: horario
        ? horario.hora_inicio.getUTCHours() * 60 +
          horario.hora_inicio.getUTCMinutes()
        : 480,
      endMinutes: horario
        ? horario.hora_fin.getUTCHours() * 60 + horario.hora_fin.getUTCMinutes()
        : 1080,
    };
  });

  res.json({
    specialties: preferencias.trabajador_especialidades.map(
      (r) => r.especialidades.nombre,
    ),
    schedule,
  });
};

/** PUT /api/trabajador/auth/preferencias */
export const guardarPreferencias: RequestHandler = async (req, res) => {
  const trabajadorId = trabajadorActual(res).id;
  const cuerpo = leerCuerpo(req.body);

  const specialties = cuerpo["specialties"];
  const scheduleRecibido = cuerpo["schedule"];

  if (
    !Array.isArray(specialties) ||
    specialties.length === 0 ||
    !specialties.every(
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

  if (!Array.isArray(scheduleRecibido) || scheduleRecibido.length !== 7) {
    throw new AppError(
      400,
      "Debes enviar los siete días de la semana.",
      "HORARIO_INVALIDO",
    );
  }

  const nombres = specialties.map((nombre) => nombre.trim());
  const nombresUnicos = [...new Set(nombres)];

  if (nombres.length !== nombresUnicos.length) {
    throw new AppError(
      400,
      "No puedes repetir especialidades.",
      "ESPECIALIDADES_DUPLICADAS",
    );
  }

  const especialidades = await repo.buscarEspecialidadesActivas(nombresUnicos);

  if (especialidades.length !== nombresUnicos.length) {
    throw new AppError(
      400,
      "Una o más especialidades no existen o están inactivas.",
      "ESPECIALIDADES_NO_VALIDAS",
    );
  }

  const dias = new Set<number>();
  const horarios: {
    dia_semana: number;
    hora_inicio: Date;
    hora_fin: Date;
  }[] = [];

  for (const item of scheduleRecibido) {
    if (typeof item !== "object" || item === null || Array.isArray(item)) {
      throw new AppError(400, "Un día no es válido.", "HORARIO_INVALIDO");
    }

    const dia = item as Record<string, unknown>;
    const weekday = dia["weekday"];
    const enabled = dia["enabled"];
    const start = dia["startMinutes"];
    const end = dia["endMinutes"];

    if (
      !Number.isInteger(weekday) ||
      (weekday as number) < 1 ||
      (weekday as number) > 7 ||
      typeof enabled !== "boolean" ||
      !Number.isInteger(start) ||
      !Number.isInteger(end) ||
      (start as number) < 0 ||
      (start as number) >= 1440 ||
      (end as number) < 0 ||
      (end as number) > 1440
    ) {
      throw new AppError(
        400,
        "Revisa los días y las horas de tu horario.",
        "HORARIO_INVALIDO",
      );
    }

    const numeroDia = weekday as number;

    if (dias.has(numeroDia)) {
      throw new AppError(400, "No puedes repetir días.", "DIAS_DUPLICADOS");
    }

    dias.add(numeroDia);

    // Los días desactivados no generan registros en la base de datos.
    if (!enabled) continue;

    if ((end as number) - (start as number) < 60) {
      throw new AppError(
        400,
        "El horario debe tener al menos una hora de duración.",
        "HORARIO_INVALIDO",
      );
    }

    const hora_inicio = new Date(
      Date.UTC(
        1970,
        0,
        1,
        Math.floor((start as number) / 60),
        (start as number) % 60,
      ),
    );

    const hora_fin = new Date(
      Date.UTC(
        1970,
        0,
        1,
        Math.floor((end as number) / 60),
        (end as number) % 60,
      ),
    );

    horarios.push({
      dia_semana: numeroDia,
      hora_inicio,
      hora_fin,
    });
  }

  if (dias.size !== 7 || horarios.length === 0) {
    throw new AppError(
      400,
      "Activa al menos un día y envía los siete días.",
      "HORARIO_INVALIDO",
    );
  }

  await repo.guardarPreferencias(
    trabajadorId,
    especialidades.map((e) => e.id),
    horarios,
  );

  res.json({
    mensaje: "Preferencias guardadas correctamente.",
  });
};


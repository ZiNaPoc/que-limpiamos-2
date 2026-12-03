import { prisma } from "../../../config/prisma";

type DatosTrabajador = {
  nombre_completo: string;
  correo: string;
  telefono: string;
  direccion: string;
  password_hash: string;
};

type HorarioTrabajador = {
  dia_semana: number;
  hora_inicio: Date;
  hora_fin: Date;
};

/** Acceso a datos de la cuenta del TRABAJADOR. */
export const trabajadorAuthRepository = {
  buscarPorId: (id: number) =>
    prisma.trabajadores.findUnique({ where: { id } }),

  buscarPorCorreo: (correo: string) =>
    prisma.trabajadores.findUnique({ where: { correo } }),

  buscarPorTelefono: (telefono: string) =>
    prisma.trabajadores.findUnique({ where: { telefono } }),

  crear: (datos: DatosTrabajador) =>
    prisma.trabajadores.create({ data: datos }),

  actualizarPassword: (id: number, password_hash: string) =>
    prisma.trabajadores.update({
      where: { id },
      data: { password_hash },
    }),

  /** Catálogo de especialidades activas. */
  listarEspecialidadesActivas: () =>
    prisma.especialidades.findMany({
      where: { estado: "ACTIVO" },
      select: { id: true, nombre: true },
      orderBy: { nombre: "asc" },
    }),

  /** Buscar especialidades activas por nombre. */
  buscarEspecialidadesActivas: (nombres: string[]) =>
    prisma.especialidades.findMany({
      where: {
        nombre: { in: nombres },
        estado: "ACTIVO",
      },
      select: { id: true, nombre: true },
    }),

  /** Crear trabajador y asociar sus especialidades en una transacción. */
  crearConEspecialidades: (datos: DatosTrabajador, especialidadIds: number[]) =>
    prisma.$transaction(async (tx) => {
      const trabajador = await tx.trabajadores.create({
        data: datos,
      });

      if (especialidadIds.length > 0) {
        await tx.trabajador_especialidades.createMany({
          data: especialidadIds.map((especialidad_id) => ({
            trabajador_id: trabajador.id,
            especialidad_id,
          })),
        });
      }

      return trabajador;
    }),

  /** Recuperar especialidades y horario del trabajador. */
  obtenerPreferencias: (trabajadorId: number) =>
    prisma.trabajadores.findUnique({
      where: { id: trabajadorId },
      select: {
        trabajador_especialidades: {
          select: {
            especialidades: {
              select: { id: true, nombre: true },
            },
          },
        },
        trabajador_horarios: {
          select: {
            dia_semana: true,
            hora_inicio: true,
            hora_fin: true,
          },
          orderBy: { dia_semana: "asc" },
        },
      },
    }),

  /** Reemplazar ambas preferencias en una sola transacción. */
  guardarPreferencias: (
    trabajadorId: number,
    especialidadIds: number[],
    horarios: HorarioTrabajador[],
  ) =>
    prisma.$transaction(async (tx) => {
      await tx.trabajador_especialidades.deleteMany({
        where: { trabajador_id: trabajadorId },
      });

      if (especialidadIds.length > 0) {
        await tx.trabajador_especialidades.createMany({
          data: especialidadIds.map((especialidad_id) => ({
            trabajador_id: trabajadorId,
            especialidad_id,
          })),
        });
      }

      await tx.trabajador_horarios.deleteMany({
        where: { trabajador_id: trabajadorId },
      });

      if (horarios.length > 0) {
        await tx.trabajador_horarios.createMany({
          data: horarios.map((h) => ({
            trabajador_id: trabajadorId,
            dia_semana: h.dia_semana,
            hora_inicio: h.hora_inicio,
            hora_fin: h.hora_fin,
          })),
        });
      }
    }),
};

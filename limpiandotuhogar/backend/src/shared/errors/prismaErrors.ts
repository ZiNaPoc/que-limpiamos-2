import { Prisma } from "../../../generated/prisma/client";
import { AppError } from "./AppError";

//TRADUCE LOS ERRORES COMUNES DE PRISMA PARA PODER SABER EL ERROR DE FORMA MAS SENCILLA
export function traducirErrorPrisma(error: unknown): unknown {
  if (!(error instanceof Prisma.PrismaClientKnownRequestError)) return error;

  switch (error.code) {
    case "P2002":
      return new AppError(
        409,
        "Ya existe un registro con esos datos",
        "DUPLICADO",
      );
    case "P2003":
      return new AppError(
        400,
        "Un registro relacionado no existe o está en uso",
        "RELACION_INVALIDA",
      );
    case "P2025":
      return new AppError(404, "No se encontró el registro", "NO_ENCONTRADO");
    default:
      return error;
  }
}

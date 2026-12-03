import { prisma } from "../config/prisma";
import {
  almacenamiento,
  segundosUrlTemporal,
  type TipoMime,
} from "../shared/almacenamiento";
import { AppError } from "../shared/errors/AppError";
import { type ArchivoRecibido, validarFotos } from "./reportes";

//CONVIERTE LA CLAVE GUARDADA EN UNA URL TEMPORAL
export async function urlDeFotoPerfil(
  clave: string | null,
): Promise<string | null> {
  if (!clave) return null;
  const mime: TipoMime = clave.endsWith(".png")
    ? "image/png"
    : clave.endsWith(".webp")
      ? "image/webp"
      : "image/jpeg";
  try {
    return await almacenamiento().urlTemporal(clave, {
      mime,
      segundos: segundosUrlTemporal("otros"),
    });
  } catch (error) {
    console.error("[foto-perfil]", error);
    return null;
  }
}

//VALIDA LA FOTO, LA GUARDA, ACTUALIZA LA BD Y BORRA LA ANTERIOR
export async function guardarFotoPerfil(
  trabajadorId: number,
  archivos: ArchivoRecibido[],
) {
  if (archivos.length !== 1)
    throw new AppError(400, "Envía una sola foto", "FOTO_REQUERIDA");
  const valida = validarFotos(archivos)[0]!;
  const anterior = await prisma.trabajadores.findUniqueOrThrow({
    where: { id: trabajadorId },
    select: { foto_url: true },
  });
  const guardada = await almacenamiento().guardar(
    "perfiles",
    `trabajador-${trabajadorId}`,
    valida,
  );
  let cuenta;
  try {
    cuenta = await prisma.trabajadores.update({
      where: { id: trabajadorId },
      data: { foto_url: guardada.clave },
    });
  } catch (error) {
    await almacenamiento()
      .eliminar(guardada.clave)
      .catch(() => undefined);
    throw error;
  }
  if (anterior.foto_url)
    await almacenamiento()
      .eliminar(anterior.foto_url)
      .catch(() => undefined);
  return cuenta;
}

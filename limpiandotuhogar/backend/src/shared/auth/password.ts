import { createHash } from "node:crypto";

import bcrypt from "bcryptjs";

import { authConfig } from "../../config/auth";

export const PASSWORD_MIN_CARACTERES = 8;
//SOLO USA LOS PRIMEROS 72 BYTES, LO DEMAS SE TRUNCA PARA QUE NO SEAN TAN LARGAS
export const PASSWORD_MAX_BYTES = 72;

//CONVIERTE EL TEXTO CRUDO EN HASH
export function hashPassword(password: string): Promise<string> {
  return bcrypt.hash(password, authConfig.rondasBcrypt);
}

let hashFicticio: Promise<string> | undefined;

//COMPARA LA CONTRASENA CON SU HASH SI LA CUENTA NO EXISTE UTILIZA UN HASH FICTICIO
//ESTO PARA REDUCIR LA DIFERENCIA EN TIEMPOS DE CARGA CON CUENTAS EXISTENTES Y FALSAS
export async function verificarPassword(
  password: string,
  hash: string | null | undefined,
): Promise<boolean> {
  if (!hash) {
    hashFicticio ??= bcrypt.hash("cuenta-inexistente", authConfig.rondasBcrypt);
    await bcrypt.compare(password, await hashFicticio);
    return false;
  }
  try {
    return await bcrypt.compare(password, hash);
  } catch {
    return false;
  }
}

//CREA UNA VERSION CORTA DEL HASH PERMITE DETECTAR CAMBIOS EN LA CONTRASENA Y RECHAZAR TOKENS ANTERIORES
export function versionDePassword(hash: string): string {
  return createHash("sha256").update(hash).digest("base64url").slice(0, 16);
}

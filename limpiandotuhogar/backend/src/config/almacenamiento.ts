import "dotenv/config";

import { randomBytes } from "node:crypto";
import os from "node:os";
import path from "node:path";

import { env } from "./env";

function entero(nombre: string, porDefecto: number, minimo: number, maximo: number): number {
  const crudo = process.env[nombre]?.trim();
  if (!crudo) return porDefecto;
  const valor = Number(crudo);
  if (!Number.isInteger(valor) || valor < minimo || valor > maximo) {
    throw new Error(`${nombre} debe ser un entero entre ${minimo} y ${maximo}`);
  }
  return valor;
}

const driver = process.env.ALMACENAMIENTO_DRIVER?.trim() || "local";
if (driver !== "local") {
  throw new Error(`ALMACENAMIENTO_DRIVER="${driver}" no está implementado (solo "local" por ahora)`);
}

const secretoConfigurado = process.env.ALMACENAMIENTO_FIRMA_SECRETO?.trim();
if (secretoConfigurado && secretoConfigurado.length < 32) {
  throw new Error("ALMACENAMIENTO_FIRMA_SECRETO debe tener al menos 32 caracteres");
}
// En producción los secretos deben ser ESTABLES: nunca se generan solos (si cambiaran en cada
// reinicio, las URLs temporales emitidas dejarían de valer de golpe).
if (!secretoConfigurado && env.esProduccion) {
  throw new Error("ALMACENAMIENTO_FIRMA_SECRETO es obligatorio en producción (32+ caracteres y estable); no se genera automáticamente");
}

export const almacenamientoConfig = {
  driver: "local" as const,
  directorioLocal: path.resolve(process.env.ALMACENAMIENTO_LOCAL_DIR?.trim() || path.join(os.homedir(), ".quelimpiamos", "almacenamiento")),
  secretoFirma: secretoConfigurado || randomBytes(48).toString("base64url"),
  secretoGenerado: !secretoConfigurado,
  maxBytes: entero("ALMACENAMIENTO_MAX_MB", 5, 1, 20) * 1024 * 1024,
  /** Vigencia de las URLs temporales (segundos). */
  segundosUrl: { identidad: 60, otros: 300, maximo: 900 },
};

if (env.esProduccion) {
  console.warn(
    "⚠ ALMACENAMIENTO LOCAL en producción: en Render el disco NO es persistente (se pierde en cada deploy o reinicio). " +
      "Úsalo solo para demostraciones; para producción hay que migrar a un almacenamiento compatible con S3.",
  );
}

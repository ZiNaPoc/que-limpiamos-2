import { mkdirSync, writeFileSync } from "node:fs";
import path from "node:path";

import { prisma } from "../config/prisma";
import type { Consulta, Fila } from "./lib/db-directa";
import { generarRespaldo, huellasDeDatos } from "./lib/respaldo";

//ADAPTADOR PARA EJECUTAR CONSULTAS SQL DIRECTAMENTE MEDIANTE PRISMA
const q: Consulta = <T extends Fila = Fila>(
  sql: string,
  params: unknown[] = [],
) => prisma.$queryRawUnsafe<T[]>(sql, ...params);

async function main() {
  //GENERA EL ARCHIVO SQL CON LOS DATOS DE LA DB
  const respaldo = await generarRespaldo(q);
  const huellas = await huellasDeDatos(q);

  //CREA UNA CARPETA DE RESPALDO IDENTIFICADA POR LA FECHA Y HORA
  const carpeta = path.resolve(
    process.cwd(),
    "backups",
    new Date().toISOString().replace(/[:.]/g, "-"),
  );

  //CREA Y GUARDA EL SQL PARA RESTAURAR LA BASE DE DATOS
  mkdirSync(carpeta, { recursive: true });
  writeFileSync(path.join(carpeta, "restore.sql"), respaldo.contenido, "utf8");
  writeFileSync(
    path.join(carpeta, "resumen.json"),
    JSON.stringify(
      {
        fecha: new Date().toISOString(),
        bd: respaldo.bd,
        motor: respaldo.motor,
        tablas: huellas,
        sha256: respaldo.sha256,
      },
      null,
      2,
    ),
    "utf8",
  );

  console.log(`Respaldo creado en ${carpeta}`);
  console.log("Filas por tabla:", respaldo.filasPorTabla);
  console.log("SHA-256 restore.sql:", respaldo.sha256);
}

main()
  .catch((error: unknown) => {
    console.error("El respaldo falló:", (error as Error)?.message ?? error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });

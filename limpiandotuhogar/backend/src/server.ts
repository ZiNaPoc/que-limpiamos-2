import app from "./app";
import { env } from "./config/env";
import { prisma } from "./config/prisma";
import { iniciarTareaCiclo } from "./dominio/tarea-ciclo";

const server = app.listen(env.port, () => {
  console.log(`Servidor escuchando en el puerto ${env.port} (${env.nodeEnv})`);
});


const detenerTarea = iniciarTareaCiclo();

//SE USA PARA CERRAR EL SERVIDOR Y LA CONEXION A LA BD
function cerrar(senal: string) {
  console.log(`${senal} recibido, cerrando servidor...`);
  detenerTarea();
  server.close(async () => {
    await prisma.$disconnect().catch(() => undefined);
    process.exit(0);
  });
  //SALIR DE FORMA FORZOSA SI SE TRABA
  setTimeout(() => process.exit(1), 10_000).unref();
}

process.on("SIGTERM", () => cerrar("SIGTERM"));
process.on("SIGINT", () => cerrar("SIGINT"));

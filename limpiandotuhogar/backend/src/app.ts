import express from "express";
import cors from "cors";

import { env } from "./config/env";
import { prisma } from "./config/prisma";
import { manejarErrores, rutaNoEncontrada } from "./middleware/error.middleware";
import { adminRouter } from "./modules/admin";
import { adminAuthRouter } from "./modules/admin/auth/routes";
import { clienteRouter } from "./modules/cliente";
import { trabajadorRouter } from "./modules/trabajador";
import { almacenamiento } from "./shared/almacenamiento";
import { crearRouterDescargas } from "./shared/almacenamiento/descargas";

const app = express();

//NECESARIO PARA PODER CONECTARNOS DE FORMA SEGURA A RENDER
app.set("trust proxy", 1);
app.disable("x-powered-by");

//LINK PARA PROBAR QUE RENDER SE CONECTE DE FORMA CORRECTA
app.get("/health", (_req, res) => {
  res.json({ ok: true });
});

//LINK PARA PROBAR QUE TIDB SE CONECTE DE FORMA CORRECTA
app.get("/health/db", async (_req, res) => {
  try {
    await prisma.$queryRaw`SELECT 1`;
    res.json({ ok: true, db: "ok" });
  } catch (error) {
    console.error("[health/db]", error);
    res.status(503).json({ ok: false, db: "error" });
  }
});

app.use(
  cors({
    origin: env.corsOrigins,
    credentials: true,
  }),
);

app.use(express.json({ limit: "100kb" }));

//API PARA CADA APP
app.use("/api/cliente", clienteRouter);
app.use("/api/trabajador", trabajadorRouter);
app.use("/api/admin", adminRouter);

app.use("/api/auth/admin", adminAuthRouter);

app.use("/api/archivos", crearRouterDescargas(almacenamiento()));

app.use(rutaNoEncontrada);
app.use(manejarErrores);

export default app;

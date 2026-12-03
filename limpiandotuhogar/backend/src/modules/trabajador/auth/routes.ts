import { Router } from "express";

import { authConfig } from "../../../config/auth";
import { limitePorIp } from "../../../shared/http/limites";
import { recibirFotos } from "../../../shared/http/multipart";

import {
  cambiarPassword,
  login,
  logout,
  registro,
  subirFoto,
  yo,
} from "./controller";
import { requireTrabajador } from "./guard";

/** /api/trabajador/auth */
export const trabajadorAuthRouter = Router();

trabajadorAuthRouter.post(
  "/registro",
  limitePorIp(authConfig.limites.registroPorIp),
  registro,
);
trabajadorAuthRouter.post(
  "/login",
  limitePorIp(authConfig.limites.loginPorIp),
  login,
);
trabajadorAuthRouter.get("/me", requireTrabajador, yo);
trabajadorAuthRouter.post(
  "/foto",
  requireTrabajador,
  recibirFotos({ cantidad: 1, bytesPorArchivo: 5_000_000 }),
  subirFoto,
);
trabajadorAuthRouter.post("/logout", requireTrabajador, logout);
trabajadorAuthRouter.post(
  "/cambiar-password",
  limitePorIp(authConfig.limites.passwordPorIp),
  requireTrabajador,
  cambiarPassword,
);

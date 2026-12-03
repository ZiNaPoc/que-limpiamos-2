import { Router } from "express";

import { authConfig } from "../../../config/auth";
import { limitePorIp } from "../../../shared/http/limites";
import { recibirFotos } from "../../../shared/http/multipart";

import {
  cambiarPassword,
  guardarPreferencias,
  listarEspecialidades,
  login,
  logout,
  obtenerPreferencias,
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

trabajadorAuthRouter.get(
  "/especialidades",
  requireTrabajador,
  listarEspecialidades,
);

trabajadorAuthRouter.get(
  "/preferencias",
  requireTrabajador,
  obtenerPreferencias,
);

trabajadorAuthRouter.put(
  "/preferencias",
  requireTrabajador,
  guardarPreferencias,
);

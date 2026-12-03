import { Router } from "express";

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

// Router de autenticación de la audiencia TRABAJADOR.
export const trabajadorAuthRouter = Router();

// Registro de trabajadores.
trabajadorAuthRouter.post("/registro", registro);

// Inicio de sesión.
trabajadorAuthRouter.post("/login", login);

// Catálogo de especialidades.
trabajadorAuthRouter.get("/especialidades", listarEspecialidades);

// Obtener perfil.
trabajadorAuthRouter.get("/me", requireTrabajador, yo);

// Subir o reemplazar fotografía de perfil.
trabajadorAuthRouter.post(
  "/foto",
  requireTrabajador,
  recibirFotos({
    cantidad: 1,
    bytesPorArchivo: 8 * 1024 * 1024,
  }),
  subirFoto,
);

// Cerrar sesión.
trabajadorAuthRouter.post("/logout", logout);

// Cambiar contraseña.
trabajadorAuthRouter.post(
  "/cambiar-password",
  requireTrabajador,
  cambiarPassword,
);

// Consultar preferencias.
trabajadorAuthRouter.get(
  "/preferencias",
  requireTrabajador,
  obtenerPreferencias,
);

// Guardar preferencias.
trabajadorAuthRouter.put(
  "/preferencias",
  requireTrabajador,
  guardarPreferencias,
);

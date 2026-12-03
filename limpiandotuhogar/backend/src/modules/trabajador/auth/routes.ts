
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

// Catálogo de especialidades disponibles para el registro.
trabajadorAuthRouter.get("/especialidades", listarEspecialidades);

// Obtener perfil del trabajador autenticado.
trabajadorAuthRouter.get("/me", requireTrabajador, yo);

// Subir o reemplazar fotografía de perfil.
trabajadorAuthRouter.post(
  "/foto",
  requireTrabajador,
  recibirFotos,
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

// Consultar especialidades y horarios guardados.
trabajadorAuthRouter.get(
  "/preferencias",
  requireTrabajador,
  obtenerPreferencias,
);

// Guardar o actualizar especialidades y horarios.
trabajadorAuthRouter.put(
  "/preferencias",
  requireTrabajador,
  guardarPreferencias,
);

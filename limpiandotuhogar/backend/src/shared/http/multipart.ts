import type { Request, RequestHandler } from "express";

import multer from "multer";

import { AppError } from "../errors/AppError";

//DEFINE EL LIMITE DE TAMANO DEL ARCHIVO, LA CANTIDAD DE ARCHIVOS RECIBIDOS
export function recibirFotos(limites: {
  cantidad: number;
  bytesPorArchivo: number;
}): RequestHandler {
  const subir = multer({
    storage: multer.memoryStorage(),
    limits: {
      files: limites.cantidad,
      fileSize: limites.bytesPorArchivo,
      fields: 10,
      fieldSize: 64 * 1024,
      parts: limites.cantidad + 10,
    },
  }).array("fotos", limites.cantidad);

  //DEVUELVE LOS ERRORES SI SE VIOLAN LAS REGLAS DECLARADAS ARRIBA
  return (req, res, next) => {
    if (!req.is("multipart/form-data")) {
      next();
      return;
    }
    subir(req, res, (error: unknown) => {
      if (!error) {
        next();
        return;
      }
      if (error instanceof multer.MulterError) {
        if (
          error.code === "LIMIT_FILE_COUNT" ||
          error.code === "LIMIT_UNEXPECTED_FILE"
        ) {
          next(
            new AppError(
              400,
              `Un reporte admite como máximo ${limites.cantidad} fotografías (campo "fotos")`,
              "DEMASIADAS_FOTOS",
            ),
          );
          return;
        }
        if (error.code === "LIMIT_FILE_SIZE") {
          next(
            new AppError(
              413,
              `Cada fotografía puede pesar como máximo ${limites.bytesPorArchivo / 1_000_000} MB`,
              "FOTO_DEMASIADO_GRANDE",
            ),
          );
          return;
        }
        next(
          new AppError(
            400,
            "El formulario enviado no es válido",
            "FORMULARIO_INVALIDO",
          ),
        );
        return;
      }
      next(error);
    });
  };
}

//SE CAMBIA EL NOMBRE DEL ARCHIVO PARA QUE SEA RECIBIDOS POR EL DOMINIO
export function fotosRecibidas(req: Request) {
  const archivos =
    (
      req as Request & {
        files?: Express.Multer.File[];
      }
    ).files ?? [];

  return archivos.map((f) => ({
    contenido: f.buffer,
    nombreOriginal: f.originalname,
    mimeDeclarado: f.mimetype,
  }));
}

/**
 * Convierte el campo "datos" de una petición multipart
 * nuevamente en req.body para reutilizar los controladores JSON.
 */
export const leerDatosMultipart: RequestHandler = (req, _res, next) => {
  if (!req.is("multipart/form-data")) {
    next();
    return;
  }

  const raw = req.body?.datos;

  if (typeof raw !== "string") {
    next(
      new AppError(
        400,
        "Faltan los datos de la solicitud.",
        "DATOS_SOLICITUD_INVALIDOS",
      ),
    );
    return;
  }

  let datos: unknown;

  try {
    datos = JSON.parse(raw);
  } catch {
    next(
      new AppError(
        400,
        "Los datos enviados no contienen un JSON válido.",
        "DATOS_SOLICITUD_INVALIDOS",
      ),
    );
    return;
  }

  if (typeof datos !== "object" || datos === null || Array.isArray(datos)) {
    next(
      new AppError(
        400,
        "El contenido de la solicitud no es válido.",
        "DATOS_SOLICITUD_INVALIDOS",
      ),
    );
    return;
  }

  req.body = datos;
  next();
};

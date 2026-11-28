import { Router } from "express";

import type { AlmacenamientoLocal } from "./local";


export function crearRouterDescargas(almacen: AlmacenamientoLocal): Router {
  const router = Router();
  //DEFINE UNA URL TEMPORAL
  router.get("/temporal/:token", async (req, res) => {
    //VERIFICA QUE EL TOKEN SEA REAL 
    const resuelto = almacen.resolverToken(req.params.token);
    const contenido =
      resuelto && (await almacen.existe(resuelto.clave))
      //COMPRUEBA QUE EL ARCHIVO SEA REAL Y LO LEE  
        ? await almacen.leer(resuelto.clave)
        : null;
    if (!resuelto || !contenido) {
      res
        .status(404)
        .json({
          mensaje: "Archivo no disponible",
          codigo: "ARCHIVO_NO_DISPONIBLE",
        });
      return;
    }
    const extension = resuelto.clave.slice(resuelto.clave.lastIndexOf(".") + 1);
    //INDICA QUE ARCHIVO RECIBE SU TAMANO Y COMO DEBE IMPRIMIRLO
    res.setHeader("Content-Type", resuelto.mime);
    res.setHeader("Content-Length", String(contenido.length));
    res.setHeader(
      "Content-Disposition",
      `inline; filename="archivo.${extension}"`,
    );
    res.setHeader("Cache-Control", "no-store, private");
    res.setHeader("X-Content-Type-Options", "nosniff");
    res.setHeader(
      "Content-Security-Policy",
      "default-src 'none'; img-src 'self'; style-src 'unsafe-inline'; sandbox",
    );
    //EVITA ENVIAR LA URL A OTRO SITIO
    res.setHeader("Referrer-Policy", "no-referrer");
    //DEVUELVE EL CONTENIDO
    res.end(contenido);
  });
  return router;
}

import { Router } from "express";

import {
  recibirFotos,
  fotosRecibidas,
  leerDatosMultipart,
} from "../../../shared/http/multipart";

import {
  cancelarPorCliente,
  catalogo,
  confirmarPorCliente,
  cotizar,
  crearSolicitud,
  detalleParaCliente,
  enviarABolsa,
  invitarOtro,
  urlFotoTerminado,
} from "../../../dominio/ciclo-solicitudes";

import {
  solicitudesDelCliente,
  trabajadoresParaSeleccion,
} from "../../../dominio/solicitudes";

import { AppError } from "../../../shared/errors/AppError";
import { enteroDeQuery, idDeRuta } from "../../../shared/http/parametros";
import { leerCuerpo } from "../../../shared/validation/campos";
import { clienteActual, requireCliente } from "../auth/guard";

export const clienteSolicitudesRouter = Router();

const protegido = [requireCliente];

// ─────────────────────────────────────────────
// CATÁLOGO
// ─────────────────────────────────────────────

clienteSolicitudesRouter.get("/catalogo", ...protegido, async (_req, res) => {
  res.json(await catalogo());
});

// ─────────────────────────────────────────────
// COTIZACIÓN
// IMPORTANTE: ESTA RUTA SE CONSERVA EN JSON.
// ─────────────────────────────────────────────

clienteSolicitudesRouter.post(
  "/cotizaciones",
  ...protegido,
  async (req, res) => {
    res.json({
      cotizacion: await cotizar(clienteActual(res).id, leerCuerpo(req.body)),
    });
  },
);

// ─────────────────────────────────────────────
// TRABAJADORES DISPONIBLES
// ─────────────────────────────────────────────

clienteSolicitudesRouter.get(
  "/trabajadores",
  ...protegido,
  async (req, res) => {
    const crudo = req.query.fecha;

    let fecha: Date | undefined;

    if (typeof crudo === "string" && crudo !== "") {
      fecha = new Date(crudo);

      if (Number.isNaN(fecha.getTime())) {
        throw new AppError(
          400,
          "El filtro fecha no es válido",
          "FILTRO_INVALIDO",
        );
      }
    }

    res.json({
      trabajadores: await trabajadoresParaSeleccion(
        enteroDeQuery(req, "servicioId"),
        fecha,
      ),
    });
  },
);

// ─────────────────────────────────────────────
// CREAR SOLICITUD
// JSON SIN FOTOS O MULTIPART CON FOTOS.
// ─────────────────────────────────────────────

clienteSolicitudesRouter.post(
  "/solicitudes",
  ...protegido,
  recibirFotos({
    cantidad: 5,
    bytesPorArchivo: 8 * 1024 * 1024,
  }),
  leerDatosMultipart,
  async (req, res) => {
    const solicitud = await crearSolicitud(
      clienteActual(res).id,
      leerCuerpo(req.body),
      fotosRecibidas(req),
    );

    res.status(201).json({ solicitud });
  },
);

// ─────────────────────────────────────────────
// LISTAR SOLICITUDES
// ─────────────────────────────────────────────

clienteSolicitudesRouter.get(
  "/solicitudes",
  ...protegido,
  async (_req, res) => {
    res.json({
      solicitudes: await solicitudesDelCliente(clienteActual(res).id),
    });
  },
);

// ─────────────────────────────────────────────
// DETALLE
// ─────────────────────────────────────────────

clienteSolicitudesRouter.get(
  "/solicitudes/:id",
  ...protegido,
  async (req, res) => {
    res.json({
      solicitud: await detalleParaCliente(clienteActual(res).id, idDeRuta(req)),
    });
  },
);

// ─────────────────────────────────────────────
// ENVIAR A BOLSA
// ─────────────────────────────────────────────

clienteSolicitudesRouter.post(
  "/solicitudes/:id/bolsa",
  ...protegido,
  async (req, res) => {
    res.json({
      solicitud: await enviarABolsa(clienteActual(res).id, idDeRuta(req)),
    });
  },
);

// ─────────────────────────────────────────────
// INVITAR OTRO TRABAJADOR
// ─────────────────────────────────────────────

clienteSolicitudesRouter.post(
  "/solicitudes/:id/invitaciones",
  ...protegido,
  async (req, res) => {
    res.json({
      solicitud: await invitarOtro(
        clienteActual(res).id,
        idDeRuta(req),
        leerCuerpo(req.body),
      ),
    });
  },
);

// ─────────────────────────────────────────────
// CANCELAR
// ─────────────────────────────────────────────

clienteSolicitudesRouter.post(
  "/solicitudes/:id/cancelar",
  ...protegido,
  async (req, res) => {
    res.json({
      solicitud: await cancelarPorCliente(
        clienteActual(res).id,
        idDeRuta(req),
        leerCuerpo(req.body ?? {}),
      ),
    });
  },
);

// ─────────────────────────────────────────────
// CONFIRMAR
// ─────────────────────────────────────────────

clienteSolicitudesRouter.post(
  "/solicitudes/:id/confirmar",
  ...protegido,
  async (req, res) => {
    res.json({
      solicitud: await confirmarPorCliente(
        clienteActual(res).id,
        idDeRuta(req),
      ),
    });
  },
);

// ─────────────────────────────────────────────
// FOTOGRAFÍAS DE FINALIZACIÓN
// ─────────────────────────────────────────────

clienteSolicitudesRouter.get(
  "/solicitudes/:id/evidencias/:evidenciaId",
  ...protegido,
  async (req, res) => {
    res.json(
      await urlFotoTerminado(
        {
          rol: "CLIENTE",
          id: clienteActual(res).id,
        },
        idDeRuta(req),
        idDeRuta(req, "evidenciaId"),
      ),
    );
  },
);

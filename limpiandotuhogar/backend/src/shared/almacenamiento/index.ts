import { almacenamientoConfig } from "../../config/almacenamiento";
import { AlmacenamientoLocal } from "./local";

export type {
  Almacenamiento,
  ArchivoValidado,
  Espacio,
  ObjetoGuardado,
  Proposito,
  TipoMime,
} from "./tipos";

export { validarArchivo } from "./validacion";
export { AlmacenamientoLocal } from "./local";

let instancia: AlmacenamientoLocal | undefined;

export function almacenamiento(): AlmacenamientoLocal {
  instancia ??= new AlmacenamientoLocal({
    raiz: almacenamientoConfig.directorioLocal,
    secretoFirma: almacenamientoConfig.secretoFirma,
  });
  return instancia;
}

export function segundosUrlTemporal(tipo: "identidad" | "otros"): number {
  return almacenamientoConfig.segundosUrl[tipo];
}

export function maxBytesArchivo(): number {
  return almacenamientoConfig.maxBytes;
}

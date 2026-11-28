//DECLARA LOS TIPOS DE ARCHIVOS RECIBIBLES
export type TipoMime =
  | "image/jpeg"
  | "image/png"
  | "image/webp"
  | "application/pdf";

//DEFINE PARA QUE ES EL ARCHIVO QUE SE VA A RECIBIR
export type Proposito = "IDENTIDAD" | "COMPROBANTE" | "EVIDENCIA" | "PERFIL";

//DONDE SE VA A GUARDAR
export type Espacio = "identidad" | "legal" | "evidencias" | "perfiles";

//COMO SE VERA UN ARCHIVO VALIDADO
export type ArchivoValidado = {
  contenido: Buffer;
  mime: TipoMime;
  extension: "jpg" | "png" | "webp" | "pdf";
  bytes: number;
  sha256: string;
  //QUE DATOS SE ELIMINARON DEL MISMO
  metadatosEliminados: string[];
};

//COMO SE VE LO QUE SE GUARDO AL FINAL
export type ObjetoGuardado = {
  clave: string;
  mime: TipoMime;
  bytes: number;
  sha256: string;
};

//DONDE SE VA A GUARDAR Y COMO SE VA A DESCARGAR
export interface Almacenamiento {
  readonly tipo: "local";
  guardar(
    espacio: Espacio,
    prefijo: string,
    archivo: ArchivoValidado,
  ): Promise<ObjetoGuardado>;
  leer(clave: string): Promise<Buffer>;
  existe(clave: string): Promise<boolean>;
  eliminar(clave: string): Promise<void>;
  urlTemporal(
    clave: string,
    opciones: { mime: TipoMime; segundos: number },
  ): Promise<string>;
}

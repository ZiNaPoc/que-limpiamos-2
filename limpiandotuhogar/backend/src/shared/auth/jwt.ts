import jwt from "jsonwebtoken";

export type OpcionesToken = {
  secreto: string;
  audiencia: string;
  emisor: string;
};

export type DatosToken = {
  //ID DE LA CUENTA
  sub: string;
  //VERSION DE LA CONTRASENA
  pwv: string;
};

//FIRMA EL TOKEN Y LO RELLENA CON LOS DATOS DEL USUARIO ASI COMO SU EXPIRACION
export function firmarToken(
  datos: DatosToken,
  opciones: OpcionesToken & { expiraEnSegundos: number },
): string {
  return jwt.sign({ pwv: datos.pwv }, opciones.secreto, {
    algorithm: "HS256",
    audience: opciones.audiencia,
    issuer: opciones.emisor,
    subject: datos.sub,
    expiresIn: opciones.expiraEnSegundos,
  });
}

//DEFINE SI EL TOKEN ES EXPIRADO O VALIDO
export type TokenVerificado =
  | { ok: true; datos: DatosToken }
  | { ok: false; motivo: "EXPIRADO" | "INVALIDO" };

  //VERIFICA QUE EL TOKEN CONTENGA TODA SU INFORMACION PARA VALIDAR SI ES VALIDO O NO
export function verificarToken(
  token: string,
  opciones: OpcionesToken,
): TokenVerificado {
  try {
    const carga = jwt.verify(token, opciones.secreto, {
      algorithms: ["HS256"],
      audience: opciones.audiencia,
      issuer: opciones.emisor,
    });
    if (
      typeof carga !== "object" ||
      typeof carga.sub !== "string" ||
      typeof carga.pwv !== "string"
    ) {
      return { ok: false, motivo: "INVALIDO" };
    }
    return { ok: true, datos: { sub: carga.sub, pwv: carga.pwv } };
  } catch (error) {
    return {
      ok: false,
      motivo: error instanceof jwt.TokenExpiredError ? "EXPIRADO" : "INVALIDO",
    };
  }
}

//LEE LA AUTORIZACION DEL TOKEN, CANCELA LA ENTRADA SI ES NULL LA MISMA
export function leerBearer(cabecera: string | undefined): string | null {
  if (!cabecera) return null;
  const [tipo, token, ...resto] = cabecera.trim().split(/\s+/);
  if (resto.length || !token || tipo?.toLowerCase() !== "bearer") return null;
  return token;
}

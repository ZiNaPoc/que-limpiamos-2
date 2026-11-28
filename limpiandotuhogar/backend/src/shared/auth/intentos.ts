//SE OBTIENE LA HORA ACTUAL PARA SABER CUANDO FUE EL ULTIMO INTENTO 
export const reloj = { ahora: (): number => Date.now() };

type Estado = { fallos: number; bloqueadoHasta: number; ultimoFallo: number };

//DEFINE CUANTO INTENTOS TENDRA EL USUARIO Y CUANTO ESCALA LA DURACION DE LOS COOLDOWNS
export type OpcionesIntentos = {
  gratis: number;
  escalonesMin: number[];
  olvidoHoras: number;
  maxClaves?: number;
};

//MAPEA LAS CUENTAS Y SU ESTADO, ES DECIR SI ESTAN BLOQUEADAS O NO
export class ControlDeIntentos {
  private readonly estados = new Map<string, Estado>();
  private operaciones = 0;

  constructor(private readonly opciones: OpcionesIntentos) {}

  //VERIFICA SI ALGUNA DE LAS CLAVES INTRODUCIDAS TIENE UN BLOQUEO ACTIVO 
  esperaSegundos(claves: string[]): number {
    const ahora = reloj.ahora();
    let maximo = 0;
    for (const clave of claves) {
      const estado = this.vigente(clave, ahora);
      if (estado && estado.bloqueadoHasta > ahora)
        maximo = Math.max(maximo, estado.bloqueadoHasta - ahora);
    }
    return Math.ceil(maximo / 1000);
  }

  //INCREMENTA LA CANTIDAD DE FALLOS DE LA CUENTA Y GUARDA EL ESTADO PRESENTE, ES DECIR SI SE BLOQUEO O SE AUMENTO EL COOLDOWN
  registrarFallo(claves: string[]): void {
    const ahora = reloj.ahora();
    for (const clave of claves) {
      const estado = this.vigente(clave, ahora) ?? {
        fallos: 0,
        bloqueadoHasta: 0,
        ultimoFallo: 0,
      };
      estado.fallos += 1;
      estado.ultimoFallo = ahora;
      const exceso = estado.fallos - this.opciones.gratis;
      if (exceso > 0) {
        const escalones = this.opciones.escalonesMin;
        const minutos =
          escalones[Math.min(exceso - 1, escalones.length - 1)] ?? 60;
        estado.bloqueadoHasta = ahora + minutos * 60_000;
      }
      this.estados.set(clave, estado);
    }
    this.mantenimiento(ahora);
  }

  //CUANDO EL USUARIO LOGRA INGRESAR BORRA EL HISTORIAL DE BLOQUEOS
  registrarExito(claves: string[]): void {
    for (const clave of claves) this.estados.delete(clave);
  }

  //VERIFICA SI YA SE PASO DE LAS HORAS EL ESTADO DE BLOQUEO Y LO BORRA (24 HORAS)
  private vigente(clave: string, ahora: number): Estado | undefined {
    const estado = this.estados.get(clave);
    if (!estado) return undefined;
    const olvidado =
      ahora - estado.ultimoFallo > this.opciones.olvidoHoras * 3_600_000 &&
      estado.bloqueadoHasta <= ahora;
    if (olvidado) {
      this.estados.delete(clave);
      return undefined;
    }
    return estado;
  }

  //VA BORRANDO LOS IDENTIFICADORES PARA EVITAR LLENAR EL SERVIDOR CON LOS MISMOS. SU LIMITE SON 500 CUANDO LLEGA BORRA EN AUTOMATICO LOS EXPIRADOS
  private mantenimiento(ahora: number): void {
    this.operaciones += 1;
    if (
      this.operaciones % 500 !== 0 &&
      this.estados.size <= (this.opciones.maxClaves ?? 50_000)
    )
      return;
    for (const clave of [...this.estados.keys()]) this.vigente(clave, ahora);
    const maximo = this.opciones.maxClaves ?? 50_000;
    if (this.estados.size > maximo) {
      const ordenadas = [...this.estados.entries()]
        .filter(([, e]) => e.bloqueadoHasta <= ahora)
        .sort((a, b) => a[1].ultimoFallo - b[1].ultimoFallo);
      for (const [clave] of ordenadas.slice(0, this.estados.size - maximo))
        this.estados.delete(clave);
    }
  }
}

//DEVUELVE EL METODO DE INGRESO Y LA CUENTA QUE SE INTENTO PARA QUE NO INTENTEN CAMBIAR EL METODO DE INGRESO
export function clavesDeIntento(
  audiencia: string,
  identificador: { correo: string } | { telefono: string },
  idCuenta?: number,
): string[] {
  const valor =
    "correo" in identificador
      ? `correo:${identificador.correo}`
      : `telefono:${identificador.telefono}`;
  return idCuenta
    ? [`${audiencia}:${valor}`, `${audiencia}:cuenta:${idCuenta}`]
    : [`${audiencia}:${valor}`];
}

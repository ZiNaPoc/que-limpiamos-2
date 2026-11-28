//ERROR DE NEGOCIO, SE DEFINE QUE DEVOLVER 
export class AppError extends Error {
  constructor(
    public status: number,
    message: string,
    public codigo?: string,
  ) {
    super(message);
    this.name = "AppError";
  }
}

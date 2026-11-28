import { Prisma } from "../../../generated/prisma/client";

//BUSCA CUAL FUE EL DATO QUE SE DUPLICO CUANDO ES UN ERROR DE DUPE, SI NO LO ENCUENTRA DEVUELVE OTRO
export function campoDuplicado<T extends string>(
  error: unknown,
  campos: readonly T[],
): T | "otro" | null {
  if (
    !(error instanceof Prisma.PrismaClientKnownRequestError) ||
    error.code !== "P2002"
  )
    return null;
  const meta = JSON.stringify(error.meta ?? {}).toLowerCase();
  return campos.find((c) => meta.includes(c.toLowerCase())) ?? "otro";
}

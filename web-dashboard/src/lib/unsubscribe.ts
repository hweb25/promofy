// Signed "stop emailing me offers" links: no sign-in needed, and nobody can
// unsubscribe someone else without the link. Server-only.
import { createHmac, timingSafeEqual } from "crypto";
import { APP_URL } from "@/lib/event-emails";

const secret = () => process.env.UNSUBSCRIBE_SECRET || process.env.SUPABASE_SERVICE_ROLE_KEY || "promofy";
const sign = (id: string) => createHmac("sha256", secret()).update(`unsub:${id}`).digest("base64url").slice(0, 22);

export const unsubscribeUrl = (id: string) => `${APP_URL}/api/unsubscribe?u=${id}&t=${sign(id)}`;

export function validUnsubscribe(id: string, token: string): boolean {
  const a = Buffer.from(sign(id));
  const b = Buffer.from(token);
  return a.length === b.length && timingSafeEqual(a, b);
}

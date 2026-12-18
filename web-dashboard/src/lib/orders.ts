// Pickup, delivery and appointments (migration 020): reads, status changes
// and labels shared by the Orders, Appointments and Ordering pages.
import { supabase } from "@/lib/supabase";
import { tr } from "@/lib/i18n";
import type { Appointment, AppointmentStatus, Business, Order, OrderStatus, PaymentMethod, StaffMember } from "@/types";

export const OPEN_ORDER: OrderStatus[] = ["pending", "accepted", "ready", "on_the_way"];

/** "$120" / "12,50 €" / "45 DH" in the order's currency. */
export function money(n: number | null | undefined, currency = "MXN"): string {
  if (n === null || n === undefined) return "";
  const v = Number(n);
  if (currency === "EUR") return `${v.toFixed(2).replace(".", ",").replace(",00", "")} €`;
  if (currency === "MAD") return `${Number.isInteger(v) ? v.toLocaleString("fr-FR") : v.toFixed(2).replace(".", ",")} DH`;
  return `$${Number.isInteger(v) ? v.toLocaleString("en-US") : v.toFixed(2)}`;
}

export function currencyOf(b: Pick<Business, "country">): string {
  const c = (b.country ?? "").toUpperCase();
  return c === "ES" || c === "FR" ? "EUR" : c === "MA" ? "MAD" : "MXN";
}

export const ORDER_STATUS: Record<OrderStatus, string> = {
  pending: "New",
  accepted: "Preparing",
  ready: "Ready",
  on_the_way: "On the way",
  completed: "Delivered",
  rejected: "Rejected",
  cancelled: "Cancelled",
};

export const APPOINTMENT_STATUS: Record<AppointmentStatus, string> = {
  requested: "Request",
  confirmed: "Confirmed",
  completed: "Done",
  no_show: "No-show",
  declined: "Declined",
  cancelled: "Cancelled",
};

export const PAYMENT: Record<PaymentMethod, string> = {
  cash: "Cash",
  card: "Card",
  transfer: "Transfer",
};

/** True when the database has migration 020 (the business row has the new columns). */
export function hasOrdering(b: Business | null | undefined): boolean {
  return !!b && typeof b.offers_pickup === "boolean";
}

export async function fetchOrders(businessId: string, since: Date): Promise<{ orders: Order[]; missing: boolean }> {
  const { data, error } = await supabase
    .from("orders")
    .select("*")
    .eq("business_id", businessId)
    .or(`created_at.gte.${since.toISOString()},status.in.(${OPEN_ORDER.join(",")})`)
    .order("created_at", { ascending: false })
    .limit(300);
  if (error) return { orders: [], missing: /orders|schema cache|does not exist/i.test(error.message) };
  return { orders: (data as Order[]) ?? [], missing: false };
}

export async function setOrderStatus(id: string, status: OrderStatus, note?: string, minutes?: number) {
  const { data, error } = await supabase.rpc("set_order_status", {
    p_order_id: id,
    p_status: status,
    p_note: note ?? null,
    p_minutes: minutes ?? null,
  });
  if (error) return { success: false, error: error.message };
  return data as { success: boolean; error?: string; status?: OrderStatus };
}

export async function fetchAppointments(businessId: string, from: Date, to: Date): Promise<{ list: Appointment[]; missing: boolean }> {
  const { data, error } = await supabase
    .from("appointments")
    .select("*")
    .eq("business_id", businessId)
    .gte("starts_at", from.toISOString())
    .lt("starts_at", to.toISOString())
    .order("starts_at")
    .limit(500);
  if (error) return { list: [], missing: /appointments|schema cache|does not exist/i.test(error.message) };
  return { list: (data as Appointment[]) ?? [], missing: false };
}

export async function setAppointmentStatus(id: string, status: AppointmentStatus, note?: string, staffId?: string | null) {
  const { data, error } = await supabase.rpc("set_appointment_status", {
    p_appointment_id: id,
    p_status: status,
    p_note: note ?? null,
    p_staff_id: staffId ?? null,
  });
  if (error) return { success: false, error: error.message };
  return data as { success: boolean; error?: string; status?: AppointmentStatus };
}

export async function fetchStaff(businessId: string): Promise<StaffMember[]> {
  const { data } = await supabase
    .from("business_staff")
    .select("*")
    .eq("business_id", businessId)
    .order("sort_order")
    .order("created_at");
  return (data as StaffMember[]) ?? [];
}

/** A short chime for a new order or request (no file to load). */
export function chime() {
  try {
    const Ctx = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
    const ctx = new Ctx();
    const now = ctx.currentTime;
    [880, 1320].forEach((f, i) => {
      const o = ctx.createOscillator();
      const g = ctx.createGain();
      o.type = "sine";
      o.frequency.value = f;
      g.gain.setValueAtTime(0.0001, now + i * 0.16);
      g.gain.exponentialRampToValueAtTime(0.25, now + i * 0.16 + 0.02);
      g.gain.exponentialRampToValueAtTime(0.0001, now + i * 0.16 + 0.35);
      o.connect(g).connect(ctx.destination);
      o.start(now + i * 0.16);
      o.stop(now + i * 0.16 + 0.4);
    });
    setTimeout(() => ctx.close(), 1000);
  } catch {
    // No sound on this browser.
  }
}

/** Google Maps link to the delivery address. */
export function mapsLink(address: string): string {
  return `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(address)}`;
}

export function telLink(phone: string): string {
  return `tel:${phone.replace(/[^0-9+]/g, "")}`;
}

export function whatsappLink(phone: string, text: string): string {
  let digits = phone.replace(/[^0-9]/g, "");
  if (digits.length === 10) digits = "52" + digits; // Mexican number without country code
  return `https://wa.me/${digits}?text=${encodeURIComponent(text)}`;
}

export const modeLabel = (m: Order["mode"]) => tr(m === "delivery" ? "Delivery" : "Pickup");

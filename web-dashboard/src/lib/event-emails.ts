// The emails Promofy sends on its own: orders and appointments (to the
// business and the customer), a new promotion (to customers nearby, and a
// receipt to the business), and new applications and support messages (to
// admins). Text in Spanish, French or English; layout in email-kit.ts.
// Server-only: used by /api/hooks/email.
import { button, details, esc, itemsTable, layout, money, para, pill, promoCard, strong, when, type EmailLang } from "@/lib/email-kit";
import type { Mail } from "@/lib/mailer";

export const APP_URL = (process.env.SITE_URL || "https://app.promofy.com.mx").replace(/\/$/, "");
export const LANDING_URL = (process.env.LANDING_URL || "https://promofy.com.mx").replace(/\/$/, "");

type Biz = { name: string; country?: string | null; city?: string | null; address?: string | null; phone?: string | null; logo_url?: string | null };

export type OrderRow = {
  id: string;
  number: number;
  mode: "pickup" | "delivery";
  status: string;
  items: { name: string; qty: number; total: number }[];
  subtotal: number;
  discount: number;
  delivery_fee: number;
  total: number;
  currency: string;
  promotion_title?: string | null;
  scheduled_for?: string | null;
  eta?: string | null;
  customer_name: string;
  customer_phone?: string | null;
  delivery_address?: string | null;
  delivery_reference?: string | null;
  payment_method: string;
  pay_with?: number | null;
  notes?: string | null;
  status_note?: string | null;
};

export type AppointmentRow = {
  id: string;
  status: string;
  service_name: string;
  staff_name?: string | null;
  duration_minutes: number;
  total?: number | null;
  currency: string;
  promotion_title?: string | null;
  starts_at: string;
  customer_name: string;
  customer_phone?: string | null;
  notes?: string | null;
  status_note?: string | null;
};

export type PromoRow = {
  id: string;
  title: string;
  description?: string | null;
  image_url?: string | null;
  discount_type?: string | null;
  discount_value?: number | null;
  ends_at?: string | null;
};

const L = {
  es: {
    hi: (n?: string | null) => (n ? `Hola, ${n.split(" ")[0]}:` : "Hola:"),
    pickup: "Para recoger",
    delivery: "A domicilio",
    pay: { cash: "Efectivo", card: "Tarjeta", transfer: "Transferencia" } as Record<string, string>,
    customer: "Cliente",
    phone: "Teléfono",
    mode: "Entrega",
    address: "Dirección",
    reference: "Referencia",
    scheduled: "Para",
    eta: "Hora estimada",
    payment: "Pago",
    payWith: "Paga con",
    notes: "Notas",
    promo: "Promoción",
    subtotal: "Subtotal",
    discount: "Descuento",
    fee: "Envío",
    total: "Total",
    service: "Servicio",
    with: "Con",
    date: "Fecha",
    duration: "Duración",
    min: "min",
    price: "Precio",
    note: "Nota del negocio",
    seeOrder: "Ver el pedido",
    seeAppt: "Ver la cita",
    openApp: "Abrir Promofy",
    order: {
      newBiz: (n: number, t: string) => [`Nuevo pedido #${n} · ${t}`, `Nuevo pedido #${n}`, "Pedido nuevo", "Acéptalo o recházalo desde tu panel o la app."] as const,
      newCustomer: (n: number, b: string) => [`Recibimos tu pedido #${n} · ${b}`, "¡Pedido enviado!", `${b} lo va a confirmar en unos minutos. Te avisamos por aquí y en la app.`] as const,
      waiting: "Esperando confirmación",
      accepted: (n: number, b: string) => [`${b} está preparando tu pedido #${n}`, "Tu pedido está en preparación", `${b} aceptó tu pedido.`] as const,
      ready: (n: number) => [`Tu pedido #${n} está listo`, "¡Tu pedido está listo!", "Ya puedes pasar por él."] as const,
      readyDelivery: (n: number) => [`Tu pedido #${n} está listo`, "¡Tu pedido está listo!", "Sale en breve hacia tu dirección."] as const,
      onTheWay: (n: number) => [`Tu pedido #${n} va en camino`, "Tu pedido va en camino", "El repartidor ya salió hacia tu dirección."] as const,
      completed: (n: number, b: string) => [`¡Gracias! Pedido #${n} entregado`, "¡Buen provecho!", `Gracias por pedir en ${b}. ¡Te esperamos pronto!`] as const,
      rejected: (n: number, b: string) => [`${b} no pudo aceptar tu pedido #${n}`, "Pedido no aceptado", `Lo sentimos: ${b} no puede preparar tu pedido en este momento.`] as const,
      cancelled: (n: number) => [`Pedido #${n} cancelado`, "Pedido cancelado", "Este pedido se canceló."] as const,
      cancelledBiz: (n: number, c: string) => [`${c} canceló el pedido #${n}`, `Pedido #${n} cancelado`, `${c} canceló su pedido. No tienes que prepararlo.`] as const,
      status: { accepted: "En preparación", ready: "Listo", on_the_way: "En camino", completed: "Entregado", rejected: "No aceptado", cancelled: "Cancelado" } as Record<string, string>,
    },
    appt: {
      newBiz: (s: string, w: string) => [`Nueva cita: ${s} · ${w}`, "Nueva solicitud de cita", "Confírmala o recházala desde tu panel o la app."] as const,
      newCustomer: (b: string) => [`Recibimos tu solicitud de cita · ${b}`, "¡Solicitud enviada!", `${b} la va a confirmar pronto. Te avisamos por aquí y en la app.`] as const,
      waiting: "Esperando confirmación",
      confirmed: (b: string, w: string) => [`Cita confirmada en ${b} · ${w}`, "¡Tu cita está confirmada!", `Te esperamos en ${b}.`] as const,
      declined: (b: string) => [`${b} no puede atenderte en ese horario`, "Cita no disponible", "Lo sentimos: ese horario ya no está disponible. Puedes pedir otro desde la app."] as const,
      cancelled: (b: string) => [`Cita cancelada · ${b}`, "Cita cancelada", "Esta cita se canceló."] as const,
      cancelledBiz: (c: string, w: string) => [`${c} canceló su cita del ${w}`, "Cita cancelada", `${c} canceló su cita. El horario quedó libre.`] as const,
      status: { confirmed: "Confirmada", declined: "No disponible", cancelled: "Cancelada" } as Record<string, string>,
    },
    promoMail: {
      subject: (b: string, t: string) => `${b}: ${t}`,
      eyebrow: "Nueva oferta cerca de ti",
      title: (b: string) => `Nueva oferta en ${b}`,
      intro: (b: string) => `${b} acaba de publicar una oferta en Promofy. Ábrela en la app para guardar tu cupón.`,
      until: (d: string) => `Válida hasta el ${d}`,
      bogo: "2x1",
      free: "Gratis",
      off: (v: string) => `-${v}`,
    },
    promoBiz: {
      subject: (t: string) => `Tu promoción «${t}» ya está en línea`,
      title: "¡Tu promoción está en línea!",
      body: (n: number) =>
        n > 0
          ? `Además de la notificación en la app, se la enviamos por correo a ${n} ${n === 1 ? "cliente" : "clientes"} cerca de tu negocio.`
          : "La gente cerca de tu negocio la verá en la app y recibirá la notificación.",
      cta: "Ver mis promociones",
    },
    admin: {
      application: (b: string) => [`Nueva solicitud de negocio: ${b}`, "Nueva solicitud de negocio", `${b} envió su solicitud para publicar en Promofy. Revísala y apruébala desde el panel de administración.`, "Revisar solicitud"] as const,
      support: (topic: string) => [`Nuevo mensaje de soporte (${topic})`, "Nuevo mensaje de soporte", "Revisar mensajes"] as const,
      city: "Ciudad",
      email: "Correo",
      topic: "Tema",
      platform: "Plataforma",
    },
  },
  fr: {
    hi: (n?: string | null) => (n ? `Bonjour ${n.split(" ")[0]},` : "Bonjour,"),
    pickup: "À emporter",
    delivery: "Livraison",
    pay: { cash: "Espèces", card: "Carte", transfer: "Virement" } as Record<string, string>,
    customer: "Client",
    phone: "Téléphone",
    mode: "Mode",
    address: "Adresse",
    reference: "Indications",
    scheduled: "Pour",
    eta: "Heure estimée",
    payment: "Paiement",
    payWith: "Paie avec",
    notes: "Notes",
    promo: "Promotion",
    subtotal: "Sous-total",
    discount: "Remise",
    fee: "Livraison",
    total: "Total",
    service: "Prestation",
    with: "Avec",
    date: "Date",
    duration: "Durée",
    min: "min",
    price: "Prix",
    note: "Message du commerce",
    seeOrder: "Voir la commande",
    seeAppt: "Voir le rendez-vous",
    openApp: "Ouvrir Promofy",
    order: {
      newBiz: (n: number, t: string) => [`Nouvelle commande n°${n} · ${t}`, `Nouvelle commande n°${n}`, "Nouvelle commande", "Acceptez-la ou refusez-la depuis votre tableau de bord ou l'app."] as const,
      newCustomer: (n: number, b: string) => [`Commande n°${n} reçue · ${b}`, "Commande envoyée !", `${b} va la confirmer dans quelques minutes. Nous vous tiendrons informé ici et dans l'app.`] as const,
      waiting: "En attente de confirmation",
      accepted: (n: number, b: string) => [`${b} prépare votre commande n°${n}`, "Votre commande est en préparation", `${b} a accepté votre commande.`] as const,
      ready: (n: number) => [`Votre commande n°${n} est prête`, "Votre commande est prête !", "Vous pouvez venir la récupérer."] as const,
      readyDelivery: (n: number) => [`Votre commande n°${n} est prête`, "Votre commande est prête !", "Elle part bientôt vers votre adresse."] as const,
      onTheWay: (n: number) => [`Votre commande n°${n} est en route`, "Votre commande est en route", "Le livreur est parti vers votre adresse."] as const,
      completed: (n: number, b: string) => [`Merci ! Commande n°${n} livrée`, "Bon appétit !", `Merci d'avoir commandé chez ${b}. À très bientôt !`] as const,
      rejected: (n: number, b: string) => [`${b} n'a pas pu accepter votre commande n°${n}`, "Commande non acceptée", `Désolé : ${b} ne peut pas préparer votre commande pour le moment.`] as const,
      cancelled: (n: number) => [`Commande n°${n} annulée`, "Commande annulée", "Cette commande a été annulée."] as const,
      cancelledBiz: (n: number, c: string) => [`${c} a annulé la commande n°${n}`, `Commande n°${n} annulée`, `${c} a annulé sa commande. Inutile de la préparer.`] as const,
      status: { accepted: "En préparation", ready: "Prête", on_the_way: "En route", completed: "Livrée", rejected: "Non acceptée", cancelled: "Annulée" } as Record<string, string>,
    },
    appt: {
      newBiz: (s: string, w: string) => [`Nouveau rendez-vous : ${s} · ${w}`, "Nouvelle demande de rendez-vous", "Confirmez-la ou refusez-la depuis votre tableau de bord ou l'app."] as const,
      newCustomer: (b: string) => [`Demande de rendez-vous reçue · ${b}`, "Demande envoyée !", `${b} va la confirmer rapidement. Nous vous tiendrons informé ici et dans l'app.`] as const,
      waiting: "En attente de confirmation",
      confirmed: (b: string, w: string) => [`Rendez-vous confirmé chez ${b} · ${w}`, "Votre rendez-vous est confirmé !", `${b} vous attend.`] as const,
      declined: (b: string) => [`${b} ne peut pas vous recevoir à cet horaire`, "Rendez-vous indisponible", "Désolé : ce créneau n'est plus disponible. Vous pouvez en demander un autre depuis l'app."] as const,
      cancelled: (b: string) => [`Rendez-vous annulé · ${b}`, "Rendez-vous annulé", "Ce rendez-vous a été annulé."] as const,
      cancelledBiz: (c: string, w: string) => [`${c} a annulé son rendez-vous du ${w}`, "Rendez-vous annulé", `${c} a annulé son rendez-vous. Le créneau est de nouveau libre.`] as const,
      status: { confirmed: "Confirmé", declined: "Indisponible", cancelled: "Annulé" } as Record<string, string>,
    },
    promoMail: {
      subject: (b: string, t: string) => `${b} : ${t}`,
      eyebrow: "Nouvelle offre près de chez vous",
      title: (b: string) => `Nouvelle offre chez ${b}`,
      intro: (b: string) => `${b} vient de publier une offre sur Promofy. Ouvrez-la dans l'app pour enregistrer votre coupon.`,
      until: (d: string) => `Valable jusqu'au ${d}`,
      bogo: "2 pour 1",
      free: "Offert",
      off: (v: string) => `-${v}`,
    },
    promoBiz: {
      subject: (t: string) => `Votre promotion « ${t} » est en ligne`,
      title: "Votre promotion est en ligne !",
      body: (n: number) =>
        n > 0
          ? `En plus de la notification dans l'app, nous l'avons envoyée par e-mail à ${n} client${n > 1 ? "s" : ""} près de votre commerce.`
          : "Les personnes près de votre commerce la verront dans l'app et recevront la notification.",
      cta: "Voir mes promotions",
    },
    admin: {
      application: (b: string) => [`Nouvelle demande commerçant : ${b}`, "Nouvelle demande commerçant", `${b} a envoyé sa demande pour publier sur Promofy. Vérifiez-la et approuvez-la depuis l'administration.`, "Examiner la demande"] as const,
      support: (topic: string) => [`Nouveau message d'assistance (${topic})`, "Nouveau message d'assistance", "Voir les messages"] as const,
      city: "Ville",
      email: "E-mail",
      topic: "Sujet",
      platform: "Plateforme",
    },
  },
};
L satisfies Record<Exclude<EmailLang, "en">, unknown>;

/** English isn't used for businesses yet; it falls back to Spanish text. */
const T = (lang: EmailLang) => (lang === "fr" ? L.fr : L.es);

function discountBadge(p: PromoRow, lang: EmailLang, currency: string): string | null {
  const t = T(lang).promoMail;
  const v = Number(p.discount_value ?? 0);
  if (p.discount_type === "percentage" && v) return t.off(`${v}%`);
  if (p.discount_type === "fixed" && v) return t.off(money(v, currency));
  if (p.discount_type === "bogo") return t.bogo;
  if (p.discount_type === "free_item") return t.free;
  return null;
}

function orderDetails(o: OrderRow, lang: EmailLang, b: Biz, forBusiness: boolean) {
  const t = T(lang);
  return details([
    ...(forBusiness ? ([[t.customer, o.customer_name], [t.phone, o.customer_phone]] as [string, string | null | undefined][]) : []),
    [t.mode, o.mode === "delivery" ? t.delivery : t.pickup],
    [t.address, o.mode === "delivery" ? o.delivery_address : forBusiness ? null : [b.address, b.city].filter(Boolean).join(", ")],
    [t.reference, o.mode === "delivery" ? o.delivery_reference : null],
    [t.scheduled, o.scheduled_for ? when(o.scheduled_for, lang, b.country) : null],
    [t.eta, o.eta ? when(o.eta, lang, b.country) : null],
    [t.payment, t.pay[o.payment_method] ?? o.payment_method],
    [t.payWith, o.pay_with ? money(o.pay_with, o.currency) : null],
    [t.promo, o.promotion_title],
    [t.notes, o.notes],
  ]);
}

function orderItems(o: OrderRow, lang: EmailLang) {
  const t = T(lang);
  const sums: [string, string, boolean?][] = [[t.subtotal, money(o.subtotal, o.currency)]];
  if (Number(o.discount) > 0) sums.push([t.discount, `-${money(o.discount, o.currency)}`]);
  if (Number(o.delivery_fee) > 0) sums.push([t.fee, money(o.delivery_fee, o.currency)]);
  sums.push([t.total, money(o.total, o.currency), true]);
  return itemsTable(o.items ?? [], sums, o.currency);
}

function text(...lines: (string | null | undefined | false)[]) {
  return lines.filter((l) => l !== null && l !== undefined && l !== false).join("\n");
}

/** A new order, for the business. */
export function orderNewForBusiness(o: OrderRow, b: Biz, lang: EmailLang): Mail {
  const t = T(lang);
  const [subject, title, eyebrow, lead] = t.order.newBiz(o.number, money(o.total, o.currency));
  const link = `${APP_URL}/dashboard/orders`;
  const inner = para(`${strong(o.customer_name)} · ${esc(o.mode === "delivery" ? t.delivery : t.pickup)}. ${esc(lead)}`) + orderItems(o, lang) + orderDetails(o, lang, b, true) + button(t.seeOrder, link);
  return {
    subject,
    html: layout({ lang, preheader: lead, eyebrow, title, inner, site: LANDING_URL }),
    text: text(title, "", ...(o.items ?? []).map((i) => `${i.qty} × ${i.name} — ${money(i.total, o.currency)}`), `${t.total}: ${money(o.total, o.currency)}`, "", `${t.customer}: ${o.customer_name}`, o.customer_phone && `${t.phone}: ${o.customer_phone}`, o.mode === "delivery" && o.delivery_address && `${t.address}: ${o.delivery_address}`, o.notes && `${t.notes}: ${o.notes}`, "", link),
  };
}

/** Order updates for the customer: received, accepted, ready, on the way, delivered, rejected, cancelled. */
export function orderForCustomer(o: OrderRow, b: Biz, lang: EmailLang, customerName?: string | null): Mail | null {
  const t = T(lang);
  const n = o.number;
  let parts: readonly string[];
  let tone: "blue" | "green" | "amber" | "red" = "blue";
  let label: string;
  switch (o.status) {
    case "pending":
      parts = t.order.newCustomer(n, b.name);
      label = t.order.waiting;
      tone = "amber";
      break;
    case "accepted":
      parts = t.order.accepted(n, b.name);
      label = t.order.status.accepted;
      break;
    case "ready":
      parts = o.mode === "delivery" ? t.order.readyDelivery(n) : t.order.ready(n);
      label = t.order.status.ready;
      tone = "green";
      break;
    case "on_the_way":
      parts = t.order.onTheWay(n);
      label = t.order.status.on_the_way;
      break;
    case "completed":
      parts = t.order.completed(n, b.name);
      label = t.order.status.completed;
      tone = "green";
      break;
    case "rejected":
      parts = t.order.rejected(n, b.name);
      label = t.order.status.rejected;
      tone = "red";
      break;
    case "cancelled":
      parts = t.order.cancelled(n);
      label = t.order.status.cancelled;
      tone = "red";
      break;
    default:
      return null;
  }
  const [subject, title, lead] = parts;
  const note = o.status_note ? details([[t.note, o.status_note]], 18) : "";
  const inner =
    `<p style="margin:18px 0 0">${pill(label, tone)}</p>` +
    para(`${esc(t.hi(customerName ?? o.customer_name))} ${esc(lead)}`) +
    note +
    orderItems(o, lang) +
    orderDetails(o, lang, b, false) +
    button(t.openApp, LANDING_URL + (lang === "fr" ? "/fr/" : "/"));
  return {
    subject,
    html: layout({ lang, preheader: lead, eyebrow: `${b.name} · #${n}`, title, inner, site: LANDING_URL }),
    text: text(t.hi(customerName ?? o.customer_name), "", lead, o.status_note && `${t.note}: ${o.status_note}`, "", ...(o.items ?? []).map((i) => `${i.qty} × ${i.name} — ${money(i.total, o.currency)}`), `${t.total}: ${money(o.total, o.currency)}`),
  };
}

/** The customer cancelled: tell the business. */
export function orderCancelledForBusiness(o: OrderRow, b: Biz, lang: EmailLang): Mail {
  const t = T(lang);
  const [subject, title, lead] = t.order.cancelledBiz(o.number, o.customer_name);
  const link = `${APP_URL}/dashboard/orders`;
  const inner = `<p style="margin:18px 0 0">${pill(t.order.status.cancelled, "red")}</p>` + para(esc(lead)) + orderItems(o, lang) + button(t.seeOrder, link);
  return { subject, html: layout({ lang, preheader: lead, eyebrow: b.name, title, inner, site: LANDING_URL }), text: text(lead, "", link) };
}

function apptDetails(a: AppointmentRow, lang: EmailLang, b: Biz, forBusiness: boolean) {
  const t = T(lang);
  return details([
    [t.service, a.service_name],
    [t.with, a.staff_name],
    [t.date, when(a.starts_at, lang, b.country)],
    [t.duration, `${a.duration_minutes} ${t.min}`],
    [t.price, a.total != null ? money(a.total, a.currency) : null],
    [t.promo, a.promotion_title],
    ...(forBusiness ? ([[t.customer, a.customer_name], [t.phone, a.customer_phone]] as [string, string | null | undefined][]) : ([[t.address, [b.address, b.city].filter(Boolean).join(", ")], [t.phone, b.phone]] as [string, string | null | undefined][])),
    [t.notes, a.notes],
  ]);
}

/** A new appointment request, for the business. */
export function apptNewForBusiness(a: AppointmentRow, b: Biz, lang: EmailLang): Mail {
  const t = T(lang);
  const w = when(a.starts_at, lang, b.country);
  const [subject, title, lead] = t.appt.newBiz(a.service_name, w);
  const link = `${APP_URL}/dashboard/appointments`;
  const inner = `<p style="margin:18px 0 0">${pill(t.appt.waiting, "amber")}</p>` + para(`${strong(a.customer_name)} · ${esc(lead)}`) + apptDetails(a, lang, b, true) + button(t.seeAppt, link);
  return {
    subject,
    html: layout({ lang, preheader: lead, eyebrow: b.name, title, inner, site: LANDING_URL }),
    text: text(title, "", `${t.service}: ${a.service_name}`, `${t.date}: ${w}`, `${t.customer}: ${a.customer_name}`, a.customer_phone && `${t.phone}: ${a.customer_phone}`, a.notes && `${t.notes}: ${a.notes}`, "", link),
  };
}

/** Appointment updates for the customer: requested, confirmed, declined, cancelled. */
export function apptForCustomer(a: AppointmentRow, b: Biz, lang: EmailLang, customerName?: string | null): Mail | null {
  const t = T(lang);
  const w = when(a.starts_at, lang, b.country);
  let parts: readonly string[];
  let label: string;
  let tone: "blue" | "green" | "amber" | "red";
  switch (a.status) {
    case "requested":
      parts = t.appt.newCustomer(b.name);
      label = t.appt.waiting;
      tone = "amber";
      break;
    case "confirmed":
      parts = t.appt.confirmed(b.name, w);
      label = t.appt.status.confirmed;
      tone = "green";
      break;
    case "declined":
      parts = t.appt.declined(b.name);
      label = t.appt.status.declined;
      tone = "red";
      break;
    case "cancelled":
      parts = t.appt.cancelled(b.name);
      label = t.appt.status.cancelled;
      tone = "red";
      break;
    default:
      return null;
  }
  const [subject, title, lead] = parts;
  const note = a.status_note ? details([[t.note, a.status_note]], 18) : "";
  const inner =
    `<p style="margin:18px 0 0">${pill(label, tone)}</p>` +
    para(`${esc(t.hi(customerName ?? a.customer_name))} ${esc(lead)}`) +
    note +
    apptDetails(a, lang, b, false) +
    button(t.openApp, LANDING_URL + (lang === "fr" ? "/fr/" : "/"));
  return {
    subject,
    html: layout({ lang, preheader: lead, eyebrow: b.name, title, inner, site: LANDING_URL }),
    text: text(t.hi(customerName ?? a.customer_name), "", lead, a.status_note && `${t.note}: ${a.status_note}`, `${t.service}: ${a.service_name}`, `${t.date}: ${w}`),
  };
}

/** The customer cancelled an appointment: tell the business. */
export function apptCancelledForBusiness(a: AppointmentRow, b: Biz, lang: EmailLang): Mail {
  const t = T(lang);
  const w = when(a.starts_at, lang, b.country);
  const [subject, title, lead] = t.appt.cancelledBiz(a.customer_name, w);
  const link = `${APP_URL}/dashboard/appointments`;
  const inner = `<p style="margin:18px 0 0">${pill(t.appt.status.cancelled, "red")}</p>` + para(esc(lead)) + apptDetails(a, lang, b, true) + button(t.seeAppt, link);
  return { subject, html: layout({ lang, preheader: lead, eyebrow: b.name, title, inner, site: LANDING_URL }), text: text(lead, "", link) };
}

/** A new promotion, for a customer nearby. */
export function promoForCustomer(p: PromoRow, b: Biz, lang: EmailLang, currency: string, customerName: string | null | undefined, unsubscribe: string): Mail {
  const t = T(lang);
  const m = t.promoMail;
  const ends = p.ends_at ? new Intl.DateTimeFormat(lang === "fr" ? "fr-FR" : "es-MX", { day: "numeric", month: "long" }).format(new Date(p.ends_at)) : null;
  const inner =
    para(`${esc(t.hi(customerName))} ${esc(m.intro(b.name))}`) +
    promoCard({
      image: p.image_url,
      business: [b.name, b.city].filter(Boolean).join(" · "),
      logo: b.logo_url,
      title: p.title,
      badge: discountBadge(p, lang, currency),
      text: p.description ? p.description.slice(0, 280) : null,
      meta: ends ? m.until(ends) : null,
    }) +
    button(t.openApp, LANDING_URL + (lang === "fr" ? "/fr/" : "/"));
  return {
    subject: m.subject(b.name, p.title),
    html: layout({ lang, preheader: m.intro(b.name), eyebrow: m.eyebrow, title: m.title(b.name), inner, site: LANDING_URL, unsubscribe }),
    text: text(t.hi(customerName), "", m.intro(b.name), "", `${p.title}${p.description ? ` — ${p.description}` : ""}`, ends && m.until(ends), "", LANDING_URL, "", unsubscribe),
  };
}

/** Receipt for the business when its promotion goes live. */
export function promoLiveForBusiness(p: PromoRow, b: Biz, lang: EmailLang, currency: string, emailed: number): Mail {
  const t = T(lang);
  const m = t.promoBiz;
  const inner =
    para(esc(m.body(emailed))) +
    promoCard({ image: p.image_url, business: b.name, logo: b.logo_url, title: p.title, badge: discountBadge(p, lang, currency) }) +
    button(m.cta, `${APP_URL}/dashboard/promotions`);
  return { subject: m.subject(p.title), html: layout({ lang, preheader: m.body(emailed), eyebrow: b.name, title: m.title, inner, site: LANDING_URL }), text: text(m.title, "", m.body(emailed), "", `${APP_URL}/dashboard/promotions`) };
}

/** A business sent its application: tell the admins. */
export function applicationForAdmins(b: Biz & { owner_email?: string | null }, lang: EmailLang): Mail {
  const t = T(lang).admin;
  const [subject, title, lead, cta] = t.application(b.name);
  const link = `${APP_URL}/admin/applications`;
  const inner = para(esc(lead)) + details([[t.city, b.city], [t.email, b.owner_email], [T(lang).phone, b.phone]]) + button(cta, link);
  return { subject, html: layout({ lang, preheader: lead, eyebrow: "Admin", title, inner, site: LANDING_URL }), text: text(lead, "", link) };
}

/** A support message from the app: tell the admins. */
export function supportForAdmins(s: { topic: string; message: string; email?: string | null; platform?: string | null; app_version?: string | null }, lang: EmailLang): Mail {
  const t = T(lang).admin;
  const [subject, title, cta] = t.support(s.topic);
  const link = `${APP_URL}/admin/support`;
  const inner =
    details([[t.topic, s.topic], [t.email, s.email], [t.platform, [s.platform, s.app_version].filter(Boolean).join(" ")]]) +
    `<p style="margin:18px 0 0;font-family:inherit;font-size:15px;line-height:24px;color:#111215;white-space:pre-line">${esc(s.message)}</p>` +
    button(cta, link);
  return { subject, html: layout({ lang, preheader: s.message.slice(0, 90), eyebrow: "Admin", title, inner, site: LANDING_URL }), text: text(title, "", s.message, "", s.email && `${t.email}: ${s.email}`, link) };
}

/** "Send a test email" from Admin: checks the SMTP settings end to end. */
export function testEmail(lang: EmailLang): Mail {
  const fr = lang === "fr";
  const title = fr ? "Les e-mails fonctionnent" : "Los correos funcionan";
  const lead = fr
    ? "Si vous lisez ceci, Promofy envoie bien ses e-mails : commandes, rendez-vous, nouvelles offres et alertes admin."
    : "Si lees esto, Promofy ya envía sus correos: pedidos, citas, ofertas nuevas y avisos para admins.";
  const inner = para(esc(lead)) + `<p style="margin:18px 0 0">${pill(fr ? "SMTP OK" : "SMTP OK", "green")}</p>` + button(fr ? "Ouvrir l'administration" : "Abrir el panel admin", `${APP_URL}/admin`);
  return { subject: fr ? "Promofy · e-mail de test" : "Promofy · correo de prueba", html: layout({ lang, preheader: lead, eyebrow: "Admin", title, inner, site: LANDING_URL }), text: `${title}\n\n${lead}` };
}

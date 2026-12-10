"use client";

import { LegalPage } from "@/components/LegalPage";
import { LegalSection } from "@/lib/legal";

// Public account-deletion page (Google Play asks for this URL).
const sections: LegalSection[] = [
  {
    es: {
      h: "Desde la app (Android o iPhone)",
      p: ["• Abre Promofy → Perfil.", "• Toca «Eliminar cuenta» y confirma.", "Se borra al instante y se cierra tu sesión."],
    },
    en: {
      h: "From the app (Android or iPhone)",
      p: ["• Open Promofy → Profile.", "• Tap “Delete account” and confirm.", "It is deleted right away and you are signed out."],
    },
  },
  {
    es: {
      h: "Desde el panel para negocios",
      p: ["• Entra al panel → Ajustes.", "• En «Eliminar cuenta», toca el botón y confirma."],
    },
    en: {
      h: "From the business dashboard",
      p: ["• Sign in to the dashboard → Settings.", "• Under “Delete account”, press the button and confirm."],
    },
  },
  {
    es: {
      h: "Si ya no tienes acceso",
      p: ["Escribe a {email} desde el correo de tu cuenta con el asunto «Eliminar cuenta». La eliminamos en un máximo de 20 días hábiles y te confirmamos por correo."],
    },
    en: {
      h: "If you no longer have access",
      p: ["Write to {email} from your account's email address with the subject “Delete account”. We delete it within 20 business days and confirm by email."],
    },
  },
  {
    es: {
      h: "Qué se borra",
      p: [
        "• Tu cuenta, nombre, teléfono, ubicación, ciudad e intereses.",
        "• Tus cupones, favoritos y el historial de notificaciones.",
        "• Si tienes un negocio: el negocio, sus ofertas y sus estadísticas. Cancela antes tu plan de pago en Suscripción → Administrar.",
        "Se conservan solo estadísticas sin datos que te identifiquen (por ejemplo, «una oferta se canjeó») y lo que la ley obligue a guardar, como facturas.",
      ],
    },
    en: {
      h: "What is deleted",
      p: [
        "• Your account, name, phone, location, city and interests.",
        "• Your coupons, favorites and notification history.",
        "• If you own a business: the business, its offers and its statistics. Cancel any paid plan first under Subscription → Manage.",
        "We keep only statistics that do not identify you (for example “an offer was redeemed”) and what the law requires us to keep, such as invoices.",
      ],
    },
  },
];

export default function DeleteAccountPage() {
  return (
    <LegalPage
      title={{ es: "Eliminar tu cuenta", en: "Delete your account" }}
      intro={{
        es: "Puedes eliminar tu cuenta de Promofy y tus datos cuando quieras.",
        en: "You can delete your Promofy account and your data at any time.",
      }}
      sections={sections}
    />
  );
}

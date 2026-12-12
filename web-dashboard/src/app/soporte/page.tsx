"use client";

import { LegalPage } from "@/components/LegalPage";
import { LegalSection } from "@/lib/legal";

// Public help page: the support URL for the Google Play and App Store listings.
const sections: LegalSection[] = [
  {
    es: {
      h: "Contacto",
      p: [
        "Escríbenos a {support} y te respondemos, normalmente en menos de 48 horas.",
        "Desde la app también puedes escribirnos en Mi cuenta → Ayuda y soporte. Si eres negocio, en el menú de Mi negocio → Ayuda y soporte.",
        "Para temas de privacidad y datos personales: {email}.",
      ],
    },
    en: {
      h: "Contact",
      p: [
        "Email {support} and we usually reply within 48 hours.",
        "In the app you can also write to us from My account → Help & support. Businesses: My business menu → Help & support.",
        "For privacy and personal data: {email}.",
      ],
    },
  },
  {
    es: {
      h: "¿Cómo uso un cupón?",
      p: ["Abre la oferta, toca «Obtener cupón» y muestra el código o el QR en caja antes de pagar. El negocio lo valida y la promoción se aplica."],
    },
    en: {
      h: "How do I use a coupon?",
      p: ["Open the deal, tap “Get coupon” and show the code or QR at the till before paying. The business validates it and the promotion is applied."],
    },
  },
  {
    es: {
      h: "¿Mis cupones funcionan sin internet?",
      p: ["Sí. Se guardan en la pestaña Cupones y puedes mostrarlos sin conexión, o guardarlos como imagen o PDF."],
    },
    en: {
      h: "Do my coupons work offline?",
      p: ["Yes. They are saved in the Coupons tab and you can show them without a connection, or save them as an image or PDF."],
    },
  },
  {
    es: {
      h: "¿Para qué usa Promofy mi ubicación?",
      p: [
        "Solo para mostrarte y avisarte de ofertas cercanas mientras usas la app. Promofy no rastrea tu ubicación en segundo plano y nunca la vende.",
        "Puedes quitar el permiso cuando quieras en los ajustes del teléfono.",
      ],
    },
    en: {
      h: "What does Promofy use my location for?",
      p: [
        "Only to show you deals nearby while you use the app. Promofy does not track your location in the background and never sells it.",
        "You can remove the permission at any time in your phone settings.",
      ],
    },
  },
  {
    es: {
      h: "Reportar una promoción",
      p: [
        "Si una oferta es engañosa, ofensiva o ilegal, ábrela, toca la tarjeta para ver los detalles y elige «Reportar esta promoción». Nuestro equipo la revisa y puede pausarla.",
      ],
    },
    en: {
      h: "Report a promotion",
      p: [
        "If a deal is misleading, offensive or illegal, open it, tap the card for details and choose “Report this promotion”. Our team reviews it and can pause it.",
      ],
    },
  },
  {
    es: {
      h: "Negocios: planes y pagos",
      p: [
        "El plan Local es gratis (2 km). Zona, Ciudad y Estado se pagan cada mes con Stripe desde el panel para negocios, en Suscripción, donde también puedes cancelar cuando quieras.",
      ],
    },
    en: {
      h: "Businesses: plans and payments",
      p: [
        "The Local plan is free (2 km). Zone, City and State are paid monthly with Stripe from the business dashboard, under Subscription, where you can also cancel at any time.",
      ],
    },
  },
  {
    es: {
      h: "Eliminar mi cuenta",
      p: ["En la app: Mi cuenta → Eliminar cuenta. También puedes seguir los pasos de la página Eliminar cuenta."],
    },
    en: {
      h: "Delete my account",
      p: ["In the app: My account → Delete account. You can also follow the steps on the Delete account page."],
    },
  },
];

export default function SupportPage() {
  return (
    <LegalPage
      title={{ es: "Ayuda y soporte", en: "Help & support" }}
      intro={{
        es: "Respuestas rápidas sobre Promofy y cómo contactarnos.",
        en: "Quick answers about Promofy and how to reach us.",
      }}
      sections={sections}
    />
  );
}

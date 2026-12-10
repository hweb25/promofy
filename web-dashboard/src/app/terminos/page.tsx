"use client";

import { LegalPage } from "@/components/LegalPage";
import { LegalSection } from "@/lib/legal";

const sections: LegalSection[] = [
  {
    es: { h: "1. El servicio", p: ["Promofy conecta a personas con ofertas de negocios locales cercanos. La app es gratuita para las personas; los negocios publican ofertas con un plan gratuito o de pago."] },
    en: { h: "1. The service", p: ["Promofy connects people with offers from nearby local businesses. The app is free for people; businesses publish offers on a free or paid plan."] },
  },
  {
    es: { h: "2. Tu cuenta", p: ["Debes dar datos reales y cuidar tu contraseña. Eres responsable de lo que se haga con tu cuenta. Puedes eliminarla cuando quieras desde la app o el panel."] },
    en: { h: "2. Your account", p: ["You must give accurate details and keep your password safe. You are responsible for activity on your account. You can delete it at any time from the app or the dashboard."] },
  },
  {
    es: {
      h: "3. Cupones",
      p: [
        "• Cada cupón es personal, se usa una sola vez y vence en la fecha indicada.",
        "• No tiene valor en efectivo ni se puede vender o transferir.",
        "• Cada oferta tiene las condiciones que fija el negocio (días, horario, límite por persona).",
        "• El negocio es quien entrega el descuento o producto. Promofy no vende los productos ni responde por su calidad.",
      ],
    },
    en: {
      h: "3. Coupons",
      p: [
        "• Each coupon is personal, single-use and expires on the date shown.",
        "• It has no cash value and cannot be sold or transferred.",
        "• Each offer has the conditions set by the business (days, hours, limit per person).",
        "• The business provides the discount or product. Promofy does not sell the products and is not responsible for their quality.",
      ],
    },
  },
  {
    es: {
      h: "4. Negocios",
      p: [
        "• Publica solo ofertas reales que puedas cumplir y respeta los cupones válidos que te presenten.",
        "• Eres responsable del contenido que subes (textos, fotos, logos) y de tener derecho a usarlo.",
        "• Las ofertas deben cumplir la ley, incluida la de protección al consumidor y la venta de alcohol.",
        "• Los planes de pago se cobran por mes con Stripe y se renuevan solos. Puedes cancelar en cualquier momento desde Suscripción → Administrar; el plan sigue activo hasta el final del periodo pagado.",
      ],
    },
    en: {
      h: "4. Businesses",
      p: [
        "• Only publish real offers you can honor, and accept the valid coupons people present.",
        "• You are responsible for the content you upload (text, photos, logos) and for having the right to use it.",
        "• Offers must comply with the law, including consumer protection and alcohol sales rules.",
        "• Paid plans are billed monthly through Stripe and renew automatically. You can cancel at any time under Subscription → Manage; the plan stays active until the end of the paid period.",
      ],
    },
  },
  {
    es: { h: "5. Uso no permitido", p: ["No está permitido usar Promofy para fraudes, crear cupones falsos, abusar de las ofertas con varias cuentas, publicar contenido ilegal u ofensivo, ni intentar acceder a datos o cuentas de otras personas. Podemos suspender cuentas que lo hagan."] },
    en: { h: "5. Prohibited use", p: ["You may not use Promofy for fraud, fake coupons, abusing offers with multiple accounts, illegal or offensive content, or trying to access other people's data or accounts. We may suspend accounts that do."] },
  },
  {
    es: { h: "6. Responsabilidad", p: ["Hacemos lo posible para que Promofy funcione bien, pero el servicio se ofrece tal cual y puede tener interrupciones. En la medida que permita la ley, Promofy no responde por daños indirectos ni por lo que ofrezcan o dejen de ofrecer los negocios."] },
    en: { h: "6. Liability", p: ["We do our best to keep Promofy working well, but the service is provided as is and may have interruptions. To the extent permitted by law, Promofy is not liable for indirect damages or for what businesses offer or fail to offer."] },
  },
  {
    es: { h: "7. Privacidad", p: ["Tratamos tus datos según nuestro Aviso de privacidad (promofy.youssefelkarmi.tech/privacidad)."] },
    en: { h: "7. Privacy", p: ["We handle your data as described in our Privacy policy (promofy.youssefelkarmi.tech/privacidad)."] },
  },
  {
    es: { h: "8. Cambios y ley aplicable", p: ["Podemos actualizar estos términos; te avisaremos de cambios importantes. Se rigen por las leyes de México. Contacto: {email}."] },
    en: { h: "8. Changes and governing law", p: ["We may update these terms and will tell you about important changes. They are governed by the laws of Mexico. Contact: {email}."] },
  },
];

export default function TermsPage() {
  return (
    <LegalPage
      title={{ es: "Términos y condiciones", en: "Terms of service" }}
      intro={{
        es: "Al usar la app Promofy, este sitio o el panel para negocios aceptas estos términos.",
        en: "By using the Promofy app, this website or the business dashboard you agree to these terms.",
      }}
      sections={sections}
    />
  );
}

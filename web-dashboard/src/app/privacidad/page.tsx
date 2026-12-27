"use client";

import { LegalPage } from "@/components/LegalPage";
import { LegalSection } from "@/lib/legal";

const sections: LegalSection[] = [
  {
    es: { h: "1. Quién es responsable", p: ["Promofy es responsable del tratamiento de tus datos personales. Para cualquier tema de privacidad escríbenos a {email}."] },
    en: { h: "1. Who is responsible", p: ["Promofy is the controller of your personal data. For any privacy matter, write to {email}."] },
  },
  {
    es: {
      h: "2. Qué datos recopilamos",
      p: [
        "• Cuenta: correo electrónico, nombre, foto de perfil (si entras con Google o Facebook, o si subes una) y, si lo das, teléfono. Tu contraseña la guarda cifrada nuestro proveedor de autenticación; nosotros nunca la vemos.",
        "• Ubicación: tu ubicación precisa solo mientras usas la app (nunca en segundo plano) y la ciudad que eliges, para mostrarte ofertas cercanas. Guardamos la última ubicación conocida para avisarte de ofertas nuevas cerca de ti; se sustituye cada vez que abres la app y se borra al eliminar tu cuenta.",
        "• Cámara: solo para escanear códigos QR y, si quieres, hacer fotos para tu perfil o tu negocio. No grabamos ni guardamos lo que ve la cámara.",
        "• Preferencias: tus intereses (cafeterías, restaurantes, etc.).",
        "• Cupones: las ofertas que canjeas, el código de cada cupón, cuándo lo usaste y en qué negocio.",
        "• Dispositivo: un identificador para enviarte notificaciones y el sistema operativo (Android o iOS).",
        "• Uso: vistas, clics y canjes de ofertas, para estadísticas.",
        "• Soporte y reportes: los mensajes que nos envías desde Ayuda y soporte (con el correo de respuesta que indiques, la versión de la app y el sistema) y las promociones que reportas, con el motivo.",
        "• Negocios: datos del negocio (nombre, dirección, ubicación, logo, fotos) y del dueño. Los pagos los procesa Stripe; nosotros no guardamos los datos de tu tarjeta.",
      ],
    },
    en: {
      h: "2. What we collect",
      p: [
        "• Account: email, name, profile photo (if you sign in with Google or Facebook, or upload one) and, if you provide it, phone. Your password is stored encrypted by our authentication provider; we never see it.",
        "• Location: your precise location only while you use the app (never in the background) and the city you choose, to show nearby offers. We keep your last known location to alert you about new offers near you; it is replaced each time you open the app and deleted when you delete your account.",
        "• Camera: only to scan QR codes and, if you want, take photos for your profile or business. We don't record or keep what the camera sees.",
        "• Preferences: your interests (cafés, restaurants, etc.).",
        "• Coupons: the offers you claim, each coupon code, when you used it and at which business.",
        "• Device: an identifier to send you notifications and the operating system (Android or iOS).",
        "• Usage: views, clicks and redemptions of offers, for statistics.",
        "• Support and reports: the messages you send us from Help & support (with the reply email you give, the app version and the operating system) and the promotions you report, with the reason.",
        "• Businesses: business details (name, address, location, logo, photos) and the owner's details. Payments are processed by Stripe; we never store card details.",
      ],
    },
  },
  {
    es: {
      h: "3. Para qué los usamos",
      p: [
        "• Mostrarte ofertas cerca de ti y en tu ciudad, y enviarte avisos de ofertas nuevas.",
        "• Crear y validar tus cupones.",
        "• Dar a los negocios estadísticas de sus ofertas. Los negocios ven cuántas personas vieron y canjearon una oferta, sin saber quiénes son.",
        "• Validar tus cupones. Cuando presentas un cupón en un negocio, ese negocio ve tu nombre con la inicial de tu apellido (por ejemplo, «Ana M.»), tu foto de perfil si tienes, desde cuándo usas Promofy y cuántas veces has canjeado ahí, para comprobar que el cupón es tuyo. Nunca ve tu correo, teléfono ni ubicación.",
        "• Cobrar los planes de pago de los negocios.",
        "• Mantener la seguridad del servicio y prevenir abusos.",
        "No vendemos tus datos ni los usamos para publicidad de terceros.",
      ],
    },
    en: {
      h: "3. Why we use it",
      p: [
        "• To show offers near you and in your city, and to alert you about new offers.",
        "• To create and validate your coupons.",
        "• To give businesses statistics about their offers. Businesses see how many people viewed and redeemed an offer, without knowing who they are.",
        "• To validate your coupons. When you present a coupon at a business, that business sees your first name and last initial (for example \"Ana M.\"), your profile photo if you have one, when you joined Promofy and how many times you have redeemed there, so they can check the coupon is yours. They never see your email, phone or location.",
        "• To bill businesses for paid plans.",
        "• To keep the service secure and prevent abuse.",
        "We do not sell your data or use it for third-party advertising.",
      ],
    },
  },
  {
    es: {
      h: "4. Con quién los compartimos",
      p: [
        "Solo con proveedores que nos ayudan a operar el servicio y que tratan los datos por encargo nuestro:",
        "• Supabase: base de datos, autenticación y almacenamiento de imágenes.",
        "• Google Firebase: envío de notificaciones y estadísticas básicas de la app.",
        "• Stripe: pagos de los planes de negocio.",
        "• OpenStreetMap: mapas.",
        "Algunos de estos proveedores procesan datos fuera de México (por ejemplo, en Estados Unidos), con medidas de protección adecuadas. También podemos compartir datos si lo exige la ley o una autoridad competente.",
      ],
    },
    en: {
      h: "4. Who we share it with",
      p: [
        "Only with providers that help us run the service and process data on our behalf:",
        "• Supabase: database, authentication and image storage.",
        "• Google Firebase: push notifications and basic app statistics.",
        "• Stripe: payments for business plans.",
        "• OpenStreetMap: maps.",
        "Some of these providers process data outside Mexico (for example in the United States), with appropriate safeguards. We may also share data when required by law or a competent authority.",
      ],
    },
  },
  {
    es: {
      h: "5. Cuánto tiempo los guardamos",
      p: ["Mientras tengas una cuenta. Si eliminas tu cuenta, borramos tu perfil, tu última ubicación, tus cupones, tus favoritos, tu historial de notificaciones y tus mensajes de soporte y reportes; las estadísticas de los negocios se conservan sin datos que te identifiquen."],
    },
    en: {
      h: "5. How long we keep it",
      p: ["For as long as you have an account. If you delete your account we erase your profile, last location, coupons, favorites, notification history, and support messages and reports; business statistics are kept without anything that identifies you."],
    },
  },
  {
    es: {
      h: "6. Tus derechos (ARCO)",
      p: [
        "Puedes acceder a tus datos, corregirlos, cancelarlos u oponerte a su uso, así como revocar tu consentimiento. Puedes cambiar tu nombre, ciudad e intereses en la app, desactivar la ubicación y las notificaciones en los ajustes de tu teléfono, y eliminar tu cuenta en Perfil → Eliminar cuenta.",
        "Para cualquier otra solicitud escribe a {email} desde el correo de tu cuenta. Respondemos en un máximo de 20 días hábiles. Si no estás conforme, puedes acudir al INAI o a la autoridad de protección de datos que corresponda.",
      ],
    },
    en: {
      h: "6. Your rights",
      p: [
        "You can access, correct or delete your data, object to its use and withdraw your consent. You can change your name, city and interests in the app, turn off location and notifications in your phone settings, and delete your account under Profile → Delete account.",
        "For anything else, write to {email} from your account's email address. We reply within 20 business days. If you are not satisfied, you can contact your data protection authority.",
      ],
    },
  },
  {
    es: {
      h: "7. Cookies y almacenamiento",
      p: [
        "El panel y la app solo guardan lo necesario para funcionar (tu sesión y el idioma) en el almacenamiento de tu navegador o de tu celular, y no muestran publicidad.",
        "Las páginas del blog muestran anuncios de Google AdSense. Google y sus socios usan cookies para mostrar anuncios según tus visitas anteriores a este y otros sitios web. Puedes desactivar los anuncios personalizados en la Configuración de anuncios de Google (https://adssettings.google.com) y conocer más en https://policies.google.com/technologies/ads.",
      ],
    },
    en: {
      h: "7. Cookies and storage",
      p: [
        "The dashboard and app only store what they need to work (your session and language) in your browser or phone storage, and show no ads.",
        "Blog pages show Google AdSense ads. Google and its partners use cookies to serve ads based on your previous visits to this and other websites. You can turn off personalised ads in Google's Ads Settings (https://adssettings.google.com) and learn more at https://policies.google.com/technologies/ads.",
      ],
    },
  },
  {
    es: {
      h: "8. Seguridad",
      p: ["Toda la comunicación va cifrada (HTTPS). Cada persona solo puede ver sus propios datos y cada negocio solo los suyos; el acceso está protegido en la base de datos. Ningún sistema es 100 % seguro: si detectamos un incidente que te afecte, te lo diremos."],
    },
    en: {
      h: "8. Security",
      p: ["All communication is encrypted (HTTPS). Each person can only see their own data and each business only its own; access is enforced in the database. No system is 100% secure: if we detect an incident that affects you, we will tell you."],
    },
  },
  {
    es: {
      h: "9. Menores de edad",
      p: ["Promofy no está dirigido a menores de 13 años y no recopilamos a sabiendas datos de ellos. Las ofertas de bebidas alcohólicas son solo para mayores de edad."],
    },
    en: {
      h: "9. Children",
      p: ["Promofy is not directed at children under 13 and we do not knowingly collect their data. Offers on alcoholic drinks are for adults of legal drinking age only."],
    },
  },
  {
    es: { h: "10. Cambios", p: ["Si cambiamos este aviso, actualizaremos la fecha de arriba y, si el cambio es importante, te avisaremos en la app."] },
    en: { h: "10. Changes", p: ["If we change this notice we will update the date above and, for important changes, let you know in the app."] },
  },
];

export default function PrivacyPage() {
  return (
    <LegalPage
      title={{ es: "Aviso de privacidad", en: "Privacy policy" }}
      intro={{
        es: "Así tratamos tus datos cuando usas la app Promofy, este sitio y el panel para negocios. Preguntas: {email}.",
        en: "This is how we handle your data when you use the Promofy app, this website and the business dashboard. Questions: {email}.",
      }}
      sections={sections}
    />
  );
}

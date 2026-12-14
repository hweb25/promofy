// Text shared by the landing page and its structured data (FAQPage), so the
// answers Google reads are exactly the ones people see.

export type LandingLang = "es" | "en";
type L = Record<LandingLang, string>;

export const FAQ: { q: L; a: L }[] = [
  {
    q: { es: "¿Necesito una app para mi negocio?", en: "Do I need an app for my business?" },
    a: {
      es: "No. Todo se maneja desde el panel web de Promofy. Tus clientes usan la app de Promofy.",
      en: "No. Everything is managed from the Promofy web dashboard. Your customers use the Promofy app.",
    },
  },
  {
    q: { es: "¿Cómo saben mis clientes de la oferta?", en: "How do customers hear about my offer?" },
    a: {
      es: "Cuando alguien con la app está dentro de tu radio y le interesa tu categoría, recibe una notificación con la foto de tu oferta.",
      en: "When someone with the app is inside your radius and interested in your category, they get a notification with your offer photo.",
    },
  },
  {
    q: { es: "¿Hasta dónde llegan mis notificaciones?", en: "How far do my notifications reach?" },
    a: {
      es: "Depende de tu paquete: Local llega a 2 km a la redonda (gratis), Zona a 5 km, Ciudad a todas las personas de tu ciudad y Estado a todo tu estado.",
      en: "It depends on your package: Local reaches 2 km around you (free), Zone 5 km, City everyone in your city, and State your whole state.",
    },
  },
  {
    q: { es: "¿Pueden recibir demasiadas notificaciones?", en: "Could people get too many notifications?" },
    a: {
      es: "No. Promofy limita cuántas recibe cada persona al día y nunca repite la misma oferta.",
      en: "No. Promofy caps how many each person gets per day and never repeats the same offer.",
    },
  },
  {
    q: { es: "¿Puedo cancelar en cualquier momento?", en: "Can I cancel any time?" },
    a: {
      es: "Sí. Los planes son mensuales y puedes cambiar o cancelar desde el panel.",
      en: "Yes. Plans are monthly and you can change or cancel from the dashboard.",
    },
  },
  {
    q: { es: "¿En qué ciudades funciona?", en: "Which cities does it work in?" },
    a: {
      es: "En cualquier lugar: la cercanía se calcula con GPS. Empezamos en las principales ciudades de México.",
      en: "Anywhere: proximity is based on GPS. We're starting in Mexico's main cities.",
    },
  },
];

/** A blog post as the landing shows it (picked on the server, so no post text ships to the browser). */
export type LandingPost = {
  href: string;
  title: string;
  category: string;
  minutes: number;
  image: string;
  imageSmall: string;
  alt: string;
};

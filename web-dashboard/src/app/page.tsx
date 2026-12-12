"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import {
  ArrowRight, BarChart3, Bell, Check, ChevronDown, Globe2, MapPin, Menu, QrCode, Smartphone, Sparkles, Store, X, Zap,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { LangSwitch, tr, useLang } from "@/lib/i18n";
import { BrandLogo, LogoMark } from "@/components/ui";
import { PLANS } from "@/lib/plans";
import { AppShowcase } from "@/components/AppShowcase";

const APK_URL = "https://github.com/hweb25/promofy/releases/latest/download/app-release.apk";
const img = (id: string, w = 800) => `https://images.unsplash.com/photo-${id}?auto=format&fit=crop&q=80&w=${w}`;

export default function Landing() {
  const { lang } = useLang();
  const t = (es: string, en: string) => (lang === "es" ? es : en);
  const [signedIn, setSignedIn] = useState(false);
  const [menu, setMenu] = useState(false);

  useEffect(() => {
    supabase.auth.getSession().then(({ data: { session } }) => setSignedIn(!!session));
  }, []);

  const nav = [
    { href: "#como-funciona", label: t("Cómo funciona", "How it works") },
    { href: "#funciones", label: t("Funciones", "Features") },
    { href: "#app", label: t("La app", "The app") },
    { href: "#pantallas", label: t("Pantallas", "Screens") },
    { href: "#precios", label: t("Precios", "Pricing") },
    { href: "#faq", label: t("Preguntas", "FAQ") },
  ];

  return (
    <div className="bg-white text-ink-900 overflow-x-hidden">
      {/* ---------- Nav ---------- */}
      <header className="fixed top-0 inset-x-0 z-50">
        <div className="mx-auto max-w-6xl px-4 pt-4">
          <div className="flex items-center gap-3 rounded-full bg-ink-900/85 backdrop-blur-xl border border-white/10 pl-3 pr-2 py-2 shadow-2xl shadow-black/20">
            <Link href="/" aria-label="Promofy" className="pl-1">
              <BrandLogo dark size="sm" />
            </Link>
            <nav className="hidden md:flex items-center gap-1 mx-auto">
              {nav.map((n) => (
                <a key={n.href} href={n.href} className="px-3.5 py-2 rounded-full text-sm font-medium text-white/70 hover:text-white hover:bg-white/10 transition">
                  {n.label}
                </a>
              ))}
            </nav>
            <div className="ml-auto md:ml-0 flex items-center gap-2">
              <LangSwitch dark className="hidden sm:inline-flex" />
              {signedIn ? (
                <Link href="/dashboard" className="rounded-full bg-primary-500 hover:bg-primary-600 text-white text-sm font-semibold px-4 py-2 transition">
                  {t("Ir al panel", "Open dashboard")}
                </Link>
              ) : (
                <>
                  <Link href="/auth" className="hidden sm:block rounded-full text-white/80 hover:text-white text-sm font-semibold px-3 py-2">
                    {t("Iniciar sesión", "Sign in")}
                  </Link>
                  <Link href="/auth?mode=signup" className="rounded-full bg-primary-500 hover:bg-primary-600 text-white text-sm font-semibold px-4 py-2 transition">
                    {t("Empieza gratis", "Start free")}
                  </Link>
                </>
              )}
              <button className="md:hidden w-9 h-9 rounded-full bg-white/10 text-white flex items-center justify-center" onClick={() => setMenu(!menu)} aria-label="Menu">
                {menu ? <X className="w-4 h-4" /> : <Menu className="w-4 h-4" />}
              </button>
            </div>
          </div>
          {menu && (
            <div className="md:hidden mt-2 rounded-3xl bg-ink-900/95 backdrop-blur-xl border border-white/10 p-3 text-white">
              {nav.map((n) => (
                <a key={n.href} href={n.href} onClick={() => setMenu(false)} className="block px-4 py-3 rounded-2xl hover:bg-white/10 font-medium">
                  {n.label}
                </a>
              ))}
              <div className="flex items-center justify-between px-4 pt-3">
                <LangSwitch dark />
                {!signedIn && <Link href="/auth" className="text-sm font-semibold text-white/80">{t("Iniciar sesión", "Sign in")}</Link>}
              </div>
            </div>
          )}
        </div>
      </header>

      {/* ---------- Hero ---------- */}
      <section className="relative bg-ink-900 text-white pt-36 pb-24 md:pb-32 overflow-hidden">
        <div className="absolute -top-40 -left-40 w-[640px] h-[640px] rounded-full bg-primary-400/[0.16] blur-[140px]" />
        <div className="absolute top-40 right-[-200px] w-[520px] h-[520px] rounded-full bg-primary-800/40 blur-[140px]" />
        <div className="absolute inset-0 opacity-[0.07] [background-image:radial-gradient(white_1px,transparent_1px)] [background-size:22px_22px]" />

        <div className="relative mx-auto max-w-6xl px-6 grid lg:grid-cols-[1.1fr_0.9fr] gap-14 items-center">
          <div>
            <span className="inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1.5 text-xs font-semibold text-primary-200">
              <Sparkles className="w-3.5 h-3.5" />
              {t("Marketing por proximidad para negocios locales", "Proximity marketing for local businesses")}
            </span>
            <h1 className="mt-6 text-5xl md:text-6xl lg:text-[68px] leading-[1.04] font-semibold tracking-[-0.032em] [text-wrap:balance]">
              {t("Convierte a quien pasa por tu puerta en ", "Turn people walking by into ")}
              <span className="font-serif italic font-normal tracking-[-0.01em] text-primary-300">{t("clientes", "customers")}</span>.
            </h1>
            <p className="mt-6 text-lg text-white/65 max-w-xl leading-relaxed">
              {t(
                "Promofy envía tus ofertas como notificación, con foto y logo, a las personas que están cerca de tu negocio. Ellos lo canjean con un QR y tú ves los resultados en vivo.",
                "Promofy sends your offers as a rich notification, with photo and logo, to people near your business. They redeem with a QR code and you watch the results live."
              )}
            </p>
            <div className="mt-9 flex flex-wrap gap-3">
              <Link href={signedIn ? "/dashboard" : "/auth?mode=signup"} className="group inline-flex items-center gap-2 rounded-full bg-primary-500 hover:bg-primary-600 text-white px-6 py-3.5 font-semibold transition shadow-lg shadow-primary-500/25">
                {signedIn ? t("Ir al panel", "Open dashboard") : t("Crea tu primera oferta gratis", "Create your first offer free")}
                <ArrowRight className="w-4 h-4 group-hover:translate-x-0.5 transition" />
              </Link>
              <a href="#app" className="inline-flex items-center gap-2 rounded-full border border-white/20 hover:bg-white/10 px-6 py-3.5 font-semibold transition">
                <Smartphone className="w-4 h-4" />
                {t("Descarga la app", "Get the app")}
              </a>
            </div>
            <div className="mt-12 grid grid-cols-3 max-w-md gap-6">
              {[
                ["2 km", t("gratis, siempre", "free, forever")],
                ["5 s", t("en llegar", "to deliver")],
                ["1 toque", t("para canjear", "to redeem")],
              ].map(([a, b]) => (
                <div key={b}>
                  <p className="text-2xl font-semibold">{lang === "en" && a === "1 toque" ? "1 tap" : a}</p>
                  <p className="text-xs text-white/50 mt-0.5">{b}</p>
                </div>
              ))}
            </div>
          </div>

          <HeroPhone t={t} />
        </div>
      </section>

      {/* ---------- Categories strip ---------- */}
      <section className="border-b border-ink-100">
        <div className="mx-auto max-w-6xl px-6 py-8 flex flex-wrap items-center justify-center gap-x-10 gap-y-4 text-ink-400">
          <span className="text-xs font-semibold uppercase tracking-[0.14em] text-ink-300">{t("Hecho para", "Built for")}</span>
          {[
            t("Restaurantes", "Restaurants"), t("Cafeterías", "Cafés"), t("Bares", "Bars"), t("Tiendas", "Shops"),
            t("Belleza", "Beauty"), t("Gimnasios", "Gyms"), t("Entretenimiento", "Entertainment"),
          ].map((c) => (
            <span key={c} className="font-bold text-ink-500">{c}</span>
          ))}
        </div>
      </section>

      {/* ---------- How it works ---------- */}
      <section id="como-funciona" className="scroll-mt-24 py-24 md:py-28">
        <div className="mx-auto max-w-6xl px-6">
          <SectionHead
            eyebrow={t("Cómo funciona", "How it works")}
            title={t("De la oferta al cliente en tres pasos", "From offer to customer in three steps")}
            text={t("Sin agencias, sin anuncios caros. Tú decides qué ofrecer, a qué distancia y cuándo.", "No agencies, no expensive ads. You decide what to offer, how far, and when.")}
          />
          <div className="mt-14 grid md:grid-cols-3 gap-5">
            {[
              { icon: Store, n: "01", title: t("Crea tu oferta", "Create your offer"), text: t("Elige una plantilla, sube una foto y define el descuento y el horario. Lista en un minuto.", "Pick a template, add a photo, set the discount and hours. Ready in a minute.") },
              { icon: Bell, n: "02", title: t("Llega a quien está cerca", "Reach people nearby"), text: t("Cuando alguien entra en tu radio, recibe una notificación con la foto de la oferta y tu logo.", "When someone enters your radius they get a notification with the offer photo and your logo.") },
              { icon: QrCode, n: "03", title: t("Canjea y mide", "Redeem and measure"), text: t("El cliente muestra su QR, tú lo escaneas y ves visitas, canjes y retorno en tu panel.", "The customer shows a QR, you scan it, and see visits, redemptions and ROI in your dashboard.") },
            ].map((s) => (
              <div key={s.n} className="relative rounded-[28px] bg-ink-50 p-8 hover:bg-primary-50 transition group">
                <span className="absolute top-7 right-8 text-5xl font-semibold text-ink-100 group-hover:text-primary-100 transition">{s.n}</span>
                <div className="w-12 h-12 rounded-2xl bg-ink-900 text-white flex items-center justify-center">
                  <s.icon className="w-5 h-5" />
                </div>
                <h3 className="mt-6 text-xl">{s.title}</h3>
                <p className="mt-2 text-ink-500 leading-relaxed">{s.text}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ---------- Features (bento) ---------- */}
      <section id="funciones" className="scroll-mt-24 pb-24 md:pb-28">
        <div className="mx-auto max-w-6xl px-6">
          <SectionHead
            eyebrow={t("Funciones", "Features")}
            title={t("Todo lo que necesitas para llenar tu local", "Everything you need to fill your venue")}
          />
          <div className="mt-14 grid md:grid-cols-6 gap-5">
            <div className="md:col-span-4 rounded-[28px] bg-ink-900 text-white p-8 md:p-10 relative overflow-hidden min-h-[320px]">
              <div className="absolute -right-20 -bottom-20 w-80 h-80 rounded-full bg-primary-400/[0.16] blur-3xl" />
              <MapPin className="w-7 h-7 text-primary-300" />
              <h3 className="mt-5 text-2xl md:text-3xl max-w-md">{t("Notificaciones por cercanía, con foto", "Proximity notifications, with a photo")}</h3>
              <p className="mt-3 text-white/60 max-w-md">{t("Tus clientes ven la foto de la oferta y tu logo directamente en su pantalla. Respetamos límites para no ser molestos.", "Customers see the offer photo and your logo right on their lock screen. Built-in limits keep it friendly, never spammy.")}</p>
              <div className="relative mt-8 max-w-sm rounded-3xl bg-white/10 backdrop-blur border border-white/15 p-3 flex gap-3 items-center">
                <img src={img("1565299624946-b28f40a0ae38", 200)} alt="" className="w-14 h-14 rounded-2xl object-cover" />
                <div className="min-w-0">
                  <p className="text-[11px] uppercase tracking-[0.1em] text-white/50">Promofy · {t("ahora", "now")}</p>
                  <p className="font-bold text-sm truncate">{t("-30% en Pizzería Roma — a 120 m", "30% off at Pizzeria Roma — 120 m away")}</p>
                  <p className="text-xs text-white/60 truncate">{t("Toca para ver la oferta", "Tap to see the offer")}</p>
                </div>
              </div>
            </div>
            <Feature className="md:col-span-2" icon={QrCode} title={t("Canje con QR", "QR redemption")} text={t("Cada cliente recibe un código único. Escanéalo con tu móvil o la cámara del panel.", "Every customer gets a unique code. Scan it with your phone or the dashboard camera.")} />
            <Feature className="md:col-span-2" icon={BarChart3} title={t("Analítica en vivo", "Live analytics")} text={t("Vistas, clics, canjes y retorno de inversión por oferta y por día.", "Views, clicks, redemptions and ROI per offer and per day.")} />
            <Feature className="md:col-span-2" icon={Zap} title={t("Plantillas listas", "Ready templates")} text={t("2×1, happy hour, descuento de apertura… publica en segundos.", "2-for-1, happy hour, grand-opening discount… publish in seconds.")} />
            <Feature className="md:col-span-2" icon={Globe2} title={t("Español e inglés", "Spanish & English")} text={t("El panel y la app hablan tu idioma y el de tus clientes.", "The dashboard and app speak your language and your customers'.")} />
          </div>
        </div>
      </section>

      {/* ---------- The app ---------- */}
      <section id="app" className="scroll-mt-24 py-24 md:py-28 bg-ink-50">
        <div className="mx-auto max-w-6xl px-6 grid lg:grid-cols-2 gap-14 items-center">
          <div className="order-2 lg:order-1 flex justify-center">
            <DealsPhone t={t} />
          </div>
          <div className="order-1 lg:order-2">
            <p className="text-sm font-bold text-primary-600">{t("Para tus clientes", "For your customers")}</p>
            <h2 className="mt-3 text-4xl md:text-5xl">{t("Una app que les encanta abrir", "An app people love to open")}</h2>
            <p className="mt-5 text-lg text-ink-500 leading-relaxed">
              {t(
                "Eligen su ciudad e intereses y solo ven lo que les gusta. Fotos grandes, mapa de ofertas y desliza entre negocios.",
                "People choose their city and interests and only see what they like. Big photos, an offers map, and swipe between businesses."
              )}
            </p>
            <ul className="mt-7 space-y-3">
              {[
                t("Ofertas filtradas por ciudad e intereses", "Deals filtered by city and interests"),
                t("Mapa abierto con todos los negocios cercanos", "Open map with every nearby business"),
                t("Canje con un toque, sin imprimir cupones", "One-tap redemption, no printed coupons"),
              ].map((x) => (
                <li key={x} className="flex items-center gap-3 font-medium">
                  <span className="w-6 h-6 rounded-full bg-primary-500 text-white flex items-center justify-center"><Check className="w-3.5 h-3.5" /></span>
                  {x}
                </li>
              ))}
            </ul>
            <div className="mt-9 flex flex-wrap gap-3">
              <a href={APK_URL} className="inline-flex items-center gap-3 rounded-2xl bg-ink-900 hover:bg-ink-700 text-white px-5 py-3 transition">
                <AndroidIcon />
                <span className="text-left leading-tight">
                  <span className="block text-[11px] text-white/60">{t("Descarga para", "Download for")}</span>
                  <span className="block font-bold">Android</span>
                </span>
              </a>
              <span className="inline-flex items-center gap-3 rounded-2xl bg-white border border-ink-200 text-ink-900 px-5 py-3">
                <AppleIcon />
                <span className="text-left leading-tight">
                  <span className="block text-[11px] text-ink-400">{t("Muy pronto en", "Coming soon to")}</span>
                  <span className="block font-bold">App Store</span>
                </span>
              </span>
            </div>
          </div>
        </div>
      </section>

      {/* ---------- Real screens of the app ---------- */}
      <AppShowcase t={t} />

      {/* ---------- Pricing ---------- */}
      <section id="precios" className="scroll-mt-24 py-24 md:py-28">
        <div className="mx-auto max-w-6xl px-6">
          <SectionHead
            eyebrow={t("Precios", "Pricing")}
            title={t("Planes simples que crecen contigo", "Simple plans that grow with you")}
            text={t("Elige hasta dónde llegan tus notificaciones: 2 km gratis, 5 km, toda tu ciudad o todo tu estado. Cambia o cancela cuando quieras.", "Choose how far your notifications reach: 2 km free, 5 km, your whole city or your whole state. Change or cancel any time.")}
          />
          <div className="mt-14 grid md:grid-cols-2 lg:grid-cols-4 gap-5 items-stretch">
            {PLANS.map((p) => (
              <div
                key={p.tier}
                className={
                  "relative rounded-[28px] p-8 flex flex-col " +
                  (p.popular ? "bg-ink-900 text-white shadow-2xl shadow-primary-900/30 md:-translate-y-3" : "bg-ink-50")
                }
              >
                {p.popular && (
                  <span className="absolute -top-3 left-8 rounded-full bg-primary-500 px-3 py-1 text-xs font-semibold text-white">
                    {t("Más popular", "Most popular")}
                  </span>
                )}
                <span className={"inline-flex self-start items-center gap-1.5 rounded-full px-3 py-1 text-xs font-bold " + (p.popular ? "bg-white/10 text-primary-200" : "bg-primary-50 text-primary-600")}>
                  <MapPin className="w-3.5 h-3.5" /> {tr(p.reach)}
                </span>
                <h3 className="mt-4 text-lg">{tr(p.name)}</h3>
                <p className={"mt-1 text-sm " + (p.popular ? "text-white/60" : "text-ink-500")}>{tr(p.blurb)}</p>
                <div className="mt-6 flex items-end gap-1">
                  <span className="text-5xl font-semibold tracking-tight">{p.price === 0 ? t("Gratis", "Free") : `$${p.price}`}</span>
                  {p.price > 0 && <span className={"pb-1.5 text-sm " + (p.popular ? "text-white/60" : "text-ink-400")}>USD {t("/mes", "/month")}</span>}
                </div>
                <Link
                  href={signedIn ? "/dashboard/subscription" : "/auth?mode=signup"}
                  className={
                    "mt-7 rounded-full py-3 text-center font-semibold transition " +
                    (p.popular ? "bg-primary-500 hover:bg-primary-600 text-white" : "bg-ink-900 hover:bg-ink-700 text-white")
                  }
                >
                  {p.price === 0 ? t("Empieza gratis", "Start free") : t("Elegir {plan}", "Choose {plan}").replace("{plan}", tr(p.name))}
                </Link>
                <ul className="mt-8 space-y-3 text-sm">
                  {p.features.map((f) => (
                    <li key={f} className="flex items-start gap-3">
                      <Check className={"w-4 h-4 mt-0.5 shrink-0 " + (p.popular ? "text-primary-300" : "text-primary-600")} />
                      {tr(f)}
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
          <p className="mt-8 text-center text-sm text-ink-400">
            {t("Precios en dólares estadounidenses. Pago seguro con Stripe.", "Prices in US dollars. Secure payment with Stripe.")}
          </p>
        </div>
      </section>

      {/* ---------- FAQ ---------- */}
      <section id="faq" className="scroll-mt-24 pb-24 md:pb-28">
        <div className="mx-auto max-w-3xl px-6">
          <SectionHead eyebrow={t("Preguntas", "FAQ")} title={t("Preguntas frecuentes", "Frequently asked questions")} />
          <div className="mt-12 space-y-3">
            {[
              [t("¿Necesito una app para mi negocio?", "Do I need an app for my business?"), t("No. Todo se maneja desde este panel web. Tus clientes usan la app de Promofy.", "No. Everything is managed from this web dashboard. Your customers use the Promofy app.")],
              [t("¿Cómo saben mis clientes de la oferta?", "How do customers hear about my offer?"), t("Cuando alguien con la app está dentro de tu radio y le interesa tu categoría, recibe una notificación con la foto de tu oferta.", "When someone with the app is inside your radius and interested in your category, they get a notification with your offer photo.")],
              [t("¿Hasta dónde llegan mis notificaciones?", "How far do my notifications reach?"), t("Depende de tu paquete: Local llega a 2 km a la redonda (gratis), Zona a 5 km, Ciudad a todas las personas de tu ciudad y Estado a todo tu estado.", "It depends on your package: Local reaches 2 km around you (free), Zone 5 km, City everyone in your city, and State your whole state.")],
              [t("¿Pueden recibir demasiadas notificaciones?", "Could people get too many notifications?"), t("No. Promofy limita cuántas recibe cada persona al día y nunca repite la misma oferta.", "No. Promofy caps how many each person gets per day and never repeats the same offer.")],
              [t("¿Puedo cancelar en cualquier momento?", "Can I cancel any time?"), t("Sí. Los planes son mensuales y puedes cambiar o cancelar desde el panel.", "Yes. Plans are monthly and you can change or cancel from the dashboard.")],
              [t("¿En qué ciudades funciona?", "Which cities does it work in?"), t("En cualquier lugar: la cercanía se calcula con GPS. Empezamos en las principales ciudades de México.", "Anywhere: proximity is based on GPS. We're starting in Mexico's main cities.")],
            ].map(([q, a]) => (
              <details key={q} className="group rounded-3xl bg-ink-50 open:bg-primary-50 transition">
                <summary className="flex items-center justify-between gap-4 cursor-pointer list-none px-6 py-5 font-bold">
                  {q}
                  <ChevronDown className="w-5 h-5 shrink-0 text-ink-400 group-open:rotate-180 transition" />
                </summary>
                <p className="px-6 pb-6 -mt-1 text-ink-500 leading-relaxed">{a}</p>
              </details>
            ))}
          </div>
        </div>
      </section>

      {/* ---------- Final CTA ---------- */}
      <section className="px-4 pb-6">
        <div className="mx-auto max-w-6xl rounded-[36px] bg-ink-900 text-white px-8 py-16 md:py-20 text-center relative overflow-hidden">
          <div className="absolute left-1/2 -translate-x-1/2 -top-40 w-[600px] h-[400px] rounded-full bg-primary-400/[0.16] blur-[120px]" />
          <h2 className="relative text-4xl md:text-5xl max-w-2xl mx-auto">{t("Tu próxima venta está a ", "Your next sale is ")}<span className="font-serif italic font-normal text-primary-300">{t("100 metros", "100 metres away")}</span></h2>
          <p className="relative mt-4 text-white/60 max-w-lg mx-auto">{t("Crea tu cuenta gratis y publica tu primera oferta hoy.", "Create a free account and publish your first offer today.")}</p>
          <Link href={signedIn ? "/dashboard" : "/auth?mode=signup"} className="relative mt-8 inline-flex items-center gap-2 rounded-full bg-primary-500 hover:bg-primary-600 text-white px-7 py-4 font-semibold transition">
            {signedIn ? t("Ir al panel", "Open dashboard") : t("Empieza gratis", "Start free")}
            <ArrowRight className="w-4 h-4" />
          </Link>
        </div>
      </section>

      {/* ---------- Footer ---------- */}
      <footer className="mx-auto max-w-6xl px-6 py-10 flex flex-col md:flex-row items-center justify-between gap-6 text-sm text-ink-400">
        <BrandLogo size="sm" />
        <div className="flex flex-wrap justify-center gap-x-5 gap-y-2">
          {nav.map((n) => (
            <a key={n.href} href={n.href} className="hover:text-ink-900">{n.label}</a>
          ))}
          <Link href="/auth" className="hover:text-ink-900">{t("Acceso negocios", "Business login")}</Link>
          <Link href="/privacidad" className="hover:text-ink-900">{t("Privacidad", "Privacy")}</Link>
          <Link href="/terminos" className="hover:text-ink-900">{t("Términos", "Terms")}</Link>
          <Link href="/eliminar-cuenta" className="hover:text-ink-900">{t("Eliminar cuenta", "Delete account")}</Link>
          <Link href="/soporte" className="hover:text-ink-900">{t("Soporte", "Support")}</Link>
        </div>
        <p>© {new Date().getFullYear()} Promofy</p>
      </footer>
    </div>
  );
}

/* ---------- Pieces ---------- */

function SectionHead({ eyebrow, title, text }: { eyebrow: string; title: string; text?: string }) {
  return (
    <div className="text-center max-w-2xl mx-auto">
      <p className="text-sm font-bold text-primary-600">{eyebrow}</p>
      <h2 className="mt-3 text-4xl md:text-5xl">{title}</h2>
      {text && <p className="mt-4 text-lg text-ink-500">{text}</p>}
    </div>
  );
}

function Feature({ icon: Icon, title, text, className = "" }: { icon: any; title: string; text: string; className?: string }) {
  return (
    <div className={"rounded-[28px] bg-ink-50 p-8 hover:bg-primary-50 transition " + className}>
      <div className="w-12 h-12 rounded-2xl bg-white text-primary-600 flex items-center justify-center shadow-sm">
        <Icon className="w-5 h-5" />
      </div>
      <h3 className="mt-6 text-xl">{title}</h3>
      <p className="mt-2 text-ink-500 leading-relaxed">{text}</p>
    </div>
  );
}

/** Phone frame. */
function Phone({ children, className = "" }: { children: React.ReactNode; className?: string }) {
  return (
    <div className={"relative w-[290px] h-[590px] rounded-[48px] bg-ink-950 p-[10px] shadow-2xl shadow-black/40 ring-1 ring-white/10 " + className}>
      <div className="absolute top-[18px] left-1/2 -translate-x-1/2 w-24 h-6 rounded-full bg-black z-20" />
      <div className="relative w-full h-full rounded-[38px] overflow-hidden bg-[#F2F3F5]">{children}</div>
    </div>
  );
}

function HeroPhone({ t }: { t: (es: string, en: string) => string }) {
  return (
    <div className="relative flex justify-center lg:justify-end">
      <Phone>
        <img src={img("1517248135467-4c7edcad34c4", 700)} alt="" className="absolute inset-0 w-full h-full object-cover" />
        <div className="absolute inset-0 bg-gradient-to-b from-black/30 via-black/10 to-black/60" />
        <div className="relative pt-16 text-center text-white">
          <p className="text-sm font-semibold opacity-80 first-letter:uppercase">{new Date().toLocaleDateString(t("es-MX", "en-US"), { weekday: "long", day: "numeric", month: "long" })}</p>
          <p className="text-6xl font-semibold tracking-tight">12:42</p>
        </div>
        <div className="absolute left-3 right-3 top-48 rounded-[22px] bg-white/85 backdrop-blur-xl p-3 shadow-xl animate-pop-in">
          <div className="flex items-center gap-2">
            <LogoMark className="w-5 h-5 rounded-md" />
            <span className="text-[11px] font-semibold text-ink-500 uppercase tracking-[0.1em]">Promofy</span>
            <span className="ml-auto text-[11px] text-ink-400">{t("ahora", "now")}</span>
          </div>
          <div className="mt-2 flex gap-2.5">
            <div className="min-w-0 flex-1">
              <p className="text-[13px] font-bold text-ink-900 leading-snug">{t("2×1 en tacos en La Esquina", "2-for-1 tacos at La Esquina")}</p>
              <p className="text-[12px] text-ink-500 leading-snug">{t("Nueva oferta a 120 m de ti · hasta las 7 pm", "New offer 120 m away · until 7 pm")}</p>
            </div>
            <img src={img("1565299624946-b28f40a0ae38", 160)} alt="" className="w-11 h-11 rounded-xl object-cover" />
          </div>
          <img src={img("1504674900247-0877df9cc836", 600)} alt="" className="mt-2.5 w-full h-28 rounded-2xl object-cover" />
        </div>
      </Phone>
      <div className="hidden md:flex absolute -left-4 lg:left-0 bottom-16 items-center gap-3 rounded-2xl bg-white text-ink-900 px-4 py-3 shadow-2xl">
        <span className="w-10 h-10 rounded-xl bg-primary-50 text-primary-600 flex items-center justify-center"><QrCode className="w-5 h-5" /></span>
        <div>
          <p className="text-xs text-ink-400">{t("Canjes hoy", "Redeemed today")}</p>
          <p className="font-semibold text-lg leading-none">+38</p>
        </div>
      </div>
    </div>
  );
}

function DealsPhone({ t }: { t: (es: string, en: string) => string }) {
  const deals = [
    { photo: "1495474472287-4d71bcdd2085", name: "Café Aurora", tag: "-20%", title: t("Latte + pan dulce", "Latte + pastry"), d: "250 m" },
    { photo: "1514933651103-005eec06c04b", name: "Bar Central", tag: "2×1", title: t("Happy hour de cócteles", "Cocktail happy hour"), d: "600 m" },
  ];
  return (
    <Phone>
      <div className="pt-12 px-4">
        <p className="text-xs text-ink-400">{t("Hola, Ana", "Hi, Ana")}</p>
        <p className="text-xl font-semibold">{t("Ofertas cerca de ti", "Deals near you")}</p>
        <div className="mt-3 flex gap-2 text-[11px] font-semibold">
          {[t("Todo", "All"), t("Cafés", "Cafés"), t("Bares", "Bars"), t("Comida", "Food")].map((c, i) => (
            <span key={c} className={"rounded-full px-3 py-1.5 " + (i === 0 ? "bg-ink-900 text-white" : "bg-white text-ink-500")}>{c}</span>
          ))}
        </div>
        <div className="mt-4 space-y-3">
          {deals.map((d) => (
            <div key={d.name} className="rounded-[22px] bg-white overflow-hidden shadow-sm">
              <div className="relative h-32">
                <img src={img(d.photo, 600)} alt="" className="w-full h-full object-cover" />
                <span className="absolute top-2.5 left-2.5 rounded-full bg-primary-500 text-white text-[11px] font-bold px-2.5 py-1">{d.tag}</span>
              </div>
              <div className="p-3 flex items-center gap-2">
                <div className="min-w-0 flex-1">
                  <p className="text-[13px] font-bold truncate">{d.title}</p>
                  <p className="text-[11px] text-ink-400">{d.name} · {d.d}</p>
                </div>
                <span className="rounded-full bg-ink-900 text-white text-[11px] font-semibold px-3 py-1.5">{t("Canjear", "Redeem")}</span>
              </div>
            </div>
          ))}
        </div>
      </div>
      <div className="absolute bottom-3 left-3 right-3 rounded-full bg-ink-900 text-white/60 flex justify-around py-3">
        <Store className="w-5 h-5 text-white" /><MapPin className="w-5 h-5" /><Bell className="w-5 h-5" /><QrCode className="w-5 h-5" />
      </div>
    </Phone>
  );
}

function AndroidIcon() {
  return (
    <svg viewBox="0 0 24 24" className="w-7 h-7" fill="#3DDC84" aria-hidden>
      <path d="M17.6 9.48l1.84-3.18a.4.4 0 00-.69-.4l-1.86 3.22a11.4 11.4 0 00-9.78 0L5.25 5.9a.4.4 0 00-.69.4L6.4 9.48A10.8 10.8 0 001 18h22a10.8 10.8 0 00-5.4-8.52zM7 15.25a1.25 1.25 0 110-2.5 1.25 1.25 0 010 2.5zm10 0a1.25 1.25 0 110-2.5 1.25 1.25 0 010 2.5z" />
    </svg>
  );
}

function AppleIcon() {
  return (
    <svg viewBox="0 0 24 24" className="w-7 h-7" fill="currentColor" aria-hidden>
      <path d="M16.37 12.53c-.02-2.3 1.88-3.4 1.96-3.46-1.07-1.56-2.73-1.78-3.32-1.8-1.41-.14-2.76.83-3.47.83-.72 0-1.82-.81-2.99-.79-1.54.02-2.96.9-3.75 2.27-1.6 2.78-.41 6.89 1.15 9.14.76 1.1 1.67 2.34 2.86 2.3 1.15-.05 1.58-.74 2.97-.74 1.38 0 1.77.74 2.98.72 1.23-.02 2.01-1.12 2.76-2.23.87-1.28 1.23-2.52 1.25-2.58-.03-.01-2.39-.92-2.4-3.66zM14.1 5.78c.63-.77 1.06-1.83.94-2.89-.91.04-2.01.61-2.66 1.37-.58.67-1.09 1.75-.96 2.79 1.02.08 2.05-.52 2.68-1.27z" />
    </svg>
  );
}

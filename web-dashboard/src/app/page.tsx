"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import {
  Bell, ChevronDown, MapPin, Menu, QrCode, Store, X,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { LangSwitch, tr, useLang } from "@/lib/i18n";
import { BrandLogo, LogoMark } from "@/components/ui";
import { PLANS } from "@/lib/plans";
import { usePlansFree } from "@/lib/free-plans";
import { AppShowcase } from "@/components/AppShowcase";

const APK_URL = "https://github.com/hweb25/promofy/releases/latest/download/app-release.apk";
const img = (id: string, w = 800) => `https://images.unsplash.com/photo-${id}?auto=format&fit=crop&q=80&w=${w}`;

export default function Landing() {
  const { lang } = useLang();
  const t = (es: string, en: string) => (lang === "es" ? es : en);
  const [signedIn, setSignedIn] = useState(false);
  const [menu, setMenu] = useState(false);
  const plansFree = usePlansFree();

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
      <header className="fixed top-0 inset-x-0 z-50 bg-white/85 backdrop-blur-xl border-b border-navy-900/[0.06]">
        <div className="mx-auto max-w-6xl px-5 md:px-6 h-16 md:h-[72px] flex items-center gap-3">
          <Link href="/" aria-label="Promofy">
            <BrandLogo size="sm" />
          </Link>
          <nav className="hidden lg:flex items-center gap-1 mx-auto">
            {nav.map((n) => (
              <a key={n.href} href={n.href} className="px-3.5 py-2 rounded-full text-sm font-medium text-navy-600 hover:text-navy-900 hover:bg-navy-900/[0.04] transition-colors">
                {n.label}
              </a>
            ))}
          </nav>
          <div className="ml-auto lg:ml-0 flex items-center gap-2">
            <LangSwitch className="hidden sm:inline-flex border border-navy-900/10" />
            {signedIn ? (
              <Link href="/dashboard" className="rounded-full bg-primary-500 hover:bg-primary-600 text-white text-sm font-semibold px-4 py-2.5 transition-colors">
                {t("Ir al panel", "Open dashboard")}
              </Link>
            ) : (
              <>
                <Link href="/auth" className="hidden sm:block rounded-full text-navy-700 hover:text-navy-900 text-sm font-semibold px-3 py-2">
                  {t("Entrar", "Sign in")}
                </Link>
                <Link href="/auth?mode=signup" className="rounded-full bg-primary-500 hover:bg-primary-600 text-white text-sm font-semibold px-4 py-2.5 transition-colors">
                  {t("Empieza gratis", "Start free")}
                </Link>
              </>
            )}
            <button
              className="lg:hidden w-10 h-10 rounded-full border border-navy-900/10 text-navy-900 flex items-center justify-center"
              onClick={() => setMenu(!menu)}
              aria-label={menu ? t("Cerrar menú", "Close menu") : t("Abrir menú", "Open menu")}
              aria-expanded={menu}
            >
              {menu ? <X className="w-4 h-4" /> : <Menu className="w-4 h-4" />}
            </button>
          </div>
        </div>
        {menu && (
          <div className="lg:hidden border-t border-navy-900/[0.06] bg-white px-5 pb-5 pt-2">
            {nav.map((n) => (
              <a key={n.href} href={n.href} onClick={() => setMenu(false)} className="block py-3 text-lg font-semibold text-navy-900 border-b border-navy-900/[0.06]">
                {n.label}
              </a>
            ))}
            <div className="flex items-center justify-between pt-4">
              <LangSwitch className="border border-navy-900/10" />
              {!signedIn && <Link href="/auth" className="text-sm font-semibold text-navy-700">{t("Entrar", "Sign in")}</Link>}
            </div>
          </div>
        )}
      </header>

      {/* ---------- Hero: someone walking by gets your offer ---------- */}
      <section className="relative pt-24 md:pt-36 pb-24 md:pb-28">
        <div className="mx-auto max-w-6xl px-5 md:px-6 grid lg:grid-cols-[minmax(0,1fr)_minmax(0,0.9fr)] lg:grid-rows-[1fr_1fr] lg:gap-x-20">
          <div className="max-w-xl lg:col-start-1 lg:row-start-1 lg:self-end">
            <h1 className="text-[44px] leading-[1.02] sm:text-6xl lg:text-[74px] lg:leading-[0.98] font-semibold tracking-[-0.042em] text-navy-900 [text-wrap:balance]">
              {t("Tu oferta, en el celular de quien va pasando.", "Your offer, on the phone of everyone walking by.")}
            </h1>
          </div>
          <div className="mt-8 lg:mt-0 lg:col-start-2 lg:row-start-1 lg:row-span-2 lg:self-center">
            <StreetMoment t={t} />
          </div>
          <div className="max-w-xl mt-20 lg:mt-0 lg:col-start-1 lg:row-start-2 lg:self-start">
            <p className="lg:mt-6 text-[17px] md:text-lg leading-[1.65] text-navy-600 max-w-[33rem]">
              {t(
                "Publica un 2×1 o un descuento y Promofy le avisa a la gente que está a unas cuadras de tu negocio, con foto y todo. Lo canjean en caja con un QR y tú ves cuántos llegaron.",
                "Post a 2-for-1 or a discount and Promofy alerts people a few blocks from your business, photo included. They redeem it at the counter with a QR code and you see how many came in."
              )}
            </p>
            <div className="mt-8 flex flex-wrap gap-3">
              <Link
                href={signedIn ? "/dashboard" : "/auth?mode=signup"}
                className="inline-flex items-center justify-center rounded-full bg-primary-500 hover:bg-primary-600 text-white px-6 py-3.5 font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500 focus-visible:ring-offset-2"
              >
                {signedIn ? t("Ir al panel", "Open dashboard") : t("Publica tu primera oferta", "Post your first offer")}
              </Link>
              <a
                href="#app"
                className="inline-flex items-center justify-center gap-2 rounded-full bg-primary-50 hover:bg-primary-100 text-primary-700 px-6 py-3.5 font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500 focus-visible:ring-offset-2"
              >
                {t("Bajar la app", "Get the app")}
              </a>
            </div>
            <p className="mt-4 text-sm text-navy-600">{t("Gratis para llegar a 2 km. No te pedimos tarjeta.", "Free up to 2 km. No card needed.")}</p>
          </div>
        </div>
      </section>

      {/* ---------- Who it's for ---------- */}
      <section className="mx-auto max-w-6xl px-5 md:px-6">
        <p className="border-y border-navy-900/[0.07] py-6 text-center text-[15px] md:text-base text-navy-600 [text-wrap:balance]">
          {t(
            "Para taquerías, cafés, bares, panaderías, estéticas, gimnasios y tiendas de tu colonia.",
            "For taquerías, cafés, bars, bakeries, salons, gyms and shops in your neighbourhood."
          )}
        </p>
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
              { n: "01", title: t("Crea tu oferta", "Create your offer"), text: t("Elige una plantilla, sube una foto y define el descuento y el horario. Lista en un minuto.", "Pick a template, add a photo, set the discount and hours. Ready in a minute.") },
              { n: "02", title: t("Llega a quien está cerca", "Reach people nearby"), text: t("Cuando alguien entra en tu radio, recibe una notificación con la foto de la oferta y tu logo.", "When someone enters your radius they get a notification with the offer photo and your logo.") },
              { n: "03", title: t("Canjea y mide", "Redeem and measure"), text: t("El cliente muestra su QR, tú lo escaneas y ves visitas, canjes y retorno en tu panel.", "The customer shows a QR, you scan it, and see visits, redemptions and ROI in your dashboard.") },
            ].map((s) => (
              <div key={s.n} className="relative rounded-[28px] bg-ink-50 p-8 hover:bg-primary-50 transition group">
                <span className="block text-sm font-semibold tabular-nums text-primary-600">{s.n}</span>
                <h3 className="mt-4 text-xl">{s.title}</h3>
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
              <h3 className="text-2xl md:text-3xl max-w-md">{t("Notificaciones por cercanía, con foto", "Proximity notifications, with a photo")}</h3>
              <p className="mt-3 text-white/60 max-w-md">{t("Tus clientes ven la foto de la oferta y tu logo directamente en su pantalla. Respetamos límites para no ser molestos.", "Customers see the offer photo and your logo right on their lock screen. Built-in limits keep it friendly, never spammy.")}</p>
              <div className="relative mt-8 max-w-sm rounded-3xl bg-white/10 backdrop-blur border border-white/15 p-3 flex gap-3 items-center">
                <img src={img("1565299624946-b28f40a0ae38", 200)} alt="" className="w-14 h-14 rounded-2xl object-cover" />
                <div className="min-w-0">
                  <p className="text-[12px] text-white/55">Promofy, {t("ahora", "now")}</p>
                  <p className="font-bold text-sm truncate">{t("-30% en Pizzería Roma, a 120 m", "30% off at Pizzeria Roma, 120 m away")}</p>
                  <p className="text-xs text-white/60 truncate">{t("Toca para ver la oferta", "Tap to see the offer")}</p>
                </div>
              </div>
            </div>
            <Feature className="md:col-span-2" title={t("Canje con QR", "QR redemption")} text={t("Cada cliente recibe un código único. Escanéalo con tu móvil o la cámara del panel.", "Every customer gets a unique code. Scan it with your phone or the dashboard camera.")} />
            <Feature className="md:col-span-2" title={t("Analítica en vivo", "Live analytics")} text={t("Vistas, clics, canjes y retorno de inversión por oferta y por día.", "Views, clicks, redemptions and ROI per offer and per day.")} />
            <Feature className="md:col-span-2" title={t("Plantillas listas", "Ready templates")} text={t("2×1, happy hour, descuento de apertura… publica en segundos.", "2-for-1, happy hour, grand-opening discount… publish in seconds.")} />
            <Feature className="md:col-span-2" title={t("Español e inglés", "Spanish & English")} text={t("El panel y la app hablan tu idioma y el de tus clientes.", "The dashboard and app speak your language and your customers'.")} />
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
            <h2 className="text-4xl md:text-5xl tracking-[-0.035em] text-navy-900">{t("Una app que les encanta abrir", "An app people love to open")}</h2>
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
                <li key={x} className="border-l-2 border-primary-500 pl-4 font-medium">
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
                  {tr(p.reach)}
                </span>
                <h3 className="mt-4 text-lg">{tr(p.name)}</h3>
                <p className={"mt-1 text-sm " + (p.popular ? "text-white/60" : "text-ink-500")}>{tr(p.blurb)}</p>
                {plansFree && p.price > 0 ? (
                  <div className="mt-6 flex items-end gap-2">
                    <span className="text-5xl font-semibold tracking-tight">{t("Gratis", "Free")}</span>
                    <span className={"pb-1.5 text-sm line-through whitespace-nowrap " + (p.popular ? "text-white/40" : "text-ink-300")}>
                      ${p.price}{t("/mes", "/month")}
                    </span>
                  </div>
                ) : (
                  <div className="mt-6 flex items-end gap-1">
                    <span className="text-5xl font-semibold tracking-tight">{p.price === 0 ? t("Gratis", "Free") : `$${p.price}`}</span>
                    {p.price > 0 && <span className={"pb-1.5 text-sm " + (p.popular ? "text-white/60" : "text-ink-400")}>USD {t("/mes", "/month")}</span>}
                  </div>
                )}
                <Link
                  href={signedIn ? "/dashboard/subscription" : "/auth?mode=signup"}
                  className={
                    "mt-7 rounded-full py-3 text-center font-semibold transition " +
                    (p.popular ? "bg-primary-500 hover:bg-primary-600 text-white" : "bg-ink-900 hover:bg-ink-700 text-white")
                  }
                >
                  {p.price === 0
                    ? t("Empieza gratis", "Start free")
                    : (plansFree ? t("{plan} gratis", "{plan} for free") : t("Elegir {plan}", "Choose {plan}")).replace("{plan}", tr(p.name))}
                </Link>
                <ul className={"mt-8 border-t divide-y text-sm " + (p.popular ? "border-white/10 divide-white/10" : "border-ink-200/70 divide-ink-200/70")}>
                  {p.features.map((f) => (
                    <li key={f} className="py-2.5">
                      {tr(f)}
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
          <p className="mt-8 text-center text-sm text-ink-400">
            {plansFree
              ? t("Oferta de lanzamiento: todos los planes gratis por tiempo limitado, sin tarjeta.", "Launch offer: every plan free for a limited time, no card needed.")
              : t("Precios en dólares estadounidenses. Pago seguro con Stripe.", "Prices in US dollars. Secure payment with Stripe.")}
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
        <div className="relative mx-auto max-w-6xl rounded-[36px] overflow-hidden text-white">
          <img src="/landing/tianguis.jpg" alt="" className="absolute inset-0 w-full h-full object-cover" loading="lazy" />
          <div className="absolute inset-0 bg-gradient-to-r from-navy-900/90 via-navy-900/65 to-navy-900/10" />
          <div className="relative px-8 md:px-14 py-16 md:py-24 max-w-2xl">
            <h2 className="text-4xl md:text-[56px] md:leading-[1.02] tracking-[-0.04em] [text-wrap:balance]">
              {t("Tu próxima venta está a 100 metros.", "Your next sale is 100 metres away.")}
            </h2>
            <p className="mt-4 text-lg text-white/75 max-w-md">
              {t("Crea tu cuenta gratis y publica tu primera oferta hoy.", "Create a free account and publish your first offer today.")}
            </p>
            <Link
              href={signedIn ? "/dashboard" : "/auth?mode=signup"}
              className="mt-8 inline-flex items-center rounded-full bg-white hover:bg-primary-50 text-navy-900 px-7 py-4 font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-navy-900"
            >
              {signedIn ? t("Ir al panel", "Open dashboard") : t("Publica tu primera oferta", "Post your first offer")}
            </Link>
          </div>
        </div>
      </section>

      {/* ---------- Footer ---------- */}
      <footer className="border-t border-ink-100 bg-ink-50/60">
        <div className="mx-auto max-w-6xl px-6 pt-14 pb-8">
          <div className="grid grid-cols-2 gap-x-6 gap-y-10 md:grid-cols-[1.6fr_1fr_1fr_1fr]">
            <div className="col-span-2 md:col-span-1 max-w-xs">
              <BrandLogo size="sm" />
              <p className="mt-4 text-sm leading-relaxed text-ink-500">
                {t(
                  "Ofertas de los negocios de tu zona, en tu celular cuando estás cerca.",
                  "Deals from businesses around you, on your phone when you're nearby."
                )}
              </p>
            </div>

            <FooterColumn title={t("Producto", "Product")}>
              {nav.map((n) => (
                <a key={n.href} href={n.href} className="hover:text-ink-900">{n.label}</a>
              ))}
            </FooterColumn>

            <FooterColumn title={t("Negocios", "Businesses")}>
              <Link href="/auth" className="hover:text-ink-900">{t("Iniciar sesión", "Sign in")}</Link>
              <Link href="/auth?mode=signup" className="hover:text-ink-900">{t("Crear cuenta", "Create account")}</Link>
              <a href="#precios" className="hover:text-ink-900">{t("Planes", "Plans")}</a>
            </FooterColumn>

            <FooterColumn title={t("Ayuda", "Help")}>
              <Link href="/soporte" className="hover:text-ink-900">{t("Soporte", "Support")}</Link>
              <Link href="/privacidad" className="hover:text-ink-900">{t("Privacidad", "Privacy")}</Link>
              <Link href="/terminos" className="hover:text-ink-900">{t("Términos", "Terms")}</Link>
            </FooterColumn>
          </div>

          <div className="mt-12 pt-6 border-t border-ink-100 text-xs text-ink-400">
            © {new Date().getFullYear()} Promofy. {t("Todos los derechos reservados.", "All rights reserved.")}
          </div>
        </div>
      </footer>
    </div>
  );
}

/* ---------- Pieces ---------- */

function FooterColumn({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div>
      <div className="text-xs font-semibold uppercase tracking-[0.12em] text-ink-900">{title}</div>
      <div className="mt-4 flex flex-col gap-3 text-sm text-ink-500">{children}</div>
    </div>
  );
}

function SectionHead({ title, text }: { eyebrow?: string; title: string; text?: string }) {
  return (
    <div className="text-center max-w-2xl mx-auto">
      <h2 className="text-4xl md:text-5xl tracking-[-0.035em] text-navy-900 [text-wrap:balance]">{title}</h2>
      {text && <p className="mt-4 text-lg text-navy-600 [text-wrap:balance]">{text}</p>}
    </div>
  );
}

function Feature({ title, text, className = "" }: { title: string; text: string; className?: string }) {
  return (
    <div className={"rounded-[28px] bg-ink-50 p-8 hover:bg-primary-50 transition " + className}>
      <h3 className="text-xl">{title}</h3>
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

/** The hero picture: a real street moment, with the push she just got and the reach around her. */
function StreetMoment({ t }: { t: (es: string, en: string) => string }) {
  return (
    <figure className="relative w-full max-w-[480px] lg:max-w-none lg:mx-auto">
      <div className="relative aspect-[5/6] rounded-[32px] overflow-hidden bg-ink-100">
        <img
          src="/landing/calle.jpg"
          srcSet="/landing/calle-600.jpg 600w, /landing/calle.jpg 1000w"
          sizes="(min-width: 1024px) 480px, 92vw"
          alt={t(
            "Una mujer camina por una calle de la Ciudad de México y sonríe al ver una oferta en su celular",
            "A woman walking down a street in Mexico City smiles at an offer on her phone"
          )}
          className="absolute inset-0 w-full h-full object-cover"
          fetchPriority="high"
        />
        {/* Reach rings, centred on her phone */}
        <div aria-hidden className="absolute left-1/2 top-[52%]">
          {[
            ["w-[30vw] max-w-[150px]", "bg-primary-500/20 border-white/90", "0ms"],
            ["w-[58vw] max-w-[290px]", "border-white/60", "120ms"],
            ["w-[88vw] max-w-[440px]", "border-white/35", "240ms"],
          ].map(([size, look, delay]) => (
            <span
              key={size}
              style={{ animationDelay: delay }}
              className={`absolute left-0 top-0 aspect-square rounded-full border-[1.5px] motion-safe:animate-ring-in -translate-x-1/2 -translate-y-1/2 ${size} ${look}`}
            />
          ))}
        </div>
      </div>

      {/* The notification she just got */}
      <div
        style={{ animationDelay: "650ms" }}
        className="absolute left-3 right-3 -bottom-12 sm:left-6 sm:right-auto sm:w-[340px] lg:-left-16 lg:bottom-14 motion-safe:animate-note-in rounded-[22px] bg-white/95 backdrop-blur-xl p-3.5 shadow-[0_24px_60px_-18px_rgba(15,27,61,0.45)] ring-1 ring-navy-900/[0.06]"
      >
        <div className="flex items-center gap-2">
          <LogoMark className="w-5 h-5 rounded-md" />
          <span className="text-[12px] font-semibold text-navy-700">Promofy</span>
          <span className="ml-auto text-[12px] text-navy-600">{t("ahora", "now")}</span>
        </div>
        <div className="mt-2 flex items-start gap-3">
          <div className="min-w-0 flex-1">
            <p className="text-[14px] font-bold text-navy-900 leading-snug">{t("2×1 en lattes en Café Aurora", "2-for-1 lattes at Café Aurora")}</p>
            <p className="mt-0.5 text-[13px] text-navy-600 leading-snug">{t("Estás a 80 m. Válido hoy hasta las 6 pm.", "You're 80 m away. Today until 6 pm.")}</p>
          </div>
          <img src={img("1495474472287-4d71bcdd2085", 160)} alt="" className="w-12 h-12 rounded-xl object-cover shrink-0" />
        </div>
      </div>
    </figure>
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

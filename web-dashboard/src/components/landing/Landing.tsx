"use client";

/* eslint-disable @next/next/no-img-element */
import { useEffect, useState } from "react";
import Link from "next/link";
import { ArrowRight, BarChart3, Check, ChevronDown, Footprints, Gift, Lock, Menu, QrCode, Ticket, X } from "lucide-react";
import { rememberLang } from "@/lib/i18n";
import { es as esText } from "@/lib/i18n-es";
import { fr as frText } from "@/lib/i18n-fr";
import { ar as arText } from "@/lib/i18n-ar";
import { BrandLogo } from "@/components/ui";
import { PLANS } from "@/lib/plans";
import { usePlansFreePublic } from "@/lib/free-plans-public";
import { APK_URL, SIGNIN_URL, SIGNUP_URL } from "@/lib/site";
import { COMPARE_PATH, COMPETITOR_LOGOS } from "@/lib/compare-path";
import { AppShowcase, PhoneShot } from "@/components/AppShowcase";
import { SyncLang } from "@/components/blog/SyncLang";
import { baseLang, FAQ, tx, type LandingLang, type LandingPost } from "./content";
import { HERO_IMAGE } from "./hero";

/**
 * The public landing page. The language comes from the URL (/ or /en/), so
 * each version is a real page Google can index; the server page around it
 * adds the metadata and structured data.
 */
export function Landing({ lang, posts }: { lang: LandingLang; posts: LandingPost[] }) {
  const t = (es: string, en: string) => tx(lang, es, en);
  /** Plan text is English in code; the other languages come from the dashboard dictionaries. */
  const tl = (en: string) => (lang === "en" ? en : (PLAN_TEXT[lang][en] ?? en));
  const base = baseLang(lang);
  /** French and Arabic nav labels are longer: the full nav needs a wider screen. */
  const long = lang === "fr" || lang === "ar";
  const [menu, setMenu] = useState(false);
  const plansFree = usePlansFreePublic();

  // A Supabase email link that falls back to the home page (session in the
  // #fragment) is passed on to the dashboard's sign-in, which finishes it.
  useEffect(() => {
    const h = window.location.hash;
    if (!/access_token=|error_description=/.test(h)) return;
    const to = /type=recovery/.test(h) ? `${SIGNIN_URL}/nueva-contrasena` : SIGNIN_URL;
    window.location.replace(to + h);
  }, []);
  const home = HOME[lang];

  const nav = [
    { href: "#como-funciona", label: t("Cómo funciona", "How it works") },
    { href: "#funciones", label: t("Funciones", "Features") },
    { href: "#panel", label: t("Panel", "Dashboard") },
    { href: "#app", label: t("La app", "The app") },
    { href: "#precios", label: t("Precios", "Pricing") },
    { href: "#faq", label: t("Preguntas", "FAQ") },
    { href: base === "es" ? "/blog/" : "/en/blog/", label: "Blog" },
    { href: COMPARE_PATH[base], label: t("Comparar", "Compare") },
  ];
  /** The header keeps only the main sections; the footer lists them all. */
  const mainNav = nav.filter((n) => ["#como-funciona", "#funciones", "#precios", "#faq"].includes(n.href));

  return (
    <div lang={lang} dir={lang === "ar" ? "rtl" : "ltr"} className="bg-white text-black overflow-x-hidden selection:bg-neutral-200">
      <SyncLang lang={lang} />
      {/* ---------- Nav ---------- */}
      <header className="fixed top-0 inset-x-0 z-50 bg-white/85 backdrop-blur-xl border-b border-black/[0.06]">
        <div className="mx-auto max-w-6xl px-5 md:px-6 h-16 md:h-[72px] flex items-center gap-3">
          <Link href={home} aria-label="Promofy">
            <BrandLogo size="sm" mono />
          </Link>
          <nav className={(long ? "hidden xl:flex" : "hidden lg:flex") + " items-center mx-auto"}>
            {mainNav.map((n) => (
              <a key={n.href} href={n.href} className="px-3 py-2 rounded-full text-sm font-medium text-neutral-600 hover:text-black hover:bg-black/[0.04] transition-colors whitespace-nowrap">
                {n.label}
              </a>
            ))}
          </nav>
          <div className={(long ? "ms-auto xl:ms-0" : "ms-auto lg:ms-0") + " flex items-center gap-2"}>
            <LangLinks lang={lang} className="hidden sm:inline-flex" />
            <a href={SIGNIN_URL} className="hidden sm:block rounded-full text-neutral-700 hover:text-black text-sm font-semibold px-3 py-2">
              {t("Entrar", "Sign in")}
            </a>
            <a href={SIGNUP_URL} className="whitespace-nowrap rounded-full bg-black hover:bg-neutral-800 text-white text-sm font-semibold px-4 py-2.5 transition-colors">
              {t("Empieza gratis", "Start free")}
            </a>
            <button
              className={(long ? "xl:hidden" : "lg:hidden") + " w-10 h-10 rounded-full border border-black/10 text-black flex items-center justify-center"}
              onClick={() => setMenu(!menu)}
              aria-label={menu ? t("Cerrar menú", "Close menu") : t("Abrir menú", "Open menu")}
              aria-expanded={menu}
            >
              {menu ? <X className="w-4 h-4" /> : <Menu className="w-4 h-4" />}
            </button>
          </div>
        </div>
        {menu && (
          <div className={(long ? "xl:hidden" : "lg:hidden") + " border-t border-black/[0.06] bg-white px-5 pb-5 pt-2"}>
            {nav.map((n) => (
              <a key={n.href} href={n.href} onClick={() => setMenu(false)} className="block py-3 text-lg font-semibold text-black border-b border-black/[0.06]">
                {n.label}
              </a>
            ))}
            <div className="flex items-center justify-between pt-4">
              <LangLinks lang={lang} />
              <a href={SIGNIN_URL} className="text-sm font-semibold text-neutral-700">{t("Entrar", "Sign in")}</a>
            </div>
          </div>
        )}
      </header>

      {/* ---------- Hero: someone walking by gets your offer ---------- */}
      <section className="relative pt-24 md:pt-36 pb-24 md:pb-28">
        <div className="mx-auto max-w-6xl px-5 md:px-6 grid lg:grid-cols-[minmax(0,1fr)_minmax(0,0.9fr)] lg:grid-rows-[1fr_1fr] lg:gap-x-20">
          <div className="max-w-xl lg:col-start-1 lg:row-start-1 lg:self-end">
            <p className="mb-5 text-sm font-semibold text-neutral-500">
              {t("Promociones y cupones para negocios locales", "Promotions and coupons for local businesses")}
            </p>
            <h1 className="text-[44px] leading-[1.02] sm:text-6xl lg:text-[74px] lg:leading-[0.98] font-semibold tracking-[-0.042em] text-black [text-wrap:balance]">
              {t("Tu oferta, en el celular de quien va pasando.", "Your offer, on the phone of everyone walking by.")}
            </h1>
          </div>
          <div className="mt-8 lg:mt-0 lg:col-start-2 lg:row-start-1 lg:row-span-2 lg:self-center">
            <StreetMoment t={t} />
          </div>
          <div className="max-w-xl mt-20 lg:mt-0 lg:col-start-1 lg:row-start-2 lg:self-start">
            <p className="lg:mt-6 text-[17px] md:text-lg leading-[1.65] text-neutral-600 max-w-[33rem]">
              {t(
                "Publica un 2×1 o un descuento y Promofy le avisa a la gente que está a unas cuadras de tu negocio, con foto y todo. Lo canjean en caja con un QR y tú ves cuántos llegaron.",
                "Post a 2-for-1 or a discount and Promofy alerts people a few blocks from your business, photo included. They redeem it at the counter with a QR code and you see how many came in."
              )}
            </p>
            <div className="mt-8 flex flex-wrap gap-3">
              <a
                href={SIGNUP_URL}
                className="inline-flex items-center justify-center rounded-full bg-black hover:bg-neutral-800 text-white px-6 py-3.5 font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-black focus-visible:ring-offset-2"
              >
                {t("Publica tu primera oferta", "Post your first offer")}
              </a>
              <a
                href="#app"
                className="inline-flex items-center justify-center gap-2 rounded-full bg-neutral-100 hover:bg-neutral-200 text-black px-6 py-3.5 font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-black focus-visible:ring-offset-2"
              >
                {t("Bajar la app", "Get the app")}
              </a>
            </div>
            <p className="mt-4 text-sm text-neutral-500">{t("Gratis para llegar a 2 km. No te pedimos tarjeta.", "Free up to 2 km. No card needed.")}</p>
          </div>
        </div>
      </section>

      {/* ---------- Who it's for ---------- */}
      <section className="mx-auto max-w-6xl px-5 md:px-6">
        <p className="border-y border-black/[0.07] py-6 text-center text-[15px] md:text-base text-neutral-600 [text-wrap:balance]">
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
              <div key={s.n} className="relative rounded-[28px] bg-neutral-100 p-8 hover:bg-neutral-200/70 transition group">
                <span className="inline-flex w-9 h-9 items-center justify-center rounded-full bg-black text-white text-sm font-semibold tabular-nums">{s.n}</span>
                <h3 className="mt-4 text-xl">{s.title}</h3>
                <p className="mt-2 text-neutral-600 leading-relaxed">{s.text}</p>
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
            <div className="md:col-span-4 rounded-[28px] bg-black text-white p-8 md:p-10 relative overflow-hidden min-h-[320px]">
              <h3 className="text-2xl md:text-3xl max-w-md">{t("Notificaciones por cercanía, con foto", "Proximity notifications, with a photo")}</h3>
              <p className="mt-3 text-white/60 max-w-md">{t("Tus clientes ven la foto de la oferta y tu logo directamente en su pantalla. Respetamos límites para no ser molestos.", "Customers see the offer photo and your logo right on their lock screen. Built-in limits keep it friendly, never spammy.")}</p>
              <div className="relative mt-8 max-w-sm rounded-3xl bg-white/10 backdrop-blur border border-white/15 p-3 flex gap-3 items-center">
                <img src="/landing/notif-pizza.webp" width={112} height={112} loading="lazy" alt="" className="w-14 h-14 rounded-2xl object-cover" />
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
            <StampCardFeature t={t} />
            <div className="md:col-span-2 rounded-[28px] bg-neutral-100 p-8 hover:bg-neutral-200/70 transition flex flex-col">
              <h3 className="text-xl">{t("Completa tu plan", "Complete the plan")}</h3>
              <p className="mt-2 text-neutral-600 leading-relaxed">
                {t(
                  "Tus vecinos te mandan clientes: a quien saca un cupón en el café de al lado, la app le sugiere tu pan dulce a unos pasos.",
                  "Your neighbors send you customers: whoever grabs a coupon at the café next door sees your pastry a few steps away."
                )}
              </p>
              <div className="mt-auto pt-6">
                <div className="rounded-2xl bg-white border border-neutral-200 p-3 flex items-center gap-3">
                  <img src="/landing/notif-concha.webp" width={96} height={96} loading="lazy" alt="" className="w-11 h-11 rounded-xl object-cover" />
                  <div className="min-w-0">
                    <p className="text-[11px] font-bold uppercase tracking-wide text-neutral-500">{t("Completa tu plan", "Complete the plan")}</p>
                    <p className="text-sm font-semibold truncate">{t("Concha gratis con tu café", "Free concha with your coffee")}</p>
                    <p className="text-xs text-neutral-500 flex items-center gap-1">
                      <Footprints className="w-3.5 h-3.5" aria-hidden /> {t("150 m · 2 min a pie", "150 m · 2 min walk")}
                    </p>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* ---------- The business dashboard ---------- */}
      <DashboardShowcase t={t} href={SIGNUP_URL} />

      {/* ---------- The app ---------- */}
      <section id="app" className="scroll-mt-24 py-24 md:py-28 bg-neutral-100">
        <div className="mx-auto max-w-6xl px-6 grid lg:grid-cols-2 gap-14 items-center">
          <div className="order-2 lg:order-1 flex justify-center">
            <PhoneShot
              src="/landing/app-home.webp"
              alt={t("Pantalla de inicio de la app de Promofy con ofertas cerca", "Promofy app home screen with deals nearby")}
              className="w-[290px]"
            />
          </div>
          <div className="order-1 lg:order-2">
            <h2 className="text-4xl md:text-5xl tracking-[-0.035em] text-black">{t("Una app que les encanta abrir", "An app people love to open")}</h2>
            <p className="mt-5 text-lg text-neutral-600 leading-relaxed">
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
                t("Tarjeta de sellos con premios por volver", "Stamp cards that reward coming back"),
              ].map((x) => (
                <li key={x} className="border-l-2 border-black pl-4 font-medium">
                  {x}
                </li>
              ))}
            </ul>
            <div className="mt-9 flex flex-wrap gap-3">
              <a href={APK_URL} className="inline-flex items-center gap-3 rounded-2xl bg-black hover:bg-neutral-800 text-white px-5 py-3 transition">
                <AndroidIcon />
                <span className="text-left leading-tight">
                  <span className="block text-[11px] text-white/60">{t("Descarga para", "Download for")}</span>
                  <span className="block font-bold">Android</span>
                </span>
              </a>
              <span className="inline-flex items-center gap-3 rounded-2xl bg-white border border-neutral-200 text-black px-5 py-3">
                <AppleIcon />
                <span className="text-left leading-tight">
                  <span className="block text-[11px] text-neutral-500">{t("Muy pronto en", "Coming soon to")}</span>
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
                  (p.popular ? "bg-black text-white shadow-2xl shadow-black/25 md:-translate-y-3" : "bg-neutral-100")
                }
              >
                {p.popular && (
                  <span className="absolute -top-3 left-8 rounded-full bg-white px-3 py-1 text-xs font-semibold text-black ring-1 ring-black/10 shadow-sm">
                    {t("Más popular", "Most popular")}
                  </span>
                )}
                <span className={"inline-flex self-start items-center gap-1.5 rounded-full px-3 py-1 text-xs font-bold " + (p.popular ? "bg-white/10 text-white/80" : "bg-white text-black")}>
                  {tl(p.reach)}
                </span>
                <h3 className="mt-4 text-lg">{tl(p.name)}</h3>
                <p className={"mt-1 text-sm " + (p.popular ? "text-white/60" : "text-neutral-600")}>{tl(p.blurb)}</p>
                {plansFree && p.price > 0 ? (
                  <div className="mt-6 flex items-end gap-2">
                    <span className="text-5xl font-semibold tracking-tight">{t("Gratis", "Free")}</span>
                    <span className={"pb-1.5 text-sm line-through whitespace-nowrap " + (p.popular ? "text-white/60" : "text-neutral-600")}>
                      ${p.price}{t("/mes", "/month")}
                    </span>
                  </div>
                ) : (
                  <div className="mt-6 flex items-end gap-1">
                    <span className="text-5xl font-semibold tracking-tight">{p.price === 0 ? t("Gratis", "Free") : `$${p.price}`}</span>
                    {p.price > 0 && <span className={"pb-1.5 text-sm " + (p.popular ? "text-white/60" : "text-neutral-600")}>USD {t("/mes", "/month")}</span>}
                  </div>
                )}
                <a
                  href={SIGNUP_URL}
                  className={
                    "mt-7 rounded-full py-3 text-center font-semibold transition " +
                    (p.popular ? "bg-white hover:bg-neutral-200 text-black" : "bg-black hover:bg-neutral-800 text-white")
                  }
                >
                  {p.price === 0
                    ? t("Empieza gratis", "Start free")
                    : (plansFree ? t("{plan} gratis", "{plan} for free") : t("Elegir {plan}", "Choose {plan}")).replace("{plan}", tl(p.name))}
                </a>
                <ul className={"mt-8 border-t divide-y text-sm " + (p.popular ? "border-white/10 divide-white/10" : "border-black/[0.08] divide-black/[0.08]")}>
                  {p.features.map((f) => (
                    <li key={f} className="py-2.5">
                      {tl(f)}
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
          <p className="mt-8 text-center text-sm text-neutral-500">
            {plansFree
              ? t("Oferta de lanzamiento: todos los planes gratis por tiempo limitado, sin tarjeta.", "Launch offer: every plan free for a limited time, no card needed.")
              : t("Precios en dólares estadounidenses. Pago seguro con Stripe.", "Prices in US dollars. Secure payment with Stripe.")}
          </p>
        </div>
      </section>

      {/* ---------- vs delivery apps ---------- */}
      <CompareTeaser t={t} lang={lang} />

      {/* ---------- FAQ ---------- */}
      <section id="faq" className="scroll-mt-24 pb-24 md:pb-28">
        <div className="mx-auto max-w-3xl px-6">
          <SectionHead eyebrow={t("Preguntas", "FAQ")} title={t("Preguntas frecuentes", "Frequently asked questions")} />
          <div className="mt-12 space-y-3">
            {FAQ.map((f) => [tx(lang, f.q.es, f.q.en), tx(lang, f.a.es, f.a.en)]).map(([q, a]) => (
              <details key={q} className="group rounded-3xl bg-neutral-100 open:bg-neutral-200/60 transition">
                <summary className="flex items-center justify-between gap-4 cursor-pointer list-none px-6 py-5 font-bold">
                  {q}
                  <ChevronDown className="w-5 h-5 shrink-0 text-neutral-500 group-open:rotate-180 transition" />
                </summary>
                <p className="px-6 pb-6 -mt-1 text-neutral-600 leading-relaxed">{a}</p>
              </details>
            ))}
          </div>
        </div>
      </section>

      {/* ---------- From the blog ---------- */}
      {posts.length > 0 && <FromTheBlog t={t} lang={lang} posts={posts} />}

      {/* ---------- Final CTA ---------- */}
      <section className="px-4 pb-6">
        <div className="relative mx-auto max-w-6xl rounded-[36px] overflow-hidden text-white">
          <img
            src="/landing/tianguis-1400.webp"
            srcSet="/landing/tianguis-800.webp 800w, /landing/tianguis-1400.webp 1400w"
            sizes="(min-width: 1152px) 1152px, 100vw"
            alt=""
            className="absolute inset-0 w-full h-full object-cover"
            loading="lazy"
            decoding="async"
          />
          <div className="absolute inset-0 bg-gradient-to-r from-black/90 via-black/65 to-black/10" />
          <div className="relative px-8 md:px-14 py-16 md:py-24 max-w-2xl">
            <h2 className="text-4xl md:text-[56px] md:leading-[1.02] tracking-[-0.04em] [text-wrap:balance]">
              {t("Tu próxima venta está a 100 metros.", "Your next sale is 100 metres away.")}
            </h2>
            <p className="mt-4 text-lg text-white/75 max-w-md">
              {t("Crea tu cuenta gratis y publica tu primera oferta hoy.", "Create a free account and publish your first offer today.")}
            </p>
            <a
              href={SIGNUP_URL}
              className="mt-8 inline-flex items-center rounded-full bg-white hover:bg-neutral-200 text-black px-7 py-4 font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-black"
            >
              {t("Publica tu primera oferta", "Post your first offer")}
            </a>
          </div>
        </div>
      </section>

      {/* ---------- Footer ---------- */}
      <footer className="border-t border-neutral-200 bg-neutral-50">
        <div className="mx-auto max-w-6xl px-6 pt-14 pb-8">
          <div className="grid grid-cols-2 gap-x-6 gap-y-10 md:grid-cols-[1.6fr_1fr_1fr_1fr]">
            <div className="col-span-2 md:col-span-1 max-w-xs">
              <BrandLogo size="sm" mono />
              <p className="mt-4 text-sm leading-relaxed text-neutral-600">
                {t(
                  "Ofertas de los negocios de tu zona, en tu celular cuando estás cerca.",
                  "Deals from businesses around you, on your phone when you're nearby."
                )}
              </p>
            </div>

            <FooterColumn title={t("Producto", "Product")}>
              {nav.map((n) => (
                <a key={n.href} href={n.href} className="hover:text-black">{n.label}</a>
              ))}
            </FooterColumn>

            <FooterColumn title={t("Negocios", "Businesses")}>
              <a href={SIGNIN_URL} className="hover:text-black">{t("Iniciar sesión", "Sign in")}</a>
              <a href={SIGNUP_URL} className="hover:text-black">{t("Crear cuenta", "Create account")}</a>
              <a href="#precios" className="hover:text-black">{t("Planes", "Plans")}</a>
            </FooterColumn>

            <FooterColumn title={t("Ayuda", "Help")}>
              <Link href="/soporte/" className="hover:text-black">{t("Soporte", "Support")}</Link>
              <Link href="/privacidad/" className="hover:text-black">{t("Privacidad", "Privacy")}</Link>
              <Link href="/terminos/" className="hover:text-black">{t("Términos", "Terms")}</Link>
              <Link href="/eliminar-cuenta/" className="hover:text-black">{t("Eliminar cuenta", "Delete account")}</Link>
            </FooterColumn>
          </div>

          <div className="mt-12 pt-6 border-t border-neutral-200 flex flex-col gap-2 text-xs text-neutral-500 sm:flex-row sm:justify-between">
            <p>
              © {new Date().getFullYear()} Promofy. {t("Todos los derechos reservados.", "All rights reserved.")}
            </p>
            <p>
              {t("Creado por", "Made by")}{" "}
              <a href={AUTHOR_URL[lang]} className="underline underline-offset-2 hover:text-black">
                Youssef El Karmi
              </a>
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}

/* ---------- Pieces ---------- */

/** The maker's own site, in the reader's language (it has no Arabic version). */
const AUTHOR_URL: Record<LandingLang, string> = {
  es: "https://youssefelkarmi.tech/es",
  en: "https://youssefelkarmi.tech/en",
  fr: "https://youssefelkarmi.tech/fr",
  ar: "https://youssefelkarmi.tech/en",
};

function FooterColumn({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div>
      <div className="text-xs font-semibold uppercase tracking-[0.12em] text-black">{title}</div>
      <div className="mt-4 flex flex-col gap-3 text-sm text-neutral-600">{children}</div>
    </div>
  );
}

function SectionHead({ title, text }: { eyebrow?: string; title: string; text?: string }) {
  return (
    <div className="text-center max-w-2xl mx-auto">
      <h2 className="text-4xl md:text-5xl tracking-[-0.035em] text-black [text-wrap:balance]">{title}</h2>
      {text && <p className="mt-4 text-lg text-neutral-600 [text-wrap:balance]">{text}</p>}
    </div>
  );
}

/** Bento card: the stamp card, as customers see it in the app. */
function StampCardFeature({ t }: { t: T }) {
  const stamps = 8;
  const have = 5;
  return (
    <div className="md:col-span-4 rounded-[28px] bg-neutral-100 p-8 md:p-10 grid sm:grid-cols-2 gap-8 items-center">
      <div>
        <h3 className="text-2xl md:text-3xl">{t("Tarjeta de sellos, sin papel", "Stamp cards, no paper")}</h3>
        <p className="mt-3 text-neutral-600 leading-relaxed">
          {t(
            "Cada visita suma un sello: al canjear un cupón o al escanear el QR del cliente. Al llenarla, gana el premio que tú eliges. Incluida en todos los planes.",
            "Every visit adds a stamp: when a coupon is redeemed or you scan the customer's QR. A full card wins the reward you choose. Included in every plan."
          )}
        </p>
      </div>
      <div className="rounded-3xl bg-black text-white p-5 shadow-xl shadow-black/10" aria-hidden>
        <div className="flex items-center gap-3">
          <span className="w-10 h-10 rounded-xl bg-white text-black grid place-items-center font-bold">CA</span>
          <div className="min-w-0 flex-1">
            <p className="font-bold leading-tight">Café Aurora</p>
            <p className="text-xs text-white/55">{t("Tarjeta de sellos", "Stamp card")}</p>
          </div>
          <span className="font-bold">
            {have}/{stamps}
          </span>
        </div>
        <div className="mt-5 grid grid-cols-4 gap-2.5">
          {Array.from({ length: stamps }, (_, i) => (
            <span
              key={i}
              className={
                "aspect-square rounded-full grid place-items-center " +
                (i < have ? "bg-white text-black" : "border-2 border-white/25 text-white/80")
              }
            >
              {i === stamps - 1 ? <Gift className="w-1/2 h-1/2" /> : i < have ? <Check className="w-1/2 h-1/2" strokeWidth={3} /> : null}
            </span>
          ))}
        </div>
        <p className="mt-4 rounded-xl bg-white/10 px-3 py-2 text-[13px]">
          <span className="text-white/60">{t("Te faltan 3 sellos: ", "3 stamps to go: ")}</span>
          <b>{t("un café gratis", "a free coffee")}</b>
        </p>
      </div>
    </div>
  );
}

function Feature({ title, text, className = "" }: { title: string; text: string; className?: string }) {
  return (
    <div className={"rounded-[28px] bg-neutral-100 p-8 hover:bg-neutral-200/70 transition " + className}>
      <h3 className="text-xl">{title}</h3>
      <p className="mt-2 text-neutral-600 leading-relaxed">{text}</p>
    </div>
  );
}

type T = (es: string, en: string) => string;

/** The business dashboard: a dark band with real screens of the panel. */
function DashboardShowcase({ t, href }: { t: T; href: string }) {
  const parts = [
    {
      icon: Ticket,
      src: "/landing/dash-promotions.webp",
      title: t("Tus promociones", "Your promotions"),
      text: t("Créalas, prográmalas o páusalas, y mira cuántos cupones van usados de cada una.", "Create, schedule or pause them, and see how many coupons of each have been used."),
      alt: t("Página de promociones del panel con tarjetas de cada oferta", "Dashboard promotions page with a card for each offer"),
    },
    {
      icon: BarChart3,
      src: "/landing/dash-analytics.webp",
      title: t("Estadísticas", "Analytics"),
      text: t("Alcance, aperturas, canjes y visitas en tienda, día por día.", "Reach, opens, claims and in-store visits, day by day."),
      alt: t("Estadísticas del panel con alcance, aperturas y una gráfica de 30 días", "Dashboard analytics with reach, opens and a 30-day chart"),
    },
    {
      icon: QrCode,
      src: "/landing/dash-redeem.webp",
      title: t("Validar códigos", "Validate codes"),
      text: t("Escanea el QR del cliente con la cámara o escribe su código de 8 caracteres.", "Scan the customer's QR with the camera or type their 8-character code."),
      alt: t("Pantalla para validar códigos con la lista de códigos recientes", "Code validation screen with the list of recent codes"),
    },
  ];
  return (
    <section id="panel" className="scroll-mt-16 md:scroll-mt-[72px] bg-black text-white py-24 md:py-32 overflow-hidden">
      <div className="mx-auto max-w-6xl px-6">
        <div className="flex flex-col lg:flex-row lg:items-end gap-8 lg:gap-16">
          <div className="max-w-2xl">
            <p className="text-sm font-semibold text-white/50">{t("Panel para negocios", "Business dashboard")}</p>
            <h2 className="mt-3 text-4xl md:text-[56px] md:leading-[1.02] tracking-[-0.04em] [text-wrap:balance]">
              {t("Todo tu negocio, en un solo panel.", "Your whole business, in one dashboard.")}
            </h2>
            <p className="mt-5 text-lg text-white/60 max-w-xl">
              {t(
                "Crea promociones, mira quién las abre y valida cupones desde la computadora o el celular. Sin instalar nada.",
                "Create promotions, see who opens them and validate coupons from your computer or phone. Nothing to install."
              )}
            </p>
          </div>
          <a
            href={href}
            className="lg:ml-auto shrink-0 self-start lg:self-end inline-flex items-center rounded-full bg-white hover:bg-neutral-200 text-black px-6 py-3.5 font-semibold transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-black"
          >
            {t("Crea tu panel gratis", "Create your free dashboard")}
          </a>
        </div>

        {/* The home screen of the panel, in a browser window */}
        <div className="relative mt-14 md:mt-16">
          <div aria-hidden className="absolute left-1/2 -translate-x-1/2 -top-40 w-[110%] h-[28rem] bg-[radial-gradient(closest-side,rgba(255,255,255,0.12),transparent)]" />
          <div className="relative rounded-[18px] md:rounded-[26px] bg-neutral-900 p-1.5 md:p-2 ring-1 ring-white/10 shadow-[0_50px_120px_-30px_rgba(0,0,0,0.9)]">
            <div className="flex items-center gap-2 px-2.5 md:px-3 pt-1 md:pt-1.5 pb-2 md:pb-3">
              <span className="flex gap-1.5 w-[42px]" aria-hidden>
                {[0, 1, 2].map((k) => (
                  <span key={k} className="w-2.5 h-2.5 rounded-full bg-white/20" />
                ))}
              </span>
              <span className="mx-auto inline-flex items-center gap-1.5 rounded-full bg-white/[0.07] px-4 py-1 text-[11px] md:text-xs text-white/50">
                <Lock className="w-3 h-3" aria-hidden />
                {t("Panel de Promofy", "Promofy dashboard")}
              </span>
              <span className="w-[42px]" aria-hidden />
            </div>
            <img
              src="/landing/dash-overview.webp"
              width={1680}
              height={1050}
              loading="lazy"
              alt={t(
                "Inicio del panel: notificaciones, resumen de actividad, calendario y códigos de hoy",
                "Dashboard home: notifications, activity summary, calendar and today's codes"
              )}
              className="block w-full h-auto rounded-[12px] md:rounded-[18px]"
            />
          </div>
        </div>

        <div className="mt-5 grid md:grid-cols-3 gap-5">
          {parts.map((p) => (
            <figure key={p.src} className="rounded-[24px] bg-white/[0.06] ring-1 ring-white/10 p-2 pb-6 transition-colors hover:bg-white/[0.09]">
              <div className="rounded-[18px] overflow-hidden bg-neutral-100">
                <img src={p.src} width={1200} height={760} loading="lazy" alt={p.alt} className="block w-full h-auto" />
              </div>
              <figcaption className="px-4 mt-5">
                <p className="flex items-center gap-2 text-lg font-semibold">
                  <p.icon className="w-[18px] h-[18px]" aria-hidden />
                  {p.title}
                </p>
                <p className="mt-1.5 text-[15px] text-white/55 leading-relaxed">{p.text}</p>
              </figcaption>
            </figure>
          ))}
        </div>

        <ul className="mt-10 flex flex-wrap justify-center gap-2.5 text-sm text-white/70">
          {[
            t("Calendario de promociones", "Promotion calendar"),
            t("Menú y precios", "Menu and prices"),
            t("Varias sucursales", "Several locations"),
            t("Exporta a CSV", "CSV export"),
          ].map((x) => (
            <li key={x} className="rounded-full border border-white/15 px-4 py-2">
              {x}
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}

/** The hero picture: a real street moment, with the push she just got and the reach around her. */
function StreetMoment({ t }: { t: (es: string, en: string) => string }) {
  return (
    <figure className="relative w-full max-w-[480px] lg:max-w-none lg:mx-auto">
      <div className="relative aspect-[5/6] rounded-[32px] overflow-hidden bg-neutral-200">
        <img
          src={HERO_IMAGE.src}
          srcSet={HERO_IMAGE.srcSet}
          sizes={HERO_IMAGE.sizes}
          width={1000}
          height={1200}
          alt={t(
            "Una mujer camina por una calle de la Ciudad de México y sonríe al ver una oferta en su celular",
            "A woman walking down a street in Mexico City smiles at an offer on her phone"
          )}
          className="absolute inset-0 w-full h-full object-cover origin-[50%_52%] motion-safe:animate-ken-burns"
          fetchPriority="high"
        />
        {/* Reach rings, centred on her phone */}
        <div aria-hidden className="absolute left-1/2 top-[52%]">
          {[
            ["w-[30vw] max-w-[150px]", "bg-white/15 border-white/90", "0ms"],
            ["w-[58vw] max-w-[290px]", "border-white/60", "120ms"],
            ["w-[88vw] max-w-[440px]", "border-white/35", "240ms"],
          ].map(([size, look, delay]) => (
            <span
              key={size}
              style={{ animationDelay: delay }}
              className={`absolute left-0 top-0 aspect-square rounded-full border-[1.5px] motion-safe:animate-ring-in -translate-x-1/2 -translate-y-1/2 ${size} ${look}`}
            />
          ))}
          {/* Waves leaving the phone, in step with each new notification */}
          {["100ms", "500ms"].map((delay) => (
            <span
              key={delay}
              style={{ animationDelay: delay }}
              className="absolute left-0 top-0 aspect-square w-[88vw] max-w-[440px] rounded-full border-2 border-white bg-white/[0.06] opacity-0 motion-safe:animate-radar motion-reduce:hidden"
            />
          ))}
        </div>
      </div>

      {/* The notifications she gets as she walks: they take turns */}
      <div className="absolute left-3 right-3 -bottom-12 sm:left-6 sm:right-auto sm:w-[340px] lg:-left-16 lg:bottom-14 motion-safe:animate-float">
        <div className="grid">
          {HERO_NOTES.map((n, i) => (
            <div
              key={n.img}
              aria-hidden={i > 0 || undefined}
              style={{ animationDelay: `${650 + i * 4000}ms` }}
              className={`[grid-area:1/1] self-start rounded-[22px] bg-white/95 backdrop-blur-xl p-3.5 shadow-[0_24px_60px_-18px_rgba(0,0,0,0.45)] ring-1 ring-black/[0.06] motion-safe:animate-note-cycle ${
                i > 0 ? "motion-reduce:hidden" : ""
              }`}
            >
              <div className="flex items-center gap-2">
                <span className="w-5 h-5 rounded-md bg-black flex items-center justify-center">
                  <img src="/brand/promofy-symbol-white-64.png" width={64} height={64} alt="" className="w-3.5 h-3.5 object-contain" />
                </span>
                <span className="text-[12px] font-semibold text-neutral-700">Promofy</span>
                <span className="ml-auto text-[12px] text-neutral-500">{t("ahora", "now")}</span>
              </div>
              <div className="mt-2 flex items-start gap-3">
                <div className="min-w-0 flex-1">
                  <p className="text-[14px] font-bold text-black leading-snug">{t(n.title[0], n.title[1])}</p>
                  <p className="mt-0.5 text-[13px] text-neutral-600 leading-snug">{t(n.text[0], n.text[1])}</p>
                </div>
                <img src={n.img} width={144} height={144} alt="" loading={i > 0 ? "lazy" : undefined} className="w-12 h-12 rounded-xl object-cover shrink-0" />
              </div>
            </div>
          ))}
        </div>
      </div>
    </figure>
  );
}

const HOME: Record<LandingLang, string> = { es: "/", en: "/en/", fr: "/fr/", ar: "/ar/" };
const PLAN_TEXT: Record<Exclude<LandingLang, "en">, Record<string, string>> = { es: esText, fr: frText, ar: arText };

/** Demo deals from made-up places, shown one after another on the hero. */
const HERO_NOTES: { title: [string, string]; text: [string, string]; img: string }[] = [
  {
    title: ["2×1 en lattes en Café Aurora", "2-for-1 lattes at Café Aurora"],
    text: ["Estás a 80 m. Válido hoy hasta las 6 pm.", "You're 80 m away. Today until 6 pm."],
    img: "/landing/notif-latte.webp",
  },
  {
    title: ["Pizza + chela por $149", "Pizza + beer for $149"],
    text: ["Cervecería Norte, a 2 cuadras de ti.", "Cervecería Norte, 2 blocks from you."],
    img: "/landing/notif-pizza.webp",
  },
  {
    title: ["Concha gratis con tu café", "Free concha with your coffee"],
    text: ["Pastelería Dulce Miel, a 150 m de ti.", "Pastelería Dulce Miel, 150 m from you."],
    img: "/landing/notif-concha.webp",
  },
];

/** ES | EN as real links between the two versions of the page (crawlable, unlike a toggle). */
function LangLinks({ lang, className = "" }: { lang: LandingLang; className?: string }) {
  const items: { l: LandingLang; href: string; label: string }[] = [
    { l: "es", href: "/", label: "Español" },
    { l: "en", href: "/en/", label: "English" },
    { l: "fr", href: "/fr/", label: "Français" },
    { l: "ar", href: "/ar/", label: "العربية" },
  ];
  return (
    <div className={`inline-flex items-center rounded-full border border-black/10 bg-white p-1 text-xs font-bold ${className}`}>
      {items.map((x) => (
        <a
          key={x.l}
          href={x.href}
          hrefLang={x.l}
          lang={x.l}
          aria-label={x.label}
          aria-current={x.l === lang ? "page" : undefined}
          onClick={() => rememberLang(x.l)}
          className={`rounded-full px-3 py-1.5 transition ${x.l === lang ? "bg-black text-white" : "text-neutral-500 hover:text-black"}`}
        >
          {x.l.toUpperCase()}
        </a>
      ))}
    </div>
  );
}

/** Three guides from the blog: useful for visitors, and links Google follows into the blog. */
function CompareTeaser({ t, lang }: { t: T; lang: LandingLang }) {
  const bars = [
    { name: "Rappi · Uber Eats · DiDi Food", keep: 130, label: t("hasta 30 % + IVA de comisión", "up to 30% + VAT in fees"), dark: false },
    { name: "Promofy", keep: 200, label: t("0 % de comisión", "0% commission"), dark: true },
  ];
  return (
    <section id="comparativa" className="scroll-mt-24 px-4 pb-24 md:pb-28">
      <div className="mx-auto max-w-6xl rounded-[2rem] bg-neutral-100 p-7 md:p-14">
        <div className="grid gap-10 lg:grid-cols-[1.05fr_1fr] lg:items-center lg:gap-16">
          <div>
            <p className="text-sm font-semibold text-neutral-500">{t("Promofy vs Rappi, Uber Eats y DiDi Food", "Promofy vs Rappi, Uber Eats and DiDi Food")}</p>
            <h2 className="mt-3 text-4xl md:text-5xl tracking-[-0.035em] text-black [text-wrap:balance]">
              {t("Las apps de delivery se quedan con hasta 30 % de cada pedido.", "Delivery apps keep up to 30% of every order.")}
            </h2>
            <p className="mt-5 text-lg leading-relaxed text-neutral-600">
              {t(
                "Promofy no cobra comisión: avisa a la gente que está cerca, llega a tu local y te paga a ti. Compara costos y funciones, y calcula cuánto ahorras.",
                "Promofy takes no commission: it alerts people nearby, they walk in and pay you. Compare fees and features, and work out what you save."
              )}
            </p>
            <a
              href={COMPARE_PATH[baseLang(lang)]}
              className="mt-8 inline-flex items-center gap-2 rounded-full bg-black px-6 py-3.5 text-[15px] font-semibold text-white transition-colors hover:bg-neutral-800"
            >
              {t("Ver la comparativa completa", "See the full comparison")} <ArrowRight className="h-4 w-4" />
            </a>
          </div>
          <div className="rounded-3xl bg-white p-6 md:p-8 ring-1 ring-black/[0.06]">
            <p className="text-sm font-semibold text-black">{t("De un pedido de $200, te quedan:", "From a $200 order, you keep:")}</p>
            <div className="mt-6 space-y-6">
              {bars.map((b) => (
                <div key={b.name}>
                  <div className="flex items-baseline justify-between gap-4">
                    {b.dark ? (
                      <span className="text-sm font-semibold text-neutral-700">{b.name}</span>
                    ) : (
                      <span className="flex flex-wrap items-center gap-x-3 gap-y-1">
                        {COMPETITOR_LOGOS.map((c) => (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img key={c.name} src={c.src} alt={c.name} width={c.width} height={c.height} style={{ height: Math.round(c.h * 0.75), width: "auto" }} loading="lazy" decoding="async" />
                        ))}
                      </span>
                    )}
                    <span className="text-3xl font-semibold tracking-[-0.03em] text-black tabular-nums">{b.dark ? "$200" : "~$130"}</span>
                  </div>
                  <div className="mt-2 h-4 rounded-full bg-neutral-100 overflow-hidden">
                    <div className={`h-full rounded-full ${b.dark ? "bg-black" : "bg-neutral-400"}`} style={{ width: `${(b.keep / 200) * 100}%` }} />
                  </div>
                  <p className="mt-2 text-sm text-neutral-500">{b.label}</p>
                </div>
              ))}
            </div>
            <p className="mt-6 border-t border-black/[0.06] pt-4 text-xs leading-relaxed text-neutral-500">
              {t(
                "Con 30 % de comisión más IVA, según información pública de cada plataforma. Promofy no está afiliado a Rappi, Uber Eats ni DiDi Food.",
                "At a 30% fee plus VAT, per each platform's public information. Promofy is not affiliated with Rappi, Uber Eats or DiDi Food."
              )}
            </p>
          </div>
        </div>
      </div>
    </section>
  );
}

function FromTheBlog({ t, lang, posts }: { t: T; lang: LandingLang; posts: LandingPost[] }) {
  const blog = baseLang(lang) === "es" ? "/blog/" : "/en/blog/";
  return (
    <section id="blog" className="scroll-mt-24 pb-24 md:pb-28">
      <div className="mx-auto max-w-6xl px-6">
        <div className="flex flex-col gap-5 md:flex-row md:items-end md:justify-between">
          <div className="max-w-2xl">
            <h2 className="text-4xl md:text-5xl tracking-[-0.035em] text-black [text-wrap:balance]">
              {t("Ideas para atraer más clientes", "Ideas to bring in more customers")}
            </h2>
            <p className="mt-4 text-lg text-neutral-600">
              {t(
                "Guías prácticas de marketing local, promociones y fidelización para negocios de barrio.",
                "Practical guides to local marketing, promotions and customer loyalty for neighbourhood businesses."
              )}
            </p>
          </div>
          <Link href={blog} className="inline-flex shrink-0 items-center gap-2 self-start rounded-full bg-neutral-100 px-5 py-3 text-sm font-semibold text-black transition-colors hover:bg-neutral-200 md:self-auto">
            {t("Ver todos los artículos", "See all articles")}
            <ArrowRight className="h-4 w-4" aria-hidden />
          </Link>
        </div>
        <div className="mt-12 grid gap-8 md:grid-cols-3">
          {posts.map((p) => (
            <article key={p.href}>
              <Link href={p.href} className="group block">
                <div className="overflow-hidden rounded-[22px] bg-neutral-100">
                  <img
                    src={p.image}
                    srcSet={`${p.imageSmall} 640w, ${p.image} 1200w`}
                    sizes="(min-width: 768px) 360px, 92vw"
                    width={1200}
                    height={675}
                    loading="lazy"
                    decoding="async"
                    alt={p.alt}
                    className="block aspect-[16/9] h-auto w-full object-cover transition-transform duration-500 group-hover:scale-[1.03]"
                  />
                </div>
                <p className="mt-4 text-sm text-neutral-500">
                  {p.category} · {p.minutes} {t("min de lectura", "min read")}
                </p>
                <h3 className="mt-1.5 text-lg font-semibold leading-snug text-black [text-wrap:balance] group-hover:underline group-hover:decoration-1 group-hover:underline-offset-4">
                  {p.title}
                </h3>
              </Link>
            </article>
          ))}
        </div>
      </div>
    </section>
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

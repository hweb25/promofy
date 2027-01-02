/* eslint-disable @next/next/no-img-element */
import Link from "next/link";
import { ChevronRight } from "lucide-react";
import { JsonLd } from "@/components/JsonLd";
import { BrandLogo } from "@/components/ui";
import { Markdown, headings } from "./Markdown";
import { AdSlot } from "./AdSlot";
import { AdSenseScript } from "@/components/AdSenseScript";
import { ADSENSE_CLIENT, ADSENSE_SLOTS, adsOn, usesActiveAffiliate } from "@/lib/blog/monetize";
import { SyncLang } from "./SyncLang";
import {
  APK_URL,
  blogPath,
  categoryById,
  categoryPath,
  CATEGORIES,
  formatDate,
  image,
  photoAlt,
  photoSrc,
  photosOf,
  postPath,
  POSTS,
  postsIn,
  readingMinutes,
  related,
  SIGNUP_URL,
  T,
  UNSPLASH_URL,
  type BlogLang,
  type BlogPhoto,
  type Category,
  type CategoryId,
  type Post,
} from "@/lib/blog";
import { blogHomeJsonLd, categoryJsonLd, FEATURED_POST_ID, postJsonLd } from "@/lib/blog/seo";
import { COMPARE_PATH } from "@/lib/compare-path";

type Paths = Record<BlogLang, string>;

/* ---------- Header and footer ---------- */

function LangLinks({ lang, paths }: { lang: BlogLang; paths: Paths }) {
  return (
    <div className="inline-flex items-center rounded-full border border-black/10 p-1 text-xs font-bold">
      {(["es", "en"] as BlogLang[]).map((l) =>
        l === lang ? (
          <span key={l} className="rounded-full bg-black px-3 py-1.5 text-white" aria-current="true">
            {l.toUpperCase()}
          </span>
        ) : (
          <Link key={l} href={paths[l]} hrefLang={l} className="rounded-full px-3 py-1.5 text-neutral-500 hover:text-black" title={l === "es" ? "Leer en español" : "Read in English"}>
            {l.toUpperCase()}
            <span className="sr-only">{l === "es" ? " (leer en español)" : " (read in English)"}</span>
          </Link>
        )
      )}
    </div>
  );
}

type Section = { label: string; href: string };

function Header({ lang, paths, section }: { lang: BlogLang; paths: Paths; section?: Section }) {
  const current = section ?? { label: T.blog[lang], href: blogPath(lang) };
  return (
    <header className="sticky top-0 z-40 border-b border-black/[0.06] bg-white/90 backdrop-blur-xl">
      <div className="mx-auto flex h-16 max-w-6xl items-center gap-3 px-5 md:h-[72px] md:px-6">
        <Link href={lang === "en" ? "/en/" : "/"} aria-label="Promofy">
          <BrandLogo size="sm" mono />
        </Link>
        <span className="h-5 w-px bg-black/10" aria-hidden />
        <Link href={current.href} className="truncate text-[15px] font-semibold text-black">
          {current.label}
        </Link>
        <div className="ml-auto flex items-center gap-2">
          <LangLinks lang={lang} paths={paths} />
          <a href={SIGNUP_URL} className="hidden whitespace-nowrap rounded-full bg-black px-4 py-2.5 text-sm font-semibold text-white transition-colors hover:bg-neutral-800 sm:inline-flex">
            {T.startFree[lang]}
          </a>
        </div>
      </div>
    </header>
  );
}

function Footer({ lang }: { lang: BlogLang }) {
  const es = lang === "es";
  const home = es ? "/" : "/en/";
  return (
    <footer className="border-t border-neutral-200 bg-neutral-50">
      <div className="mx-auto max-w-6xl px-6 pb-8 pt-14">
        <div className="grid grid-cols-2 gap-x-6 gap-y-10 md:grid-cols-[1.6fr_1.2fr_1fr_1fr]">
          <div className="col-span-2 max-w-xs md:col-span-1">
            <BrandLogo size="sm" mono />
            <p className="mt-4 text-sm leading-relaxed text-neutral-600">
              {es ? "Ofertas de los negocios de tu zona, en tu celular cuando estás cerca." : "Deals from businesses around you, on your phone when you're nearby."}
            </p>
          </div>
          <FooterCol title={T.blog[lang]}>
            {CATEGORIES.map((c) => (
              <Link key={c.id} href={categoryPath(c, lang)} className="hover:text-black">
                {c[lang].name}
              </Link>
            ))}
          </FooterCol>
          <FooterCol title={es ? "Producto" : "Product"}>
            <Link href={home} className="hover:text-black">{T.home[lang]}</Link>
            <Link href={`${home}#como-funciona`} className="hover:text-black">{es ? "Cómo funciona" : "How it works"}</Link>
            <Link href={`${home}#app`} className="hover:text-black">{es ? "La app" : "The app"}</Link>
            <Link href={`${home}#precios`} className="hover:text-black">{es ? "Precios" : "Pricing"}</Link>
            <Link href={COMPARE_PATH[lang]} className="hover:text-black">{es ? "Promofy vs apps de delivery" : "Promofy vs delivery apps"}</Link>
          </FooterCol>
          <FooterCol title={es ? "Ayuda" : "Help"}>
            <Link href="/soporte/" className="hover:text-black">{es ? "Soporte" : "Support"}</Link>
            <Link href="/privacidad/" className="hover:text-black">{es ? "Privacidad" : "Privacy"}</Link>
            <Link href="/terminos/" className="hover:text-black">{es ? "Términos" : "Terms"}</Link>
          </FooterCol>
        </div>
        <div className="mt-12 border-t border-neutral-200 pt-6 text-xs text-neutral-500">
          © {new Date().getFullYear()} Promofy. {es ? "Todos los derechos reservados." : "All rights reserved."}
        </div>
      </div>
    </footer>
  );
}

function FooterCol({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div>
      <div className="text-sm font-semibold text-black">{title}</div>
      <div className="mt-4 flex flex-col gap-3 text-sm text-neutral-600">{children}</div>
    </div>
  );
}

/** Page frame shared by the blog and other public pages (header with ES/EN links, footer). */
export function Shell({ lang, paths, section, children }: { lang: BlogLang; paths: Paths; section?: Section; children: React.ReactNode }) {
  return (
    <div lang={lang} className="min-h-screen bg-white text-black selection:bg-neutral-200">
      <SyncLang lang={lang} />
      <Header lang={lang} paths={paths} section={section} />
      {children}
      <Footer lang={lang} />
    </div>
  );
}

/* ---------- Pieces ---------- */

function Breadcrumbs({ items }: { items: { name: string; href?: string }[] }) {
  return (
    <nav aria-label="Breadcrumb" className="text-sm text-neutral-500">
      <ol className="flex flex-wrap items-center gap-1">
        {items.map((it, i) => (
          <li key={i} className="flex items-center gap-1">
            {i > 0 && <ChevronRight className="h-3.5 w-3.5 text-neutral-400" aria-hidden />}
            {it.href ? (
              <Link href={it.href} className="hover:text-black">
                {it.name}
              </Link>
            ) : (
              <span className="text-neutral-700" aria-current="page">
                {it.name}
              </span>
            )}
          </li>
        ))}
      </ol>
    </nav>
  );
}

function Picture({ p, lang, eager = false, sizes, className = "" }: { p: Post; lang: BlogLang; eager?: boolean; sizes: string; className?: string }) {
  return (
    <img
      src={image.large(p)}
      srcSet={`${image.small(p)} 640w, ${image.large(p)} 1200w`}
      sizes={sizes}
      width={1200}
      height={675}
      alt={image.alt(p, lang)}
      loading={eager ? "eager" : "lazy"}
      fetchPriority={eager ? "high" : undefined}
      decoding="async"
      className={"h-full w-full object-cover " + className}
    />
  );
}

/** Credit line under an Unsplash photo, as Unsplash asks: photographer and Unsplash, both linked. */
function PhotoCredit({ photo, lang }: { photo: BlogPhoto; lang: BlogLang }) {
  const link = "underline decoration-neutral-300 underline-offset-2 hover:text-black hover:decoration-black";
  return (
    <figcaption className="mt-2.5 text-[13px] text-neutral-500">
      {lang === "es" ? "Foto de " : "Photo by "}
      <a href={photo.authorUrl} className={link} target="_blank" rel="noopener">
        {photo.author}
      </a>
      {lang === "es" ? " en " : " on "}
      <a href={UNSPLASH_URL} className={link} target="_blank" rel="noopener">
        Unsplash
      </a>
    </figcaption>
  );
}

function PhotoFigure({ photo, p, lang }: { photo: BlogPhoto; p: Post; lang: BlogLang }) {
  return (
    <figure className="mt-10">
      <img
        src={photoSrc.large(photo)}
        srcSet={`${photoSrc.small(photo)} 640w, ${photoSrc.large(photo)} 1200w`}
        sizes="(min-width: 768px) 690px, 92vw"
        width={1200}
        height={675}
        alt={photoAlt(photo, p, lang)}
        loading="lazy"
        decoding="async"
        className="aspect-[16/9] w-full rounded-[18px] bg-neutral-100 object-cover"
      />
      <PhotoCredit photo={photo} lang={lang} />
    </figure>
  );
}

/* ---------- Coupon tickets ---------- */

/** Each category keeps the colour of its covers; text is black or white, whichever reads better on it. */
const TONE: Record<CategoryId, { bg: string; fg: string }> = {
  "marketing-local": { bg: "#2F6BFF", fg: "#FFFFFF" },
  promociones: { bg: "#FFD400", fg: "#000000" },
  restaurantes: { bg: "#FF6A2B", fg: "#000000" },
  fidelizacion: { bg: "#000000", fg: "#FFFFFF" },
  ahorro: { bg: "#12B76A", fg: "#000000" },
  guias: { bg: "#E4E7EC", fg: "#000000" },
};

/** One-line promise per category, shown on its coupon. */
const PROMISE: Record<CategoryId, Record<BlogLang, string>> = {
  "marketing-local": { es: "Que tu colonia sepa que existes", en: "Get your neighbourhood to know you" },
  promociones: { es: "Ofertas que sí dejan ganancia", en: "Deals that still make money" },
  restaurantes: { es: "Mesas llenas también entre semana", en: "Full tables on weekdays too" },
  fidelizacion: { es: "Que el cliente vuelva", en: "Bring customers back" },
  ahorro: { es: "Para ti: gasta menos cuando sales", en: "For you: spend less when you go out" },
  guias: { es: "Cómo usar Promofy, paso a paso", en: "Using Promofy, step by step" },
};

const guidesWord = (n: number, lang: BlogLang) => (lang === "es" ? (n === 1 ? "guía" : "guías") : n === 1 ? "guide" : "guides");

function Ticket({
  tone,
  stub,
  children,
  className = "",
  stubWidth = 96,
}: {
  tone: { bg: string; fg: string };
  stub: React.ReactNode;
  children: React.ReactNode;
  className?: string;
  stubWidth?: number;
}) {
  return (
    <div
      className={"ticket flex rounded-[18px] " + className}
      style={{ background: tone.bg, color: tone.fg, ["--stub" as string]: `${stubWidth}px` }}
    >
      <div className="min-w-0 flex-1">{children}</div>
      <div className="ticket-stub flex flex-col items-center justify-center text-center">{stub}</div>
    </div>
  );
}

function CategoryTicket({ c, lang }: { c: Category; lang: BlogLang }) {
  const n = postsIn(c.id).length;
  return (
    <Link
      href={categoryPath(c, lang)}
      className="group block rounded-[18px] focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-4 focus-visible:outline-black"
    >
      <Ticket tone={TONE[c.id]} className="h-full min-h-[132px] transition-[filter] duration-200 group-hover:brightness-[0.94]" stub={
        <>
          <span className="font-serif font-normal text-[44px] leading-none">{n}</span>
          <span className="mt-1 text-[13px] font-semibold opacity-75">{guidesWord(n, lang)}</span>
        </>
      }>
        <div className="flex h-full flex-col justify-between gap-6 p-6">
          <span className="text-[13px] font-semibold opacity-75">{PROMISE[c.id][lang]}</span>
          <span className="text-[22px] font-semibold leading-[1.15] tracking-[-0.025em] underline-offset-4 group-hover:underline">{c[lang].name}</span>
        </div>
      </Ticket>
    </Link>
  );
}

function CategorySwatch({ id }: { id: CategoryId }) {
  return <span aria-hidden className="inline-block h-2.5 w-2.5 shrink-0 rounded-[3px]" style={{ background: TONE[id].bg, boxShadow: id === "guias" ? "inset 0 0 0 1px rgba(0,0,0,.12)" : undefined }} />;
}

function PostCard({ p, lang, level = "h3", showCategory = true }: { p: Post; lang: BlogLang; level?: "h2" | "h3"; showCategory?: boolean }) {
  const H = level;
  const c = categoryById(p.category);
  return (
    <article className="group">
      <Link href={postPath(p, lang)} className="block rounded-[14px] focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-4 focus-visible:outline-black">
        <div className="aspect-[16/9] overflow-hidden rounded-[14px] bg-neutral-100">
          <Picture p={p} lang={lang} sizes="(min-width: 1024px) 360px, (min-width: 768px) 46vw, 92vw" />
        </div>
        <p className="mt-4 flex items-center gap-2 text-[13px] font-medium text-neutral-500">
          {showCategory && (
            <>
              <CategorySwatch id={c.id} />
              <span className="text-neutral-700">{c[lang].name}</span>
            </>
          )}
          <span className={showCategory ? "ml-auto" : ""}>
            {readingMinutes(p, lang)} {T.minRead[lang]}
          </span>
        </p>
        <H className="mt-2 text-[19px] font-semibold leading-snug tracking-[-0.02em] text-black decoration-black/30 underline-offset-4 group-hover:underline">{p[lang].title}</H>
        <p className="mt-2 line-clamp-2 text-[15px] leading-relaxed text-neutral-600">{p[lang].description}</p>
      </Link>
    </article>
  );
}

function CategoryTickets({ lang, except }: { lang: BlogLang; except?: CategoryId }) {
  return (
    <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
      {CATEGORIES.filter((c) => c.id !== except).map((c) => (
        <CategoryTicket key={c.id} c={c} lang={lang} />
      ))}
    </div>
  );
}

function Cta({ lang, audience }: { lang: BlogLang; audience: Category["audience"] }) {
  const es = lang === "es";
  const consumer = audience === "consumer";
  return (
    <div className="mt-16 rounded-[28px] bg-black px-7 py-10 text-white md:px-12 md:py-14">
      <p className="max-w-xl font-serif font-normal text-[36px] leading-[1.05] md:text-[48px]">
        {consumer
          ? es
            ? "Las ofertas de tu zona, en tu celular cuando estás cerca."
            : "Deals from your area, on your phone when you're nearby."
          : es
            ? "Publica tu primera promoción gratis."
            : "Post your first promotion for free."}
      </p>
      <p className="mt-4 max-w-lg text-[17px] leading-relaxed text-white/65">
        {consumer
          ? es
            ? "Elige tu ciudad e intereses, guarda cupones en tu celular y canjéalos en caja con un QR."
            : "Pick your city and interests, keep coupons on your phone and redeem them at the counter with a QR code."
          : es
            ? "Promofy le avisa a la gente que está cerca de tu negocio y tú ves cuántos canjean. Sin tarjeta."
            : "Promofy tells people near your business about your offer and shows you how many redeem it. No card needed."}
      </p>
      <div className="mt-8 flex flex-wrap gap-3">
        <a
          href={consumer ? APK_URL : SIGNUP_URL}
          className="inline-flex items-center rounded-full bg-white px-6 py-3.5 font-semibold text-black transition-colors hover:bg-neutral-200 focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-2 focus-visible:outline-white"
        >
          {consumer ? (es ? "Descargar para Android" : "Download for Android") : es ? "Crear cuenta gratis" : "Create a free account"}
        </a>
        <Link
          href={consumer ? "/#app" : "/#como-funciona"}
          className="inline-flex items-center rounded-full px-6 py-3.5 font-semibold text-white ring-1 ring-inset ring-white/25 transition-colors hover:bg-white/10 focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-2 focus-visible:outline-white"
        >
          {consumer ? (es ? "Ver la app" : "See the app") : es ? "Cómo funciona" : "How it works"}
        </Link>
      </div>
    </div>
  );
}

/** A short call to action in the middle of the article, shaped like a coupon. */
function InlineCta({ lang, audience }: { lang: BlogLang; audience: Category["audience"] }) {
  const es = lang === "es";
  const consumer = audience === "consumer";
  return (
    <aside className="mt-12">
      <Ticket tone={{ bg: "#2F6BFF", fg: "#FFFFFF" }} stubWidth={88} stub={<span className="font-serif font-normal text-[26px] leading-none">{es ? "Gratis" : "Free"}</span>}>
        <div className="flex flex-col gap-4 p-6 sm:flex-row sm:items-center sm:justify-between">
          <div>
            <p className="text-[17px] font-semibold leading-snug">
              {consumer
                ? es ? "¿Quieres estas ofertas en tu celular?" : "Want these deals on your phone?"
                : es ? "Pon esto en práctica hoy." : "Put this into practice today."}
            </p>
            <p className="mt-1 text-[15px] text-white/80">
              {consumer
                ? es ? "Promofy te avisa de promos cerca de ti." : "Promofy tells you about deals near you."
                : es ? "Publica tu promoción en Promofy y mide cuántos clientes llegan." : "Post your deal on Promofy and see how many customers come in."}
            </p>
          </div>
          <a
            href={consumer ? APK_URL : SIGNUP_URL}
            className="inline-flex shrink-0 items-center justify-center rounded-full bg-white px-5 py-3 font-semibold text-black transition-colors hover:bg-neutral-100 focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-2 focus-visible:outline-white"
          >
            {consumer ? (es ? "Descargar la app" : "Get the app") : es ? "Crear cuenta" : "Create account"}
          </a>
        </div>
      </Ticket>
    </aside>
  );
}

/* ---------- Pages ---------- */

/** The newest post of each category, newest first, so the "latest" list spans the whole blog. */
function latestAcross(exclude: Set<string>) {
  const seen = new Set<CategoryId>();
  const out: Post[] = [];
  for (const p of [...POSTS].sort((a, b) => b.date.localeCompare(a.date))) {
    if (exclude.has(p.id) || seen.has(p.category)) continue;
    seen.add(p.category);
    out.push(p);
  }
  return out;
}

export function BlogHome({ lang }: { lang: BlogLang }) {
  const es = lang === "es";
  const featured = POSTS.find((p) => p.id === FEATURED_POST_ID) ?? POSTS[0];
  const latest = latestAcross(new Set([featured.id])).slice(0, 5);
  const shown = new Set([featured.id, ...latest.map((p) => p.id)]);
  return (
    <Shell lang={lang} paths={{ es: blogPath("es"), en: blogPath("en") }}>
      <AdSenseScript />
      <JsonLd data={blogHomeJsonLd(lang)} />
      <main>
        <section className="mx-auto max-w-6xl px-5 pb-12 pt-14 md:px-6 md:pb-16 md:pt-24">
          <h1 className="max-w-4xl font-serif font-normal text-[54px] leading-[0.98] tracking-[-0.02em] [text-wrap:balance] md:text-[96px]">
            {es ? "Ideas que llenan negocios de barrio" : "Ideas that fill neighbourhood businesses"}
          </h1>
          <p className="mt-6 max-w-2xl text-lg leading-relaxed text-neutral-600 md:text-xl">{T.blogLead[lang]}</p>
        </section>

        <section className="mx-auto max-w-6xl px-5 md:px-6" aria-label={T.categories[lang]}>
          <CategoryTickets lang={lang} />
        </section>

        <section className="mx-auto grid max-w-6xl gap-12 px-5 pt-20 md:px-6 md:pt-28 lg:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)] lg:gap-16">
          <article className="group">
            <Link href={postPath(featured, lang)} className="block rounded-[18px] focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-4 focus-visible:outline-black">
              <div className="aspect-[16/9] overflow-hidden rounded-[18px] bg-neutral-100">
                <Picture p={featured} lang={lang} eager sizes="(min-width: 1024px) 620px, 92vw" />
              </div>
              <p className="mt-5 flex items-center gap-2 text-[13px] font-medium text-neutral-500">
                <CategorySwatch id={featured.category} />
                <span className="text-neutral-700">{categoryById(featured.category)[lang].name}</span>
                <span className="ml-auto">{readingMinutes(featured, lang)} {T.minRead[lang]}</span>
              </p>
              <h2 className="mt-3 font-serif font-normal text-[34px] leading-[1.05] decoration-black/30 underline-offset-[6px] [text-wrap:balance] group-hover:underline md:text-[46px]">{featured[lang].title}</h2>
              <p className="mt-4 max-w-xl text-[17px] leading-relaxed text-neutral-600">{featured[lang].description}</p>
            </Link>
          </article>

          <div>
            <h2 className="border-b border-black pb-3 text-[15px] font-semibold">{T.latest[lang]}</h2>
            <ul>
              {latest.map((p) => (
                <li key={p.id} className="border-b border-black/10">
                  <Link href={postPath(p, lang)} className="group block py-5 focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-2 focus-visible:outline-black">
                    <span className="flex items-center gap-2 text-[13px] font-medium text-neutral-500">
                      <CategorySwatch id={p.category} />
                      {categoryById(p.category)[lang].name}
                    </span>
                    <span className="mt-1.5 block text-[17px] font-semibold leading-snug tracking-[-0.015em] decoration-black/30 underline-offset-4 group-hover:underline">{p[lang].title}</span>
                  </Link>
                </li>
              ))}
            </ul>
          </div>
        </section>

        {CATEGORIES.map((c) => {
          const posts = postsIn(c.id).filter((p) => !shown.has(p.id)).slice(0, 3);
          const n = postsIn(c.id).length;
          return (
            <section key={c.id} className="mx-auto max-w-6xl px-5 pt-20 md:px-6 md:pt-24" aria-labelledby={`cat-${c.id}`}>
              <div className="flex flex-wrap items-baseline justify-between gap-x-6 gap-y-2 border-b border-black/10 pb-5">
                <h2 id={`cat-${c.id}`} className="flex items-center gap-3 font-serif font-normal text-[34px] leading-none md:text-[44px]">
                  <CategorySwatch id={c.id} />
                  {c[lang].name}
                </h2>
                <Link href={categoryPath(c, lang)} className="text-[15px] font-semibold underline decoration-black/25 underline-offset-4 hover:decoration-black">
                  {es ? `Ver las ${n} guías` : `See all ${n} guides`}
                </Link>
              </div>
              <div className="mt-8 grid gap-x-6 gap-y-10 md:grid-cols-2 lg:grid-cols-3">
                {posts.map((p) => (
                  <PostCard key={p.id} p={p} lang={lang} showCategory={false} />
                ))}
              </div>
            </section>
          );
        })}

        <section className="mx-auto max-w-6xl px-5 pb-24 pt-10 md:px-6">
          <Cta lang={lang} audience="business" />
        </section>
      </main>
    </Shell>
  );
}

export function CategoryView({ c, lang }: { c: Category; lang: BlogLang }) {
  const posts = postsIn(c.id);
  const [lead, ...rest] = posts;
  return (
    <Shell lang={lang} paths={{ es: categoryPath(c, "es"), en: categoryPath(c, "en") }}>
      <AdSenseScript />
      <JsonLd data={categoryJsonLd(c, lang)} />
      <main className="mx-auto max-w-6xl px-5 pb-24 pt-10 md:px-6 md:pt-14">
        <Breadcrumbs items={[{ name: T.blog[lang], href: blogPath(lang) }, { name: c[lang].name }]} />
        <Ticket
          tone={TONE[c.id]}
          className="mt-8 [--notch:14px]"
          stubWidth={120}
          stub={
            <>
              <span className="font-serif font-normal text-[64px] leading-none md:text-[80px]">{posts.length}</span>
              <span className="mt-1 text-sm font-semibold opacity-75">{guidesWord(posts.length, lang)}</span>
            </>
          }
        >
          <div className="px-6 py-10 md:px-12 md:py-16">
            <p className="text-[15px] font-semibold opacity-75">{PROMISE[c.id][lang]}</p>
            <h1 className="mt-4 max-w-3xl font-serif font-normal text-[44px] leading-[1] [text-wrap:balance] md:text-[76px]">{c[lang].title}</h1>
            <p className="mt-6 max-w-2xl text-lg leading-relaxed opacity-80">{c[lang].description}</p>
          </div>
        </Ticket>

        {lead && (
          <article className="group mt-16">
            <Link href={postPath(lead, lang)} className="grid items-center gap-8 rounded-[18px] focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-4 focus-visible:outline-black md:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)] md:gap-12">
              <div className="aspect-[16/9] overflow-hidden rounded-[18px] bg-neutral-100">
                <Picture p={lead} lang={lang} eager sizes="(min-width: 1024px) 600px, 92vw" />
              </div>
              <div>
                <p className="text-[13px] font-medium text-neutral-500">{readingMinutes(lead, lang)} {T.minRead[lang]}</p>
                <h2 className="mt-2 font-serif font-normal text-[32px] leading-[1.05] decoration-black/30 underline-offset-[6px] [text-wrap:balance] group-hover:underline md:text-[42px]">{lead[lang].title}</h2>
                <p className="mt-4 text-[17px] leading-relaxed text-neutral-600">{lead[lang].description}</p>
              </div>
            </Link>
          </article>
        )}

        <div className="mt-16 grid gap-x-6 gap-y-12 border-t border-black/10 pt-12 md:grid-cols-2 lg:grid-cols-3">
          {rest.map((p) => (
            <PostCard key={p.id} p={p} lang={lang} level="h2" showCategory={false} />
          ))}
        </div>

        <div className="mt-24">
          <h2 className="mb-6 font-serif font-normal text-[34px] leading-none md:text-[44px]">{T.otherCategories[lang]}</h2>
          <CategoryTickets lang={lang} except={c.id} />
        </div>
        <Cta lang={lang} audience={c.audience} />
      </main>
    </Shell>
  );
}

export function PostView({ p, lang }: { p: Post; lang: BlogLang }) {
  const t = p[lang];
  const c = categoryById(p.category);
  const toc = headings(t.body);
  const ads = adsOn();
  const adLabel = lang === "es" ? "Publicidad" : "Advertisement";
  const before: Record<number, React.ReactNode> = {};
  if (toc.length >= 4) before[Math.floor(toc.length / 2)] = <InlineCta lang={lang} audience={c.audience} />;
  if (ads && ADSENSE_SLOTS.inArticle && toc.length >= 3) before[2] = <AdSlot client={ADSENSE_CLIENT} slot={ADSENSE_SLOTS.inArticle} label={adLabel} />;
  const [cover, ...insidePhotos] = photosOf(p);
  const photoSlots = [1, toc.length - 1];
  const photosAtEnd: React.ReactNode[] = [];
  insidePhotos.forEach((photo, index) => {
    const figure = <PhotoFigure key={photo.id} photo={photo} p={p} lang={lang} />;
    const slot = photoSlots[index];
    if (slot === undefined || slot < 1 || slot >= toc.length || (index > 0 && slot <= photoSlots[index - 1])) {
      photosAtEnd.push(figure);
      return;
    }
    before[slot] = (
      <>
        {figure}
        {before[slot]}
      </>
    );
  });
  const disclose = usesActiveAffiliate(t.body);
  return (
    <Shell lang={lang} paths={{ es: postPath(p, "es"), en: postPath(p, "en") }}>
      <AdSenseScript />
      <JsonLd data={postJsonLd(p, lang)} />
      <main>
        <article className="mx-auto max-w-6xl px-5 pt-10 md:px-6 md:pt-14">
          <Breadcrumbs items={[{ name: T.blog[lang], href: blogPath(lang) }, { name: c[lang].name, href: categoryPath(c, lang) }]} />
          <header className="mt-10 max-w-3xl">
            <Link
              href={categoryPath(c, lang)}
              className="inline-flex items-center rounded-full px-3.5 py-1.5 text-sm font-semibold transition-[filter] hover:brightness-95 focus-visible:outline focus-visible:outline-[3px] focus-visible:outline-offset-2 focus-visible:outline-black"
              style={{ background: TONE[c.id].bg, color: TONE[c.id].fg }}
            >
              {c[lang].name}
            </Link>
            <h1 className="mt-6 font-serif font-normal text-[44px] leading-[1.02] [text-wrap:balance] md:text-[68px]">{t.title}</h1>
            <p className="mt-5 text-lg leading-relaxed text-neutral-600 md:text-xl">{t.description}</p>
            <div className="mt-7 flex items-center gap-3 text-sm text-neutral-500">
              <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-black">
                <img src="/brand/promofy-symbol-white-64.png" width={64} height={64} alt="" className="h-4 w-4 object-contain" />
              </span>
              <div className="flex flex-col gap-0.5">
                <span className="font-semibold text-black">{T.by[lang]}</span>
                <span>
                  <time dateTime={p.date}>{formatDate(p.date, lang)}</time>, {readingMinutes(p, lang)} {T.minRead[lang]}
                </span>
              </div>
            </div>
          </header>

          {p.video ? (
            <figure className="mt-10 flex justify-center overflow-hidden rounded-[28px] bg-neutral-950 px-4 py-8 md:py-10">
              <video
                src={p.video.src}
                poster={p.video.poster}
                controls
                playsInline
                preload="metadata"
                width={1080}
                height={1920}
                aria-label={t.imageAlt}
                className="aspect-[9/16] h-auto max-h-[78vh] w-full max-w-[400px] rounded-[20px] bg-black object-cover"
              />
            </figure>
          ) : (
            <figure className="mt-10">
              <div className="aspect-[16/9] overflow-hidden rounded-[18px] bg-neutral-100">
                <Picture p={p} lang={lang} eager sizes="(min-width: 1152px) 1104px, 94vw" />
              </div>
              {cover && <PhotoCredit photo={cover} lang={lang} />}
            </figure>
          )}

          <div className="mt-6 grid gap-16 lg:grid-cols-[minmax(0,1fr)_260px]">
            <div className="max-w-[690px]">
              {disclose && (
                <p className="mt-8 text-sm text-neutral-500">
                  {lang === "es"
                    ? "Este artículo tiene enlaces de afiliado: si compras a través de ellos, Promofy puede recibir una comisión sin costo extra para ti."
                    : "This article contains affiliate links: if you buy through them, Promofy may earn a commission at no extra cost to you."}
                </p>
              )}
              <Markdown source={t.body} lang={lang} before={before} />
              {photosAtEnd}
              {ads && ADSENSE_SLOTS.end && <AdSlot client={ADSENSE_CLIENT} slot={ADSENSE_SLOTS.end} label={adLabel} />}
              <Cta lang={lang} audience={c.audience} />
            </div>
            {toc.length > 2 && (
              <aside className="hidden lg:block">
                <nav className="sticky top-28 mt-14" aria-label={T.onThisPage[lang]}>
                  <p className="text-sm font-semibold text-black">{T.onThisPage[lang]}</p>
                  <ol className="mt-4 space-y-2.5 border-l border-black/[0.08] text-sm">
                    {toc.map((h) => (
                      <li key={h.id} className="-ml-px border-l border-transparent pl-4 hover:border-black">
                        <a href={`#${h.id}`} className="text-neutral-600 hover:text-black">
                          {h.text}
                        </a>
                      </li>
                    ))}
                  </ol>
                </nav>
              </aside>
            )}
          </div>
        </article>

        <section className="mx-auto max-w-6xl px-5 pb-24 pt-20 md:px-6" aria-labelledby="keep-reading">
          <div className="flex flex-wrap items-baseline justify-between gap-x-6 gap-y-2 border-b border-black/10 pb-5">
            <h2 id="keep-reading" className="font-serif font-normal text-[34px] leading-none md:text-[44px]">
              {T.keepReading[lang]}
            </h2>
            <Link href={categoryPath(c, lang)} className="text-[15px] font-semibold underline decoration-black/25 underline-offset-4 hover:decoration-black">
              {c[lang].name}
            </Link>
          </div>
          <div className="mt-8 grid gap-x-6 gap-y-10 md:grid-cols-2 lg:grid-cols-3">
            {related(p).map((r) => (
              <PostCard key={r.id} p={r} lang={lang} />
            ))}
          </div>
        </section>
      </main>
    </Shell>
  );
}

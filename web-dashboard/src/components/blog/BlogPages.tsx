/* eslint-disable @next/next/no-img-element */
import Link from "next/link";
import { ArrowRight, ChevronRight } from "lucide-react";
import { JsonLd } from "@/components/JsonLd";
import { BrandLogo } from "@/components/ui";
import { Markdown, headings } from "./Markdown";
import { AdSlot } from "./AdSlot";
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
  postPath,
  POSTS,
  postsIn,
  readingMinutes,
  related,
  SIGNUP_URL,
  T,
  type BlogLang,
  type Category,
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
      <div className="text-xs font-semibold uppercase tracking-[0.12em] text-black">{title}</div>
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
      alt={p[lang].imageAlt}
      loading={eager ? "eager" : "lazy"}
      fetchPriority={eager ? "high" : undefined}
      decoding="async"
      className={"h-full w-full object-cover " + className}
    />
  );
}

function PostCard({ p, lang, level = "h3", showCategory = true }: { p: Post; lang: BlogLang; level?: "h2" | "h3"; showCategory?: boolean }) {
  const H = level;
  const c = categoryById(p.category);
  return (
    <article className="group">
      <Link href={postPath(p, lang)} className="block">
        <div className="aspect-[16/9] overflow-hidden rounded-[20px] bg-neutral-100">
          <Picture p={p} lang={lang} sizes="(min-width: 1024px) 360px, (min-width: 768px) 46vw, 92vw" className="transition-transform duration-500 group-hover:scale-[1.03]" />
        </div>
        <p className="mt-4 text-[13px] font-semibold text-neutral-500">
          {showCategory && <>{c[lang].name} · </>}
          {readingMinutes(p, lang)} {T.minRead[lang]}
        </p>
        <H className="mt-1.5 text-[19px] leading-snug tracking-[-0.02em] text-black decoration-neutral-300 underline-offset-4 group-hover:underline">{p[lang].title}</H>
        <p className="mt-2 line-clamp-2 text-[15px] leading-relaxed text-neutral-600">{p[lang].description}</p>
      </Link>
    </article>
  );
}

function CategoryChips({ lang, current }: { lang: BlogLang; current?: Category }) {
  return (
    <div className="flex flex-wrap gap-2">
      {CATEGORIES.map((c) =>
        c.id === current?.id ? (
          <span key={c.id} className="rounded-full bg-black px-4 py-2 text-sm font-semibold text-white">
            {c[lang].name}
          </span>
        ) : (
          <Link key={c.id} href={categoryPath(c, lang)} className="rounded-full bg-neutral-100 px-4 py-2 text-sm font-semibold text-black transition-colors hover:bg-neutral-200">
            {c[lang].name}
          </Link>
        )
      )}
    </div>
  );
}

function Cta({ lang, audience }: { lang: BlogLang; audience: Category["audience"] }) {
  const es = lang === "es";
  const consumer = audience === "consumer";
  return (
    <div className="mt-14 overflow-hidden rounded-[28px] bg-black p-8 text-white md:p-10">
      <p className="text-sm font-semibold text-white/50">Promofy</p>
      <p className="mt-2 text-2xl font-semibold leading-tight tracking-[-0.03em] md:text-[28px]">
        {consumer
          ? es
            ? "Las ofertas de tu zona, en tu celular cuando estás cerca."
            : "Deals from your area, on your phone when you're nearby."
          : es
            ? "Publica tu primera promoción gratis."
            : "Post your first promotion for free."}
      </p>
      <p className="mt-3 max-w-lg text-white/60">
        {consumer
          ? es
            ? "Elige tu ciudad e intereses, guarda cupones en tu celular y canjéalos en caja con un QR."
            : "Pick your city and interests, keep coupons on your phone and redeem them at the counter with a QR code."
          : es
            ? "Promofy le avisa a la gente que está cerca de tu negocio y tú ves cuántos canjean. Sin tarjeta."
            : "Promofy tells people near your business about your offer and shows you how many redeem it. No card needed."}
      </p>
      <div className="mt-7 flex flex-wrap gap-3">
        <a
          href={consumer ? APK_URL : SIGNUP_URL}
          className="inline-flex items-center gap-2 rounded-full bg-white px-6 py-3.5 font-semibold text-black transition-colors hover:bg-neutral-200"
        >
          {consumer ? (es ? "Descargar para Android" : "Download for Android") : es ? "Crear cuenta gratis" : "Create a free account"}
          <ArrowRight className="h-4 w-4" aria-hidden />
        </a>
        <Link href={consumer ? "/#app" : "/#como-funciona"} className="inline-flex items-center rounded-full bg-white/10 px-6 py-3.5 font-semibold text-white transition-colors hover:bg-white/15">
          {consumer ? (es ? "Ver la app" : "See the app") : es ? "Cómo funciona" : "How it works"}
        </Link>
      </div>
    </div>
  );
}

/** A short call to action in the middle of the article. */
function InlineCta({ lang, audience }: { lang: BlogLang; audience: Category["audience"] }) {
  const es = lang === "es";
  const consumer = audience === "consumer";
  return (
    <aside className="mt-12 flex flex-col gap-4 rounded-[22px] bg-[#2F6BFF] px-6 py-6 text-white sm:flex-row sm:items-center sm:justify-between">
      <div>
        <p className="text-[17px] font-semibold leading-snug">
          {consumer
            ? es ? "¿Quieres estas ofertas en tu celular?" : "Want these deals on your phone?"
            : es ? "Pon esto en práctica hoy, gratis." : "Put this into practice today, for free."}
        </p>
        <p className="mt-1 text-[15px] text-white/75">
          {consumer
            ? es ? "Promofy te avisa de promos cerca de ti. Gratis." : "Promofy tells you about deals near you. Free."
            : es ? "Publica tu promoción en Promofy y mide cuántos clientes llegan." : "Post your deal on Promofy and see how many customers come in."}
        </p>
      </div>
      <a
        href={consumer ? APK_URL : SIGNUP_URL}
        className="inline-flex shrink-0 items-center justify-center gap-2 rounded-full bg-white px-5 py-3 font-semibold text-black transition-colors hover:bg-neutral-100"
      >
        {consumer ? (es ? "Descargar gratis" : "Download free") : es ? "Empezar gratis" : "Start free"}
        <ArrowRight className="h-4 w-4" aria-hidden />
      </a>
    </aside>
  );
}

/** Google AdSense loader (Auto ads + the units above). Only on blog pages, only once a publisher id is set. */
function AdSenseScript() {
  if (!adsOn()) return null;
  return <script async src={`https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${ADSENSE_CLIENT}`} crossOrigin="anonymous" />;
}

/* ---------- Pages ---------- */

export function BlogHome({ lang }: { lang: BlogLang }) {
  const featured = POSTS.find((p) => p.id === FEATURED_POST_ID) ?? POSTS[0];
  return (
    <Shell lang={lang} paths={{ es: blogPath("es"), en: blogPath("en") }}>
      <AdSenseScript />
      <JsonLd data={blogHomeJsonLd(lang)} />
      <main>
        <section className="mx-auto max-w-6xl px-5 pb-12 pt-14 md:px-6 md:pt-20">
          <p className="text-sm font-semibold text-neutral-500">{T.blog[lang]}</p>
          <h1 className="mt-3 text-[44px] font-semibold leading-[1.02] tracking-[-0.045em] md:text-[72px]">{T.blogTitle[lang]}</h1>
          <p className="mt-5 max-w-2xl text-lg leading-relaxed text-neutral-600 md:text-xl">{T.blogLead[lang]}</p>
          <div className="mt-8">
            <CategoryChips lang={lang} />
          </div>
        </section>

        {/* Featured */}
        <section className="mx-auto max-w-6xl px-5 md:px-6">
          <Link href={postPath(featured, lang)} className="group grid items-center gap-8 rounded-[32px] bg-neutral-100 p-3 md:grid-cols-[1.25fr_1fr] md:gap-10 md:p-4">
            <div className="aspect-[16/9] overflow-hidden rounded-[24px]">
              <Picture p={featured} lang={lang} eager sizes="(min-width: 1024px) 640px, 92vw" className="transition-transform duration-500 group-hover:scale-[1.02]" />
            </div>
            <div className="px-3 pb-5 md:px-0 md:pb-0 md:pr-8">
              <p className="text-sm font-semibold text-neutral-500">
                {categoryById(featured.category)[lang].name} · {readingMinutes(featured, lang)} {T.minRead[lang]}
              </p>
              <h2 className="mt-3 text-[28px] leading-[1.1] tracking-[-0.035em] text-black md:text-[38px]">{featured[lang].title}</h2>
              <p className="mt-4 text-neutral-600">{featured[lang].description}</p>
              <span className="mt-6 inline-flex items-center gap-2 font-semibold text-black">
                {T.readArticle[lang]} <ArrowRight className="h-4 w-4 transition-transform group-hover:translate-x-0.5" aria-hidden />
              </span>
            </div>
          </Link>
        </section>

        {CATEGORIES.map((c) => (
          <section key={c.id} className="mx-auto max-w-6xl px-5 pt-20 md:px-6" aria-labelledby={`cat-${c.id}`}>
            <div className="flex items-end justify-between gap-6 border-b border-black/[0.07] pb-5">
              <div>
                <h2 id={`cat-${c.id}`} className="text-[28px] tracking-[-0.035em] text-black md:text-[34px]">
                  {c[lang].name}
                </h2>
                <p className="mt-1.5 max-w-2xl text-neutral-600">{c[lang].description}</p>
              </div>
              <Link href={categoryPath(c, lang)} className="hidden shrink-0 items-center gap-1.5 rounded-full bg-neutral-100 px-4 py-2 text-sm font-semibold transition-colors hover:bg-neutral-200 sm:inline-flex">
                {T.seeAll[lang]} <ArrowRight className="h-4 w-4" aria-hidden />
              </Link>
            </div>
            <div className="mt-8 grid gap-x-6 gap-y-10 md:grid-cols-2 lg:grid-cols-3">
              {postsIn(c.id)
                .filter((p) => p.id !== featured.id)
                .slice(0, 3)
                .map((p) => (
                  <PostCard key={p.id} p={p} lang={lang} showCategory={false} />
                ))}
            </div>
            <Link href={categoryPath(c, lang)} className="mt-8 inline-flex items-center gap-1.5 rounded-full bg-neutral-100 px-4 py-2 text-sm font-semibold sm:hidden">
              {T.seeAll[lang]} <ArrowRight className="h-4 w-4" aria-hidden />
            </Link>
          </section>
        ))}

        <section className="mx-auto max-w-6xl px-5 pb-24 pt-8 md:px-6">
          <Cta lang={lang} audience="business" />
        </section>
      </main>
    </Shell>
  );
}

export function CategoryView({ c, lang }: { c: Category; lang: BlogLang }) {
  const posts = postsIn(c.id);
  return (
    <Shell lang={lang} paths={{ es: categoryPath(c, "es"), en: categoryPath(c, "en") }}>
      <AdSenseScript />
      <JsonLd data={categoryJsonLd(c, lang)} />
      <main className="mx-auto max-w-6xl px-5 pb-24 pt-10 md:px-6 md:pt-14">
        <Breadcrumbs items={[{ name: T.blog[lang], href: blogPath(lang) }, { name: c[lang].name }]} />
        <p className="mt-10 text-sm font-semibold text-neutral-500">
          {c[lang].name} · {posts.length} {T.articles[lang]}
        </p>
        <h1 className="mt-3 max-w-4xl text-[40px] font-semibold leading-[1.04] tracking-[-0.045em] [text-wrap:balance] md:text-[64px]">{c[lang].title}</h1>
        <p className="mt-5 max-w-2xl text-lg leading-relaxed text-neutral-600">{c[lang].description}</p>
        <div className="mt-14 grid gap-x-6 gap-y-12 md:grid-cols-2 lg:grid-cols-3">
          {posts.map((p) => (
            <PostCard key={p.id} p={p} lang={lang} level="h2" showCategory={false} />
          ))}
        </div>
        <div className="mt-20 border-t border-black/[0.07] pt-10">
          <p className="mb-4 text-sm font-semibold text-neutral-500">{T.otherCategories[lang]}</p>
          <CategoryChips lang={lang} current={c} />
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
  const disclose = usesActiveAffiliate(t.body);
  return (
    <Shell lang={lang} paths={{ es: postPath(p, "es"), en: postPath(p, "en") }}>
      <AdSenseScript />
      <JsonLd data={postJsonLd(p, lang)} />
      <main>
        <article className="mx-auto max-w-6xl px-5 pt-10 md:px-6 md:pt-14">
          <Breadcrumbs items={[{ name: T.blog[lang], href: blogPath(lang) }, { name: c[lang].name, href: categoryPath(c, lang) }]} />
          <header className="mt-10 max-w-3xl">
            <Link href={categoryPath(c, lang)} className="inline-flex rounded-full bg-neutral-100 px-3.5 py-1.5 text-sm font-semibold text-black transition-colors hover:bg-neutral-200">
              {c[lang].name}
            </Link>
            <h1 className="mt-5 text-[36px] font-semibold leading-[1.06] tracking-[-0.04em] [text-wrap:balance] md:text-[54px]">{t.title}</h1>
            <p className="mt-5 text-lg leading-relaxed text-neutral-600 md:text-xl">{t.description}</p>
            <div className="mt-7 flex items-center gap-3 text-sm text-neutral-500">
              <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-black">
                <img src="/brand/promofy-symbol-white-64.png" width={64} height={64} alt="" className="h-4 w-4 object-contain" />
              </span>
              <div className="flex flex-col gap-0.5 sm:flex-row sm:items-center sm:gap-3">
                <span className="font-semibold text-black">{T.by[lang]}</span>
                <span aria-hidden className="hidden sm:inline">·</span>
                <span className="flex items-center gap-2">
                  <time dateTime={p.date}>{formatDate(p.date, lang)}</time>
                  <span aria-hidden>·</span>
                  <span>
                    {readingMinutes(p, lang)} {T.minRead[lang]}
                  </span>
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
            <figure className="mt-10 aspect-[16/9] overflow-hidden rounded-[28px] bg-neutral-100">
              <Picture p={p} lang={lang} eager sizes="(min-width: 1152px) 1104px, 94vw" />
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
              {ads && ADSENSE_SLOTS.end && <AdSlot client={ADSENSE_CLIENT} slot={ADSENSE_SLOTS.end} label={adLabel} />}
              <Cta lang={lang} audience={c.audience} />
            </div>
            {toc.length > 2 && (
              <aside className="hidden lg:block">
                <nav className="sticky top-28 mt-14" aria-label={T.onThisPage[lang]}>
                  <p className="text-xs font-semibold uppercase tracking-[0.12em] text-black">{T.onThisPage[lang]}</p>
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
          <div className="flex items-end justify-between gap-6 border-b border-black/[0.07] pb-5">
            <h2 id="keep-reading" className="text-[28px] tracking-[-0.035em] text-black md:text-[34px]">
              {T.keepReading[lang]}
            </h2>
            <Link href={categoryPath(c, lang)} className="hidden items-center gap-1.5 rounded-full bg-neutral-100 px-4 py-2 text-sm font-semibold transition-colors hover:bg-neutral-200 sm:inline-flex">
              {c[lang].name} <ArrowRight className="h-4 w-4" aria-hidden />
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

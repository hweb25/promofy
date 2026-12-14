import Link from "next/link";
import { ArrowRight, Check, ChevronDown, ChevronRight, Clock, Minus, Percent, QrCode, Radar, Scissors, Store, X } from "lucide-react";
import { JsonLd } from "@/components/JsonLd";
import { BrandLogo } from "@/components/ui";
import { Shell } from "@/components/blog/BlogPages";
import { CommissionCalculator } from "./CommissionCalculator";
import {
  CHECKED,
  COMPARE_FAQ,
  COMPARE_PATH,
  COMPETITOR_LOGOS,
  compareJsonLd,
  COPY,
  ROWS,
  SOURCES,
  WHEN_DELIVERY,
  WINS,
  type Cell,
  type CompareLang,
} from "@/lib/compare";
import { SIGNUP_URL } from "@/lib/site";

const WIN_ICONS = [Percent, Store, Radar, Clock, Scissors, QrCode];

export function ComparePage({ lang }: { lang: CompareLang }) {
  const home = lang === "es" ? "/" : "/en/";
  return (
    <Shell lang={lang} paths={COMPARE_PATH} section={{ label: COPY.breadcrumb[lang], href: COMPARE_PATH[lang] }}>
      <JsonLd data={compareJsonLd(lang)} />
      <main>
        {/* Hero */}
        <section className="mx-auto max-w-6xl px-5 pb-14 pt-10 md:px-6 md:pb-20 md:pt-14">
          <nav aria-label="Breadcrumb" className="text-sm text-neutral-500">
            <ol className="flex flex-wrap items-center gap-1.5">
              <li>
                <Link href={home} className="hover:text-black">Promofy</Link>
              </li>
              <li aria-hidden>
                <ChevronRight className="h-3.5 w-3.5" />
              </li>
              <li aria-current="page" className="text-neutral-700">{COPY.breadcrumb[lang]}</li>
            </ol>
          </nav>
          <div className="mt-10 flex flex-wrap items-center gap-x-5 gap-y-3" aria-hidden>
            <BrandLogo size="sm" mono />
            <span className="text-sm font-semibold uppercase tracking-[0.14em] text-neutral-400">vs</span>
            {COMPETITOR_LOGOS.map((c) => (
              <CompetitorLogo key={c.name} c={c} eager />
            ))}
          </div>
          <p className="mt-8 text-sm font-medium text-neutral-500">{COPY.eyebrow[lang]}</p>
          <h1 className="mt-3 max-w-4xl text-[2.6rem] font-semibold leading-[1.02] tracking-[-0.045em] text-black [text-wrap:balance] md:text-7xl">
            {COPY.h1[lang]}
          </h1>
          <p className="mt-6 max-w-2xl text-lg leading-relaxed text-neutral-600 md:text-xl">{COPY.lead[lang]}</p>
          <div className="mt-8 flex flex-wrap items-center gap-3">
            <a href={SIGNUP_URL} className="inline-flex items-center gap-2 rounded-full bg-black px-6 py-3.5 text-[15px] font-semibold text-white transition-colors hover:bg-neutral-800">
              {COPY.ctaButton[lang]} <ArrowRight className="h-4 w-4" />
            </a>
            <a href="#comparativa" className="inline-flex items-center rounded-full bg-neutral-100 px-6 py-3.5 text-[15px] font-semibold text-black transition-colors hover:bg-neutral-200">
              {lang === "es" ? "Ver la comparativa" : "See the comparison"}
            </a>
          </div>
          <p className="mt-6 text-sm text-neutral-500">
            <time dateTime={CHECKED}>{COPY.updated[lang]}</time>
          </p>

          <dl className="mt-12 grid gap-3 sm:grid-cols-3">
            {COPY.stats.map((s, i) => (
              <div key={i} className={`rounded-3xl p-6 md:p-7 ${i === 0 ? "bg-black text-white" : "bg-neutral-100 text-black"}`}>
                <dt className="sr-only">{s.label[lang]}</dt>
                <dd>
                  <span className="block text-4xl font-semibold tracking-[-0.04em] md:text-5xl">{s.value[lang]}</span>
                  <span className={`mt-2 block text-sm leading-snug ${i === 0 ? "text-white/75" : "text-neutral-600"}`}>{s.label[lang]}</span>
                </dd>
              </div>
            ))}
          </dl>
        </section>

        {/* Table */}
        <section id="comparativa" className="scroll-mt-24 border-t border-black/[0.06] bg-white py-16 md:py-24" aria-labelledby="t-table">
          <div className="mx-auto max-w-6xl px-5 md:px-6">
            <h2 id="t-table" className="text-4xl tracking-[-0.035em] text-black md:text-5xl">{COPY.tableTitle[lang]}</h2>
            <p className="mt-3 max-w-2xl text-neutral-600">{COPY.tableNote[lang]}</p>
          </div>
          <div className="mx-auto mt-10 max-w-6xl overflow-x-auto px-5 pb-2 md:px-6">
            <table className="w-full min-w-[820px] border-separate border-spacing-0 text-left text-sm">
              <caption className="sr-only">{COPY.h1[lang]}</caption>
              <thead>
                <tr>
                  <th scope="col" className="sticky left-0 z-10 w-[19%] bg-white pb-4 pr-4 align-bottom text-xs font-semibold uppercase tracking-[0.12em] text-neutral-500">
                    {lang === "es" ? "Concepto" : "Feature"}
                  </th>
                  <th scope="col" className="w-[24%] rounded-t-2xl bg-black px-5 pb-4 pt-5 align-bottom text-base font-semibold text-white">
                    <BrandLogo size="sm" dark mono />
                    <span className="sr-only">Promofy</span>
                  </th>
                  {COMPETITOR_LOGOS.map((c) => (
                    <th key={c.name} scope="col" className="w-[19%] px-5 pb-4 align-bottom text-black">
                      <span className="flex h-8 items-end">
                        <CompetitorLogo c={c} />
                      </span>
                      <span className="mt-2 block text-xs font-semibold text-neutral-500">{c.name}</span>
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {ROWS.map((r, i) => {
                  const last = i === ROWS.length - 1;
                  return (
                    <tr key={i}>
                      <th scope="row" className="sticky left-0 z-10 border-t border-black/[0.07] bg-white py-5 pr-4 align-top font-semibold text-black">
                        {r.label[lang]}
                      </th>
                      <td className={`border-t border-black/[0.07] bg-neutral-100 px-5 py-5 align-top ${last ? "rounded-b-2xl" : ""}`}>
                        <CellView cell={r.promofy} lang={lang} strong />
                      </td>
                      {r.others.map((c, j) => (
                        <td key={j} className="border-t border-black/[0.07] px-5 py-5 align-top">
                          <CellView cell={c} lang={lang} />
                        </td>
                      ))}
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          <p className="mx-auto mt-4 max-w-6xl px-5 text-xs text-neutral-500 md:hidden">{lang === "es" ? "Desliza la tabla para ver todas las apps →" : "Swipe the table to see every app →"}</p>
        </section>

        {/* Calculator */}
        <section className="bg-white pb-16 md:pb-24" aria-labelledby="t-calc">
          <div className="mx-auto max-w-6xl px-5 md:px-6">
            <h2 id="t-calc" className="text-4xl tracking-[-0.035em] text-black md:text-5xl">{COPY.calcTitle[lang]}</h2>
            <p className="mt-3 max-w-2xl text-neutral-600">{COPY.calcText[lang]}</p>
            <div className="mt-10">
              <CommissionCalculator lang={lang} />
            </div>
          </div>
        </section>

        {/* Where Promofy wins */}
        <section className="border-t border-black/[0.06] py-16 md:py-24" aria-labelledby="t-wins">
          <div className="mx-auto max-w-6xl px-5 md:px-6">
            <h2 id="t-wins" className="text-4xl tracking-[-0.035em] text-black md:text-5xl">{COPY.winsTitle[lang]}</h2>
            <div className="mt-10 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
              {WINS.map((w, i) => {
                const Icon = WIN_ICONS[i];
                return (
                  <div key={i} className="rounded-3xl bg-neutral-100 p-7">
                    <span className="grid h-11 w-11 place-items-center rounded-2xl bg-black text-white">
                      <Icon className="h-5 w-5" aria-hidden />
                    </span>
                    <h3 className="mt-6 text-xl font-semibold tracking-[-0.02em] text-black">{w.title[lang]}</h3>
                    <p className="mt-2 leading-relaxed text-neutral-600">{w.text[lang]}</p>
                  </div>
                );
              })}
            </div>

            <div className="mt-12 grid gap-8 rounded-3xl border border-black/[0.08] p-7 md:grid-cols-[1fr_1fr] md:p-10">
              <div>
                <h2 className="text-2xl font-semibold tracking-[-0.025em] text-black md:text-3xl">{WHEN_DELIVERY.title[lang]}</h2>
                <ul className="mt-5 space-y-3">
                  {WHEN_DELIVERY.points.map((p, i) => (
                    <li key={i} className="flex gap-3 leading-relaxed text-neutral-700">
                      <Check className="mt-1 h-4 w-4 shrink-0 text-black" aria-hidden />
                      {p[lang]}
                    </li>
                  ))}
                </ul>
              </div>
              <p className="self-center rounded-2xl bg-neutral-100 p-6 text-lg font-medium leading-relaxed text-black">{WHEN_DELIVERY.together[lang]}</p>
            </div>
          </div>
        </section>

        {/* FAQ */}
        <section className="border-t border-black/[0.06] py-16 md:py-24" aria-labelledby="t-faq">
          <div className="mx-auto max-w-3xl px-5 md:px-6">
            <h2 id="t-faq" className="text-4xl tracking-[-0.035em] text-black md:text-5xl">{COPY.faqTitle[lang]}</h2>
            <div className="mt-8 divide-y divide-black/[0.08] border-y border-black/[0.08]">
              {COMPARE_FAQ.map((f, i) => (
                <details key={i} className="group py-5" open={i === 0}>
                  <summary className="flex cursor-pointer list-none items-start justify-between gap-6 text-lg font-semibold text-black [&::-webkit-details-marker]:hidden">
                    <h3>{f.q[lang]}</h3>
                    <ChevronDown className="mt-1 h-5 w-5 shrink-0 text-neutral-500 transition-transform group-open:rotate-180" aria-hidden />
                  </summary>
                  <p className="mt-3 leading-relaxed text-neutral-600">{f.a[lang]}</p>
                </details>
              ))}
            </div>

            <h2 className="mt-14 text-sm font-semibold uppercase tracking-[0.12em] text-black">{COPY.sourcesTitle[lang]}</h2>
            <ol className="mt-4 list-decimal space-y-2 pl-5 text-sm text-neutral-600">
              {SOURCES.map((s) => (
                <li key={s.url}>
                  <a href={s.url} rel="noopener" target="_blank" className="underline decoration-neutral-300 underline-offset-2 hover:text-black">
                    {s.title[lang]}
                  </a>
                </li>
              ))}
            </ol>
            <p className="mt-6 text-xs leading-relaxed text-neutral-500">{COPY.disclaimer[lang]}</p>
          </div>
        </section>

        {/* CTA */}
        <section className="px-5 pb-20 md:px-6">
          <div className="mx-auto max-w-6xl rounded-[2rem] bg-black px-7 py-14 text-center text-white md:py-20">
            <h2 className="mx-auto max-w-2xl text-4xl tracking-[-0.035em] [text-wrap:balance] md:text-5xl">{COPY.ctaTitle[lang]}</h2>
            <p className="mx-auto mt-4 max-w-xl text-lg text-white/75">{COPY.ctaText[lang]}</p>
            <a href={SIGNUP_URL} className="mt-8 inline-flex items-center gap-2 rounded-full bg-white px-7 py-3.5 text-[15px] font-semibold text-black transition-colors hover:bg-neutral-200">
              {COPY.ctaButton[lang]} <ArrowRight className="h-4 w-4" />
            </a>
          </div>
        </section>
      </main>
    </Shell>
  );
}

function CompetitorLogo({ c, eager = false }: { c: (typeof COMPETITOR_LOGOS)[number]; eager?: boolean }) {
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={c.src} alt={c.name} width={c.width} height={c.height} style={{ height: c.h, width: "auto" }} loading={eager ? "eager" : "lazy"} decoding="async" />
  );
}

function CellView({ cell, lang, strong = false }: { cell: Cell; lang: CompareLang; strong?: boolean }) {
  const Icon = cell.tone === "good" ? Check : cell.tone === "bad" ? X : Minus;
  const badge =
    cell.tone === "good" ? "bg-black text-white" : cell.tone === "bad" ? "bg-neutral-200 text-neutral-600" : "bg-transparent text-neutral-400";
  return (
    <div className="flex items-start gap-2.5">
      <span className={`mt-0.5 grid h-5 w-5 shrink-0 place-items-center rounded-full ${badge}`} aria-hidden>
        <Icon className="h-3 w-3" strokeWidth={3} />
      </span>
      <span className={`leading-snug ${strong ? "font-semibold text-black" : "text-neutral-700"}`}>{cell.text[lang]}</span>
    </div>
  );
}

"use client";

import Link from "next/link";
import { ArrowLeft } from "lucide-react";
import { LangSwitch, useLang } from "@/lib/i18n";
import { BrandLogo } from "@/components/ui";
import { CONTACT_EMAIL, LEGAL_UPDATED, LegalSection, SUPPORT_EMAIL } from "@/lib/legal";

// Shared layout for /privacidad, /terminos and /eliminar-cuenta.
export function LegalPage({
  title,
  intro,
  sections,
}: {
  title: { es: string; en: string };
  intro: { es: string; en: string };
  sections: LegalSection[];
}) {
  const { lang } = useLang();
  const t = (v: { es: string; en: string }) => (lang === "es" ? v.es : v.en);
  // "{email}" → privacy address, "{support}" → support address (both as links).
  const withEmail = (s: string) =>
    s.split(/(\{email\}|\{support\})/).map((part, i) => {
      if (part !== "{email}" && part !== "{support}") return part;
      const addr = part === "{email}" ? CONTACT_EMAIL : SUPPORT_EMAIL;
      return <a key={i} href={`mailto:${addr}`} className="text-black underline">{addr}</a>;
    });

  return (
    <div className="min-h-screen bg-white text-ink-900">
      <header className="border-b border-ink-100">
        <div className="mx-auto max-w-3xl px-6 py-4 flex items-center justify-between gap-4">
          <Link href="/" aria-label="Promofy"><BrandLogo size="sm" mono /></Link>
          <LangSwitch only={["es", "en"]} />
        </div>
      </header>

      <main className="mx-auto max-w-3xl px-6 py-12">
        <Link href="/" className="inline-flex items-center gap-2 text-sm text-ink-400 hover:text-ink-900">
          <ArrowLeft className="w-4 h-4" /> {lang === "es" ? "Inicio" : "Home"}
        </Link>
        <h1 className="mt-6 text-4xl font-semibold">{t(title)}</h1>
        <p className="mt-2 text-sm text-ink-400">
          {lang === "es" ? "Última actualización: " : "Last updated: "}{t(LEGAL_UPDATED)}
        </p>
        <p className="mt-6 text-lg text-ink-600 leading-relaxed">{withEmail(t(intro))}</p>

        {sections.map((s, i) => {
          const v = lang === "es" ? s.es : s.en;
          return (
            <section key={i} className="mt-10">
              <h2 className="text-xl font-semibold">{v.h}</h2>
              {v.p.map((p, j) =>
                p.startsWith("• ") ? (
                  <p key={j} className="mt-2 pl-4 text-ink-600 leading-relaxed">{withEmail(p)}</p>
                ) : (
                  <p key={j} className="mt-3 text-ink-600 leading-relaxed">{withEmail(p)}</p>
                )
              )}
            </section>
          );
        })}

        <nav className="mt-16 pt-8 border-t border-ink-100 flex flex-wrap gap-6 text-sm text-ink-400">
          <Link href="/privacidad" className="hover:text-ink-900">{lang === "es" ? "Privacidad" : "Privacy"}</Link>
          <Link href="/terminos" className="hover:text-ink-900">{lang === "es" ? "Términos" : "Terms"}</Link>
          <Link href="/eliminar-cuenta" className="hover:text-ink-900">{lang === "es" ? "Eliminar cuenta" : "Delete account"}</Link>
          <Link href="/soporte" className="hover:text-ink-900">{lang === "es" ? "Soporte" : "Support"}</Link>
          <a href={`mailto:${CONTACT_EMAIL}`} className="hover:text-ink-900">{CONTACT_EMAIL}</a>
        </nav>
      </main>
    </div>
  );
}

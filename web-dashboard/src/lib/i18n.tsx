"use client";

import { createContext, useContext, useEffect, useState } from "react";
import { es } from "./i18n-es";
import { fr } from "./i18n-fr";
import { ar } from "./i18n-ar";
import { format as dfFormat, formatDistanceToNow } from "date-fns";
import { arMA as dfAr, es as dfEs, fr as dfFr } from "date-fns/locale";


/**
 * Four languages: Spanish (default), English, French and Arabic (right to left).
 * Text is written in English in the code and wrapped in tr("…");
 * the other versions come from i18n-es.ts, i18n-fr.ts and i18n-ar.ts
 * (a text missing there is shown in English).
 * Placeholders: tr("{n} deals", { n: 3 }).
 */
export type Lang = "es" | "en" | "fr" | "ar";
export const LANGS: Lang[] = ["es", "en", "fr", "ar"];
const DICT: Record<Lang, Record<string, string> | null> = { es, en: null, fr, ar };
const isLang = (v: unknown): v is Lang => LANGS.includes(v as Lang);
/** Arabic is written right to left. */
export const dirOf = (l: Lang) => (l === "ar" ? "rtl" : "ltr");

let current: Lang = "es";
const KEY = "promofy.lang";

export function getLang(): Lang {
  return current;
}

export function tr(en: string, vars?: Record<string, string | number>): string {
  let s = DICT[current]?.[en] ?? en;
  if (vars) for (const [k, v] of Object.entries(vars)) s = s.split(`{${k}}`).join(String(v));
  return s;
}

/** Locale for dates and numbers. */
export function locale(): string {
  return { es: "es-MX", en: "en-US", fr: "fr-MA", ar: "ar-MA" }[current];
}

const Ctx = createContext<{ lang: Lang; setLang: (l: Lang) => void }>({ lang: "es", setLang: () => {} });

export function LangProvider({ children }: { children: React.ReactNode }) {
  const [lang, setLangState] = useState<Lang>("es");

  useEffect(() => {
    const saved = (typeof window !== "undefined" && window.localStorage.getItem(KEY)) as Lang | null;
    const initial: Lang = isLang(saved) ? saved : "es";
    current = initial;
    setLangState(initial);
  }, []);

  const setLang = (l: Lang) => {
    current = l;
    window.localStorage.setItem(KEY, l);
    document.documentElement.lang = l;
    document.documentElement.dir = dirOf(l);
    setLangState(l);
  };

  useEffect(() => {
    document.documentElement.lang = lang;
    document.documentElement.dir = dirOf(lang);
  }, [lang]);

  current = lang;
  // Remount on change so every tr() call picks up the new language.
  return (
    <Ctx.Provider value={{ lang, setLang }}>
      <div key={lang} className="contents">
        {children}
      </div>
    </Ctx.Provider>
  );
}

export function useLang() {
  return useContext(Ctx);
}

/** Saves the language choice without re-rendering, for links that open the other language's page. */
export function rememberLang(l: Lang) {
  try {
    window.localStorage.setItem(KEY, l);
  } catch {
    /* storage off: the URL still decides the language */
  }
}

/** Small ES | EN | FR | AR switch (only: the languages a page has, e.g. legal pages). */
export function LangSwitch({ className = "", dark = false, only = LANGS }: { className?: string; dark?: boolean; only?: Lang[] }) {
  const { lang, setLang } = useLang();
  const base = dark ? "bg-white/10 text-white/60" : "bg-white text-ink-400";
  const on = dark ? "bg-white text-ink-900" : "bg-ink-900 text-white";
  return (
    <div className={`inline-flex items-center rounded-full p-1 text-xs font-bold ${base} ${className}`}>
      {only.map((l) => (
        <button
          key={l}
          type="button"
          onClick={() => setLang(l)}
          className={`rounded-full ${only.length > 2 ? "px-2.5" : "px-3"} py-1.5 transition ${lang === l ? on : "hover:opacity-80"}`}
          aria-pressed={lang === l}
        >
          {l.toUpperCase()}
        </button>
      ))}
    </div>
  );
}

// Dates: same patterns as date-fns, day first in Spanish, French and Arabic.

const DF_LOCALE = { es: dfEs, fr: dfFr, ar: dfAr, en: undefined } as const;
const ES_PATTERNS: Record<string, string> = {
  "MMM d": "d MMM",
  "MMMM d": "d 'de' MMMM",
  "MMM d, HH:mm": "d MMM, HH:mm",
  "EEE, MMM d": "EEE d MMM",
  "MMM d, yyyy": "d MMM yyyy",
  "EEE MMM d": "EEE d MMM",
};

export function fmt(date: Date | number, pattern: string): string {
  if (current !== "en") {
    const p = ES_PATTERNS[pattern] ?? pattern;
    // "d 'de' MMMM" is Spanish; French and Arabic just say "18 décembre".
    return dfFormat(date, current === "es" ? p : p.replace(" 'de' ", " "), { locale: DF_LOCALE[current] });
  }
  return dfFormat(date, pattern);
}

/** "in 20 minutes" / "en 20 minutos", "2 hours ago" / "hace 2 horas". */
export function fromNow(date: Date): string {
  return formatDistanceToNow(date, { addSuffix: true, locale: DF_LOCALE[current] });
}

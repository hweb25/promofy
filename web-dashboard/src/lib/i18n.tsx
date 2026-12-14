"use client";

import { createContext, useContext, useEffect, useState } from "react";
import { es } from "./i18n-es";
import { format as dfFormat, formatDistanceToNow } from "date-fns";
import { es as dfEs } from "date-fns/locale";


/**
 * Two languages: Spanish (default) and English.
 * Text is written in English in the code and wrapped in tr("…");
 * the Spanish version comes from the dictionary in i18n-es.ts.
 * Placeholders: tr("{n} deals", { n: 3 }).
 */
export type Lang = "es" | "en";

let current: Lang = "es";
const KEY = "promofy.lang";

export function getLang(): Lang {
  return current;
}

export function tr(en: string, vars?: Record<string, string | number>): string {
  let s = current === "es" ? es[en] ?? en : en;
  if (vars) for (const [k, v] of Object.entries(vars)) s = s.split(`{${k}}`).join(String(v));
  return s;
}

/** Locale for dates and numbers. */
export function locale(): string {
  return current === "es" ? "es-MX" : "en-US";
}

const Ctx = createContext<{ lang: Lang; setLang: (l: Lang) => void }>({ lang: "es", setLang: () => {} });

export function LangProvider({ children }: { children: React.ReactNode }) {
  const [lang, setLangState] = useState<Lang>("es");

  useEffect(() => {
    const saved = (typeof window !== "undefined" && window.localStorage.getItem(KEY)) as Lang | null;
    const initial: Lang = saved === "en" || saved === "es" ? saved : "es";
    current = initial;
    setLangState(initial);
  }, []);

  const setLang = (l: Lang) => {
    current = l;
    window.localStorage.setItem(KEY, l);
    document.documentElement.lang = l;
    setLangState(l);
  };

  useEffect(() => {
    document.documentElement.lang = lang;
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

/** Small ES | EN switch. */
export function LangSwitch({ className = "", dark = false }: { className?: string; dark?: boolean }) {
  const { lang, setLang } = useLang();
  const base = dark ? "bg-white/10 text-white/60" : "bg-white text-ink-400";
  const on = dark ? "bg-white text-ink-900" : "bg-ink-900 text-white";
  return (
    <div className={`inline-flex items-center rounded-full p-1 text-xs font-bold ${base} ${className}`}>
      {(["es", "en"] as Lang[]).map((l) => (
        <button
          key={l}
          type="button"
          onClick={() => setLang(l)}
          className={`rounded-full px-3 py-1.5 transition ${lang === l ? on : "hover:opacity-80"}`}
          aria-pressed={lang === l}
        >
          {l.toUpperCase()}
        </button>
      ))}
    </div>
  );
}

// Dates: same patterns as date-fns, shown the Spanish way when needed.

const ES_PATTERNS: Record<string, string> = {
  "MMM d": "d MMM",
  "MMMM d": "d 'de' MMMM",
  "MMM d, HH:mm": "d MMM, HH:mm",
  "EEE, MMM d": "EEE d MMM",
  "MMM d, yyyy": "d MMM yyyy",
  "EEE MMM d": "EEE d MMM",
};

export function fmt(date: Date | number, pattern: string): string {
  if (current === "es") return dfFormat(date, ES_PATTERNS[pattern] ?? pattern, { locale: dfEs });
  return dfFormat(date, pattern);
}

/** "in 20 minutes" / "en 20 minutos", "2 hours ago" / "hace 2 horas". */
export function fromNow(date: Date): string {
  return formatDistanceToNow(date, { addSuffix: true, locale: current === "es" ? dfEs : undefined });
}

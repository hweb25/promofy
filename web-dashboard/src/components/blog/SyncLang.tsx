"use client";

import { useEffect } from "react";
import { useLang, type Lang } from "@/lib/i18n";

/**
 * Blog pages have their language in the URL (/blog or /en/blog). This keeps
 * the site's language setting (and <html lang>) in step with the page, so
 * the landing page opens in the same language afterwards.
 */
export function SyncLang({ lang }: { lang: Lang }) {
  const { lang: current, setLang } = useLang();
  useEffect(() => {
    if (current !== lang) setLang(lang);
  }, [current, lang, setLang]);
  return null;
}

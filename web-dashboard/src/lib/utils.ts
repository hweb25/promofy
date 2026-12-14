import { getLang, locale, tr } from "@/lib/i18n";
import { clsx, type ClassValue } from "clsx";
import { twMerge } from "tailwind-merge";
import type { Promotion } from "@/types";

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs));
}

export function formatDistance(meters: number): string {
  if (meters < 1000) return `${Math.round(meters)}m`;
  return `${(meters / 1000).toFixed(1)}km`;
}

export function formatCurrency(amount: number): string {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
  }).format(amount);
}

export function formatNumber(n: number): string {
  return new Intl.NumberFormat(locale(), { notation: n >= 10000 ? "compact" : "standard" }).format(n);
}

export function pct(part: number, whole: number): number {
  if (!whole) return 0;
  return Math.round((part / whole) * 1000) / 10;
}

/** Human label for a promotion's offer, e.g. "20% OFF", "2x1". */
export function offerLabel(p: Pick<Promotion, "discount_type" | "discount_value">): string {
  switch (p.discount_type) {
    case "percentage":
      return getLang() === "es" ? `-${Number(p.discount_value ?? 0)}%` : `${Number(p.discount_value ?? 0)}% OFF`;
    case "fixed":
      return getLang() === "es" ? `-$${Number(p.discount_value ?? 0)}` : `$${Number(p.discount_value ?? 0)} OFF`;
    case "bogo":
      return "2x1";
    case "three_for_two":
      return "3x2";
    case "free_item":
      return tr("FREE");
    case "birthday":
      return tr("BIRTHDAY");
    case "free_delivery":
      return tr("FREE DELIVERY");
    default:
      return tr("DEAL");
  }
}

/** Status after taking dates into account (DB may still say "active" for an ended promo). */
export function effectiveStatus(p: Pick<Promotion, "status" | "starts_at" | "ends_at">): Promotion["status"] | "scheduled" {
  const now = Date.now();
  if (p.status === "active" && new Date(p.ends_at).getTime() < now) return "expired";
  if (p.status === "active" && new Date(p.starts_at).getTime() > now) return "scheduled";
  return p.status;
}

export function greeting(): string {
  const h = new Date().getHours();
  if (h < 12) return tr("Good morning");
  if (h < 18) return tr("Good afternoon");
  return tr("Good evening");
}

export function downloadCsv(filename: string, rows: (string | number)[][]) {
  const csv = rows
    .map((r) => r.map((v) => `"${String(v ?? "").replace(/"/g, '""')}"`).join(","))
    .join("\n");
  const blob = new Blob([csv], { type: "text/csv;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}

import { fmt } from "@/lib/i18n";
import { format, startOfDay, subDays } from "date-fns";
import { supabase } from "@/lib/supabase";
import type { AnalyticsEvent, Redemption } from "@/types";

/** All analytics events for a business since `days` ago (paginated past Supabase's 1000-row cap). */
export async function fetchEvents(businessId: string, days: number): Promise<AnalyticsEvent[]> {
  const since = startOfDay(subDays(new Date(), days - 1)).toISOString();
  const pageSize = 1000;
  const out: AnalyticsEvent[] = [];
  for (let page = 0; page < 20; page++) {
    const { data, error } = await supabase
      .from("analytics_events")
      .select("event_type, promotion_id, created_at")
      .eq("business_id", businessId)
      .gte("created_at", since)
      .order("created_at", { ascending: true })
      .range(page * pageSize, page * pageSize + pageSize - 1);
    if (error || !data) break;
    out.push(...(data as AnalyticsEvent[]));
    if (data.length < pageSize) break;
  }
  return out;
}

export async function fetchRedemptions(businessId: string, limit = 20): Promise<Redemption[]> {
  const { data } = await supabase
    .from("redemptions")
    .select("*, promotions(title), profiles:consumer_id(full_name)")
    .eq("business_id", businessId)
    .order("claimed_at", { ascending: false })
    .limit(limit);
  return (data as Redemption[]) ?? [];
}

export const EVENT_TYPES = {
  notification_sent: { label: "Notifications sent", color: "#151412" },
  notification_opened: { label: "Opened", color: "#8fb5ff" },
  promotion_viewed: { label: "Views", color: "#aaa49b" },
  offer_claimed: { label: "Claimed", color: "#5c8fff" },
  offer_redeemed: { label: "Redeemed", color: "#1a45b5" },
} as const;
export type EventKey = keyof typeof EVENT_TYPES;

/** Buckets events per day for the last `days` days. */
export function bucketByDay(events: AnalyticsEvent[], days: number) {
  const start = startOfDay(subDays(new Date(), days - 1));
  const labels: string[] = [];
  const index = new Map<string, number>();
  for (let i = 0; i < days; i++) {
    const d = subDays(new Date(), days - 1 - i);
    const k = format(d, "yyyy-MM-dd");
    index.set(k, i);
    labels.push(fmt(d, "MMM d"));
  }
  const series = Object.fromEntries(
    (Object.keys(EVENT_TYPES) as EventKey[]).map((k) => [k, new Array(days).fill(0) as number[]])
  ) as Record<EventKey, number[]>;

  for (const e of events) {
    const t = new Date(e.created_at);
    if (t < start) continue;
    const i = index.get(format(t, "yyyy-MM-dd"));
    if (i === undefined) continue;
    const arr = series[e.event_type as EventKey];
    if (arr) arr[i]++;
  }
  return { labels, series };
}

export function countBy(events: AnalyticsEvent[]) {
  const c: Record<string, number> = {};
  for (const e of events) c[e.event_type] = (c[e.event_type] ?? 0) + 1;
  return c;
}

/** % change between the second half and first half of a series. */
export function trend(values: number[]): number | null {
  if (values.length < 2) return null;
  const mid = Math.floor(values.length / 2);
  const a = values.slice(0, mid).reduce((s, v) => s + v, 0);
  const b = values.slice(mid).reduce((s, v) => s + v, 0);
  if (!a) return b ? 100 : null;
  return Math.round(((b - a) / a) * 100);
}

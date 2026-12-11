"use client";

import { fromNow, tr } from "@/lib/i18n";

import { useEffect, useMemo, useState } from "react";
import {
  Bell,
  CheckCircle2,
  Download,
  Eye,
  Hand,
  MousePointerClick,
  Target,
  TrendingUp,
  Trophy,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { bucketByDay, countBy, EVENT_TYPES, EventKey, fetchEvents, trend } from "@/lib/data";
import { cn, downloadCsv, formatNumber, offerLabel, pct } from "@/lib/utils";
import type { AnalyticsEvent, Promotion } from "@/types";
import { AreaChart, EmptyState, PageHeader, PageSkeleton, Segmented, StatCard, StatusBadge } from "@/components/ui";

const FUNNEL: { key: EventKey; icon: typeof Bell }[] = [
  { key: "notification_sent", icon: Bell },
  { key: "notification_opened", icon: Eye },
  { key: "promotion_viewed", icon: MousePointerClick },
  { key: "offer_claimed", icon: Hand },
  { key: "offer_redeemed", icon: CheckCircle2 },
];

export default function AnalyticsPage() {
  const { business, loading: bizLoading } = useBusiness();
  const [days, setDays] = useState(30);
  const [events, setEvents] = useState<AnalyticsEvent[]>([]);
  const [promos, setPromos] = useState<Promotion[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (bizLoading) return;
    if (!business) {
      setLoading(false);
      return;
    }
    setLoading(true);
    (async () => {
      const [ev, p] = await Promise.all([
        fetchEvents(business.id, days),
        supabase.from("promotions").select("*").eq("business_id", business.id).order("created_at", { ascending: false }),
      ]);
      setEvents(ev);
      setPromos((p.data as Promotion[]) ?? []);
      setLoading(false);
    })();
  }, [business, bizLoading, days]);

  const chart = useMemo(() => bucketByDay(events, days), [events, days]);
  const counts = useMemo(() => countBy(events), [events]);

  const perPromo = useMemo(() => {
    const m = new Map<string, Record<string, number>>();
    for (const e of events) {
      if (!e.promotion_id) continue;
      const row = m.get(e.promotion_id) ?? {};
      row[e.event_type] = (row[e.event_type] ?? 0) + 1;
      m.set(e.promotion_id, row);
    }
    return promos
      .map((p) => {
        const c = m.get(p.id) ?? {};
        const sent = c.notification_sent ?? 0;
        const opened = c.notification_opened ?? 0;
        const views = c.promotion_viewed ?? 0;
        const claimed = c.offer_claimed ?? 0;
        const redeemed = c.offer_redeemed ?? 0;
        return { p, sent, opened, views, claimed, redeemed, conv: pct(redeemed, sent || views || claimed) };
      })
      .sort((a, b) => b.redeemed - a.redeemed || b.claimed - a.claimed);
  }, [events, promos]);

  const hourly = useMemo(() => {
    const h = new Array(24).fill(0) as number[];
    for (const e of events) if (e.event_type === "offer_redeemed" || e.event_type === "offer_claimed") h[new Date(e.created_at).getHours()]++;
    return h;
  }, [events]);

  if (bizLoading || (loading && !events.length)) return <PageSkeleton />;
  if (!business) return <EmptyState icon={Target} title={tr("No business yet")} text={tr("Set up your business to see analytics.")} />;

  const sent = counts.notification_sent ?? 0;
  const opened = counts.notification_opened ?? 0;
  const claimed = counts.offer_claimed ?? 0;
  const redeemed = counts.offer_redeemed ?? 0;
  const funnelMax = Math.max(1, ...FUNNEL.map((f) => counts[f.key] ?? 0));
  const peakHour = hourly.indexOf(Math.max(...hourly));
  const hourMax = Math.max(1, ...hourly);
  const best = perPromo.find((r) => r.redeemed > 0);

  function exportCsv() {
    const rows: (string | number)[][] = [[tr("Date"), ...FUNNEL.map((f) => tr(EVENT_TYPES[f.key].label))]];
    chart.labels.forEach((l, i) => rows.push([l, ...FUNNEL.map((f) => chart.series[f.key][i])]));
    rows.push([]);
    rows.push(["Promotion", "Status", "Sent", "Opened", "Views", "Claimed", "Redeemed", "Conversion %"].map((h) => tr(h)));
    perPromo.forEach((r) => rows.push([r.p.title, r.p.status, r.sent, r.opened, r.views, r.claimed, r.redeemed, r.conv]));
    downloadCsv(`promofy-analytics-${days}d.csv`, rows);
  }

  return (
    <div className="space-y-6">
      <PageHeader
        title={tr("Analytics")}
        subtitle={tr("Track how your promotions turn nearby people into customers")}
        actions={
          <>
            <Segmented
              value={days}
              onChange={setDays}
              options={[
                { value: 7, label: tr("7d") },
                { value: 30, label: tr("30d") },
                { value: 90, label: tr("90d") },
              ]}
            />
            <button onClick={exportCsv} className="btn-secondary">
              <Download className="w-4 h-4" /> {tr("Export CSV")}
            </button>
          </>
        }
      />

      <div className={cn("grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4 transition-opacity", loading && "opacity-50")}>
        <StatCard label={tr("Reach")} value={formatNumber(sent)} icon={Bell} tone="violet" series={chart.series.notification_sent} delta={trend(chart.series.notification_sent)} hint={tr("notifications delivered")} />
        <StatCard label={tr("Open rate")} value={`${pct(opened, sent)}%`} icon={Eye} tone="blue" series={chart.series.notification_opened} hint={tr("{n} opened", { n: formatNumber(opened) })} />
        <StatCard label={tr("Claimed offers")} value={formatNumber(claimed)} icon={Hand} tone="primary" series={chart.series.offer_claimed} delta={trend(chart.series.offer_claimed)} />
        <StatCard label={tr("Redeemed in store")} value={formatNumber(redeemed)} icon={CheckCircle2} tone="green" series={chart.series.offer_redeemed} delta={trend(chart.series.offer_redeemed)} hint={tr("{n}% of claims", { n: pct(redeemed, claimed) })} />
      </div>

      <section className="card p-6">
        <div className="mb-4">
          <h2 className="card-title">{tr("Performance over time")}</h2>
          <p className="text-sm text-ink-500">{tr("Click a legend item to show or hide it")}</p>
        </div>
        {events.length === 0 ? (
          <EmptyState icon={TrendingUp} title={tr("No data in this period")} text={tr("Try a longer range, or publish a promotion to start collecting data.")} />
        ) : (
          <AreaChart
            labels={chart.labels}
            series={FUNNEL.map((f) => ({ key: f.key, label: tr(EVENT_TYPES[f.key].label), color: EVENT_TYPES[f.key].color, values: chart.series[f.key] }))}
            height={300}
          />
        )}
      </section>

      <div className="grid grid-cols-1 xl:grid-cols-2 gap-6">
        {/* Funnel */}
        <section className="card p-6">
          <h2 className="card-title mb-5">{tr("Conversion funnel")}</h2>
          <div className="space-y-3">
            {FUNNEL.map((f, i) => {
              const v = counts[f.key] ?? 0;
              const prev = i > 0 ? counts[FUNNEL[i - 1].key] ?? 0 : null;
              const meta = EVENT_TYPES[f.key];
              return (
                <div key={f.key} className="flex items-center gap-4">
                  <div className="w-9 h-9 rounded-xl flex items-center justify-center flex-shrink-0" style={{ background: `${meta.color}15`, color: meta.color }}>
                    <f.icon className="w-4 h-4" />
                  </div>
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center justify-between text-sm mb-1">
                      <span className="text-ink-600">{tr(meta.label)}</span>
                      <span className="font-bold">
                        {formatNumber(v)}
                        {prev !== null && <span className="text-xs font-medium text-ink-400 ml-2">{pct(v, prev)}%</span>}
                      </span>
                    </div>
                    <div className="h-3 bg-ink-50 rounded-full overflow-hidden">
                      <div className="h-full rounded-full transition-all duration-700" style={{ width: `${(v / funnelMax) * 100}%`, background: meta.color }} />
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </section>

        {/* Peak hours */}
        <section className="card p-6">
          <div className="flex items-start justify-between mb-5">
            <div>
              <h2 className="card-title">{tr("Busiest hours")}</h2>
              <p className="text-sm text-ink-500">{tr("When customers claim and redeem offers")}</p>
            </div>
            {hourly[peakHour] > 0 && (
              <span className="chip bg-primary-50 text-primary-600">{tr("Peak {h}:00", { h: String(peakHour).padStart(2, "0") })}</span>
            )}
          </div>
          <div className="flex items-end gap-1 h-40">
            {hourly.map((v, h) => (
              <div key={h} className="flex-1 flex flex-col items-center justify-end h-full group relative">
                <div
                  className={cn("w-full rounded-t-md transition-all", h === peakHour && v > 0 ? "bg-primary-500" : "bg-primary-200 group-hover:bg-primary-300")}
                  style={{ height: `${Math.max(3, (v / hourMax) * 100)}%` }}
                />
                <span className="absolute -top-6 hidden group-hover:block text-[11px] font-semibold bg-ink-900 text-white px-1.5 py-0.5 rounded">{v}</span>
              </div>
            ))}
          </div>
          <div className="flex justify-between text-[11px] text-ink-300 mt-2">
            <span>00</span>
            <span>06</span>
            <span>12</span>
            <span>18</span>
            <span>23</span>
          </div>
          {best && (
            <div className="mt-6 p-4 rounded-2xl bg-secondary-50 flex items-center gap-3">
              <Trophy className="w-5 h-5 text-secondary-600 flex-shrink-0" />
              <p className="text-sm text-secondary-700">
                {tr(best.redeemed === 1 ? "{title} is your top performer with 1 in-store redemption." : "{title} is your top performer with {n} in-store redemptions.", { title: best.p.title, n: best.redeemed })}
              </p>
            </div>
          )}
        </section>
      </div>

      {/* Per-promotion table */}
      <section className="card overflow-hidden">
        <div className="p-6 pb-4">
          <h2 className="card-title">{tr("Promotion performance")}</h2>
          <p className="text-sm text-ink-500">Last {days} days, sorted by redemptions</p>
        </div>
        {perPromo.length === 0 ? (
          <EmptyState icon={Target} title={tr("No promotions yet")} />
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="text-left text-xs uppercase tracking-[0.1em] text-ink-400 border-y border-ink-100 bg-ink-50/60">
                  <th className="px-6 py-3 font-semibold">{tr("Promotion")}</th>
                  <th className="px-4 py-3 font-semibold text-right">{tr("Sent")}</th>
                  <th className="px-4 py-3 font-semibold text-right">{tr("Opened")}</th>
                  <th className="px-4 py-3 font-semibold text-right">{tr("Claimed")}</th>
                  <th className="px-4 py-3 font-semibold text-right">{tr("Redeemed")}</th>
                  <th className="px-6 py-3 font-semibold">{tr("Conversion")}</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-ink-50">
                {perPromo.map((r, i) => (
                  <tr key={r.p.id} className="hover:bg-ink-50/60">
                    <td className="px-6 py-3">
                      <div className="flex items-center gap-3">
                        <span className="w-6 text-xs font-bold text-ink-300">#{i + 1}</span>
                        <span className="chip bg-primary-50 text-primary-600 font-bold">{offerLabel(r.p)}</span>
                        <div className="min-w-0">
                          <div className="font-semibold truncate max-w-[220px]">{r.p.title}</div>
                          <StatusBadge promo={r.p} />
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3 text-right tabular-nums">{r.sent}</td>
                    <td className="px-4 py-3 text-right tabular-nums">{r.opened}</td>
                    <td className="px-4 py-3 text-right tabular-nums">{r.claimed}</td>
                    <td className="px-4 py-3 text-right tabular-nums font-bold text-secondary-600">{r.redeemed}</td>
                    <td className="px-6 py-3">
                      <div className="flex items-center gap-2">
                        <div className="h-2 w-24 bg-ink-100 rounded-full overflow-hidden">
                          <div className="h-full bg-secondary-500 rounded-full" style={{ width: `${Math.min(100, r.conv)}%` }} />
                        </div>
                        <span className="text-xs font-semibold text-ink-600 tabular-nums">{r.conv}%</span>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      {/* Activity feed */}
      {events.length > 0 && (
        <section className="card p-6">
          <h2 className="card-title mb-4">{tr("Live activity")}</h2>
          <ul className="space-y-1 max-h-80 overflow-y-auto scrollbar-thin">
            {[...events]
              .reverse()
              .slice(0, 25)
              .map((e, i) => {
                const meta = EVENT_TYPES[e.event_type as EventKey];
                const promo = promos.find((p) => p.id === e.promotion_id);
                return (
                  <li key={i} className="flex items-center gap-3 py-2 text-sm">
                    <span className="w-2 h-2 rounded-full flex-shrink-0" style={{ background: meta?.color ?? "#ada7c0" }} />
                    <span className="font-medium">{meta ? tr(meta.label) : e.event_type}</span>
                    {promo && <span className="text-ink-500 truncate">· {promo.title}</span>}
                    <span className="ml-auto text-xs text-ink-300 whitespace-nowrap">
                      {fromNow(new Date(e.created_at))}
                    </span>
                  </li>
                );
              })}
          </ul>
        </section>
      )}
    </div>
  );
}

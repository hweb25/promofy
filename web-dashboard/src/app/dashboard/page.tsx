"use client";

import { fmt, tr } from "@/lib/i18n";

import { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import {
  addMonths,
  endOfMonth,
  endOfWeek,
  format,
  isSameDay,
  isSameMonth,
  startOfMonth,
  startOfWeek,
  eachDayOfInterval,
} from "date-fns";
import {
  Activity,
  ArrowRight,
  ArrowUpRight,
  Bell,
  ChevronLeft,
  ChevronRight,
  Megaphone,
  Pencil,
  Plus,
  QrCode,
  Sparkles,
  Store,
  Target,
  Ticket,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { bucketByDay, countBy, fetchEvents, fetchRedemptions, trend } from "@/lib/data";
import { effectiveStatus, formatDistance, formatNumber, greeting, offerLabel, pct } from "@/lib/utils";
import type { AnalyticsEvent, Promotion, Redemption } from "@/types";
import { CardIcon, EmptyState, MiniBars, MiniLine, PageSkeleton, StatusBadge } from "@/components/ui";
import { cn } from "@/lib/utils";

const RANGES = [7, 14, 30] as const;

export default function DashboardPage() {
  const { business, user, loading: bizLoading } = useBusiness();
  const [days, setDays] = useState<(typeof RANGES)[number]>(14);
  const [events, setEvents] = useState<AnalyticsEvent[]>([]);
  const [promotions, setPromotions] = useState<Promotion[]>([]);
  const [redemptions, setRedemptions] = useState<Redemption[]>([]);
  const [loading, setLoading] = useState(true);
  const [selectedPromo, setSelectedPromo] = useState<string | null>(null);
  const [promoFilter, setPromoFilter] = useState<"all" | "active" | "other">("all");
  const [month, setMonth] = useState(() => startOfMonth(new Date()));
  const [day, setDay] = useState(() => new Date());

  useEffect(() => {
    if (bizLoading) return;
    if (!business) {
      setLoading(false);
      return;
    }
    (async () => {
      const [ev, promos, reds] = await Promise.all([
        fetchEvents(business.id, days),
        supabase.from("promotions").select("*").eq("business_id", business.id).order("created_at", { ascending: false }).limit(50),
        fetchRedemptions(business.id, 300),
      ]);
      setEvents(ev);
      const list = (promos.data as Promotion[]) ?? [];
      setPromotions(list);
      setSelectedPromo((cur) => cur ?? list[0]?.id ?? null);
      setRedemptions(reds);
      setLoading(false);
    })();
  }, [business, bizLoading, days]);

  const chart = useMemo(() => bucketByDay(events, days), [events, days]);
  const counts = useMemo(() => countBy(events), [events]);

  const codeDays = useMemo(() => {
    const s = new Set<string>();
    for (const r of redemptions) s.add(format(new Date(r.redeemed_at || r.claimed_at), "yyyy-MM-dd"));
    return s;
  }, [redemptions]);

  const dayItems = useMemo(
    () =>
      redemptions
        .filter((r) => isSameDay(new Date(r.redeemed_at || r.claimed_at), day))
        .sort((a, b) => +new Date(a.redeemed_at || a.claimed_at) - +new Date(b.redeemed_at || b.claimed_at)),
    [redemptions, day]
  );

  if (bizLoading || loading) return <PageSkeleton />;

  const firstName = (user?.user_metadata?.full_name as string | undefined)?.split(" ")[0];

  if (!business) {
    return (
      <div className="animate-fade-up">
        <h1 className="page-title">
          {greeting()}
          {firstName ? `, ${firstName}` : ""}
        </h1>
        <p className="text-ink-400 text-sm mt-1.5">{tr("Let's get your business on the map.")}</p>
        <div className="grid md:grid-cols-3 gap-4 mt-7">
          <div className="card-tint bg-tint-peach p-7 md:col-span-2 min-h-[240px] flex flex-col">
            <span className="w-12 h-12 rounded-2xl bg-ink-900 text-white flex items-center justify-center relative"><Sparkles className="w-5 h-5" strokeWidth={2} /></span>
            <h2 className="relative text-[28px] font-extrabold tracking-[-0.03em] mt-auto max-w-md leading-[1.1]">
              {tr("Send offers to people walking past your door.")}
            </h2>
            <Link href="/dashboard/settings" className="btn-primary relative mt-5 w-fit">
              {tr("Set up my business")} <ArrowRight className="w-4 h-4" />
            </Link>
          </div>
          <div className="space-y-4">
            {[
              { icon: Store, t: "Add your business", d: "Name, category and pin on the map." },
              { icon: Megaphone, t: "Create a promotion", d: "Pick a template or make your own." },
              { icon: QrCode, t: "Redeem codes", d: "Validate customer codes at checkout." },
            ].map((s, i) => (
              <div key={s.t} className="card p-4 flex gap-3 items-center">
                <span className="w-10 h-10 rounded-full bg-ink-900 text-tint-peach flex items-center justify-center text-sm font-bold">
                  {i + 1}
                </span>
                <div>
                  <div className="font-bold text-sm">{tr(s.t)}</div>
                  <div className="text-xs text-ink-400">{tr(s.d)}</div>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    );
  }

  const sent = counts.notification_sent ?? 0;
  const opened = counts.notification_opened ?? 0;
  const views = counts.promotion_viewed ?? 0;
  const claimed = counts.offer_claimed ?? 0;
  const redeemed = counts.offer_redeemed ?? 0;
  const activity = chart.series.offer_claimed.map((v, i) => v + chart.series.offer_redeemed[i] + chart.series.promotion_viewed[i]);

  const codesClaimed = redemptions.filter((r) => r.status === "claimed").length;
  const codesRedeemed = redemptions.filter((r) => r.status === "redeemed").length;
  const codesExpired = redemptions.filter((r) => r.status === "expired").length;

  const liveCount = promotions.filter((p) => effectiveStatus(p) === "active").length;
  const shownPromos = promotions.filter((p) =>
    promoFilter === "all" ? true : promoFilter === "active" ? effectiveStatus(p) === "active" : effectiveStatus(p) !== "active"
  );
  const promo = promotions.find((p) => p.id === selectedPromo) ?? null;
  const promoReds = promo ? redemptions.filter((r) => r.promotion_id === promo.id) : [];

  const calDays = eachDayOfInterval({
    start: startOfWeek(startOfMonth(month), { weekStartsOn: 1 }),
    end: endOfWeek(endOfMonth(month), { weekStartsOn: 1 }),
  });

  return (
    <div className="grid grid-cols-1 xl:grid-cols-[minmax(0,1fr)_330px] gap-5">
      {/* ===== Left column ===== */}
      <div className="space-y-5 min-w-0">
        <div className="flex flex-col md:flex-row md:items-end justify-between gap-4 animate-fade-up">
          <div>
            <h1 className="page-title">
              {greeting()}
              {firstName ? `, ${firstName}` : ""}
            </h1>
            <p className="text-ink-400 text-sm mt-1.5 max-w-lg">
              {tr(
                liveCount === 1
                  ? "{name} · 1 live promotion · radius {r}. Here's what happened nearby."
                  : "{name} · {n} live promotions · radius {r}. Here's what happened nearby.",
                { name: business.name, n: liveCount, r: formatDistance(business.geofence_radius_meters ?? 0) }
              )}
            </p>
          </div>
          <div className="flex gap-1.5">
            {RANGES.map((r) => (
              <button key={r} onClick={() => setDays(r)} className={days === r ? "pill-tab-active" : "pill-tab bg-white"}>
                {tr(r === 7 ? "Week" : r === 14 ? "2 weeks" : "Month")}
              </button>
            ))}
          </div>
        </div>

        {/* Row 1: Notifications (bars) + Activity summary (line) */}
        <div className="grid grid-cols-1 md:grid-cols-[0.9fr_1.4fr] gap-5">
          <section className="card-tint bg-tint-peach p-5 animate-fade-up">
            <CardIcon icon={Bell} />
            <h2 className="card-title relative">{tr("Notifications")}</h2>
            <div className="flex flex-wrap gap-x-5 gap-y-3 mt-3 relative pr-14">
              <MiniStat value={formatNumber(sent)} label="sent" />
              <MiniStat value={formatNumber(opened)} label="opened" />
              <MiniStat value={`${pct(opened, sent)}%`} label="open rate" />
            </div>
            <div className="mt-4 relative">
              <MiniBars data={chart.series.notification_sent} labels={chart.labels.map((l) => l.split(" ").find((x) => /^\d+$/.test(x)) ?? l)} height={96} />
            </div>
          </section>

          <section className="card-tint bg-tint-blush p-5 animate-fade-up">
            <CardIcon icon={Activity} />
            <div className="flex items-start justify-between relative">
              <h2 className="card-title">{tr("Activity summary")}</h2>
              <Link href="/dashboard/analytics" className="text-[11px] font-semibold text-ink-900/60 hover:text-ink-900 mr-14">
                {tr("Show all")}
              </Link>
            </div>
            <div className="flex gap-5 mt-3 relative">
              <MiniStat value={formatNumber(views)} label="views" />
              <MiniStat value={formatNumber(claimed)} label="claimed" />
              <MiniStat value={formatNumber(redeemed)} label="redeemed" />
              <MiniStat value={`${trend(activity) ?? 0}%`} label="trend" />
            </div>
            <div className="mt-3 relative">
              <MiniLine data={activity} height={92} />
              <div className="flex justify-between text-[10px] text-ink-900/45 mt-1">
                {chart.labels.filter((_, i) => i % Math.ceil(chart.labels.length / 6) === 0).map((l) => (
                  <span key={l}>{l}</span>
                ))}
              </div>
            </div>
          </section>
        </div>

        {/* Row 2: Conversion + Codes */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-5">
          <section className="card-tint bg-tint-sand p-5 min-h-[130px] animate-fade-up">
            <CardIcon icon={Target} />
            <h2 className="card-title relative">{tr("Conversion")}</h2>
            <div className="flex gap-5 mt-3 relative">
              <MiniStat value={`${pct(redeemed, sent)}%`} label="sent → redeemed" />
              <MiniStat value={`${pct(redeemed, claimed)}%`} label="claimed → used" />
            </div>
          </section>
          <section className="card-tint bg-tint-coral p-5 min-h-[130px] animate-fade-up">
            <CardIcon icon={Ticket} />
            <h2 className="card-title relative">{tr("Codes")}</h2>
            <div className="flex gap-5 mt-3 relative">
              <MiniStat value={codesRedeemed} label="redeemed" />
              <MiniStat value={codesClaimed} label="waiting" />
              <MiniStat value={codesExpired} label="expired" />
            </div>
          </section>
        </div>

        {/* Row 3: Promotion list + details */}
        <div className="grid grid-cols-1 lg:grid-cols-[1fr_1.15fr] gap-5">
          <section className="card p-5 animate-fade-up">
            <div className="flex items-center justify-between gap-2 mb-3">
              <h2 className="card-title">{tr("Your promotions")}</h2>
              <div className="flex gap-1">
                {(["all", "active", "other"] as const).map((f) => (
                  <button key={f} onClick={() => setPromoFilter(f)} className={promoFilter === f ? "pill-tab-active !px-3" : "pill-tab !px-3"}>
                    {tr(f === "all" ? "All" : f === "active" ? "Live" : "Other")}
                  </button>
                ))}
              </div>
            </div>
            {shownPromos.length === 0 ? (
              <EmptyState
                icon={Megaphone}
                title={tr("No promotions here")}
                text={tr("Create one to start reaching people nearby.")}
                action={
                  <Link href="/dashboard/promotions?new=1" className="btn-primary">
                    <Plus className="w-4 h-4" /> {tr("Create promotion")}
                  </Link>
                }
              />
            ) : (
              <ul className="space-y-1.5 max-h-[340px] overflow-y-auto scrollbar-thin -mx-1 px-1">
                {shownPromos.map((p) => {
                  const active = p.id === selectedPromo;
                  return (
                    <li key={p.id}>
                      <button
                        onClick={() => setSelectedPromo(p.id)}
                        className={cn(
                          "w-full flex items-center gap-3 p-2.5 rounded-2xl text-left transition-colors",
                          active ? "bg-tint-blush" : "hover:bg-ink-50"
                        )}
                      >
                        <span className="w-10 h-10 rounded-full bg-ink-900 text-tint-peach flex items-center justify-center flex-shrink-0 overflow-hidden">
                          {p.image_url ? (
                            // eslint-disable-next-line @next/next/no-img-element
                            <img src={p.image_url} alt="" className="w-full h-full object-cover" />
                          ) : (
                            <Ticket className="w-4 h-4" />
                          )}
                        </span>
                        <span className="min-w-0 flex-1">
                          <span className="block text-sm font-bold truncate">{p.title}</span>
                          <span className="block text-xs text-ink-400 truncate">{offerLabel(p)}</span>
                        </span>
                        <StatusBadge promo={p} />
                      </button>
                    </li>
                  );
                })}
              </ul>
            )}
          </section>

          <section className="card-tint bg-tint-peach p-5 animate-fade-up">
            <div className="flex items-center justify-between relative">
              <h2 className="card-title">{tr("Promotion details")}</h2>
              {promo && (
                <Link href={`/dashboard/promotions?edit=${promo.id}`} className="chip bg-white text-ink-900 hover:bg-ink-900 hover:text-white">
                  <Pencil className="w-3 h-3" /> {tr("Edit")}
                </Link>
              )}
            </div>
            {!promo ? (
              <p className="text-sm text-ink-900/60 mt-6 relative">{tr("Pick a promotion to see its details.")}</p>
            ) : (
              <div className="relative mt-4 space-y-4">
                <div className="flex items-start gap-3">
                  <div className="w-14 h-14 rounded-2xl bg-ink-900 text-white flex items-center justify-center font-extrabold text-sm text-center leading-tight px-1 flex-shrink-0">
                    {offerLabel(promo)}
                  </div>
                  <div className="min-w-0">
                    <div className="font-extrabold text-lg leading-snug">{promo.title}</div>
                    <div className="flex flex-wrap gap-1.5 mt-1.5">
                      <StatusBadge promo={promo} />
                      <span className="chip bg-white text-ink-700">
                        {fmt(new Date(promo.starts_at), "MMM d")} – {fmt(new Date(promo.ends_at), "MMM d")}
                      </span>
                    </div>
                  </div>
                </div>
                {promo.description && <p className="text-sm text-ink-900/70 line-clamp-3">{promo.description}</p>}
                <dl className="grid grid-cols-3 gap-2">
                  <Detail label="Redeemed" value={promo.current_redemptions ?? 0} />
                  <Detail label="Limit" value={promo.max_total_redemptions ?? "∞"} />
                  <Detail label="Codes" value={promoReds.length} />
                </dl>
                {promo.max_total_redemptions ? (
                  <div className="h-2 bg-white/70 rounded-full overflow-hidden">
                    <div
                      className="h-full bg-ink-900 rounded-full"
                      style={{ width: `${Math.min(100, ((promo.current_redemptions ?? 0) / promo.max_total_redemptions) * 100)}%` }}
                    />
                  </div>
                ) : null}
                <div className="flex gap-2 pt-1">
                  <Link href={`/dashboard/promotions?edit=${promo.id}`} className="btn-primary !py-2">
                    {tr("Manage")} <ArrowUpRight className="w-4 h-4" />
                  </Link>
                  <Link href="/dashboard/analytics" className="btn-secondary !py-2 !bg-white/70 !border-transparent">
                    {tr("Stats")}
                  </Link>
                </div>
              </div>
            )}
          </section>
        </div>
      </div>

      {/* ===== Right column: calendar + timeline ===== */}
      <aside className="card p-5 h-fit xl:sticky xl:top-[84px] animate-fade-up">
        <div className="flex items-center justify-between">
          <button className="icon-btn !w-8 !h-8" onClick={() => setMonth((m) => addMonths(m, -1))} aria-label={tr("Previous month")}>
            <ChevronLeft className="w-4 h-4" />
          </button>
          <span className="chip bg-tint-peach text-ink-900 !text-[13px] !px-4">{fmt(month, "MMMM yyyy")}</span>
          <button className="icon-btn !w-8 !h-8" onClick={() => setMonth((m) => addMonths(m, 1))} aria-label={tr("Next month")}>
            <ChevronRight className="w-4 h-4" />
          </button>
        </div>

        <div className="grid grid-cols-7 text-center text-[11px] text-ink-400 font-semibold mt-5 mb-1">
          {["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"].map((d) => (
            <span key={d}>{tr(d)}</span>
          ))}
        </div>
        <div className="grid grid-cols-7 gap-y-1 text-center">
          {calDays.map((d) => {
            const k = format(d, "yyyy-MM-dd");
            const isSel = isSameDay(d, day);
            const isToday = isSameDay(d, new Date());
            const has = codeDays.has(k);
            return (
              <button
                key={k}
                onClick={() => setDay(d)}
                className={cn(
                  "relative mx-auto w-9 h-9 rounded-full text-[13px] font-semibold transition-colors",
                  !isSameMonth(d, month) && "text-ink-200",
                  isSel ? "bg-ink-900 text-white" : isToday ? "bg-tint-peach text-ink-900" : "hover:bg-ink-50"
                )}
              >
                {format(d, "d")}
                {has && (
                  <span className={cn("absolute bottom-1 left-1/2 -translate-x-1/2 w-1 h-1 rounded-full", isSel ? "bg-tint-peach" : "bg-primary-500")} />
                )}
              </button>
            );
          })}
        </div>

        <Link href="/dashboard/promotions?new=1" className="btn-primary w-full mt-5">
          <Plus className="w-4 h-4" /> {tr("Add promotion")}
        </Link>

        <div className="mt-6 flex items-center justify-between">
          <div>
            <div className="font-bold">{fmt(day, "MMMM d")}</div>
            <div className="text-xs text-ink-400">{tr(isSameDay(day, new Date()) ? "Today's codes" : "Codes that day")}</div>
          </div>
          <Link href="/dashboard/redeem" className="chip bg-ink-900 text-white">
            <QrCode className="w-3 h-3" /> {tr("Redeem")}
          </Link>
        </div>

        {dayItems.length === 0 ? (
          <div className="mt-4 rounded-2xl bg-ink-50 p-5 text-center">
            <Bell className="w-5 h-5 mx-auto text-ink-300" />
            <p className="text-xs text-ink-400 mt-2">{tr("No codes claimed or redeemed on this day.")}</p>
          </div>
        ) : (
          <ol className="mt-4 space-y-2 max-h-[360px] overflow-y-auto scrollbar-thin pr-1">
            {dayItems.map((r) => {
              const t = new Date(r.redeemed_at || r.claimed_at);
              return (
                <li key={r.id} className="flex gap-3">
                  <span className="w-11 text-[11px] text-ink-400 pt-2.5 flex-shrink-0">{format(t, "HH:mm")}</span>
                  <div
                    className={cn(
                      "flex-1 rounded-2xl px-3 py-2.5 min-w-0",
                      r.status === "redeemed" ? "bg-tint-peach" : r.status === "claimed" ? "bg-tint-blush" : "bg-ink-50"
                    )}
                  >
                    <div className="text-[13px] font-bold truncate">{r.promotions?.title ?? tr("Promotion")}</div>
                    <div className="flex items-center justify-between gap-2 text-[11px] text-ink-900/60 mt-0.5">
                      <span className="truncate">{r.customer_name || r.profiles?.full_name || tr("Customer")}</span>
                      <span className="font-mono">{r.redemption_code}</span>
                    </div>
                  </div>
                </li>
              );
            })}
          </ol>
        )}
      </aside>
    </div>
  );
}

function MiniStat({ value, label }: { value: React.ReactNode; label: string }) {
  return (
    <div>
      <div className="text-[26px] font-extrabold leading-none tracking-[-0.03em]">{value}</div>
      <div className="text-[11px] font-semibold uppercase tracking-[0.06em] text-ink-900/50 mt-1.5">{tr(label)}</div>
    </div>
  );
}

function Detail({ label, value }: { label: string; value: React.ReactNode }) {
  return (
    <div className="rounded-2xl bg-white/70 px-3 py-2">
      <dt className="text-[10px] text-ink-400 font-semibold">{tr(label)}</dt>
      <dd className="font-extrabold text-lg leading-tight">{value}</dd>
    </div>
  );
}

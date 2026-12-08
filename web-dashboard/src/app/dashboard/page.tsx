"use client";

import { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { formatDistanceToNow } from "date-fns";
import {
  Bell,
  Eye,
  CheckCircle2,
  TrendingUp,
  Plus,
  ArrowRight,
  Megaphone,
  QrCode,
  BarChart3,
  MapPin,
  Sparkles,
  Store,
  Ticket,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { bucketByDay, countBy, fetchEvents, fetchRedemptions, trend, EVENT_TYPES } from "@/lib/data";
import { formatDistance, formatNumber, greeting, offerLabel, pct } from "@/lib/utils";
import type { AnalyticsEvent, Promotion, Redemption } from "@/types";
import { AreaChart, EmptyState, PageSkeleton, StatCard, StatusBadge } from "@/components/ui";

const DAYS = 14;

export default function DashboardPage() {
  const { business, user, loading: bizLoading } = useBusiness();
  const [events, setEvents] = useState<AnalyticsEvent[]>([]);
  const [promotions, setPromotions] = useState<Promotion[]>([]);
  const [redemptions, setRedemptions] = useState<Redemption[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (bizLoading) return;
    if (!business) {
      setLoading(false);
      return;
    }
    (async () => {
      const [ev, promos, reds] = await Promise.all([
        fetchEvents(business.id, DAYS),
        supabase
          .from("promotions")
          .select("*")
          .eq("business_id", business.id)
          .order("created_at", { ascending: false })
          .limit(6),
        fetchRedemptions(business.id, 6),
      ]);
      setEvents(ev);
      setPromotions((promos.data as Promotion[]) ?? []);
      setRedemptions(reds);
      setLoading(false);
    })();
  }, [business, bizLoading]);

  const chart = useMemo(() => bucketByDay(events, DAYS), [events]);
  const counts = useMemo(() => countBy(events), [events]);

  if (bizLoading || loading) return <PageSkeleton />;

  if (!business) {
    return (
      <div className="card overflow-hidden animate-fade-up">
        <div className="bg-gradient-to-br from-ink-900 via-ink-800 to-primary-900 text-white p-10 md:p-14 relative">
          <div className="absolute -right-10 -top-10 w-64 h-64 bg-primary-500/30 rounded-full blur-3xl" />
          <Sparkles className="w-10 h-10 text-accent-400 mb-6" />
          <h1 className="text-3xl md:text-4xl font-bold max-w-xl leading-tight">
            Welcome to Promofy{user?.user_metadata?.full_name ? `, ${user.user_metadata.full_name}` : ""}!
          </h1>
          <p className="text-white/70 mt-3 max-w-lg">
            Set up your business profile in a minute and start sending offers to customers walking nearby.
          </p>
          <Link href="/dashboard/settings" className="btn-primary mt-8">
            Set up my business <ArrowRight className="w-4 h-4" />
          </Link>
        </div>
        <div className="grid md:grid-cols-3 divide-y md:divide-y-0 md:divide-x divide-ink-100">
          {[
            { icon: Store, t: "1. Add your business", d: "Name, category and address." },
            { icon: Megaphone, t: "2. Create a promotion", d: "Pick a template or make your own." },
            { icon: QrCode, t: "3. Redeem codes", d: "Validate customer codes at checkout." },
          ].map((s) => (
            <div key={s.t} className="p-6 flex gap-4">
              <div className="w-10 h-10 rounded-xl bg-primary-50 flex items-center justify-center flex-shrink-0">
                <s.icon className="w-5 h-5 text-primary-500" />
              </div>
              <div>
                <div className="font-semibold">{s.t}</div>
                <div className="text-sm text-ink-500">{s.d}</div>
              </div>
            </div>
          ))}
        </div>
      </div>
    );
  }

  const sent = counts.notification_sent ?? 0;
  const opened = counts.notification_opened ?? 0;
  const claimed = counts.offer_claimed ?? 0;
  const redeemed = counts.offer_redeemed ?? 0;
  const activeCount = promotions.filter((p) => p.status === "active" && new Date(p.ends_at) > new Date()).length;

  const stats = [
    { label: "Notifications sent", value: formatNumber(sent), icon: Bell, tone: "violet" as const, series: chart.series.notification_sent },
    { label: "Opened", value: formatNumber(opened), icon: Eye, tone: "blue" as const, series: chart.series.notification_opened, hint: `${pct(opened, sent)}% open rate` },
    { label: "Redeemed", value: formatNumber(redeemed), icon: CheckCircle2, tone: "green" as const, series: chart.series.offer_redeemed },
    { label: "Conversion", value: `${pct(redeemed, sent)}%`, icon: TrendingUp, tone: "primary" as const, hint: `${claimed} claimed` },
  ];

  return (
    <div className="space-y-8">
      {/* Hero */}
      <section className="relative overflow-hidden rounded-3xl bg-gradient-to-br from-ink-900 via-ink-800 to-[#3a1410] text-white p-6 md:p-8 animate-fade-up">
        <div className="absolute -right-16 -top-16 w-72 h-72 rounded-full bg-primary-500/30 blur-3xl" />
        <div className="absolute right-24 -bottom-20 w-56 h-56 rounded-full bg-secondary-500/20 blur-3xl" />
        <div className="relative flex flex-col lg:flex-row lg:items-center justify-between gap-6">
          <div>
            <p className="text-white/60 text-sm">{greeting()} 👋</p>
            <h1 className="text-2xl md:text-3xl font-bold mt-1">{business.name}</h1>
            <div className="flex flex-wrap items-center gap-2 mt-3 text-sm">
              <span className="chip bg-white/10 text-white">
                <MapPin className="w-3.5 h-3.5" /> {business.city || "No city set"}
              </span>
              <span className="chip bg-white/10 text-white capitalize">{business.subscription_tier} plan</span>
              <span className="chip bg-white/10 text-white">
                Radius {formatDistance(business.geofence_radius_meters ?? 0)}
              </span>
              <span className="chip bg-secondary-500/20 text-secondary-100">
                <span className="w-1.5 h-1.5 rounded-full bg-secondary-400 animate-pulse" />
                {activeCount} live promotion{activeCount === 1 ? "" : "s"}
              </span>
            </div>
          </div>
          <div className="flex flex-wrap gap-2">
            <Link href="/dashboard/promotions?new=1" className="btn-primary">
              <Plus className="w-4 h-4" /> New promotion
            </Link>
            <Link href="/dashboard/redeem" className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl bg-white/10 hover:bg-white/20 text-sm font-semibold transition-colors">
              <QrCode className="w-4 h-4" /> Redeem code
            </Link>
          </div>
        </div>
      </section>

      {/* Stats */}
      <section>
        <div className="flex items-center justify-between mb-3">
          <h2 className="text-sm font-semibold text-ink-500 uppercase tracking-wide">Last {DAYS} days</h2>
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
          {stats.map((s) => (
            <StatCard key={s.label} {...s} delta={s.series ? trend(s.series) : undefined} />
          ))}
        </div>
      </section>

      <div className="grid grid-cols-1 xl:grid-cols-3 gap-6">
        {/* Activity chart */}
        <section className="card p-6 xl:col-span-2 animate-fade-up">
          <div className="flex items-center justify-between mb-4">
            <div>
              <h2 className="text-lg font-bold">Activity</h2>
              <p className="text-sm text-ink-500">How customers interact with your offers</p>
            </div>
            <Link href="/dashboard/analytics" className="btn-ghost text-sm font-semibold text-primary-500">
              Details <ArrowRight className="w-4 h-4" />
            </Link>
          </div>
          {events.length === 0 ? (
            <EmptyState
              icon={BarChart3}
              title="No activity yet"
              text="Once customers near you receive and open your offers, you'll see it here."
            />
          ) : (
            <AreaChart
              labels={chart.labels}
              series={(["notification_opened", "offer_claimed", "offer_redeemed"] as const).map((k) => ({
                key: k,
                label: EVENT_TYPES[k].label,
                color: EVENT_TYPES[k].color,
                values: chart.series[k],
              }))}
            />
          )}
        </section>

        {/* Recent redemptions */}
        <section className="card animate-fade-up">
          <div className="flex items-center justify-between p-6 pb-4">
            <h2 className="text-lg font-bold">Latest redemptions</h2>
            <Link href="/dashboard/redeem" className="text-sm font-semibold text-primary-500 hover:underline">
              Redeem
            </Link>
          </div>
          {redemptions.length === 0 ? (
            <EmptyState icon={Ticket} title="No codes yet" text="Codes claimed by customers will show up here." />
          ) : (
            <ul className="px-3 pb-3">
              {redemptions.map((r) => (
                <li key={r.id} className="flex items-center gap-3 p-3 rounded-xl hover:bg-ink-50">
                  <div
                    className={`w-9 h-9 rounded-xl flex items-center justify-center ${
                      r.status === "redeemed" ? "bg-secondary-50 text-secondary-600" : r.status === "claimed" ? "bg-primary-50 text-primary-500" : "bg-ink-100 text-ink-400"
                    }`}
                  >
                    <Ticket className="w-4 h-4" />
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="text-sm font-semibold truncate">{r.promotions?.title ?? "Promotion"}</div>
                    <div className="text-xs text-ink-400 truncate">
                      {r.profiles?.full_name || "Customer"} · {formatDistanceToNow(new Date(r.redeemed_at || r.claimed_at), { addSuffix: true })}
                    </div>
                  </div>
                  <span className="font-mono text-xs text-ink-500">{r.redemption_code}</span>
                </li>
              ))}
            </ul>
          )}
        </section>
      </div>

      {/* Promotions */}
      <section className="card animate-fade-up">
        <div className="flex items-center justify-between p-6 pb-4">
          <div>
            <h2 className="text-lg font-bold">Your promotions</h2>
            <p className="text-sm text-ink-500">Most recent first</p>
          </div>
          <Link href="/dashboard/promotions" className="text-sm font-semibold text-primary-500 flex items-center gap-1 hover:underline">
            View all <ArrowRight className="w-4 h-4" />
          </Link>
        </div>
        {promotions.length === 0 ? (
          <EmptyState
            icon={Megaphone}
            title="No promotions yet"
            text="Create your first promotion to start attracting customers."
            action={
              <Link href="/dashboard/promotions?new=1" className="btn-primary">
                <Plus className="w-4 h-4" /> Create promotion
              </Link>
            }
          />
        ) : (
          <div className="grid sm:grid-cols-2 xl:grid-cols-3 gap-4 p-6 pt-0">
            {promotions.map((p) => {
              const cap = p.max_total_redemptions;
              const fill = cap ? Math.min(100, (p.current_redemptions / cap) * 100) : null;
              return (
                <Link
                  key={p.id}
                  href={`/dashboard/promotions?edit=${p.id}`}
                  className="group rounded-2xl border border-ink-100 overflow-hidden hover:shadow-lift hover:-translate-y-0.5 transition-all bg-white"
                >
                  <div className="relative h-28 bg-gradient-to-br from-primary-400 to-accent-500">
                    {p.image_url && (
                      // eslint-disable-next-line @next/next/no-img-element
                      <img src={p.image_url} alt="" className="absolute inset-0 w-full h-full object-cover" />
                    )}
                    <div className="absolute inset-0 bg-gradient-to-t from-black/40 to-transparent" />
                    <span className="absolute left-3 bottom-3 text-white font-extrabold text-xl drop-shadow">{offerLabel(p)}</span>
                    <span className="absolute right-3 top-3">
                      <StatusBadge promo={p} />
                    </span>
                  </div>
                  <div className="p-4">
                    <div className="font-semibold truncate group-hover:text-primary-600 transition-colors">{p.title}</div>
                    <div className="flex items-center justify-between text-xs text-ink-500 mt-2">
                      <span>
                        {p.current_redemptions}
                        {cap ? ` / ${cap}` : ""} redeemed
                      </span>
                    </div>
                    {fill !== null && (
                      <div className="h-1.5 bg-ink-100 rounded-full mt-2 overflow-hidden">
                        <div className="h-full bg-secondary-500 rounded-full" style={{ width: `${fill}%` }} />
                      </div>
                    )}
                  </div>
                </Link>
              );
            })}
          </div>
        )}
      </section>
    </div>
  );
}

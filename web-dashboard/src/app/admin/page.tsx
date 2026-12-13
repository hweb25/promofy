"use client";

import { fmt, tr } from "@/lib/i18n";
import { useEffect, useState } from "react";
import Link from "next/link";
import toast from "react-hot-toast";
import { ArrowRight, Flag, LifeBuoy, Megaphone, Store, Ticket, Users, Wallet } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { usePlansFree } from "@/lib/free-plans";
import { adminApi, type Overview } from "@/lib/admin";
import { categoryLabel } from "@/lib/categories";
import { planFor } from "@/lib/plans";
import { formatNumber, pct } from "@/lib/utils";
import { AreaChart, PageHeader, PageSkeleton, StatCard } from "@/components/ui";
import { ErrorNote } from "@/components/admin/AdminKit";

// Launch offer on/off: while on, every business can choose any plan for free.
function FreePlansSwitch() {
  const loaded = usePlansFree();
  const [on, setOn] = useState<boolean | null>(null);
  const [busy, setBusy] = useState(false);
  const value = on ?? loaded;

  async function toggle() {
    if (value === null) return;
    setBusy(true);
    const { error } = await supabase.rpc("admin_set_free_plans", { p_on: !value });
    setBusy(false);
    if (error) return toast.error(error.message);
    setOn(!value);
    toast.success(!value ? tr("Every plan is free again") : tr("Paid plans go through Stripe again"));
  }

  return (
    <div className="card p-5 flex items-center gap-4">
      <div className="flex-1 min-w-0">
        <div className="card-title">{tr("Launch offer: every plan free")}</div>
        <div className="text-xs text-ink-400 mt-0.5">
          {value === null ? "…" : value ? tr("On: businesses choose any plan without paying") : tr("Off: paid plans go through Stripe")}
        </div>
      </div>
      <button
        type="button"
        role="switch"
        aria-checked={!!value}
        aria-label={tr("Launch offer: every plan free")}
        onClick={toggle}
        disabled={busy || value === null}
        className={`relative w-12 h-7 rounded-full transition-colors flex-shrink-0 disabled:opacity-50 ${value ? "bg-primary-500" : "bg-ink-200"}`}
      >
        <span className={`absolute top-1 left-1 w-5 h-5 rounded-full bg-white shadow transition-transform ${value ? "translate-x-5" : ""}`} />
      </button>
    </div>
  );
}

export default function AdminOverviewPage() {
  const [data, setData] = useState<Overview | null>(null);
  const [error, setError] = useState<string | null>(null);

  const load = () => {
    setError(null);
    adminApi.overview().then(setData).catch((e) => setError(e.message));
  };
  useEffect(load, []);

  if (error) return <ErrorNote error={error} onRetry={load} />;
  if (!data) return <PageSkeleton />;

  const daily = data.daily ?? [];
  const labels = daily.map((d) => fmt(new Date(d.day + "T12:00:00"), "MMM d"));
  const tiers = ["free", "premium", "gold", "state"];
  const maxCat = Math.max(1, ...(data.categories ?? []).map((c) => c.n));

  return (
    <div className="space-y-6">
      <PageHeader title={tr("Overview")} subtitle={tr("Everything happening in Promofy, across every business and customer.")} />

      <div className="grid grid-cols-2 xl:grid-cols-4 gap-4">
        <StatCard
          label="Users"
          value={formatNumber(data.users)}
          icon={Users}
          tone="primary"
          series={daily.map((d) => d.users)}
          hint={tr("+{n} this week", { n: data.users_7d })}
        />
        <StatCard
          label="Businesses"
          value={formatNumber(data.businesses)}
          icon={Store}
          tone="green"
          hint={tr("+{n} this week", { n: data.businesses_7d })}
        />
        <StatCard
          label="Live promotions"
          value={formatNumber(data.promotions_live)}
          icon={Megaphone}
          tone="blue"
          hint={tr("{n} in total", { n: formatNumber(data.promotions) })}
        />
        <StatCard
          label="Coupons claimed"
          value={formatNumber(data.claims)}
          icon={Ticket}
          tone="amber"
          series={daily.map((d) => d.claims)}
          hint={tr("{p}% redeemed", { p: pct(data.redeemed, data.claims) })}
        />
      </div>

      <div className="grid lg:grid-cols-3 gap-4">
        <div className="card p-6 lg:col-span-2">
          <div className="flex items-center justify-between mb-4">
            <h2 className="card-title">{tr("Last 14 days")}</h2>
          </div>
          <AreaChart
            labels={labels}
            height={240}
            series={[
              { key: "users", label: tr("New users"), color: "#111215", values: daily.map((d) => d.users) },
              { key: "claims", label: tr("Claimed"), color: "#5c8fff", values: daily.map((d) => d.claims) },
              { key: "redeemed", label: tr("Redeemed"), color: "#1a45b5", values: daily.map((d) => d.redeemed) },
            ]}
          />
        </div>

        <div className="space-y-4">
          <Link href="/admin/support" className="card p-5 flex items-center gap-4 hover:shadow-lift transition-shadow">
            <span className="w-11 h-11 rounded-2xl bg-ink-900 text-white flex items-center justify-center">
              <LifeBuoy className="w-5 h-5" />
            </span>
            <div className="flex-1">
              <div className="card-title">{tr("{n} open support messages", { n: data.open_tickets })}</div>
              <div className="text-xs text-ink-400 mt-0.5">{tr("Sent from the app")}</div>
            </div>
            <ArrowRight className="w-4 h-4 text-ink-400" />
          </Link>
          <Link href="/admin/support?tab=reports" className="card p-5 flex items-center gap-4 hover:shadow-lift transition-shadow">
            <span className={`w-11 h-11 rounded-2xl flex items-center justify-center ${data.open_reports ? "bg-red-500 text-white" : "bg-ink-100 text-ink-500"}`}>
              <Flag className="w-5 h-5" />
            </span>
            <div className="flex-1">
              <div className="card-title">{tr("{n} open reports", { n: data.open_reports })}</div>
              <div className="text-xs text-ink-400 mt-0.5">{tr("Promotions flagged by customers")}</div>
            </div>
            <ArrowRight className="w-4 h-4 text-ink-400" />
          </Link>
          <FreePlansSwitch />
          <div className="card p-5">
            <div className="flex items-center gap-3">
              <span className="w-11 h-11 rounded-2xl bg-tint-peach flex items-center justify-center">
                <Wallet className="w-5 h-5 text-ink-900" />
              </span>
              <div>
                <div className="big-num !text-[26px]">${formatNumber(data.monthly_revenue)}</div>
                <div className="text-xs text-ink-400 mt-1">{tr("Monthly revenue from {n} paid plans (Stripe)", { n: data.paid })}</div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <div className="grid lg:grid-cols-3 gap-4">
        <div className="card p-6">
          <h2 className="card-title mb-4">{tr("Packages")}</h2>
          <div className="space-y-3">
            {tiers.map((t) => {
              const n = data.tiers?.[t] ?? 0;
              const plan = planFor(t);
              return (
                <div key={t}>
                  <div className="flex justify-between text-sm mb-1">
                    <span className="font-semibold">
                      {tr(plan.name)} <span className="text-ink-400 font-normal">· {tr(plan.reach)}</span>
                    </span>
                    <span className="font-semibold">{n}</span>
                  </div>
                  <div className="h-2 rounded-full bg-ink-100 overflow-hidden">
                    <div className="h-full rounded-full bg-primary-500" style={{ width: `${pct(n, data.businesses)}%` }} />
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        <div className="card p-6">
          <h2 className="card-title mb-4">{tr("People")}</h2>
          <dl className="grid grid-cols-2 gap-4">
            {[
              [tr("Customers"), data.consumers],
              [tr("Business owners"), data.owners],
              [tr("Admins"), data.admins],
              [tr("Active this week"), data.active_7d],
              [tr("Verified businesses"), data.businesses_verified],
              [tr("Redeemed this week"), data.redeemed_7d],
            ].map(([k, v]) => (
              <div key={String(k)} className="rounded-2xl bg-ink-50 p-3">
                <dt className="text-[11px] text-ink-400 font-semibold">{k}</dt>
                <dd className="text-xl font-semibold mt-1">{formatNumber(Number(v))}</dd>
              </div>
            ))}
          </dl>
        </div>

        <div className="card p-6">
          <h2 className="card-title mb-4">{tr("Where and what")}</h2>
          <div className="space-y-2.5">
            {(data.categories ?? []).slice(0, 6).map((c) => (
              <div key={c.category} className="flex items-center gap-3 text-sm">
                <span className="w-32 truncate">{categoryLabel(c.category)}</span>
                <div className="flex-1 h-2 rounded-full bg-ink-100 overflow-hidden">
                  <div className="h-full bg-ink-900 rounded-full" style={{ width: `${(c.n / maxCat) * 100}%` }} />
                </div>
                <span className="w-8 text-right font-semibold">{c.n}</span>
              </div>
            ))}
          </div>
          <div className="flex flex-wrap gap-1.5 mt-5">
            {(data.cities ?? []).map((c) => (
              <span key={c.city} className="chip bg-ink-50 text-ink-700">
                {c.city} · {c.n}
              </span>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}

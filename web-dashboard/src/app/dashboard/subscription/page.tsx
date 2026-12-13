"use client";

import { tr } from "@/lib/i18n";

import { useState } from "react";
import toast from "react-hot-toast";
import { Loader2 } from "lucide-react";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import { PageHeader, PageSkeleton } from "@/components/ui";
import { PLANS, planFor } from "@/lib/plans";
import { supabase } from "@/lib/supabase";
import { choosePlan, usePlansFree } from "@/lib/free-plans";

// API calls carry the Supabase session so the server knows who is asking.
async function authHeaders(): Promise<Record<string, string>> {
  const { data } = await supabase.auth.getSession();
  const token = data.session?.access_token;
  return { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) };
}

const plans = PLANS.map((p) => ({
  ...p,
  amount: p.price,
  price: p.price === 0 ? "Free" : `$${p.price}`,
  period: p.price === 0 ? "forever" : "/month",
}));

export default function SubscriptionPage() {
  const { business, user, loading, refresh } = useBusiness();
  const [upgrading, setUpgrading] = useState<string | null>(null);
  const plansFree = usePlansFree();

  // Launch offer: switch plans straight away, no payment.
  async function handleChoose(tier: string) {
    if (!user || !business) return toast.error(tr("Set up your business first"));
    setUpgrading(tier);
    try {
      await choosePlan(business.id, tier);
      await refresh();
      toast.success(tr("Done: you're on the {plan} plan", { plan: tr(planFor(tier).name) }));
    } catch (e) {
      toast.error(e instanceof Error ? e.message : tr("Something went wrong. Please try again."));
    } finally {
      setUpgrading(null);
    }
  }

  async function handleUpgrade(tier: string) {
    if (!user || !business) return toast.error(tr("Set up your business first"));
    setUpgrading(tier);
    try {
      const res = await fetch("/api/stripe/checkout", {
        method: "POST",
        headers: await authHeaders(),
        body: JSON.stringify({ tier, businessId: business.id }),
      });
      const data = await res.json();
      if (data.url) window.location.href = data.url;
      else toast.error(data.error || tr("Payments are not available right now"));
    } catch {
      toast.error(tr("Something went wrong. Please try again."));
    } finally {
      setUpgrading(null);
    }
  }

  async function handleManageBilling() {
    if (!business?.stripe_customer_id) return toast.error(tr("No active subscription to manage"));
    try {
      const res = await fetch("/api/stripe/portal", {
        method: "POST",
        headers: await authHeaders(),
        body: JSON.stringify({ businessId: business.id }),
      });
      const data = await res.json();
      if (data.url) window.location.href = data.url;
      else toast.error(data.error || tr("Failed to open billing portal"));
    } catch {
      toast.error(tr("Failed to open billing portal"));
    }
  }

  if (loading) return <PageSkeleton />;
  const currentTier = business?.subscription_tier ?? "free";

  return (
    <div>
      <PageHeader title={tr("Subscription")} subtitle={tr("Choose how far your notifications go: 2 km, 5 km, your whole city or your whole state.")} />

      {plansFree && (
        <div className="mb-8 p-5 rounded-2xl bg-primary-50 border border-primary-100">
          <p className="font-semibold text-ink-900">{tr("Launch offer: every plan is free")}</p>
          <p className="text-sm text-ink-500 mt-0.5">
            {tr("Pick the reach you want, no card needed. You can change it whenever you like.")}
          </p>
        </div>
      )}

      {business?.stripe_customer_id && (
        <div className="mb-8 p-5 rounded-2xl bg-secondary-50 border border-secondary-100 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <p className="font-semibold text-secondary-700 capitalize">{tr("You're on the {tier} plan", { tier: tr(planFor(currentTier).name) })}</p>
            <p className="text-sm text-secondary-700/80">{tr("Manage billing, invoices and your payment method")}</p>
          </div>
          <button onClick={handleManageBilling} className="btn-success">
            {tr("Manage billing")}
          </button>
        </div>
      )}

      <div className="grid grid-cols-1 md:grid-cols-2 2xl:grid-cols-4 gap-6 items-start">
        {plans.map((plan) => {
          const isCurrent = plan.tier === currentTier;
          const dark = plan.popular;
          return (
            <div
              key={plan.tier}
              className={cn(
                "relative rounded-3xl p-7 border transition-all animate-fade-up",
                dark ? "bg-ink-900 text-white border-ink-900 shadow-lift md:-mt-4" : "bg-white border-ink-100 shadow-soft",
                isCurrent && "ring-2 ring-secondary-500 ring-offset-2"
              )}
            >
              {dark && <div className="absolute -top-20 -right-10 w-48 h-48 rounded-full bg-primary-400/[0.14] blur-3xl pointer-events-none" />}
              <div className="relative">
                <div className="flex items-center justify-between gap-3 min-h-[26px]">
                  <h3 className="text-xl font-semibold">{tr(plan.name)}</h3>
                  {isCurrent ? (
                    <span className="chip bg-secondary-500 text-white">{tr("Current plan")}</span>
                  ) : plan.popular ? (
                    <span className="chip bg-primary-500 text-white">{tr("Most popular")}</span>
                  ) : null}
                </div>
                {plansFree && plan.amount > 0 ? (
                  <div className="mt-2 flex items-baseline gap-2">
                    <span className="text-4xl font-semibold">{tr("Free")}</span>
                    <span className={cn("line-through", dark ? "text-white/40" : "text-ink-300")}>
                      {plan.price}
                      {tr("/month")}
                    </span>
                  </div>
                ) : (
                  <div className="mt-2 flex items-baseline gap-1">
                    <span className="text-4xl font-semibold">{tr(plan.price)}</span>
                    <span className={dark ? "text-white/50" : "text-ink-400"}>{tr(plan.period)}</span>
                  </div>
                )}
                <p className={cn("text-sm font-semibold mt-2", dark ? "text-accent-400" : "text-primary-600")}>{tr("Reach: {r}", { r: tr(plan.reach) })}</p>

                <ul className={cn("mt-6 border-t divide-y text-sm", dark ? "border-white/10 divide-white/10" : "border-ink-100 divide-ink-100")}>
                  {plan.features.map((f) => (
                    <li key={f} className={cn("py-2.5", dark ? "text-white/85" : "text-ink-700")}>
                      {tr(f)}
                    </li>
                  ))}
                </ul>

                {!isCurrent && plansFree && !business?.stripe_subscription_id && (
                  <button
                    onClick={() => handleChoose(plan.tier)}
                    disabled={upgrading !== null}
                    className={cn("w-full mt-8 py-3", dark ? "btn-accent" : "btn-secondary")}
                  >
                    {upgrading === plan.tier ? <Loader2 className="w-4 h-4 animate-spin" /> : null}
                    {plan.amount > 0
                      ? tr("Use {plan} for free", { plan: tr(plan.name) })
                      : tr("Switch to {plan}", { plan: tr(plan.name) })}
                  </button>
                )}
                {!isCurrent && plansFree === false && plan.tier !== "free" && (
                  <button
                    onClick={() => handleUpgrade(plan.tier)}
                    disabled={upgrading === plan.tier}
                    className={cn("w-full mt-8 py-3", dark ? "btn-accent" : "btn-secondary")}
                  >
                    {upgrading === plan.tier ? <Loader2 className="w-4 h-4 animate-spin" /> : null}
                    {upgrading === plan.tier ? tr("Redirecting…") : tr("Upgrade to {plan}", { plan: tr(plan.name) })}
                  </button>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}

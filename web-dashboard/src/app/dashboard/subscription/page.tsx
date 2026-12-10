"use client";

import { tr } from "@/lib/i18n";

import { useState } from "react";
import toast from "react-hot-toast";
import { Check, Crown, Loader2, Star, Zap } from "lucide-react";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import { PageHeader, PageSkeleton } from "@/components/ui";

const plans = [
  {
    tier: "free",
    name: "Basic",
    price: "Free",
    period: "forever",
    radius: "50 – 100 m",
    icon: Star,
    features: ["1 live promotion", "Basic analytics", "QR code redemption", "50–100 m radius"],
  },
  {
    tier: "premium",
    name: "Premium",
    price: "$49–79",
    period: "/month",
    radius: "500 m – 1 km",
    icon: Zap,
    popular: true,
    features: ["Up to 3 live promotions", "Advanced analytics & ROI", "QR code redemption", "500 m – 1 km radius", "Priority support"],
  },
  {
    tier: "gold",
    name: "Gold",
    price: "$129–199",
    period: "/month",
    radius: "2 – 5 km",
    icon: Crown,
    features: ["Unlimited promotions", "Full analytics suite", "QR code redemption", "2–5 km city-wide radius", "Priority listing in the feed", "Dedicated account manager"],
  },
];

export default function SubscriptionPage() {
  const { business, user, loading } = useBusiness();
  const [upgrading, setUpgrading] = useState<string | null>(null);

  async function handleUpgrade(tier: string) {
    if (!user || !business) return toast.error(tr("Set up your business first"));
    setUpgrading(tier);
    try {
      const res = await fetch("/api/stripe/checkout", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ tier, userId: user.id, businessId: business.id }),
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
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ customerId: business.stripe_customer_id }),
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
      <PageHeader title={tr("Subscription")} subtitle={tr("Reach more customers with a bigger radius and more live promotions")} />

      {business?.stripe_customer_id && (
        <div className="mb-8 p-5 rounded-2xl bg-secondary-50 border border-secondary-100 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div>
            <p className="font-semibold text-secondary-700 capitalize">{tr("You're on the {tier} plan", { tier: tr(currentTier) })}</p>
            <p className="text-sm text-secondary-700/80">{tr("Manage billing, invoices and your payment method")}</p>
          </div>
          <button onClick={handleManageBilling} className="btn-success">
            {tr("Manage billing")}
          </button>
        </div>
      )}

      <div className="grid grid-cols-1 md:grid-cols-3 gap-6 items-start">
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
              {dark && <div className="absolute -top-20 -right-10 w-48 h-48 rounded-full bg-primary-500/30 blur-3xl pointer-events-none" />}
              <div className="relative">
                <div className="flex items-center justify-between">
                  <div className={cn("w-11 h-11 rounded-xl flex items-center justify-center", dark ? "bg-white/10" : "bg-primary-50")}>
                    <plan.icon className={cn("w-5 h-5", dark ? "text-accent-400" : "text-primary-500")} />
                  </div>
                  {isCurrent ? (
                    <span className="chip bg-secondary-500 text-white">{tr("Current plan")}</span>
                  ) : plan.popular ? (
                    <span className="chip bg-primary-500 text-white">{tr("Most popular")}</span>
                  ) : null}
                </div>
                <h3 className="text-xl font-bold mt-5">{tr(plan.name)}</h3>
                <div className="mt-2 flex items-baseline gap-1">
                  <span className="text-4xl font-extrabold">{tr(plan.price)}</span>
                  <span className={dark ? "text-white/50" : "text-ink-400"}>{tr(plan.period)}</span>
                </div>
                <p className={cn("text-sm font-semibold mt-2", dark ? "text-accent-400" : "text-primary-500")}>{tr("Radius {r}", { r: plan.radius })}</p>

                <ul className={cn("mt-6 pt-6 space-y-3 border-t", dark ? "border-white/10" : "border-ink-100")}>
                  {plan.features.map((f) => (
                    <li key={f} className="flex items-center gap-3 text-sm">
                      <span className={cn("w-5 h-5 rounded-full flex items-center justify-center flex-shrink-0", dark ? "bg-secondary-500" : "bg-secondary-50")}>
                        <Check className={cn("w-3 h-3", dark ? "text-white" : "text-secondary-600")} />
                      </span>
                      {tr(f)}
                    </li>
                  ))}
                </ul>

                {!isCurrent && plan.tier !== "free" && (
                  <button
                    onClick={() => handleUpgrade(plan.tier)}
                    disabled={upgrading === plan.tier}
                    className={cn("w-full mt-8 py-3", dark ? "btn-primary" : "btn-secondary")}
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

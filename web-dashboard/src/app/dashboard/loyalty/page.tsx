"use client";

import { fmt, fromNow, tr } from "@/lib/i18n";

import { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import toast from "react-hot-toast";
import { Gift, Loader2, QrCode, RotateCcw, Save, ScanLine, Smartphone, Stamp, Ticket, Users } from "lucide-react";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import { CustomerAvatar, EmptyState, PageHeader, PageSkeleton, Segmented } from "@/components/ui";
import { StampCard } from "@/components/loyalty/StampCard";
import {
  DEFAULT_PROGRAM,
  fetchOverview,
  fetchProgram,
  saveProgram,
  type LoyaltyOverview,
  type LoyaltyProgram,
} from "@/lib/loyalty";

const STAMP_CHOICES = [5, 6, 8, 10, 12];
const REWARD_IDEAS = ["A free coffee", "A free dessert", "A free drink", "15% off your bill"];

export default function LoyaltyPage() {
  const { business, loading: bizLoading } = useBusiness();
  const [loading, setLoading] = useState(true);
  const [missing, setMissing] = useState(false);
  const [saved, setSaved] = useState<LoyaltyProgram | null>(null);
  const [form, setForm] = useState<LoyaltyProgram | null>(null);
  const [saving, setSaving] = useState(false);
  const [overview, setOverview] = useState<LoyaltyOverview | null>(null);

  const load = useCallback(async () => {
    if (!business) return;
    setLoading(true);
    const [{ program, missing }, ov] = await Promise.all([fetchProgram(business.id), fetchOverview(business.id)]);
    setMissing(missing);
    setSaved(program);
    setForm(program ?? { ...DEFAULT_PROGRAM, business_id: business.id, active: true });
    setOverview(ov);
    setLoading(false);
  }, [business]);

  useEffect(() => {
    load();
  }, [load]);

  async function onSave(e: React.FormEvent) {
    e.preventDefault();
    if (!form) return;
    if (form.reward_title.trim().length < 2) return toast.error(tr("Write the reward customers get"));
    setSaving(true);
    const { error } = await saveProgram(form);
    setSaving(false);
    if (error) return toast.error(tr("Couldn't save: {msg}", { msg: error }));
    toast.success(form.active ? tr("Stamp card saved. Customers can start collecting.") : tr("Stamp card paused"));
    load();
  }

  if (bizLoading || (loading && !form)) return <PageSkeleton />;
  if (!business || !form) {
    return <EmptyState icon={Stamp} title={tr("Set up your business first")} text={tr("You need a business profile before you can run a stamp card.")} />;
  }

  const set = <K extends keyof LoyaltyProgram>(k: K, v: LoyaltyProgram[K]) => setForm((f) => (f ? { ...f, [k]: v } : f));
  const dirty = JSON.stringify(saved && pick(saved)) !== JSON.stringify(pick(form));
  const previewStamps = Math.max(1, Math.min(3, form.stamps_required - 1));

  return (
    <div>
      <PageHeader
        title={tr("Stamp card")}
        subtitle={tr("Reward your regulars: one stamp per visit and a reward when the card is full. Included in every plan.")}
        actions={
          <Link href="/dashboard/redeem" className="btn-secondary">
            <ScanLine className="w-4 h-4" /> {tr("Scan a code")}
          </Link>
        }
      />

      {missing && (
        <div className="card p-5 mb-6 border-2 border-primary-200 text-sm text-ink-700">
          {tr("The stamp card needs the latest database update (019). Run supabase/apply_pending.sql in Supabase, then reload this page.")}
        </div>
      )}

      <div className="grid grid-cols-1 xl:grid-cols-5 gap-6">
        <section className="xl:col-span-3 space-y-6">
          <form onSubmit={onSave} className="card p-6 space-y-6 animate-fade-up">
            <div className="flex items-start gap-4">
              <div className="w-11 h-11 bg-ink-900 rounded-2xl flex items-center justify-center shrink-0">
                <Stamp className="w-5 h-5 text-white" strokeWidth={1.9} />
              </div>
              <div className="flex-1 min-w-0">
                <h2 className="card-title">{tr("Your stamp card")}</h2>
                <p className="text-sm text-ink-500 mt-0.5">
                  {saved
                    ? saved.active
                      ? tr("On. Customers see it on your page in the app.")
                      : tr("Paused. Customers keep their stamps, but can't collect new ones.")
                    : tr("Not set up yet. Choose the reward and save.")}
                </p>
              </div>
              <button
                type="button"
                role="switch"
                aria-checked={form.active}
                aria-label={tr("Stamp card on")}
                onClick={() => set("active", !form.active)}
                className={cn("relative w-12 h-7 rounded-full transition-colors shrink-0", form.active ? "bg-ink-900" : "bg-ink-200")}
              >
                <span className={cn("absolute top-1 w-5 h-5 rounded-full bg-white shadow transition-all", form.active ? "left-6" : "left-1")} />
              </button>
            </div>

            <div>
              <label className="label">{tr("Stamps to fill the card")}</label>
              <div className="flex flex-wrap items-center gap-2">
                {STAMP_CHOICES.map((n) => (
                  <button
                    key={n}
                    type="button"
                    aria-pressed={form.stamps_required === n}
                    onClick={() => set("stamps_required", n)}
                    className={cn(
                      "h-10 min-w-[3rem] px-4 rounded-full text-sm font-semibold border transition-colors",
                      form.stamps_required === n ? "bg-ink-900 border-ink-900 text-white" : "bg-white border-ink-200 text-ink-700 hover:border-ink-400"
                    )}
                  >
                    {n}
                  </button>
                ))}
                <input
                  type="number"
                  min={3}
                  max={20}
                  value={form.stamps_required}
                  onChange={(e) => set("stamps_required", Math.max(3, Math.min(20, Number(e.target.value) || 3)))}
                  className="input !w-24 text-center"
                  aria-label={tr("Other number of stamps")}
                />
              </div>
              <p className="text-xs text-ink-400 mt-2">
                {tr("One stamp per visit, at most one every 4 hours. Most cafés use 8 to 10.")}
              </p>
            </div>

            <div>
              <label className="label" htmlFor="reward">{tr("Reward when the card is full *")}</label>
              <input
                id="reward"
                value={form.reward_title}
                onChange={(e) => set("reward_title", e.target.value.slice(0, 80))}
                className="input"
                placeholder={tr("e.g. A free coffee")}
                required
              />
              <div className="flex flex-wrap gap-2 mt-2">
                {REWARD_IDEAS.map((idea) => (
                  <button key={idea} type="button" onClick={() => set("reward_title", tr(idea))} className="chip bg-ink-50 text-ink-700 hover:bg-ink-100">
                    {tr(idea)}
                  </button>
                ))}
              </div>
            </div>

            <div>
              <label className="label" htmlFor="reward-desc">{tr("Conditions (optional)")}</label>
              <textarea
                id="reward-desc"
                value={form.reward_description ?? ""}
                onChange={(e) => set("reward_description", e.target.value.slice(0, 300) || null)}
                className="input"
                rows={2}
                placeholder={tr("e.g. Any coffee from the menu, size regular.")}
              />
            </div>

            <div>
              <label className="label">{tr("The reward is valid for")}</label>
              <Segmented
                value={form.reward_valid_days}
                onChange={(v) => set("reward_valid_days", v)}
                options={[15, 30, 60, 90].map((d) => ({ value: d, label: tr("{n} days", { n: d }) }))}
              />
            </div>

            <div className="flex flex-col sm:flex-row sm:items-center gap-3 pt-2 border-t border-ink-100">
              <p className="text-xs text-ink-400 flex-1 pt-3">
                {tr("Changes apply to the next stamps. Stamps customers already have are kept.")}
              </p>
              <button type="submit" disabled={saving || missing || (!dirty && !!saved)} className="btn-primary mt-3">
                {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : <Save className="w-4 h-4" />}
                {saved ? tr("Save changes") : tr("Turn on stamp card")}
              </button>
            </div>
          </form>

          <div className="card p-6 animate-fade-up">
            <h2 className="card-title mb-4">{tr("How it works")}</h2>
            <ol className="grid sm:grid-cols-3 gap-4">
              {[
                { icon: Smartphone, title: "The customer shows their QR", text: "It's in the app, under Coupons → Stamp cards. Redeeming a Promofy coupon also counts." },
                { icon: ScanLine, title: "You scan it", text: "In Redeem codes, here or in the app. The stamp is added at once." },
                { icon: Gift, title: "Full card, reward", text: "The customer gets a reward code. Scan it the same way to hand it over." },
              ].map((s, i) => (
                <li key={s.title} className="rounded-2xl bg-ink-50 p-4">
                  <div className="flex items-center gap-2">
                    <span className="w-7 h-7 rounded-full bg-ink-900 text-white text-xs font-bold flex items-center justify-center">{i + 1}</span>
                    <s.icon className="w-4 h-4 text-ink-400" />
                  </div>
                  <div className="font-semibold mt-3 text-sm">{tr(s.title)}</div>
                  <p className="text-xs text-ink-500 mt-1 leading-relaxed">{tr(s.text)}</p>
                </li>
              ))}
            </ol>
          </div>
        </section>

        <aside className="xl:col-span-2 space-y-6">
          <div className="animate-fade-up">
            <div className="text-xs font-semibold uppercase tracking-[0.1em] text-ink-400 mb-2">{tr("What customers see")}</div>
            <StampCard
              businessName={business.name}
              logoUrl={business.logo_url}
              stamps={previewStamps}
              required={form.stamps_required}
              rewardTitle={form.reward_title}
              className={cn(!form.active && "opacity-60")}
            />
          </div>

          <div className="grid grid-cols-2 gap-4">
            {[
              { v: overview?.members ?? 0, l: "Customers with a card", icon: Users },
              { v: overview?.stamps_30d ?? 0, l: "Stamps, last 30 days", icon: Stamp },
              { v: overview?.rewards_issued ?? 0, l: "Rewards earned", icon: Gift },
              { v: overview?.rewards_redeemed ?? 0, l: "Rewards handed over", icon: Ticket },
            ].map((s) => (
              <div key={s.l} className="card p-5">
                <s.icon className="w-4 h-4 text-ink-300" />
                <div className="text-3xl font-semibold mt-2 tabular-nums">{s.v}</div>
                <div className="text-sm text-ink-500 mt-1">{tr(s.l)}</div>
              </div>
            ))}
          </div>

          <div className="card">
            <div className="p-5 pb-3 flex items-center justify-between">
              <h2 className="card-title">{tr("Latest stamps")}</h2>
              <button onClick={load} className="btn-ghost" aria-label={tr("Refresh")}>
                <RotateCcw className="w-4 h-4" />
              </button>
            </div>
            {!overview || overview.recent.length === 0 ? (
              <EmptyState icon={QrCode} title={tr("No stamps yet")} text={tr("Stamps and rewards will appear here as customers collect them.")} />
            ) : (
              <ul className="px-2 pb-2 max-h-[460px] overflow-y-auto scrollbar-thin">
                {overview.recent.map((a, i) => (
                  <li key={`${a.at}-${i}`} className="flex items-center gap-3 p-3 rounded-xl">
                    <CustomerAvatar name={a.name} url={a.avatar_url} size={34} />
                    <div className="min-w-0 flex-1">
                      <div className="text-sm font-semibold truncate">{a.name || tr("Promofy customer")}</div>
                      <div className="text-xs text-ink-400 truncate">
                        {a.type === "stamp"
                          ? a.source === "coupon"
                            ? tr("Stamp from a coupon")
                            : tr("Stamp from their QR")
                          : a.type === "reward_earned"
                            ? tr("Card full: {reward}", { reward: a.title ?? "" })
                            : tr("Reward handed over: {reward}", { reward: a.title ?? "" })}
                      </div>
                    </div>
                    <div className="text-right shrink-0">
                      <span
                        className={cn(
                          "chip !py-0.5",
                          a.type === "stamp" ? "bg-ink-50 text-ink-700" : a.type === "reward_earned" ? "bg-ink-900 text-white" : "bg-secondary-100 text-secondary-700"
                        )}
                      >
                        {a.type === "stamp" ? "+1" : <Gift className="w-3 h-3" />}
                      </span>
                      <div className="text-[11px] text-ink-400 mt-1" title={fmt(new Date(a.at), "MMM d, HH:mm")}>
                        {fromNow(new Date(a.at))}
                      </div>
                    </div>
                  </li>
                ))}
              </ul>
            )}
          </div>
        </aside>
      </div>
    </div>
  );
}

function pick(p: LoyaltyProgram) {
  return {
    active: p.active,
    stamps_required: p.stamps_required,
    reward_title: p.reward_title.trim(),
    reward_description: p.reward_description?.trim() || null,
    reward_valid_days: p.reward_valid_days,
  };
}

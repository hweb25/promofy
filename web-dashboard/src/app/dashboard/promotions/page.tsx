"use client";


import { fmt, tr } from "@/lib/i18n";

import { Suspense, useCallback, useEffect, useMemo, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { format } from "date-fns";
import toast from "react-hot-toast";
import {
  Calendar,
  Clock,
  Copy,
  LayoutGrid,
  List,
  Megaphone,
  MoreVertical,
  Pause,
  Pencil,
  Play,
  Plus,
  Search,
  Trash2,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { cn, effectiveStatus, offerLabel } from "@/lib/utils";
import type { Promotion } from "@/types";
import { EmptyState, PageHeader, PageSkeleton, StatusBadge } from "@/components/ui";
import { PLANS } from "@/lib/plans";
import PromotionEditor from "@/components/PromotionEditor";

const TIER_LIMITS: Record<string, number> = Object.fromEntries(PLANS.map((p) => [p.tier, p.maxLive]));
type Filter = "all" | "active" | "scheduled" | "paused" | "draft" | "expired";

export default function PromotionsPage() {
  return (
    <Suspense fallback={<PageSkeleton />}>
      <PromotionsInner />
    </Suspense>
  );
}

function PromotionsInner() {
  const router = useRouter();
  const params = useSearchParams();
  const { business, loading: bizLoading } = useBusiness();
  const [promotions, setPromotions] = useState<Promotion[]>([]);
  const [loading, setLoading] = useState(true);
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState<Filter>("all");
  const [view, setView] = useState<"grid" | "list">("grid");
  const [menu, setMenu] = useState<string | null>(null);
  const [editing, setEditing] = useState<Promotion | null | undefined>(undefined); // undefined = closed, null = new

  const load = useCallback(async () => {
    if (!business) return;
    const { data } = await supabase.from("promotions").select("*").eq("business_id", business.id).order("created_at", { ascending: false });
    setPromotions((data as Promotion[]) ?? []);
    setLoading(false);
  }, [business]);

  useEffect(() => {
    if (bizLoading) return;
    if (!business) setLoading(false);
    else load();
  }, [business, bizLoading, load]);

  // Search from the top bar: ?q=<text>
  useEffect(() => {
    const q = params.get("q");
    if (q !== null) setQuery(q);
  }, [params]);

  // Deep links: ?new=1 or ?edit=<id>
  useEffect(() => {
    if (loading) return;
    if (params.get("new")) setEditing(null);
    const id = params.get("edit");
    if (id) {
      const p = promotions.find((x) => x.id === id);
      if (p) setEditing(p);
    }
  }, [params, loading, promotions]);

  useEffect(() => {
    const close = () => setMenu(null);
    window.addEventListener("click", close);
    return () => window.removeEventListener("click", close);
  }, []);

  const limit = TIER_LIMITS[business?.subscription_tier ?? "free"] ?? 1;
  const liveCount = promotions.filter((p) => p.status === "active" && effectiveStatus(p) !== "expired").length;
  const canActivate = liveCount < limit;

  const counts = useMemo(() => {
    const c: Record<string, number> = { all: promotions.length };
    for (const p of promotions) {
      const s = effectiveStatus(p);
      c[s] = (c[s] ?? 0) + 1;
    }
    return c;
  }, [promotions]);

  const filtered = useMemo(
    () =>
      promotions.filter(
        (p) =>
          (filter === "all" || effectiveStatus(p) === filter) &&
          (!query || `${p.title} ${p.description}`.toLowerCase().includes(query.toLowerCase()))
      ),
    [promotions, filter, query]
  );

  function closeEditor() {
    setEditing(undefined);
    if (params.get("new") || params.get("edit")) router.replace("/dashboard/promotions");
  }

  async function toggleStatus(p: Promotion) {
    const next = p.status === "active" ? "paused" : "active";
    if (next === "active" && !canActivate) {
      toast.error(tr(limit === 1 ? "Your {tier} plan allows 1 live promotion. Pause one or upgrade." : "Your {tier} plan allows {n} live promotions. Pause one or upgrade.", { tier: business?.subscription_tier ?? "", n: limit }));
      return;
    }
    const { error } = await supabase.from("promotions").update({ status: next }).eq("id", p.id);
    if (error) return toast.error(error.message);
    toast.success(tr(next === "active" ? "Promotion is live" : "Promotion paused"));
    load();
  }

  async function duplicate(p: Promotion) {
    const { id, created_at, current_redemptions, ...rest } = p;
    void id;
    void created_at;
    void current_redemptions;
    const { error } = await supabase.from("promotions").insert({
      ...rest,
      title: `${p.title} (copy)`,
      status: "draft",
      starts_at: new Date().toISOString(),
      ends_at: new Date(Date.now() + Math.max(86400000, new Date(p.ends_at).getTime() - new Date(p.starts_at).getTime())).toISOString(),
    });
    if (error) return toast.error(error.message);
    toast.success(tr("Duplicated as draft"));
    load();
  }

  async function remove(p: Promotion) {
    if (!confirm(tr("Delete \"{title}\"? This can't be undone.", { title: p.title }))) return;
    const { error } = await supabase.from("promotions").delete().eq("id", p.id);
    if (error) return toast.error(error.message);
    toast.success(tr("Promotion deleted"));
    load();
  }

  if (bizLoading || loading) return <PageSkeleton />;
  if (!business) return <EmptyState icon={Megaphone} title={tr("Set up your business first")} text={tr("Go to Settings to create your business profile.")} />;

  const Actions = ({ p }: { p: Promotion }) => (
    <div className="relative" onClick={(e) => e.stopPropagation()}>
      <button onClick={() => setMenu(menu === p.id ? null : p.id)} className="btn-ghost" aria-label={tr("More actions")}>
        <MoreVertical className="w-4 h-4" />
      </button>
      {menu === p.id && (
        <div className="absolute right-0 top-10 z-20 w-44 bg-white rounded-xl shadow-lift border border-ink-100 py-1 animate-pop-in">
          {[
            { icon: Pencil, label: "Edit", fn: () => setEditing(p) },
            { icon: p.status === "active" ? Pause : Play, label: p.status === "active" ? "Pause" : "Go live", fn: () => toggleStatus(p) },
            { icon: Copy, label: "Duplicate", fn: () => duplicate(p) },
            { icon: Trash2, label: "Delete", fn: () => remove(p), danger: true },
          ].map((a) => (
            <button
              key={a.label}
              onClick={() => {
                setMenu(null);
                a.fn();
              }}
              className={cn("w-full flex items-center gap-2.5 px-3 py-2 text-sm hover:bg-ink-50", a.danger ? "text-red-600" : "text-ink-700")}
            >
              <a.icon className="w-4 h-4" /> {tr(a.label)}
            </button>
          ))}
        </div>
      )}
    </div>
  );

  return (
    <div>
      <PageHeader
        title={tr("Promotions")}
        subtitle={
          <>
            {tr("{live} of {limit} live promotions on your {tier} plan", {
              live: liveCount,
              limit: limit === Infinity ? tr("unlimited") : limit,
              tier: tr(business.subscription_tier),
            })}
          </>
        }
        actions={
          <button onClick={() => setEditing(null)} className="btn-primary">
            <Plus className="w-4 h-4" /> {tr("New promotion")}
          </button>
        }
      />

      {/* Toolbar */}
      <div className="flex flex-col lg:flex-row gap-3 lg:items-center justify-between mb-6">
        <div className="flex gap-1 overflow-x-auto scrollbar-thin pb-1 -mb-1">
          {(["all", "active", "scheduled", "paused", "draft", "expired"] as Filter[]).map((f) => (
            <button
              key={f}
              onClick={() => setFilter(f)}
              className={cn(
                "px-3.5 py-2 rounded-xl text-sm font-semibold capitalize whitespace-nowrap transition-colors",
                filter === f ? "bg-ink-900 text-white" : "text-ink-500 hover:bg-white"
              )}
            >
              {tr(f)}
              <span className={cn("ml-1.5 text-xs", filter === f ? "text-white/60" : "text-ink-300")}>{counts[f] ?? 0}</span>
            </button>
          ))}
        </div>
        <div className="flex gap-2">
          <div className="relative flex-1 lg:w-72">
            <Search className="absolute left-3.5 top-1/2 -translate-y-1/2 w-4 h-4 text-ink-300" />
            <input value={query} onChange={(e) => setQuery(e.target.value)} placeholder={tr("Search promotions")} className="input pl-10 bg-white" />
          </div>
          <div className="hidden sm:flex bg-white border border-ink-100 rounded-xl p-1">
            {[
              { v: "grid" as const, icon: LayoutGrid },
              { v: "list" as const, icon: List },
            ].map((o) => (
              <button
                key={o.v}
                onClick={() => setView(o.v)}
                className={cn("p-2 rounded-lg", view === o.v ? "bg-ink-900 text-white" : "text-ink-400 hover:text-ink-900")}
                aria-label={tr(`${o.v} view`)}
              >
                <o.icon className="w-4 h-4" />
              </button>
            ))}
          </div>
        </div>
      </div>

      {filtered.length === 0 ? (
        <div className="card">
          <EmptyState
            icon={Megaphone}
            title={tr(promotions.length ? "No promotions match" : "No promotions yet")}
            text={tr(promotions.length ? "Try another filter or search term." : "Create your first promotion to attract customers nearby.")}
            action={
              !promotions.length && (
                <button onClick={() => setEditing(null)} className="btn-primary">
                  <Plus className="w-4 h-4" /> {tr("Create promotion")}
                </button>
              )
            }
          />
        </div>
      ) : view === "grid" ? (
        <div className="grid sm:grid-cols-2 xl:grid-cols-3 gap-5">
          {filtered.map((p) => {
            const cap = p.max_total_redemptions;
            return (
              <div key={p.id} className="card overflow-hidden group hover:shadow-lift transition-shadow animate-fade-up">
                <button onClick={() => setEditing(p)} className="relative block w-full h-40 bg-gradient-to-br from-primary-400 to-primary-700 text-left">
                  {p.image_url && (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img src={p.image_url} alt="" className="absolute inset-0 w-full h-full object-cover group-hover:scale-105 transition-transform duration-500" />
                  )}
                  <div className="absolute inset-0 bg-gradient-to-t from-black/50 via-transparent to-transparent" />
                  <span className="absolute top-3 left-3 flex items-center gap-1.5">
                    <span className="bg-white text-primary-600 font-semibold text-sm px-2.5 py-1 rounded-lg shadow">{offerLabel(p)}</span>
                    {(p.min_level ?? 1) > 1 && (
                      <span className="bg-ink-900 text-white font-semibold text-xs px-2 py-1 rounded-lg shadow">{tr("Level {n}+", { n: p.min_level ?? 1 })}</span>
                    )}
                  </span>
                  <span className="absolute top-3 right-3">
                    <StatusBadge promo={p} />
                  </span>
                  <span className="absolute bottom-3 left-4 right-4 text-white font-bold text-lg leading-tight drop-shadow line-clamp-2">{p.title}</span>
                </button>
                <div className="p-4">
                  <p className="text-sm text-ink-500 line-clamp-2 min-h-[2.5rem]">{p.description}</p>
                  <div className="flex flex-wrap gap-x-4 gap-y-1 text-xs text-ink-400 mt-3">
                    <span className="flex items-center gap-1">
                      <Calendar className="w-3.5 h-3.5" /> {fmt(new Date(p.starts_at), "MMM d")} – {fmt(new Date(p.ends_at), "MMM d")}
                    </span>
                    {p.active_time_start && (
                      <span className="flex items-center gap-1">
                        <Clock className="w-3.5 h-3.5" /> {p.active_time_start.slice(0, 5)}–{p.active_time_end?.slice(0, 5)}
                      </span>
                    )}
                  </div>
                  <div className="mt-4">
                    <div className="flex justify-between text-xs mb-1">
                      <span className="text-ink-500">{tr("Redeemed")}</span>
                      <span className="font-semibold">
                        {p.current_redemptions}
                        {cap ? ` / ${cap}` : ""}
                      </span>
                    </div>
                    <div className="h-1.5 bg-ink-100 rounded-full overflow-hidden">
                      <div className="h-full bg-secondary-500 rounded-full" style={{ width: cap ? `${Math.min(100, (p.current_redemptions / cap) * 100)}%` : p.current_redemptions ? "100%" : "0%" }} />
                    </div>
                  </div>
                  <div className="flex items-center justify-between mt-4 pt-3 border-t border-ink-50">
                    <button
                      onClick={() => toggleStatus(p)}
                      disabled={effectiveStatus(p) === "expired"}
                      className={cn(
                        "inline-flex items-center gap-1.5 text-sm font-semibold disabled:opacity-40",
                        p.status === "active" ? "text-amber-600" : "text-secondary-600"
                      )}
                    >
                      {p.status === "active" ? <Pause className="w-4 h-4" /> : <Play className="w-4 h-4" />}
                      {tr(p.status === "active" ? "Pause" : "Go live")}
                    </button>
                    <Actions p={p} />
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      ) : (
        <div className="card overflow-visible">
          <table className="w-full text-sm">
            <thead>
              <tr className="text-left text-xs uppercase tracking-[0.1em] text-ink-400 border-b border-ink-100">
                <th className="px-6 py-3 font-semibold">{tr("Promotion")}</th>
                <th className="px-4 py-3 font-semibold">{tr("Status")}</th>
                <th className="px-4 py-3 font-semibold">{tr("Redeemed")}</th>
                <th className="px-4 py-3 font-semibold hidden md:table-cell">{tr("Schedule")}</th>
                <th className="px-4 py-3" />
              </tr>
            </thead>
            <tbody className="divide-y divide-ink-50">
              {filtered.map((p) => (
                <tr key={p.id} className="hover:bg-ink-50/60">
                  <td className="px-6 py-3">
                    <button onClick={() => setEditing(p)} className="flex items-center gap-3 text-left">
                      <span className="w-12 h-12 rounded-xl bg-gradient-to-br from-primary-400 to-primary-700 overflow-hidden flex-shrink-0 relative">
                        {p.image_url && (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img src={p.image_url} alt="" className="w-full h-full object-cover" />
                        )}
                      </span>
                      <span className="min-w-0">
                        <span className="block font-semibold truncate max-w-[260px]">{p.title}</span>
                        <span className="text-xs font-bold text-primary-600">
                          {offerLabel(p)}
                          {(p.min_level ?? 1) > 1 && <span className="ms-2 text-ink-500 font-semibold">{tr("Level {n}+", { n: p.min_level ?? 1 })}</span>}
                        </span>
                      </span>
                    </button>
                  </td>
                  <td className="px-4 py-3">
                    <StatusBadge promo={p} />
                  </td>
                  <td className="px-4 py-3 font-semibold">
                    {p.current_redemptions}
                    <span className="text-ink-300 font-normal">{p.max_total_redemptions ? ` / ${p.max_total_redemptions}` : ""}</span>
                  </td>
                  <td className="px-4 py-3 text-ink-500 hidden md:table-cell">
                    {fmt(new Date(p.starts_at), "MMM d")} – {fmt(new Date(p.ends_at), "MMM d")}
                  </td>
                  <td className="px-4 py-3 text-right">
                    <Actions p={p} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}

      {editing !== undefined && (
        <PromotionEditor
          business={business}
          promo={editing}
          canActivate={canActivate}
          onClose={closeEditor}
          onSaved={() => {
            closeEditor();
            load();
          }}
        />
      )}
    </div>
  );
}

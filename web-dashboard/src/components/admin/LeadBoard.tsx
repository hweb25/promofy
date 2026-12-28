"use client";

import { tr } from "@/lib/i18n";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import toast from "react-hot-toast";
import { ArrowLeft, Download, Globe, AtSign, Loader2, Mail, MapPin, MessageCircle, Phone, Trash2 } from "lucide-react";
import { adminApi, LEAD_CHANNELS, type AdminLead, type LeadChannel } from "@/lib/admin";
import { categoryFor, categoryLabel } from "@/lib/categories";
import { googleDetails, type FinderResult } from "@/lib/finder";
import { SearchBox } from "@/components/admin/AdminKit";
import { cn } from "@/lib/utils";

type Lead = AdminLead & { channel: LeadChannel };

/* The sales route, in order. "Not interested" sits outside it. */
const ROUTE = ["new", "contacted", "interested", "link_sent", "unpaid", "joined", "paid"] as const;
const STAGES = [...ROUTE, "not_interested"] as const;

const STAGE_LABEL: Record<string, string> = {
  new: "New",
  contacted: "Contacted",
  interested: "Interested",
  link_sent: "Link sent",
  unpaid: "Signed up, not paid",
  joined: "Joined",
  paid: "Paid",
  not_interested: "Not interested",
};

/* One blue that deepens as a business moves along the route. */
const STAGE_FILL: Record<string, { bg: string; fg: string }> = {
  new: { bg: "#d9dde5", fg: "#272a31" },
  contacted: { bg: "#bcd3ff", fg: "#142f6e" },
  interested: { bg: "#8fb5ff", fg: "#142f6e" },
  link_sent: { bg: "#5c8fff", fg: "#ffffff" },
  unpaid: { bg: "#2f6bff", fg: "#ffffff" },
  joined: { bg: "#1a45b5", fg: "#ffffff" },
  paid: { bg: "#142f6e", fg: "#ffffff" },
  not_interested: { bg: "#eceef2", fg: "#5b616d" },
};
const HATCH = "repeating-linear-gradient(135deg, #eceef2 0 6px, #d9dde5 6px 8px)";

/* The one obvious next move for each stage. */
const NEXT: Record<string, { to: string; label: string }[]> = {
  new: [{ to: "contacted", label: "I contacted them" }],
  contacted: [{ to: "interested", label: "They're interested" }],
  interested: [{ to: "link_sent", label: "I sent the sign-up link" }],
  link_sent: [{ to: "unpaid", label: "They signed up" }],
  unpaid: [
    { to: "paid", label: "They paid" },
    { to: "joined", label: "They stayed on the free plan" },
  ],
  joined: [{ to: "paid", label: "They paid" }],
  paid: [],
  not_interested: [{ to: "contacted", label: "Reopen" }],
};

const CHANNEL_LABEL: Record<LeadChannel, string> = {
  email: "Email",
  whatsapp: "WhatsApp or call",
  web: "Website or Instagram",
  visit: "Visit in person",
};

const STALE_DAYS = 5;
const PAGE = 50;

const daysSince = (iso: string) => Math.floor((Date.now() - new Date(iso).getTime()) / 86_400_000);
const isStale = (l: AdminLead) =>
  ["contacted", "interested", "link_sent", "unpaid"].includes(l.status) && daysSince(l.updated_at) >= STALE_DAYS;
const ago = (iso: string) => {
  const d = daysSince(iso);
  return d <= 0 ? tr("Today") : d === 1 ? tr("Yesterday") : tr("{n} days ago", { n: d });
};
const area = (l: AdminLead) => (l.search_area ?? "").replace(/^CDMX,\s*/, "") || l.city || "";
const href = (url: string) => (/^https?:\/\//.test(url) ? url : `https://${url}`);

function waNumber(phone: string) {
  const d = phone.split(/[;,/]/)[0].replace(/\D/g, "");
  if (d.startsWith("52") && d.length >= 12) return d;
  if (d.length === 10) return `52${d}`;
  if (d.length === 8) return `5255${d}`;
  return d;
}

function instagramOf(notes: string | null) {
  const m = notes?.match(/Instagram:\s*(\S+)/);
  if (!m) return null;
  const v = m[1].replace(/[.,]$/, "");
  return /^https?:\/\//.test(v) ? v : `https://instagram.com/${v.replace(/^@/, "")}`;
}

export function LeadBoard({ googleOn }: { googleOn: boolean }) {
  const [stage, setStage] = useState("");
  const [channel, setChannel] = useState("");
  const [search, setSearch] = useState("");
  const [rows, setRows] = useState<Lead[]>([]);
  const [total, setTotal] = useState(0);
  const [counts, setCounts] = useState<Record<string, { n: number; stale: number }>>({});
  const [loading, setLoading] = useState(true);
  const [more, setMore] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [selected, setSelected] = useState<Lead | null>(null);
  const [busy, setBusy] = useState(false);
  const [exporting, setExporting] = useState(false);
  const [live, setLive] = useState<Record<string, FinderResult>>({});
  const seq = useRef(0);

  const load = useCallback(async () => {
    const mine = ++seq.current;
    setLoading(true);
    try {
      const q = search.trim();
      const [list, c] = await Promise.all([adminApi.leadBoard(q, stage, channel, 0, PAGE), adminApi.leadCounts(q, channel)]);
      if (mine !== seq.current) return;
      setRows(list ?? []);
      setTotal(list?.[0]?.total ?? 0);
      setCounts(Object.fromEntries((c ?? []).map((r) => [r.status, { n: Number(r.n), stale: Number(r.stale) }])));
      setError(null);
    } catch (e) {
      if (mine === seq.current) setError(e instanceof Error ? e.message : String(e));
    } finally {
      if (mine === seq.current) setLoading(false);
    }
  }, [search, stage, channel]);

  useEffect(() => {
    const t = setTimeout(load, 250);
    return () => clearTimeout(t);
  }, [load]);

  // Computers open the first business of the list; phones wait for a tap.
  useEffect(() => {
    if (!selected && rows.length && window.matchMedia("(min-width: 1024px)").matches) setSelected(rows[0]);
  }, [rows, selected]);

  // Google prospects only store the place id: fetch the rest live.
  useEffect(() => {
    if (!googleOn) return;
    const ids = rows.filter((l) => l.source === "google" && !live[l.source_id]).map((l) => l.source_id);
    if (!ids.length) return;
    googleDetails(ids)
      .then((d) => setLive((p) => ({ ...p, ...d })))
      .catch(() => {});
  }, [rows, googleOn, live]);

  async function loadMore() {
    setMore(true);
    try {
      const next = await adminApi.leadBoard(search.trim(), stage, channel, Math.ceil(rows.length / PAGE), PAGE);
      setRows((r) => [...r, ...(next ?? [])]);
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setMore(false);
    }
  }

  async function move(l: Lead, to: string) {
    setBusy(true);
    try {
      await adminApi.setLead(l.id, { status: to });
      const now = new Date().toISOString();
      setSelected({ ...l, status: to, updated_at: now });
      toast.success(tr("{name}: {stage}", { name: l.name ?? "", stage: tr(STAGE_LABEL[to]) }));
      await load();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(false);
    }
  }

  async function saveNotes(l: Lead, notes: string) {
    try {
      await adminApi.setLead(l.id, { notes });
      setSelected((s) => (s?.id === l.id ? { ...s, notes } : s));
      setRows((r) => r.map((x) => (x.id === l.id ? { ...x, notes } : x)));
      toast.success(tr("Note saved"));
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    }
  }

  async function remove(l: Lead) {
    if (!window.confirm(tr("Remove this prospect?"))) return;
    setBusy(true);
    try {
      await adminApi.deleteLeads([l.id]);
      setSelected(null);
      await load();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(false);
    }
  }

  async function exportCsv() {
    setExporting(true);
    try {
      const all: Lead[] = [];
      for (let page = 0; page < 50; page++) {
        const chunk = await adminApi.leadBoard(search.trim(), stage, channel, page, 200);
        all.push(...chunk);
        if (chunk.length < 200) break;
      }
      const cols = ["name", "category", "address", "search_area", "city", "phone", "website", "email", "status", "channel", "notes", "updated_at", "source_id"] as const;
      const cell = (v: unknown) => {
        const s = v == null ? "" : String(v);
        return /[",\n;]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
      };
      const csv = [cols.join(","), ...all.map((r) => cols.map((c) => cell(r[c])).join(","))].join("\n");
      const url = URL.createObjectURL(new Blob(["\ufeff" + csv], { type: "text/csv;charset=utf-8" }));
      const a = document.createElement("a");
      a.href = url;
      a.download = `promofy-prospectos-${new Date().toISOString().slice(0, 10)}.csv`;
      a.click();
      URL.revokeObjectURL(url);
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setExporting(false);
    }
  }

  const nameOf = (l: Lead) => l.name ?? live[l.source_id]?.name ?? tr("Google place");

  return (
    <div className="space-y-5">
      <Route counts={counts} stage={stage} onStage={setStage} />

      <div className="flex flex-col lg:flex-row lg:items-center gap-3 justify-between">
        <div className="flex gap-1.5 overflow-x-auto scrollbar-thin pb-1 -mb-1" role="group" aria-label={tr("Channel")}>
          {["", ...LEAD_CHANNELS].map((c) => (
            <button
              key={c}
              type="button"
              aria-pressed={channel === c}
              onClick={() => setChannel(c)}
              className={cn("whitespace-nowrap", channel === c ? "pill-tab-active" : "pill-tab bg-white")}
            >
              {c ? tr(CHANNEL_LABEL[c as LeadChannel]) : tr("Every channel")}
            </button>
          ))}
        </div>
        <div className="flex gap-2">
          <div className="flex-1 lg:w-72">
            <SearchBox value={search} onChange={setSearch} placeholder={tr("Name, neighbourhood, notes…")} />
          </div>
          <button className="btn-secondary !py-2 shrink-0" onClick={exportCsv} disabled={exporting || !total}>
            {exporting ? <Loader2 className="w-4 h-4 animate-spin" /> : <Download className="w-4 h-4" />}
            <span className="hidden sm:inline">CSV</span>
          </button>
        </div>
      </div>

      {error ? (
        <div className="card p-5 text-sm flex items-center justify-between gap-4">
          <span className="text-red-600">{error}</span>
          <button className="btn-secondary !py-2" onClick={load}>
            {tr("Try again")}
          </button>
        </div>
      ) : (
        <div className="grid lg:grid-cols-[minmax(0,1fr)_minmax(0,1.15fr)] gap-5 items-start">
          {/* The queue: the business you touched longest ago comes first. */}
          <div className="card overflow-hidden">
            <div className="px-5 py-3.5 border-b border-ink-100 flex flex-col sm:flex-row sm:items-baseline justify-between gap-x-3 gap-y-0.5">
              <h2 className="text-sm font-semibold">{stage ? tr(STAGE_LABEL[stage]) : tr("Every stage")}</h2>
              <span className="text-xs text-ink-400">{tr("{n} businesses, oldest move first", { n: total })}</span>
            </div>
            {loading && !rows.length ? (
              <div className="p-8 text-center text-sm text-ink-400">{tr("Loading…")}</div>
            ) : !rows.length ? (
              <div className="p-10 text-center text-sm text-ink-500 space-y-1">
                <p className="font-semibold text-ink-800">{tr("No businesses here")}</p>
                <p>{search || channel ? tr("Clear the search or pick another channel.") : tr("Pick another stage on the route above.")}</p>
              </div>
            ) : (
              <ul className="divide-y divide-ink-100 max-h-[70vh] overflow-y-auto scrollbar-thin">
                {rows.map((l) => (
                  <li key={l.id}>
                    <button
                      type="button"
                      onClick={() => setSelected(l)}
                      aria-current={selected?.id === l.id}
                      className={cn(
                        "w-full text-left px-5 py-3 flex items-center gap-3 focus-visible:outline-none focus-visible:bg-primary-50",
                        selected?.id === l.id ? "bg-primary-50" : "hover:bg-ink-50"
                      )}
                    >
                      <span
                        className="w-2.5 h-2.5 rounded-full shrink-0"
                        style={{ background: l.status === "not_interested" ? HATCH : STAGE_FILL[l.status]?.bg }}
                        title={tr(STAGE_LABEL[l.status] ?? l.status)}
                      />
                      <span className="min-w-0 flex-1">
                        <span className="block font-semibold text-sm truncate">{nameOf(l)}</span>
                        <span className="block text-xs text-ink-400 truncate">{area(l)}</span>
                      </span>
                      <span className="text-right shrink-0">
                        {isStale(l) ? (
                          <span className="chip !py-0.5 bg-amber-50 text-amber-700 text-[11px]">{tr("Follow up")}</span>
                        ) : (
                          <span className="text-[11px] text-ink-400">{tr(CHANNEL_LABEL[l.channel])}</span>
                        )}
                      </span>
                    </button>
                  </li>
                ))}
                {rows.length < total && (
                  <li className="p-3 text-center">
                    <button className="btn-secondary !py-2 text-xs" onClick={loadMore} disabled={more}>
                      {more ? <Loader2 className="w-4 h-4 animate-spin" /> : tr("Show {n} more", { n: Math.min(PAGE, total - rows.length) })}
                    </button>
                  </li>
                )}
              </ul>
            )}
          </div>

          {selected ? (
            <div
              className={cn(
                "lg:sticky lg:top-6",
                "max-lg:fixed max-lg:inset-0 max-lg:z-50 max-lg:bg-ink-50 max-lg:overflow-y-auto max-lg:p-4"
              )}
            >
              <button className="lg:hidden btn-secondary !py-2 mb-3 text-sm" onClick={() => setSelected(null)}>
                <ArrowLeft className="w-4 h-4" /> {tr("Back to the list")}
              </button>
              <LeadCard
                key={selected.id}
                l={selected}
                name={nameOf(selected)}
                live={live[selected.source_id]}
                busy={busy}
                onMove={move}
                onNotes={saveNotes}
                onRemove={remove}
              />
            </div>
          ) : (
            <div className="hidden lg:block card p-10 text-center text-sm text-ink-400">{tr("Pick a business to see how to reach it.")}</div>
          )}
        </div>
      )}
    </div>
  );
}

/* ───────────── The route: one bar, each stage as wide as its count ───────────── */

function Route({
  counts,
  stage,
  onStage,
}: {
  counts: Record<string, { n: number; stale: number }>;
  stage: string;
  onStage: (s: string) => void;
}) {
  const all = STAGES.reduce((s, k) => s + (counts[k]?.n ?? 0), 0);
  const moved = all - (counts.new?.n ?? 0);
  const won = (counts.paid?.n ?? 0) + (counts.joined?.n ?? 0);
  const stale = STAGES.reduce((s, k) => s + (counts[k]?.stale ?? 0), 0);
  const pick = (k: string) => onStage(stage === k ? "" : k);

  return (
    <section className="card p-5 sm:p-6 space-y-4" aria-label={tr("Sales route")}>
      <div className="flex flex-wrap items-end justify-between gap-x-6 gap-y-1">
        <p className="font-serif font-normal text-2xl sm:text-3xl leading-tight text-ink-900">
          {tr("{moved} of {all} businesses are on the way, {won} already use Promofy", { moved, all, won })}
        </p>
        {stale > 0 && <p className="text-sm font-semibold text-amber-700">{tr("{n} waiting for a follow-up", { n: stale })}</p>}
      </div>

      <div className="flex h-12 gap-[3px] rounded-2xl overflow-hidden" role="presentation">
        {STAGES.map((k) => {
          const n = counts[k]?.n ?? 0;
          const f = STAGE_FILL[k];
          const dim = stage && stage !== k;
          return (
            <button
              key={k}
              type="button"
              tabIndex={-1}
              aria-hidden
              onClick={() => pick(k)}
              style={{
                flexGrow: Math.max(n, all * 0.015),
                flexBasis: 0,
                minWidth: 10,
                background: k === "not_interested" ? HATCH : f.bg,
                color: f.fg,
              }}
              className={cn(
                "relative text-xs font-semibold transition-opacity motion-reduce:transition-none",
                dim ? "opacity-30" : "opacity-100"
              )}
            >
              {n > all * 0.08 && <span className="px-2">{n}</span>}
            </button>
          );
        })}
      </div>

      <ol className="flex lg:grid lg:grid-cols-8 gap-2 overflow-x-auto scrollbar-thin pb-1 -mb-1">
        {STAGES.map((k) => {
          const c = counts[k];
          const on = stage === k;
          return (
            <li key={k} className="shrink-0 lg:shrink">
              <button
                type="button"
                onClick={() => pick(k)}
                aria-pressed={on}
                className={cn(
                  "w-full min-w-[112px] text-left rounded-xl px-3 py-2 border focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500",
                  on ? "border-ink-900 bg-white" : "border-transparent hover:bg-ink-50"
                )}
              >
                <span className="flex items-center gap-1.5 text-[11px] text-ink-500 whitespace-nowrap">
                  <span
                    className="w-2 h-2 rounded-full"
                    style={{ background: k === "not_interested" ? HATCH : STAGE_FILL[k].bg }}
                  />
                  {tr(STAGE_LABEL[k])}
                </span>
                <span className="block text-lg font-semibold tabular-nums leading-tight">{c?.n ?? 0}</span>
                {!!c?.stale && <span className="block text-[11px] text-amber-700">{tr("{n} to follow up", { n: c.stale })}</span>}
              </button>
            </li>
          );
        })}
      </ol>
    </section>
  );
}

/* ───────────── One business: how to reach it and its next step ───────────── */

function LeadCard({
  l,
  name,
  live,
  busy,
  onMove,
  onNotes,
  onRemove,
}: {
  l: Lead;
  name: string;
  live?: FinderResult;
  busy: boolean;
  onMove: (l: Lead, to: string) => void;
  onNotes: (l: Lead, notes: string) => void;
  onRemove: (l: Lead) => void;
}) {
  const [notes, setNotes] = useState(l.notes ?? "");
  const Icon = categoryFor(l.category).icon;
  const phone = l.phone ?? live?.phone ?? null;
  const website = l.website ?? live?.website ?? null;
  const insta = instagramOf(l.notes);
  const mapUrl =
    l.source === "google"
      ? live?.mapsUrl ?? `https://www.google.com/maps/place/?q=place_id:${l.source_id}`
      : `https://www.openstreetmap.org/${l.source_id}`;
  const f = STAGE_FILL[l.status] ?? STAGE_FILL.new;
  const next = NEXT[l.status] ?? [];
  const onRoute = ROUTE.indexOf(l.status as (typeof ROUTE)[number]);

  const contacts = useMemo(
    () =>
      [
        phone && { icon: MessageCircle, label: "WhatsApp", href: `https://wa.me/${waNumber(phone)}` },
        phone && { icon: Phone, label: tr("Call"), href: `tel:${phone.split(/[;,]/)[0].replace(/\s/g, "")}` },
        l.email && { icon: Mail, label: tr("Email"), href: `mailto:${l.email}` },
        website && { icon: Globe, label: tr("Website"), href: href(website) },
        insta && { icon: AtSign, label: "Instagram", href: insta },
        { icon: MapPin, label: tr("Map"), href: mapUrl },
      ].filter(Boolean) as { icon: typeof Phone; label: string; href: string }[],
    [phone, l.email, website, insta, mapUrl]
  );

  return (
    <article className={cn("card overflow-hidden", busy && "opacity-60 pointer-events-none")}>
      <header className="p-6 sm:p-7 space-y-4" style={{ background: `linear-gradient(180deg, ${f.bg}55, transparent)` }}>
        <div className="flex items-center justify-between gap-3">
          <span
            className="chip !py-1 text-xs font-semibold"
            style={{ background: l.status === "not_interested" ? HATCH : f.bg, color: f.fg }}
          >
            {tr(STAGE_LABEL[l.status] ?? l.status)}
          </span>
          <span className="text-xs text-ink-400">{tr("Last move: {when}", { when: ago(l.updated_at).toLowerCase() })}</span>
        </div>
        <div className="flex items-start gap-4">
          <span className="w-12 h-12 rounded-2xl bg-white text-ink-700 flex items-center justify-center shrink-0">
            <Icon className="w-5 h-5" />
          </span>
          <div className="min-w-0">
            <h2 className="font-serif font-normal text-3xl sm:text-4xl leading-[1.05] text-ink-900 break-words">{name}</h2>
            <p className="mt-1.5 text-sm text-ink-600">{l.category ? categoryLabel(l.category) : tr("Business")}</p>
            <p className="text-sm text-ink-400">{[l.address, area(l)].filter(Boolean).join(", ")}</p>
          </div>
        </div>
        <div className="flex flex-wrap gap-2">
          {contacts.map((c) => (
            <a
              key={c.label}
              href={c.href}
              target={c.href.startsWith("http") ? "_blank" : undefined}
              rel="noreferrer"
              className="inline-flex items-center gap-1.5 rounded-full bg-white px-3.5 h-9 text-sm font-medium text-ink-800 hover:bg-ink-900 hover:text-white focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500"
            >
              <c.icon className="w-4 h-4" />
              {c.label}
            </a>
          ))}
        </div>
      </header>

      <div className="px-6 sm:px-7 pb-6 sm:pb-7 space-y-6">
        <section className="space-y-2.5" aria-label={tr("Next step")}>
          <p className="text-sm text-ink-500">
            {l.status === "paid"
              ? tr("This business pays for Promofy. Nothing left to do here.")
              : l.status === "not_interested"
                ? tr("They said no. Reopen only if they come back to you.")
                : tr("Recommended channel: {c}", { c: tr(CHANNEL_LABEL[l.channel]).toLowerCase() })}
          </p>
          {next.map((n, i) => (
            <button
              key={n.to}
              type="button"
              onClick={() => onMove(l, n.to)}
              className={cn("w-full justify-center !py-3", i === 0 ? "btn-primary" : "btn-secondary")}
            >
              {tr(n.label)}
            </button>
          ))}
          {l.status !== "not_interested" && l.status !== "paid" && (
            <button
              type="button"
              onClick={() => onMove(l, "not_interested")}
              className="w-full text-center text-sm text-ink-500 hover:text-ink-900 py-1.5"
            >
              {tr("They're not interested")}
            </button>
          )}
        </section>

        {/* The route as stops: tap any stop to set the stage by hand. */}
        <section aria-label={tr("Stage")}>
          <ol className="flex items-start">
            {ROUTE.map((k, i) => {
              const reached = onRoute >= i;
              const here = l.status === k;
              return (
                <li key={k} className="flex-1 flex flex-col items-center relative">
                  {i > 0 && (
                    <span
                      className="absolute top-[9px] right-1/2 w-full h-[3px] -z-0"
                      style={{ background: reached ? STAGE_FILL[k].bg : "#eceef2" }}
                    />
                  )}
                  <button
                    type="button"
                    onClick={() => !here && onMove(l, k)}
                    aria-label={tr(STAGE_LABEL[k])}
                    aria-current={here ? "step" : undefined}
                    className={cn(
                      "relative z-10 rounded-full border-[3px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary-500 focus-visible:ring-offset-2",
                      here ? "w-[22px] h-[22px] -mt-[2px]" : "w-[18px] h-[18px]"
                    )}
                    style={{
                      background: reached ? STAGE_FILL[k].bg : "#ffffff",
                      borderColor: here ? "#111215" : reached ? STAGE_FILL[k].bg : "#d9dde5",
                    }}
                  />
                  <span
                    className={cn(
                      "mt-2 text-[10px] leading-tight text-center px-0.5",
                      here ? "text-ink-900 font-semibold" : "text-ink-400 hidden sm:block"
                    )}
                  >
                    {tr(STAGE_LABEL[k])}
                  </span>
                </li>
              );
            })}
          </ol>
        </section>

        <section className="space-y-2">
          <label htmlFor={`notes-${l.id}`} className="text-sm font-semibold">
            {tr("Notes")}
          </label>
          <textarea
            id={`notes-${l.id}`}
            className="input !rounded-2xl min-h-[96px] text-sm leading-relaxed"
            value={notes}
            maxLength={4000}
            placeholder={tr("What they said, when to call back…")}
            onChange={(e) => setNotes(e.target.value)}
            onBlur={() => notes !== (l.notes ?? "") && onNotes(l, notes)}
          />
        </section>

        <div className="flex justify-end">
          <button type="button" onClick={() => onRemove(l)} className="inline-flex items-center gap-1.5 text-xs text-ink-400 hover:text-red-600">
            <Trash2 className="w-3.5 h-3.5" />
            {tr("Remove from prospects")}
          </button>
        </div>
      </div>
    </article>
  );
}

"use client";

import { tr } from "@/lib/i18n";
import { useEffect, useState } from "react";
import toast from "react-hot-toast";
import { Check, Flag, LifeBuoy, Mail, PauseCircle, RotateCcw, X } from "lucide-react";
import { adminApi, type AdminReport, type AdminTicket } from "@/lib/admin";
import { CustomerAvatar, EmptyState, PageHeader, Segmented } from "@/components/ui";
import { Badge, ErrorNote, FilterTabs, Pager, useAdminList, whenTime } from "@/components/admin/AdminKit";
import { cn } from "@/lib/utils";

const TOPICS: Record<string, string> = {
  cuenta: "Account",
  cupon: "Coupon",
  negocio: "Business",
  pago: "Payments",
  privacidad: "Privacy & data",
  error: "Something isn't working",
  otro: "Other",
};

const REASONS: Record<string, string> = {
  enganosa: "Misleading or false",
  ofensiva: "Offensive",
  ilegal: "Illegal or dangerous",
  spam: "Spam",
  otro: "Other",
};

function Tickets() {
  const list = useAdminList<AdminTicket>((_s, f, p) => adminApi.tickets(f, p), "open");
  const [notes, setNotes] = useState<Record<string, string>>({});
  const [busy, setBusy] = useState<string | null>(null);

  async function set(t: AdminTicket, status: string) {
    setBusy(t.id);
    try {
      await adminApi.setTicket(t.id, status, notes[t.id]?.trim() || undefined);
      toast.success(status === "closed" ? tr("Marked as answered") : tr("Opened again"));
      await list.reload();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  return (
    <div className="space-y-4">
      <FilterTabs
        value={list.filter}
        onChange={list.setFilter}
        options={[
          { value: "open", label: tr("Open") },
          { value: "closed", label: tr("Answered") },
          { value: "", label: tr("All") },
        ]}
      />
      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : list.loading && !list.rows.length ? (
        <div className="space-y-3">{[0, 1, 2].map((i) => <div key={i} className="skeleton h-32" />)}</div>
      ) : !list.rows.length ? (
        <div className="card">
          <EmptyState icon={LifeBuoy} title="No messages here" text="Messages people send from Ayuda y soporte in the app show up here." />
        </div>
      ) : (
        <div className="grid gap-3">
          {list.rows.map((t) => {
            const reply = t.email || t.user_email;
            return (
              <div key={t.id} className={cn("card p-5", busy === t.id && "opacity-50")}>
                <div className="flex flex-wrap items-start gap-3">
                  <CustomerAvatar name={t.user_name || reply} size={40} />
                  <div className="flex-1 min-w-[200px]">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="font-semibold">{t.user_name || reply || tr("Deleted account")}</span>
                      <Badge tone="blue">{tr(TOPICS[t.topic] ?? t.topic)}</Badge>
                      {t.user_role === "business_owner" && <Badge tone="dark">{tr("Business")}</Badge>}
                      {t.status === "open" ? <Badge tone="amber">{tr("Open")}</Badge> : <Badge tone="green">{tr("Answered")}</Badge>}
                    </div>
                    <div className="text-xs text-ink-400 mt-0.5">
                      {reply} · {whenTime(t.created_at)}
                      {t.platform && ` · ${t.platform}`}
                      {t.app_version && ` ${t.app_version}`}
                    </div>
                  </div>
                </div>
                <p className="mt-4 text-sm whitespace-pre-wrap text-ink-800 bg-ink-50 rounded-2xl p-4">{t.message}</p>
                <div className="mt-3 flex flex-col sm:flex-row gap-2">
                  <input
                    className="input !py-2 flex-1"
                    placeholder={tr("Private note (what you did)…")}
                    defaultValue={t.admin_note ?? ""}
                    onChange={(e) => setNotes((n) => ({ ...n, [t.id]: e.target.value }))}
                  />
                  {reply && (
                    <a
                      className="btn-secondary !py-2 text-xs"
                      href={`mailto:${reply}?subject=${encodeURIComponent("Promofy · " + tr(TOPICS[t.topic] ?? "Support"))}&body=${encodeURIComponent(
                        "\n\n---\n" + t.message
                      )}`}
                    >
                      <Mail className="w-3.5 h-3.5" /> {tr("Reply by email")}
                    </a>
                  )}
                  {t.status === "open" ? (
                    <button className="btn-primary !py-2 text-xs" disabled={busy === t.id} onClick={() => set(t, "closed")}>
                      <Check className="w-3.5 h-3.5" /> {tr("Mark answered")}
                    </button>
                  ) : (
                    <button className="btn-secondary !py-2 text-xs" disabled={busy === t.id} onClick={() => set(t, "open")}>
                      <RotateCcw className="w-3.5 h-3.5" /> {tr("Open again")}
                    </button>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}
      <Pager page={list.page} total={list.total} onPage={list.setPage} />
    </div>
  );
}

function Reports() {
  const list = useAdminList<AdminReport>((_s, f, p) => adminApi.reports(f, p), "open");
  const [busy, setBusy] = useState<string | null>(null);

  async function set(r: AdminReport, status: string, pause = false) {
    if (pause && !confirm(tr("Pause “{title}” and close its reports?", { title: r.promotion_title ?? "" }))) return;
    setBusy(r.id);
    try {
      await adminApi.setReport(r.id, status, pause);
      toast.success(pause ? tr("Promotion paused") : status === "dismissed" ? tr("Report dismissed") : tr("Report updated"));
      await list.reload();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  return (
    <div className="space-y-4">
      <FilterTabs
        value={list.filter}
        onChange={list.setFilter}
        options={[
          { value: "open", label: tr("Open") },
          { value: "resolved", label: tr("Resolved") },
          { value: "dismissed", label: tr("Dismissed") },
          { value: "", label: tr("All") },
        ]}
      />
      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : list.loading && !list.rows.length ? (
        <div className="space-y-3">{[0, 1].map((i) => <div key={i} className="skeleton h-28" />)}</div>
      ) : !list.rows.length ? (
        <div className="card">
          <EmptyState icon={Flag} title="No reports" text="When a customer reports a promotion from the app, it shows up here." />
        </div>
      ) : (
        <div className="grid gap-3">
          {list.rows.map((r) => (
            <div key={r.id} className={cn("card p-5 flex flex-col md:flex-row gap-4", busy === r.id && "opacity-50")}>
              {r.promotion_image ? (
                // eslint-disable-next-line @next/next/no-img-element
                <img src={r.promotion_image} alt="" className="w-full md:w-28 h-28 rounded-2xl object-cover" />
              ) : (
                <span className="w-full md:w-28 h-28 rounded-2xl bg-tint-peach" />
              )}
              <div className="flex-1 min-w-0">
                <div className="flex flex-wrap items-center gap-2">
                  <Badge tone="red">
                    <Flag className="w-3 h-3" /> {tr(REASONS[r.reason] ?? r.reason)}
                  </Badge>
                  {r.promotion_status && <Badge tone={r.promotion_status === "active" ? "green" : "gray"}>{r.promotion_status}</Badge>}
                  <span className="text-xs text-ink-400">{whenTime(r.created_at)}</span>
                </div>
                <div className="font-semibold mt-2">{r.promotion_title ?? tr("Business profile")}</div>
                <div className="text-sm text-ink-500">{r.business_name}</div>
                {r.details && <p className="text-sm mt-2 bg-ink-50 rounded-2xl p-3 whitespace-pre-wrap">{r.details}</p>}
                <div className="text-xs text-ink-400 mt-2">
                  {tr("Reported by {who}", { who: r.reporter_name || r.reporter_email || "—" })}
                </div>
              </div>
              {r.status === "open" ? (
                <div className="flex md:flex-col gap-2 md:w-44">
                  {r.promotion_id && (
                    <button className="btn-primary !py-2 text-xs" disabled={busy === r.id} onClick={() => set(r, "resolved", true)}>
                      <PauseCircle className="w-3.5 h-3.5" /> {tr("Pause promotion")}
                    </button>
                  )}
                  <button className="btn-secondary !py-2 text-xs" disabled={busy === r.id} onClick={() => set(r, "resolved")}>
                    <Check className="w-3.5 h-3.5" /> {tr("Resolved")}
                  </button>
                  <button className="btn-ghost !py-2 text-xs" disabled={busy === r.id} onClick={() => set(r, "dismissed")}>
                    <X className="w-3.5 h-3.5" /> {tr("Dismiss")}
                  </button>
                </div>
              ) : (
                <button className="btn-secondary !py-2 text-xs self-start" disabled={busy === r.id} onClick={() => set(r, "open")}>
                  <RotateCcw className="w-3.5 h-3.5" /> {tr("Open again")}
                </button>
              )}
            </div>
          ))}
        </div>
      )}
      <Pager page={list.page} total={list.total} onPage={list.setPage} />
    </div>
  );
}

export default function AdminSupportPage() {
  const [tab, setTab] = useState<"tickets" | "reports">("tickets");
  useEffect(() => {
    if (new URLSearchParams(window.location.search).get("tab") === "reports") setTab("reports");
  }, []);

  return (
    <div className="space-y-5">
      <PageHeader
        title={tr("Support & reports")}
        subtitle={tr("Messages from Ayuda y soporte in the app, and promotions customers reported.")}
        actions={
          <Segmented
            value={tab}
            onChange={setTab}
            options={[
              { value: "tickets", label: "Support" },
              { value: "reports", label: "Reports" },
            ]}
          />
        }
      />
      {tab === "tickets" ? <Tickets /> : <Reports />}
    </div>
  );
}

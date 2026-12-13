"use client";

import { tr } from "@/lib/i18n";
import { useCallback, useEffect, useMemo, useState } from "react";
import toast from "react-hot-toast";
import {
  ArrowLeft,
  Check,
  Copy,
  ExternalLink,
  FileCheck2,
  FileSignature,
  FileX2,
  Mail,
  MapPin,
  MessageSquareWarning,
  RotateCw,
  Send,
  XCircle,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { categoryLabel } from "@/lib/categories";
import {
  CFDI_USES,
  DOCS,
  DOCS_BUCKET,
  STATUS_INFO,
  regimeLabel,
  type BusinessApplication,
  type OnboardingStatus,
} from "@/lib/application";
import { EmptyState, PageHeader, Spinner } from "@/components/ui";
import { Badge, ErrorNote, FilterTabs, when, whenTime } from "@/components/admin/AdminKit";
import { cn } from "@/lib/utils";

type Row = BusinessApplication & {
  name: string;
  category: string;
  logo_url: string | null;
  phone: string | null;
  email: string | null;
  address: string | null;
  city: string | null;
  state: string | null;
  description: string | null;
  lat: number | null;
  lng: number | null;
  status: OnboardingStatus;
  created_at: string;
  owner_name: string | null;
  owner_email: string | null;
  owner_businesses: number;
};

type EmailResult =
  | { sent: true; to: string }
  | { sent: false; reason: string; to?: string; subject?: string; text?: string; error?: string };

const ADMIN_LABEL: Record<OnboardingStatus, string> = {
  draft: "Not sent yet",
  pending: "Waiting for review",
  changes: "Changes requested",
  rejected: "Rejected",
  approved: "Approved, contract not accepted",
  live: "Live on the app",
};

const FILTERS: { value: string; label: string }[] = [
  { value: "pending", label: "To review" },
  { value: "changes", label: "Changes requested" },
  { value: "approved", label: "Awaiting contract" },
  { value: "live", label: "Now live" },
  { value: "rejected", label: "Turned down" },
  { value: "draft", label: "Not sent yet" },
  { value: "", label: "All" },
];

async function post(body: { businessId: string; decision: string; note?: string }) {
  const {
    data: { session },
  } = await supabase.auth.getSession();
  const res = await fetch("/api/admin/applications", {
    method: "POST",
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${session?.access_token ?? ""}` },
    body: JSON.stringify(body),
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(json.error || tr("Could not save"));
  return json as { ok: true; status: OnboardingStatus; email: EmailResult };
}

export default function AdminApplicationsPage() {
  const [filter, setFilter] = useState("pending");
  const [rows, setRows] = useState<Row[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selected, setSelected] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    const { data, error } = await supabase.rpc("admin_applications", { p_status: filter || null });
    if (error) {
      setError(
        /admin_applications/.test(error.message)
          ? tr("The applications table isn't in the database yet. Run supabase/apply_pending.sql in the Supabase SQL editor.")
          : error.message
      );
      setRows([]);
    } else {
      setError(null);
      setRows((data as Row[]) ?? []);
    }
    setLoading(false);
  }, [filter]);

  useEffect(() => {
    load();
  }, [load]);

  const current = useMemo(() => rows.find((r) => r.business_id === selected) ?? null, [rows, selected]);

  return (
    <div className="space-y-5">
      <PageHeader
        title={tr("Business applications")}
        subtitle={tr("New businesses send their details and documents here. Approve them, ask for changes or reject them: the business gets an email either way.")}
        actions={
          <button className="btn-secondary !py-2" onClick={load} disabled={loading}>
            <RotateCw className={cn("w-4 h-4", loading && "animate-spin")} /> {tr("Refresh")}
          </button>
        }
      />

      <FilterTabs
        value={filter}
        onChange={(v) => {
          setFilter(v);
          setSelected(null);
        }}
        options={FILTERS.map((f) => ({ value: f.value, label: tr(f.label) }))}
      />

      {error ? (
        <ErrorNote error={error} onRetry={load} />
      ) : (
        <div className="grid lg:grid-cols-[minmax(280px,380px)_1fr] gap-5 items-start">
          <div className={cn("card p-2 space-y-1", current && "hidden lg:block")}>
            {loading && !rows.length ? (
              <div className="py-12 flex justify-center">
                <Spinner className="w-5 h-5" />
              </div>
            ) : !rows.length ? (
              <EmptyState icon={FileSignature} title="No applications here" text="When a business sends its application it shows up in this list." />
            ) : (
              rows.map((r) => (
                <button
                  key={r.business_id}
                  onClick={() => setSelected(r.business_id)}
                  className={cn(
                    "w-full text-left rounded-2xl px-3 py-3 flex items-center gap-3 transition-colors",
                    r.business_id === selected ? "bg-tint-peach" : "hover:bg-ink-50"
                  )}
                >
                  <Logo url={r.logo_url} name={r.name} />
                  <span className="min-w-0 flex-1">
                    <span className="block font-semibold text-sm text-ink-900 truncate">{r.name}</span>
                    <span className="block text-xs text-ink-400 truncate">
                      {r.legal_name || r.owner_name || r.owner_email || "—"}
                      {r.rfc ? ` · ${r.rfc}` : ""}
                    </span>
                    <span className="block text-[11px] text-ink-400 mt-0.5">
                      {r.submitted_at ? `${tr("Sent on")} ${whenTime(r.submitted_at)}` : `${tr("Started on")} ${when(r.created_at)}`}
                    </span>
                  </span>
                  <Badge tone={STATUS_INFO[r.status]?.tone ?? "gray"}>{tr(ADMIN_LABEL[r.status] ?? r.status)}</Badge>
                </button>
              ))
            )}
          </div>

          {current ? (
            <Detail
              key={current.business_id}
              row={current}
              onBack={() => setSelected(null)}
              onChanged={async (status) => {
                // Follow the application to its new tab so it stays open.
                if (filter && filter !== status) setFilter(status);
                else await load();
              }}
            />
          ) : (
            <div className="card hidden lg:block">
              <EmptyState icon={FileCheck2} title="Pick an application" text="Its details, documents and the review buttons show up here." />
            </div>
          )}
        </div>
      )}
    </div>
  );
}

function Logo({ url, name }: { url: string | null; name: string }) {
  return url ? (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={url} alt="" className="w-10 h-10 rounded-full object-cover bg-ink-100 shrink-0" />
  ) : (
    <span className="w-10 h-10 rounded-full bg-ink-900 text-white flex items-center justify-center font-bold text-sm shrink-0">
      {(name || "?").slice(0, 1).toUpperCase()}
    </span>
  );
}

function Detail({ row, onBack, onChanged }: { row: Row; onBack: () => void; onChanged: (status: OnboardingStatus) => Promise<void> }) {
  const [mode, setMode] = useState<"changes" | "reject" | null>(null);
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState<string | null>(null);
  const [mail, setMail] = useState<EmailResult | null>(null);

  const canReview = row.status !== "live" && row.status !== "draft";

  async function decide(decision: "approve" | "changes" | "reject" | "resend") {
    if (decision === "approve" && !confirm(tr("Approve this business? It gets an email to accept the contract and go live."))) return;
    if ((decision === "changes" || decision === "reject") && !note.trim()) {
      toast.error(tr("Write a message for the business first."));
      return;
    }
    setBusy(decision);
    setMail(null);
    try {
      const res = await post({ businessId: row.business_id, decision, note: decision === "changes" || decision === "reject" ? note.trim() : undefined });
      if (decision !== "resend") {
        toast.success(
          decision === "approve" ? tr("Application approved") : decision === "changes" ? tr("Changes requested") : tr("Application rejected")
        );
      }
      if (res.email.sent) toast.success(`${tr("Email sent to")} ${res.email.to}`);
      else setMail(res.email);
      setMode(null);
      setNote("");
      await onChanged(res.status);
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  async function openDoc(path: string) {
    // Open the tab first so the browser doesn't block it as a pop-up.
    const w = window.open("", "_blank");
    const { data, error } = await supabase.storage.from(DOCS_BUCKET).createSignedUrl(path, 300);
    if (error || !data?.signedUrl) {
      w?.close();
      toast.error(error?.message ?? tr("Could not open the file"));
      return;
    }
    if (w) w.location.href = data.signedUrl;
    else window.location.href = data.signedUrl;
  }

  const cfdi = CFDI_USES.find((c) => c.code === row.cfdi_use);
  const map = row.lat != null && row.lng != null ? `https://www.google.com/maps?q=${row.lat},${row.lng}` : null;

  return (
    <div className="space-y-4">
      <div className="card p-5">
        <button onClick={onBack} className="lg:hidden text-sm text-ink-500 flex items-center gap-1 mb-3">
          <ArrowLeft className="w-4 h-4" /> {tr("All applications")}
        </button>
        <div className="flex items-start gap-4">
          <Logo url={row.logo_url} name={row.name} />
          <div className="min-w-0 flex-1">
            <div className="flex items-center gap-2 flex-wrap">
              <h2 className="card-title text-lg">{row.name}</h2>
              <Badge tone={STATUS_INFO[row.status]?.tone ?? "gray"}>{tr(ADMIN_LABEL[row.status] ?? row.status)}</Badge>
            </div>
            <p className="text-sm text-ink-500 mt-0.5">
              {tr(categoryLabel(row.category))}
              {row.city ? ` · ${row.city}${row.state ? `, ${row.state}` : ""}` : ""}
            </p>
            <p className="text-xs text-ink-400 mt-1">
              {tr("Owner")}: {row.owner_name || "—"} · {row.owner_email || "—"}
              {row.owner_businesses > 1 ? ` · ${row.owner_businesses} ${tr("stores")}` : ""}
            </p>
          </div>
        </div>

        <div className="grid sm:grid-cols-3 gap-3 mt-4 text-xs">
          <Stamp label={tr("Sent on")} value={whenTime(row.submitted_at)} />
          <Stamp label={tr("Reviewed")} value={whenTime(row.reviewed_at)} />
          <Stamp label={tr("Contract accepted")} value={whenTime(row.contract_accepted_at)} />
        </div>

        {row.review_note && (
          <div className="mt-4 rounded-2xl bg-amber-50 text-amber-700 text-sm p-3">
            <span className="font-semibold">{tr("Last message to the business")}:</span> {row.review_note}
          </div>
        )}
      </div>

      {canReview && (
        <div className="card p-5">
          <h3 className="font-semibold text-ink-900">{tr("Decision")}</h3>
          <p className="text-xs text-ink-400 mt-0.5">
            {row.status === "pending"
              ? tr("Check the fiscal data against the tax certificate and the ID before approving.")
              : tr("You already answered this application. You can change the decision or send the email again.")}
          </p>
          <div className="flex flex-wrap gap-2 mt-4">
            {row.status !== "approved" && (
              <button className="btn-primary" onClick={() => decide("approve")} disabled={!!busy}>
                {busy === "approve" ? <Spinner className="w-4 h-4" /> : <Check className="w-4 h-4" />} {tr("Approve")}
              </button>
            )}
            <button
              className={cn("btn-secondary", mode === "changes" && "!bg-amber-50")}
              onClick={() => setMode(mode === "changes" ? null : "changes")}
              disabled={!!busy}
            >
              <MessageSquareWarning className="w-4 h-4" /> {tr("Ask for changes")}
            </button>
            {row.status !== "rejected" && (
              <button
                className={cn("btn-secondary", mode === "reject" && "!bg-red-50 !text-red-600")}
                onClick={() => setMode(mode === "reject" ? null : "reject")}
                disabled={!!busy}
              >
                <XCircle className="w-4 h-4" /> {tr("Reject")}
              </button>
            )}
            {row.status !== "pending" && (
              <button className="btn-ghost" onClick={() => decide("resend")} disabled={!!busy}>
                {busy === "resend" ? <Spinner className="w-4 h-4" /> : <Mail className="w-4 h-4" />} {tr("Send the email again")}
              </button>
            )}
          </div>

          {mode && (
            <div className="mt-4 space-y-2">
              <label className="label">
                {mode === "changes" ? tr("What should the business fix?") : tr("Why isn't it approved?")}
              </label>
              <textarea
                className="input min-h-[96px]"
                value={note}
                maxLength={2000}
                onChange={(e) => setNote(e.target.value)}
                placeholder={
                  mode === "changes"
                    ? tr("E.g. The tax certificate is older than 3 months. Please upload a new one.")
                    : tr("E.g. We couldn't verify the business with the documents sent.")
                }
              />
              <p className="text-xs text-ink-400">{tr("The business sees this message in its dashboard and in the email.")}</p>
              <button className={mode === "reject" ? "btn-secondary !text-red-600" : "btn-primary"} onClick={() => decide(mode)} disabled={!!busy}>
                {busy === mode ? <Spinner className="w-4 h-4" /> : <Send className="w-4 h-4" />}{" "}
                {mode === "changes" ? tr("Send request for changes") : tr("Reject and notify")}
              </button>
            </div>
          )}

          {mail && !mail.sent && <EmailFallback mail={mail} />}
        </div>
      )}

      {row.status === "draft" && (
        <div className="card p-5 text-sm text-ink-500">
          {tr("This business hasn't sent its application yet. You can review it once it does.")}
        </div>
      )}

      <Section title={tr("Business")}>
        <Field label={tr("Address")} value={[row.address, row.city, row.state].filter(Boolean).join(", ")}>
          {map && (
            <a href={map} target="_blank" rel="noreferrer" className="text-primary-600 inline-flex items-center gap-1 text-xs mt-0.5">
              <MapPin className="w-3 h-3" /> {tr("See on the map")}
            </a>
          )}
        </Field>
        <Field label={tr("Phone")} value={row.phone} />
        <Field label={tr("Email")} value={row.email} />
        <Field label={tr("Website")} value={row.website} link={row.website ? (/^https?:/i.test(row.website) ? row.website : `https://${row.website}`) : null} />
        <Field
          label="Instagram"
          value={row.instagram}
          link={row.instagram ? `https://instagram.com/${row.instagram.replace(/^@/, "").replace(/^https?:\/\/(www\.)?instagram\.com\//i, "")}` : null}
        />
        <Field label={tr("Branches")} value={row.branches != null ? String(row.branches) : null} />
        <Field label={tr("Years open")} value={row.years_open != null ? String(row.years_open) : null} />
        <Field label={tr("Description")} value={row.description} wide />
      </Section>

      <Section title={tr("Fiscal information")}>
        <Field label={tr("Type of taxpayer")} value={row.person_type === "moral" ? tr("Company (persona moral)") : row.person_type === "fisica" ? tr("Individual (persona física)") : null} />
        <Field label={tr("Legal name")} value={row.legal_name} />
        <Field label="RFC" value={row.rfc} mono />
        <Field label={tr("Tax regime")} value={row.tax_regime ? regimeLabel(row.tax_regime) : null} />
        <Field label={tr("Fiscal postcode")} value={row.fiscal_zip} mono />
        <Field label={tr("CFDI use")} value={cfdi ? `${cfdi.code} · ${cfdi.label}` : row.cfdi_use} />
        <Field label={tr("Fiscal address")} value={row.fiscal_address} wide />
        <Field label={tr("Billing email")} value={row.billing_email} />
      </Section>

      <Section title={tr("Owner or legal representative")}>
        <Field label={tr("Name")} value={row.rep_name} />
        <Field label={tr("Position")} value={row.rep_position} />
        <Field label={tr("Phone")} value={row.rep_phone} />
        <Field label={tr("Email")} value={row.rep_email} />
      </Section>

      <Section title={tr("Documents")}>
        <div className="sm:col-span-2 space-y-2">
          {DOCS.map((d) => {
            const path = row[d.column];
            const needed = d.required(row.person_type);
            if (!path && !needed) return null;
            return (
              <div key={d.key} className="flex items-center gap-3 rounded-2xl bg-ink-50 px-3 py-2.5">
                {path ? <FileCheck2 className="w-4 h-4 text-emerald-600 shrink-0" /> : <FileX2 className="w-4 h-4 text-red-500 shrink-0" />}
                <span className="flex-1 min-w-0 text-sm">
                  {tr(d.label)}
                  {!path && <span className="block text-xs text-red-500">{tr("Missing")}</span>}
                </span>
                {path && (
                  <button className="btn-secondary !py-1.5 !px-3 text-xs" onClick={() => openDoc(path)}>
                    <ExternalLink className="w-3.5 h-3.5" /> {tr("Open file")}
                  </button>
                )}
              </div>
            );
          })}
          <p className="text-xs text-ink-400">
            {row.data_true ? tr("The business declared that the information is true.") : tr("The business hasn't declared that the information is true.")}
          </p>
        </div>
      </Section>

      {(row.contract_accepted_at || row.status === "approved") && (
        <Section title={tr("Contract")}>
          <Field label={tr("Version")} value={row.contract_version} />
          <Field label={tr("Signed by")} value={row.contract_signer} />
          <Field label={tr("Accepted")} value={row.contract_accepted_at ? whenTime(row.contract_accepted_at) : tr("Not yet")} />
          <Field label={tr("Approved on")} value={whenTime(row.approved_at)} />
        </Section>
      )}
    </div>
  );
}

function EmailFallback({ mail }: { mail: Extract<EmailResult, { sent: false }> }) {
  const why =
    mail.reason === "not_configured"
      ? tr("Email isn't set up on the server yet (RESEND_API_KEY), so nothing was sent. Send it from your own email:")
      : mail.reason === "no_email"
        ? tr("This business has no email address, so nothing was sent.")
        : mail.reason === "nothing_to_send"
          ? tr("There is no email for this status.")
          : `${tr("The email could not be sent")}${mail.error ? ` (${mail.error})` : ""}. ${tr("Send it from your own email:")}`;
  const canSend = !!(mail.to && mail.subject && mail.text);
  return (
    <div className="mt-4 rounded-2xl bg-ink-50 p-4 text-sm space-y-3">
      <p className="text-ink-700">{why}</p>
      {canSend && (
        <>
          <div className="text-xs text-ink-500">
            <div>
              <span className="font-semibold">{tr("To")}:</span> {mail.to}
            </div>
            <div>
              <span className="font-semibold">{tr("Subject")}:</span> {mail.subject}
            </div>
          </div>
          <div className="flex flex-wrap gap-2">
            <a
              className="btn-primary !py-2"
              href={`mailto:${encodeURIComponent(mail.to!)}?subject=${encodeURIComponent(mail.subject!)}&body=${encodeURIComponent(mail.text!)}`}
            >
              <Mail className="w-4 h-4" /> {tr("Open in my email app")}
            </a>
            <button
              className="btn-secondary !py-2"
              onClick={async () => {
                await navigator.clipboard.writeText(`${mail.subject}\n\n${mail.text}`);
                toast.success(tr("Copied"));
              }}
            >
              <Copy className="w-4 h-4" /> {tr("Copy the text")}
            </button>
          </div>
        </>
      )}
    </div>
  );
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="card p-5">
      <h3 className="font-semibold text-ink-900 mb-3">{title}</h3>
      <div className="grid sm:grid-cols-2 gap-x-6 gap-y-3">{children}</div>
    </div>
  );
}

function Field({
  label,
  value,
  link,
  mono,
  wide,
  children,
}: {
  label: string;
  value?: string | null;
  link?: string | null;
  mono?: boolean;
  wide?: boolean;
  children?: React.ReactNode;
}) {
  return (
    <div className={cn("min-w-0", wide && "sm:col-span-2")}>
      <div className="text-[11px] font-semibold text-ink-400">{label}</div>
      <div className={cn("text-sm text-ink-900 break-words whitespace-pre-line", mono && "font-mono tracking-wide", !value && "text-ink-300")}>
        {value ? (
          link ? (
            <a href={link} target="_blank" rel="noreferrer" className="text-primary-600 hover:underline">
              {value}
            </a>
          ) : (
            value
          )
        ) : (
          "—"
        )}
      </div>
      {children}
    </div>
  );
}

function Stamp({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-2xl bg-ink-50 px-3 py-2">
      <div className="text-ink-400">{label}</div>
      <div className="font-semibold text-ink-900">{value}</div>
    </div>
  );
}

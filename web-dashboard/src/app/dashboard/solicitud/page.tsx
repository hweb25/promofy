"use client";

import { tr } from "@/lib/i18n";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import toast from "react-hot-toast";
import {
  AlertCircle, ArrowRight, BadgeCheck, Building2, Check, CheckCircle2, Clock, Copy, Download, Eye, FileCheck2,
  FileText, Loader2, PenLine, Send, ShieldCheck, Store, Upload, UserRound, XCircle,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { PageHeader, PageSkeleton } from "@/components/ui";
import { cn } from "@/lib/utils";
import { categoryLabel } from "@/lib/categories";
import { parseLocation } from "@/components/LocationPicker";
import { SUPPORT_EMAIL } from "@/lib/legal";
import {
  CFDI_USES, CONTRACT_VERSION, DOCS, DOCS_BUCKET, EDITABLE_FIELDS, MISSING_LABELS, TAX_REGIMES,
  normalizeRfc, regimeLabel, rfcProblem, statusOf,
  type BusinessApplication, type DocKey, type OnboardingStatus,
} from "@/lib/application";

type App = Partial<BusinessApplication>;
const MAX_MB = 10;
const ACCEPT = "application/pdf,image/jpeg,image/png,image/webp,image/heic,image/heif";

const STEPS: { key: string; label: string }[] = [
  { key: "form", label: "Application" },
  { key: "review", label: "Review" },
  { key: "contract", label: "Contract" },
  { key: "live", label: "Live" },
];
const stepIndex = (s: OnboardingStatus) =>
  s === "draft" || s === "changes" ? 0 : s === "pending" || s === "rejected" ? 1 : s === "approved" ? 2 : 3;

function Tracker({ status }: { status: OnboardingStatus }) {
  const at = stepIndex(status);
  return (
    <ol className="card p-4 sm:p-5 grid grid-cols-4 gap-2">
      {STEPS.map((s, i) => {
        const done = i < at || status === "live";
        const now = i === at && status !== "live";
        return (
          <li key={s.key} className="flex flex-col sm:flex-row items-center sm:items-center gap-2 text-center sm:text-left">
            <span
              className={cn(
                "w-8 h-8 rounded-full flex items-center justify-center text-xs font-bold shrink-0",
                done ? "bg-primary-500 text-white" : now ? "bg-ink-900 text-white" : "bg-ink-100 text-ink-400",
              )}
            >
              {done ? <Check className="w-4 h-4" /> : i + 1}
            </span>
            <span className={cn("text-xs sm:text-sm font-semibold", now || done ? "text-ink-900" : "text-ink-400")}>{tr(s.label)}</span>
          </li>
        );
      })}
    </ol>
  );
}

function Field({
  label, hint, error, missing, children, className,
}: {
  label: string; hint?: string; error?: string | null; missing?: boolean; children: React.ReactNode; className?: string;
}) {
  return (
    <label className={cn("block", className)}>
      <span className="label">{label}</span>
      <div className={cn("rounded-2xl", missing && "ring-2 ring-red-400 ring-offset-2")}>{children}</div>
      {error ? (
        <span className="block text-xs text-red-600 mt-1.5">{error}</span>
      ) : hint ? (
        <span className="block text-xs text-ink-400 mt-1.5">{hint}</span>
      ) : null}
    </label>
  );
}

function Section({ icon: Icon, title, subtitle, children, right }: {
  icon: typeof Store; title: string; subtitle?: string; children: React.ReactNode; right?: React.ReactNode;
}) {
  return (
    <section className="card p-5 sm:p-6">
      <div className="flex items-start gap-3 mb-5">
        <div className="w-11 h-11 bg-ink-900 rounded-2xl flex items-center justify-center shrink-0">
          <Icon className="w-5 h-5 text-white" strokeWidth={1.9} />
        </div>
        <div className="flex-1 min-w-0">
          <h2 className="card-title">{title}</h2>
          {subtitle && <p className="text-xs text-ink-400 mt-0.5">{subtitle}</p>}
        </div>
        {right}
      </div>
      {children}
    </section>
  );
}

export default function ApplicationPage() {
  const { business, user, stores, loading, refresh } = useBusiness();
  const [app, setApp] = useState<App>({});
  const [loaded, setLoaded] = useState(false);
  const [saving, setSaving] = useState<null | "draft" | "send">(null);
  const [uploading, setUploading] = useState<DocKey | null>(null);
  const [missing, setMissing] = useState<string[]>([]);
  const [signer, setSigner] = useState("");
  const [agree, setAgree] = useState(false);
  const [accepting, setAccepting] = useState(false);
  const [pdfBusy, setPdfBusy] = useState(false);
  const [others, setOthers] = useState<App[]>([]);
  const dirty = useRef(false);
  const status = statusOf(business);

  const load = useCallback(async () => {
    if (!business) return;
    const { data } = await supabase.from("business_applications").select("*").eq("business_id", business.id).maybeSingle();
    setApp((data as App) ?? { business_id: business.id, data_true: false, rep_email: user?.email ?? null });
    setLoaded(true);
    dirty.current = false;
    // Fiscal data from the owner's other stores, to copy with one click.
    const ids = stores.filter((s) => s.id !== business.id).map((s) => s.id);
    if (ids.length) {
      const { data: rows } = await supabase
        .from("business_applications")
        .select("business_id, person_type, legal_name, rfc, tax_regime, fiscal_zip, fiscal_address, cfdi_use, billing_email, rep_name, rep_position, rep_phone, rep_email")
        .in("business_id", ids)
        .not("rfc", "is", null);
      setOthers((rows as App[]) ?? []);
    } else setOthers([]);
  }, [business, stores, user?.email]);

  useEffect(() => {
    if (loading) return;
    if (!business) {
      setLoaded(true);
      return;
    }
    setLoaded(false);
    setMissing([]);
    load();
  }, [loading, business, load]);

  const set = <K extends keyof BusinessApplication>(k: K, v: BusinessApplication[K] | null) => {
    dirty.current = true;
    setApp((a) => ({ ...a, [k]: v }));
    setMissing((m) => m.filter((x) => x !== k && !(k === "data_true" && x === "data_true")));
  };

  const editable = status === "draft" || status === "changes";
  const location = parseLocation((business as { location?: unknown } | null)?.location);
  const rfcError = app.rfc ? rfcProblem(app.rfc, app.person_type ?? null) : null;
  const regimes = useMemo(
    () => TAX_REGIMES.filter((r) => !app.person_type || r.for.includes(app.person_type as "fisica" | "moral")),
    [app.person_type],
  );

  async function saveDraft(quiet = false): Promise<boolean> {
    if (!business) return false;
    const row: Record<string, unknown> = { business_id: business.id };
    for (const f of EDITABLE_FIELDS) row[f] = (app as Record<string, unknown>)[f] ?? (f === "data_true" ? false : null);
    for (const f of ["legal_name", "fiscal_address", "billing_email", "rep_name", "rep_position", "rep_phone", "rep_email", "website", "instagram", "fiscal_zip"]) {
      if (typeof row[f] === "string") row[f] = (row[f] as string).trim() || null;
    }
    if (typeof row.rfc === "string") row.rfc = normalizeRfc(row.rfc as string) || null;
    const { data, error } = await supabase.from("business_applications").upsert(row, { onConflict: "business_id" }).select().maybeSingle();
    if (error) {
      toast.error(friendlyDbError(error.message));
      return false;
    }
    if (data) setApp(data as App);
    dirty.current = false;
    if (!quiet) toast.success(tr("Draft saved"));
    return true;
  }

  async function upload(key: DocKey, file: File) {
    if (!business || !user) return;
    const doc = DOCS.find((d) => d.key === key)!;
    if (file.size > MAX_MB * 1024 * 1024) return toast.error(tr("The file is over {n} MB", { n: MAX_MB }));
    if (!ACCEPT.split(",").includes(file.type)) return toast.error(tr("Upload a PDF or a photo (JPG, PNG)"));
    setUploading(key);
    try {
      const ext = (file.name.split(".").pop() || "pdf").toLowerCase().replace(/[^a-z0-9]/g, "").slice(0, 5) || "pdf";
      const path = `${user.id}/${business.id}/${key}-${Date.now()}.${ext}`;
      const { error } = await supabase.storage.from(DOCS_BUCKET).upload(path, file, { contentType: file.type, upsert: false });
      if (error) throw error;
      const old = app[doc.column];
      setApp((a) => ({ ...a, [doc.column]: path }));
      setMissing((m) => m.filter((x) => x !== key));
      // Keep the file linked to the application straight away.
      const row: Record<string, unknown> = { business_id: business.id, [doc.column]: path };
      const { error: e2 } = await supabase.from("business_applications").upsert(row, { onConflict: "business_id" });
      if (e2) throw e2;
      if (old) supabase.storage.from(DOCS_BUCKET).remove([old]).catch(() => {});
      toast.success(tr("Document uploaded"));
    } catch (e) {
      toast.error(friendlyDbError(e instanceof Error ? e.message : String(e)));
    } finally {
      setUploading(null);
    }
  }

  async function view(path: string) {
    const { data, error } = await supabase.storage.from(DOCS_BUCKET).createSignedUrl(path, 300);
    if (error || !data) return toast.error(tr("Could not open the file"));
    window.open(data.signedUrl, "_blank", "noopener");
  }

  async function send() {
    if (!business) return;
    if (rfcError) return toast.error(tr(rfcError));
    setSaving("send");
    try {
      if (!(await saveDraft(true))) return;
      const { data, error } = await supabase.rpc("submit_business_application", { p_business_id: business.id });
      if (error) throw error;
      const res = data as { success: boolean; error?: string; missing?: string[] };
      if (!res.success) {
        setMissing(res.missing ?? []);
        toast.error(res.missing?.length ? tr("Some details are missing. They are marked in red.") : res.error ?? tr("Could not send"));
        window.scrollTo({ top: 0, behavior: "smooth" });
        return;
      }
      toast.success(tr("Application sent! We'll email you when it's reviewed."));
      setMissing([]);
      await refresh();
      window.scrollTo({ top: 0, behavior: "smooth" });
    } catch (e) {
      toast.error(friendlyDbError(e instanceof Error ? e.message : String(e)));
    } finally {
      setSaving(null);
    }
  }

  async function accept() {
    if (!business) return;
    setAccepting(true);
    try {
      const { data, error } = await supabase.rpc("accept_business_contract", {
        p_business_id: business.id,
        p_signer: signer,
        p_version: CONTRACT_VERSION,
      });
      if (error) throw error;
      const res = data as { success: boolean; error?: string };
      if (!res.success) return toast.error(res.error ?? tr("Could not save"));
      toast.success(tr("Contract accepted. Your business is live!"));
      await refresh();
      await load();
    } catch (e) {
      toast.error(friendlyDbError(e instanceof Error ? e.message : String(e)));
    } finally {
      setAccepting(false);
    }
  }

  async function downloadPdf() {
    if (!business) return;
    setPdfBusy(true);
    try {
      const { downloadBusinessGuide } = await import("@/lib/business-guide-pdf");
      await downloadBusinessGuide({
        businessName: business.name,
        address: business.address_line1,
        city: business.city,
        personType: app.person_type,
        legalName: app.legal_name,
        rfc: app.rfc,
        regime: regimeLabel(app.tax_regime),
        fiscalZip: app.fiscal_zip,
        fiscalAddress: app.fiscal_address,
        repName: app.rep_name,
        repPosition: app.rep_position,
        accountEmail: user?.email,
        approvedAt: app.approved_at,
        signer: app.contract_signer,
        acceptedAt: app.contract_accepted_at,
        version: app.contract_version || CONTRACT_VERSION,
        site: window.location.origin,
      });
    } catch (e) {
      toast.error(e instanceof Error ? e.message : tr("Could not create the PDF"));
    } finally {
      setPdfBusy(false);
    }
  }

  function copyFrom(o: App) {
    dirty.current = true;
    setApp((a) => ({
      ...a,
      person_type: o.person_type ?? a.person_type, legal_name: o.legal_name ?? a.legal_name, rfc: o.rfc ?? a.rfc,
      tax_regime: o.tax_regime ?? a.tax_regime, fiscal_zip: o.fiscal_zip ?? a.fiscal_zip,
      fiscal_address: o.fiscal_address ?? a.fiscal_address, cfdi_use: o.cfdi_use ?? a.cfdi_use,
      billing_email: o.billing_email ?? a.billing_email, rep_name: o.rep_name ?? a.rep_name,
      rep_position: o.rep_position ?? a.rep_position, rep_phone: o.rep_phone ?? a.rep_phone, rep_email: o.rep_email ?? a.rep_email,
    }));
    toast.success(tr("Copied. Upload this store's documents and send it."));
  }

  if (loading || !loaded) return <PageSkeleton />;

  if (!business) {
    return (
      <div className="max-w-3xl">
        <PageHeader title={tr("Business application")} subtitle={tr("First create your business: name, category and address.")} />
        <Link href="/dashboard/settings" className="btn-primary w-fit">
          {tr("Set up my business")} <ArrowRight className="w-4 h-4" />
        </Link>
      </div>
    );
  }

  const isMissing = (k: string) => missing.includes(k);
  const docsReady = DOCS.filter((d) => d.required(app.person_type ?? null)).every((d) => !!app[d.column]);
  const subtitle: Record<OnboardingStatus, string> = {
    draft: "Tell us about your business. We review every application so customers only find real businesses.",
    changes: "We need a change before we can approve your application.",
    pending: "Thanks! We're reviewing your application.",
    rejected: "We couldn't approve this application.",
    approved: "Approved! Read and accept the contract to go live.",
    live: "Your business is live on Promofy.",
  };

  return (
    <div className="max-w-5xl space-y-5 pb-10">
      <PageHeader title={tr("Business application")} subtitle={tr(subtitle[status])} />
      <Tracker status={status} />

      {/* ── Status cards ───────────────────────────────────────────── */}
      {status === "changes" && app.review_note && (
        <div className="card p-5 border-l-4 border-amber-400 bg-amber-50/60">
          <div className="flex items-center gap-2 font-semibold text-amber-800">
            <AlertCircle className="w-4 h-4" /> {tr("What we need")}
          </div>
          <p className="text-sm text-ink-700 mt-2 whitespace-pre-line">{app.review_note}</p>
          <p className="text-xs text-ink-400 mt-3">{tr("Fix it below and send the application again.")}</p>
        </div>
      )}

      {status === "pending" && (
        <div className="card p-6 sm:p-7 flex flex-col sm:flex-row gap-5 items-start">
          <span className="w-14 h-14 rounded-2xl bg-amber-100 text-amber-700 flex items-center justify-center shrink-0">
            <Clock className="w-7 h-7" />
          </span>
          <div className="flex-1">
            <h2 className="text-xl font-semibold tracking-tight">{tr("We're reviewing your application")}</h2>
            <p className="text-sm text-ink-500 mt-1.5">
              {tr("We usually answer within 1 to 2 business days. We'll email {email} when it's done.", { email: user?.email ?? "" })}
            </p>
            <div className="mt-4 text-sm font-semibold">{tr("Meanwhile you can:")}</div>
            <div className="flex flex-wrap gap-2 mt-2">
              <Link href="/dashboard/menu" className="btn-secondary !py-2 text-sm">{tr("Upload your menu")}</Link>
              <Link href="/dashboard/promotions?new=1" className="btn-secondary !py-2 text-sm">{tr("Prepare promotions (as drafts)")}</Link>
              <Link href="/dashboard/settings" className="btn-secondary !py-2 text-sm">{tr("Add your logo")}</Link>
            </div>
          </div>
        </div>
      )}

      {status === "rejected" && (
        <div className="card p-6 border-l-4 border-red-400">
          <div className="flex items-center gap-2 font-semibold text-red-700">
            <XCircle className="w-5 h-5" /> {tr("Application not approved")}
          </div>
          {app.review_note && <p className="text-sm text-ink-700 mt-2 whitespace-pre-line">{app.review_note}</p>}
          <p className="text-sm text-ink-500 mt-3">
            {tr("If you think this is a mistake, write to us at")}{" "}
            <a className="text-primary-600 font-semibold" href={`mailto:${SUPPORT_EMAIL}`}>{SUPPORT_EMAIL}</a>.
          </p>
        </div>
      )}

      {status === "approved" && (
        <div className="grid lg:grid-cols-[1fr_360px] gap-5">
          <section className="card p-6 sm:p-7">
            <div className="flex items-center gap-2 text-primary-600 text-xs font-bold uppercase tracking-[0.12em]">
              <BadgeCheck className="w-4 h-4" /> {tr("Approved")}
            </div>
            <h2 className="text-2xl font-semibold tracking-tight mt-2">{tr("Last step: the contract")}</h2>
            <p className="text-sm text-ink-500 mt-2">
              {tr("Download the guide and the contract, read them, and accept below. Your business goes live as soon as you accept.")}
            </p>
            <button onClick={downloadPdf} disabled={pdfBusy} className="btn-secondary mt-5">
              {pdfBusy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Download className="w-4 h-4" />}
              {tr("Download guide and contract (PDF)")}
            </button>
            <ul className="mt-6 space-y-2.5 text-sm text-ink-600">
              {[
                "You honour every valid coupon within its dates, and validate it before charging.",
                "Your promotions are truthful, with prices including taxes.",
                "Customer data you see when validating (name, photo, birthday) is only for validating.",
                "The Local plan is free; paid plans are monthly and can be cancelled any time.",
                "Either side can end the contract; Mexican law and courts of Mexico City apply.",
              ].map((t) => (
                <li key={t} className="flex gap-2.5">
                  <Check className="w-4 h-4 text-primary-500 mt-0.5 shrink-0" />
                  <span>{tr(t)}</span>
                </li>
              ))}
            </ul>
            <p className="text-xs text-ink-400 mt-3">{tr("This is a summary; the PDF has the full contract.")}</p>
          </section>
          <section className="card p-6 h-fit">
            <div className="flex items-center gap-2 font-semibold">
              <PenLine className="w-4 h-4" /> {tr("Accept the contract")}
            </div>
            <p className="text-xs text-ink-400 mt-1">
              {tr("Version {v}, on behalf of {name}", { v: CONTRACT_VERSION, name: app.legal_name || business.name })}
            </p>
            <Field label={tr("Your full name")} className="mt-4">
              <input
                className="input"
                value={signer}
                onChange={(e) => setSigner(e.target.value)}
                placeholder={app.rep_name ?? tr("Name and surnames")}
                autoComplete="name"
              />
            </Field>
            <label className="flex items-start gap-2.5 mt-4 text-sm cursor-pointer">
              <input type="checkbox" checked={agree} onChange={(e) => setAgree(e.target.checked)} className="mt-1 accent-primary-500 w-4 h-4" />
              <span>{tr("I have read the contract and accept it. Typing my name counts as my signature.")}</span>
            </label>
            <button
              onClick={accept}
              disabled={!agree || signer.trim().split(/\s+/).length < 2 || accepting}
              className="btn-primary w-full mt-5 justify-center"
            >
              {accepting ? <Loader2 className="w-4 h-4 animate-spin" /> : <ShieldCheck className="w-4 h-4" />}
              {tr("Accept and go live")}
            </button>
          </section>
        </div>
      )}

      {status === "live" && (
        <div className="card p-6 sm:p-7 flex flex-col sm:flex-row gap-5 items-start">
          <span className="w-14 h-14 rounded-2xl bg-primary-50 text-primary-600 flex items-center justify-center shrink-0">
            <CheckCircle2 className="w-7 h-7" />
          </span>
          <div className="flex-1">
            <h2 className="text-xl font-semibold tracking-tight">{tr("{name} is live", { name: business.name })}</h2>
            <p className="text-sm text-ink-500 mt-1.5">
              {app.contract_accepted_at
                ? tr("Contract accepted by {who} on {date}.", {
                    who: app.contract_signer ?? "",
                    date: new Date(app.contract_accepted_at).toLocaleDateString(),
                  })
                : tr("Customers can find you in the app. Publish a promotion to tell people nearby.")}
            </p>
            <div className="flex flex-wrap gap-2 mt-4">
              <Link href="/dashboard/promotions?new=1" className="btn-primary !py-2.5">
                {tr("New promotion")} <ArrowRight className="w-4 h-4" />
              </Link>
              <button onClick={downloadPdf} disabled={pdfBusy} className="btn-secondary !py-2.5">
                {pdfBusy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Download className="w-4 h-4" />}
                {tr(app.contract_accepted_at ? "Guide and signed contract (PDF)" : "Download the guide (PDF)")}
              </button>
            </div>
          </div>
        </div>
      )}

      {missing.length > 0 && (
        <div className="card p-4 border-l-4 border-red-400">
          <div className="text-sm font-semibold text-red-700">{tr("Missing to send it:")}</div>
          <div className="flex flex-wrap gap-1.5 mt-2">
            {missing.map((m) => (
              <span key={m} className="chip bg-red-50 text-red-700 !py-0.5 text-xs">{tr(MISSING_LABELS[m] ?? m)}</span>
            ))}
          </div>
        </div>
      )}

      {/* ── The form ───────────────────────────────────────────────── */}
      {(editable || status === "pending") && (
        <div className="space-y-5">
          <fieldset disabled={!editable} className="space-y-5 min-w-0">
          <Section
            icon={Store}
            title={tr("Your business")}
            subtitle={tr("What customers will see. Change it in Settings.")}
            right={<Link href="/dashboard/settings" className="btn-secondary !py-1.5 !px-3 text-xs">{tr("Edit")}</Link>}
          >
            <div className="grid sm:grid-cols-3 gap-3 text-sm">
              {[
                { k: "name", l: "Name", v: business.name },
                { k: "category", l: "Category", v: categoryLabel(business.category) },
                { k: "address", l: "Address", v: [business.address_line1, business.city].filter(Boolean).join(", ") },
              ].map((r) => (
                <div key={r.k} className={cn("rounded-2xl bg-ink-50 p-3", isMissing(r.k) && "ring-2 ring-red-400")}>
                  <div className="text-xs text-ink-400">{tr(r.l)}</div>
                  <div className="font-semibold mt-0.5 truncate">{r.v || "—"}</div>
                </div>
              ))}
            </div>
            {(!location || isMissing("location")) && (
              <p className="text-xs text-red-600 mt-3">{tr("Put your business's pin on the map in Settings.")}</p>
            )}
            <div className="grid sm:grid-cols-4 gap-4 mt-5">
              <Field label={tr("Website (optional)")} className="sm:col-span-2">
                <input className="input" value={app.website ?? ""} onChange={(e) => set("website", e.target.value)} placeholder="https://" />
              </Field>
              <Field label={tr("Instagram (optional)")}>
                <input className="input" value={app.instagram ?? ""} onChange={(e) => set("instagram", e.target.value)} placeholder="@" />
              </Field>
              <Field label={tr("Branches")}>
                <input
                  className="input" type="number" min={1} max={999}
                  value={app.branches ?? ""}
                  onChange={(e) => set("branches", e.target.value ? Math.max(1, Math.min(999, +e.target.value)) : null)}
                />
              </Field>
            </div>
          </Section>

          <Section
            icon={Building2}
            title={tr("Fiscal information")}
            subtitle={tr("Exactly as on your Constancia de Situación Fiscal (SAT).")}
            right={
              editable && others.length > 0 ? (
                <button type="button" onClick={() => copyFrom(others[0])} className="btn-secondary !py-1.5 !px-3 text-xs">
                  <Copy className="w-3.5 h-3.5" /> {tr("Copy from my other store")}
                </button>
              ) : undefined
            }
          >
            <div className="grid sm:grid-cols-2 gap-4">
              <Field label={tr("Type of taxpayer")} missing={isMissing("person_type")} className="sm:col-span-2">
                <div className="grid grid-cols-2 gap-2">
                  {[
                    { v: "fisica", t: "Individual", d: "Persona física" },
                    { v: "moral", t: "Company", d: "Persona moral (S.A., S. de R.L.…)" },
                  ].map((o) => (
                    <button
                      key={o.v}
                      type="button"
                      onClick={() => {
                        set("person_type", o.v as "fisica" | "moral");
                        if (app.tax_regime && !TAX_REGIMES.find((r) => r.code === app.tax_regime)?.for.includes(o.v as "fisica" | "moral")) set("tax_regime", null);
                      }}
                      className={cn(
                        "rounded-2xl border p-3.5 text-left transition-colors",
                        app.person_type === o.v ? "border-ink-900 bg-ink-900 text-white" : "border-ink-100 bg-white hover:border-ink-300",
                      )}
                    >
                      <div className="font-semibold text-sm">{tr(o.t)}</div>
                      <div className={cn("text-xs mt-0.5", app.person_type === o.v ? "text-white/70" : "text-ink-400")}>{o.d}</div>
                    </button>
                  ))}
                </div>
              </Field>
              <Field label={tr(app.person_type === "moral" ? "Company name (razón social)" : "Full name (as on the SAT)")} missing={isMissing("legal_name")} className="sm:col-span-2">
                <input className="input" value={app.legal_name ?? ""} onChange={(e) => set("legal_name", e.target.value)} maxLength={250} />
              </Field>
              <Field label="RFC" missing={isMissing("rfc")} error={rfcError ? tr(rfcError) : null} hint={tr(app.person_type === "moral" ? "12 characters" : "13 characters, with homoclave")}>
                <input
                  className="input uppercase tracking-wider"
                  value={app.rfc ?? ""}
                  onChange={(e) => set("rfc", e.target.value.toUpperCase())}
                  maxLength={16}
                  placeholder={app.person_type === "moral" ? "ABC123456XY1" : "ABCD123456XY1"}
                />
              </Field>
              <Field label={tr("Fiscal postcode")} missing={isMissing("fiscal_zip")}>
                <input
                  className="input" inputMode="numeric" maxLength={5}
                  value={app.fiscal_zip ?? ""}
                  onChange={(e) => set("fiscal_zip", e.target.value.replace(/\D/g, "").slice(0, 5))}
                  placeholder="06600"
                />
              </Field>
              <Field label={tr("Tax regime")} missing={isMissing("tax_regime")} className="sm:col-span-2">
                <select className="input" value={app.tax_regime ?? ""} onChange={(e) => set("tax_regime", e.target.value || null)}>
                  <option value="">{tr("Choose…")}</option>
                  {regimes.map((r) => (
                    <option key={r.code} value={r.code}>{r.code} · {r.label}</option>
                  ))}
                </select>
              </Field>
              <Field label={tr("Fiscal address (optional)")} className="sm:col-span-2" hint={tr("Street, number, neighbourhood, municipality and state.")}>
                <input className="input" value={app.fiscal_address ?? ""} onChange={(e) => set("fiscal_address", e.target.value)} maxLength={400} />
              </Field>
              <Field label={tr("CFDI use for your invoices")}>
                <select className="input" value={app.cfdi_use ?? "G03"} onChange={(e) => set("cfdi_use", e.target.value)}>
                  {CFDI_USES.map((u) => (
                    <option key={u.code} value={u.code}>{u.code} · {u.label}</option>
                  ))}
                </select>
              </Field>
              <Field label={tr("Email for invoices (optional)")}>
                <input className="input" type="email" value={app.billing_email ?? ""} onChange={(e) => set("billing_email", e.target.value)} />
              </Field>
            </div>
          </Section>

          <Section icon={UserRound} title={tr(app.person_type === "moral" ? "Legal representative" : "Owner")} subtitle={tr("The person who signs the contract and whom we contact.")}>
            <div className="grid sm:grid-cols-2 gap-4">
              <Field label={tr("Full name")} missing={isMissing("rep_name")}>
                <input className="input" value={app.rep_name ?? ""} onChange={(e) => set("rep_name", e.target.value)} autoComplete="name" />
              </Field>
              <Field label={tr("Position (optional)")}>
                <input className="input" value={app.rep_position ?? ""} onChange={(e) => set("rep_position", e.target.value)} placeholder={tr("e.g. Owner, Director")} />
              </Field>
              <Field label={tr("Phone / WhatsApp")} missing={isMissing("rep_phone")}>
                <input className="input" type="tel" value={app.rep_phone ?? ""} onChange={(e) => set("rep_phone", e.target.value)} placeholder="+52 55 1234 5678" />
              </Field>
              <Field label={tr("Email (optional)")}>
                <input className="input" type="email" value={app.rep_email ?? ""} onChange={(e) => set("rep_email", e.target.value)} />
              </Field>
            </div>
          </Section>

          </fieldset>

          <Section icon={FileText} title={tr("Documents")} subtitle={tr("PDF or photo, up to {n} MB each. Only you and the Promofy team can see them.", { n: MAX_MB })}>
            <ul className="divide-y divide-ink-100">
              {DOCS.map((d) => {
                const path = app[d.column];
                const required = d.required(app.person_type ?? null);
                if (d.key === "deed" && app.person_type !== "moral") return null;
                return (
                  <li key={d.key} className={cn("py-3.5 flex flex-col sm:flex-row sm:items-center gap-3", isMissing(d.key) && "bg-red-50/60 -mx-3 px-3 rounded-2xl")}>
                    <span className={cn("w-10 h-10 rounded-xl flex items-center justify-center shrink-0", path ? "bg-primary-50 text-primary-600" : "bg-ink-50 text-ink-400")}>
                      {path ? <FileCheck2 className="w-5 h-5" /> : <FileText className="w-5 h-5" />}
                    </span>
                    <div className="flex-1 min-w-0">
                      <div className="text-sm font-semibold">
                        {tr(d.label)}{" "}
                        {required ? <span className="text-red-500">*</span> : <span className="text-xs font-normal text-ink-400">({tr("optional")})</span>}
                      </div>
                      <div className="text-xs text-ink-400">{path ? tr("Uploaded") : tr(d.hint)}</div>
                    </div>
                    <div className="flex gap-2">
                      {path && (
                        <button type="button" onClick={() => view(path)} className="btn-secondary !py-1.5 !px-3 text-xs">
                          <Eye className="w-3.5 h-3.5" /> {tr("View")}
                        </button>
                      )}
                      {editable && (
                        <label className={cn("btn-secondary !py-1.5 !px-3 text-xs cursor-pointer", uploading && "pointer-events-none opacity-60")}>
                          {uploading === d.key ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Upload className="w-3.5 h-3.5" />}
                          {tr(path ? "Replace" : "Upload")}
                          <input
                            type="file" accept={ACCEPT} className="hidden"
                            onChange={(e) => {
                              const f = e.target.files?.[0];
                              e.target.value = "";
                              if (f) upload(d.key, f);
                            }}
                          />
                        </label>
                      )}
                    </div>
                  </li>
                );
              })}
            </ul>
          </Section>

          {editable && (
            <section className={cn("card p-5 sm:p-6", isMissing("data_true") && "ring-2 ring-red-400")}>
              <label className="flex items-start gap-3 text-sm cursor-pointer">
                <input
                  type="checkbox"
                  checked={!!app.data_true}
                  onChange={(e) => set("data_true", e.target.checked)}
                  className="mt-0.5 accent-primary-500 w-4 h-4"
                />
                <span>
                  {tr("I declare that this information and these documents are true, and I accept that Promofy reviews them.")}{" "}
                  <Link href="/privacidad" target="_blank" className="text-primary-600 font-semibold">{tr("Privacy notice")}</Link>
                </span>
              </label>
              <div className="flex flex-col-reverse sm:flex-row gap-2 sm:justify-end mt-5">
                <button type="button" onClick={() => saveDraft()} disabled={!!saving} className="btn-secondary justify-center">
                  {saving === "draft" ? <Loader2 className="w-4 h-4 animate-spin" /> : null}
                  {tr("Save draft")}
                </button>
                <button type="button" onClick={send} disabled={!!saving || !!uploading} className="btn-primary justify-center">
                  {saving === "send" ? <Loader2 className="w-4 h-4 animate-spin" /> : <Send className="w-4 h-4" />}
                  {tr(status === "changes" ? "Send again" : "Send application")}
                </button>
              </div>
              {!docsReady && <p className="text-xs text-ink-400 mt-3 sm:text-right">{tr("Upload the required documents (*) before sending.")}</p>}
            </section>
          )}
        </div>
      )}
    </div>
  );
}

function friendlyDbError(msg: string): string {
  if (/business_applications|submit_business_application|business-docs|bucket/i.test(msg) && /exist|not found|schema cache/i.test(msg)) {
    return tr("Applications need the latest database update (supabase/apply_pending.sql).");
  }
  if (/rfc/i.test(msg) && /check/i.test(msg)) return tr("This RFC doesn't look right.");
  if (/fiscal_zip/i.test(msg)) return tr("The postcode has 5 digits.");
  if (/rep_phone/i.test(msg)) return tr("Check the phone number.");
  if (/email/i.test(msg) && /check/i.test(msg)) return tr("Check the email address.");
  if (/mime|type/i.test(msg) && /not supported|invalid/i.test(msg)) return tr("Upload a PDF or a photo (JPG, PNG)");
  if (/size|too large|exceeded/i.test(msg)) return tr("The file is over {n} MB", { n: MAX_MB });
  return msg;
}

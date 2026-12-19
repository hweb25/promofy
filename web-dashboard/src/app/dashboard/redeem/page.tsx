"use client";

import { fmt, fromNow, tr } from "@/lib/i18n";

import { useCallback, useEffect, useRef, useState } from "react";
import { isToday } from "date-fns";
import toast from "react-hot-toast";
import jsQR from "jsqr";
import { Cake, Camera, CameraOff, CheckCircle2, Clock, Gift, Keyboard, Loader2, QrCode, RotateCcw, Search, Stamp, Store, Ticket, XCircle } from "lucide-react";
import Link from "next/link";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { fetchRedemptions } from "@/lib/data";
import { cn } from "@/lib/utils";
import type { CustomerCard, Redemption } from "@/types";
import { CustomerAvatar, EmptyState, PageHeader, PageSkeleton } from "@/components/ui";
import { StampDots } from "@/components/loyalty/StampCard";
import { LEVEL_NAMES } from "@/lib/levels";
import { redeemReward, scanCode, type ScanCustomer, type ScanResult, type StampOutcome } from "@/lib/loyalty";

type MemberScan = Extract<ScanResult, { kind: "member" }>;
type RewardScan = Extract<ScanResult, { kind: "reward" }>;

type Lookup =
  | { kind: "found"; r: Redemption }
  | { kind: "error"; message: string }
  | { kind: "success"; r: Redemption; loyalty?: StampOutcome | null }
  // The customer's own QR: a stamp was added (or why not).
  | { kind: "member"; scan: MemberScan }
  // A reward from a full stamp card, before and after handing it over.
  | { kind: "reward"; scan: RewardScan; done?: boolean };

/** QR payload is JSON from claim_promotion ({ code, ... }); fall back to the raw text. */
function extractCode(raw: string): string {
  const text = raw.trim();
  try {
    const obj = JSON.parse(text);
    if (obj && typeof obj.code === "string") return obj.code.toUpperCase();
  } catch {}
  return text.toUpperCase().replace(/[^A-Z0-9]/g, "");
}

export default function RedeemPage() {
  const { business, user, loading: bizLoading } = useBusiness();
  const [code, setCode] = useState("");
  const [busy, setBusy] = useState(false);
  const [result, setResult] = useState<Lookup | null>(null);
  const [customer, setCustomer] = useState<CustomerCard | null>(null);
  const [history, setHistory] = useState<Redemption[]>([]);
  const [camOn, setCamOn] = useState(false);
  const [camError, setCamError] = useState<string | null>(null);

  const videoRef = useRef<HTMLVideoElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const rafRef = useRef<number | undefined>(undefined);

  const loadHistory = useCallback(async () => {
    if (business) setHistory(await fetchRedemptions(business.id, 30));
  }, [business]);

  useEffect(() => {
    loadHistory();
  }, [loadHistory]);

  const stopCamera = useCallback(() => {
    if (rafRef.current) cancelAnimationFrame(rafRef.current);
    streamRef.current?.getTracks().forEach((t) => t.stop());
    streamRef.current = null;
    setCamOn(false);
  }, []);

  useEffect(() => stopCamera, [stopCamera]);

  const lookup = useCallback(
    async (rawCode: string) => {
      if (!business || !user) return;
      const c = extractCode(rawCode);
      if (!c) return;
      setCode(c);
      setBusy(true);
      setResult(null);
      setCustomer(null);
      // Any store this account owns, not only the one shown here.
      const { data } = await supabase
        .from("redemptions")
        .select("*, promotions(title), businesses!inner(name, owner_id)")
        .eq("businesses.owner_id", user.id)
        .eq("redemption_code", c)
        .maybeSingle();
      if (!data) {
        // Not a coupon: maybe the customer's stamp-card QR or a reward code.
        const scan = await scanCode(c, business.id);
        setBusy(false);
        if (scan?.kind === "member") {
          if (scan.success) toast.success(tr("Stamp added"));
          setResult({ kind: "member", scan });
          return;
        }
        if (scan?.kind === "reward") {
          setResult({ kind: "reward", scan });
          return;
        }
        setResult({ kind: "error", message: tr("No code found in your stores. Check the code and try again.") });
        return;
      }
      setBusy(false);
      const r = data as Redemption;
      if (r.status === "redeemed") {
        setResult({ kind: "error", message: tr("Already redeemed {when}.", { when: r.redeemed_at ? fromNow(new Date(r.redeemed_at)) : "" }) });
      } else if (r.status === "expired" || new Date(r.expires_at) < new Date()) {
        setResult({ kind: "error", message: tr("This code has expired. Ask the customer to claim the offer again.") });
      } else {
        setResult({ kind: "found", r });
        // Name and photo from the customer's account (migration 009); the
        // coupon's own copy is shown until this answers, or if it can't.
        const { data: card } = await supabase.rpc("redemption_customer", { p_redemption_id: r.id });
        if (card) {
          // Promofy level (migration 023): ignored when the database is older.
          const { data: level } = await supabase.rpc("redemption_customer_level", { p_redemption_id: r.id });
          setCustomer({ ...(card as CustomerCard), level: typeof level === "number" ? level : null });
        }
      }
    },
    [business, user]
  );

  async function confirmRedeem(r: Redemption) {
    if (!business || !user) return;
    setBusy(true);
    const { data, error } = await supabase.rpc("validate_redemption", {
      p_redemption_code: r.redemption_code,
      // The coupon's own store, which can be any store this account owns.
      p_business_id: r.business_id || business.id,
      p_validated_by: user.id,
    });
    setBusy(false);
    const res = data as { success: boolean; error?: string; loyalty?: StampOutcome | null } | null;
    if (error || !res?.success) {
      setResult({ kind: "error", message: res?.error || error?.message || tr("Could not redeem this code.") });
      return;
    }
    toast.success(tr("Redeemed! The discount is applied."));
    setResult({ kind: "success", r: { ...r, status: "redeemed", redeemed_at: new Date().toISOString() }, loyalty: res.loyalty });
    loadHistory();
  }

  async function confirmReward(scan: RewardScan) {
    setBusy(true);
    const res = await redeemReward(scan.reward.code);
    setBusy(false);
    if (!res.success) {
      setResult({ kind: "error", message: res.error || tr("Could not hand over this reward.") });
      return;
    }
    toast.success(tr("Reward handed over"));
    setResult({ kind: "reward", scan: { ...scan, reward: { ...scan.reward, status: "redeemed", redeemed_at: new Date().toISOString() } }, done: true });
  }

  async function startCamera() {
    setCamError(null);
    setResult(null);
    try {
      const stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: "environment", width: { ideal: 1280 } },
        audio: false,
      });
      streamRef.current = stream;
      setCamOn(true);
      const video = videoRef.current!;
      video.srcObject = stream;
      await video.play();
      const tick = () => {
        const v = videoRef.current;
        const canvas = canvasRef.current;
        if (!v || !canvas || !streamRef.current) return;
        if (v.readyState === v.HAVE_ENOUGH_DATA) {
          canvas.width = v.videoWidth;
          canvas.height = v.videoHeight;
          const ctx = canvas.getContext("2d", { willReadFrequently: true })!;
          ctx.drawImage(v, 0, 0, canvas.width, canvas.height);
          const img = ctx.getImageData(0, 0, canvas.width, canvas.height);
          const hit = jsQR(img.data, img.width, img.height, { inversionAttempts: "dontInvert" });
          if (hit?.data) {
            if (navigator.vibrate) navigator.vibrate(80);
            stopCamera();
            lookup(hit.data);
            return;
          }
        }
        rafRef.current = requestAnimationFrame(tick);
      };
      rafRef.current = requestAnimationFrame(tick);
    } catch (e: any) {
      setCamOn(false);
      setCamError(
        e?.name === "NotAllowedError"
          ? tr("Camera permission was denied. Allow camera access in your browser, or type the code instead.")
          : tr("No camera available on this device. Type the code instead.")
      );
    }
  }

  function reset() {
    setResult(null);
    setCustomer(null);
    setCode("");
  }

  if (bizLoading) return <PageSkeleton />;
  if (!business) {
    return <EmptyState icon={QrCode} title={tr("Set up your business first")} text={tr("You need a business profile before you can redeem codes.")} />;
  }

  const today = history.filter((h) => h.status === "redeemed" && h.redeemed_at && isToday(new Date(h.redeemed_at)));
  const pending = history.filter((h) => h.status === "claimed" && new Date(h.expires_at) > new Date());

  return (
    <div>
      <PageHeader title={tr("Redeem codes")} subtitle={tr("Scan the customer's QR or type the code under it: coupons, stamp cards and rewards.")} />

      <div className="grid grid-cols-1 xl:grid-cols-5 gap-6">
        {/* Scanner */}
        <section className="xl:col-span-3 space-y-6">
          <div className="card overflow-hidden">
            <div className="relative bg-ink-900 h-[300px] sm:h-auto sm:aspect-video flex items-center justify-center">
              <video ref={videoRef} playsInline muted className={cn("absolute inset-0 w-full h-full object-cover", !camOn && "hidden")} />
              <canvas ref={canvasRef} className="hidden" />
              {camOn ? (
                <div className="relative w-56 h-56 sm:w-64 sm:h-64">
                  {["top-0 left-0 border-t-4 border-l-4 rounded-tl-2xl", "top-0 right-0 border-t-4 border-r-4 rounded-tr-2xl", "bottom-0 left-0 border-b-4 border-l-4 rounded-bl-2xl", "bottom-0 right-0 border-b-4 border-r-4 rounded-br-2xl"].map((c) => (
                    <span key={c} className={cn("absolute w-10 h-10 border-primary-500", c)} />
                  ))}
                  <span className="absolute left-2 right-2 h-0.5 bg-primary-500 shadow-glow top-1/2 animate-pulse" />
                </div>
              ) : (
                <div className="text-center text-white px-6 pb-16">
                  <div className="w-16 h-16 rounded-2xl bg-white/10 flex items-center justify-center mx-auto mb-4">
                    <QrCode className="w-8 h-8" />
                  </div>
                  <p className="font-semibold">{tr("Scan a customer's QR code")}</p>
                  <p className="text-sm text-white/50 mt-1">{tr("Works with your phone or laptop camera")}</p>
                  {camError && <p className="text-sm text-red-300 mt-3 max-w-sm mx-auto">{camError}</p>}
                </div>
              )}
              <div className="absolute bottom-4 left-0 right-0 flex justify-center">
                {camOn ? (
                  <button onClick={stopCamera} className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl bg-white/15 backdrop-blur text-white text-sm font-semibold hover:bg-white/25">
                    <CameraOff className="w-4 h-4" /> {tr("Stop camera")}
                  </button>
                ) : (
                  <button onClick={startCamera} className="btn-primary !bg-white !text-ink-900 hover:!bg-ink-100">
                    <Camera className="w-4 h-4" /> {tr("Start scanning")}
                  </button>
                )}
              </div>
            </div>

            <form
              onSubmit={(e) => {
                e.preventDefault();
                lookup(code);
              }}
              className="p-5 flex flex-col sm:flex-row gap-3"
            >
              <div className="relative flex-1">
                <Keyboard className="absolute left-4 top-1/2 -translate-y-1/2 w-4 h-4 text-ink-300" />
                <input
                  value={code}
                  onChange={(e) => setCode(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0, 12))}
                  placeholder={tr("e.g. 7F3A9C21")}
                  className="input pl-11 font-mono tracking-[0.3em] text-base uppercase"
                  autoCapitalize="characters"
                  autoComplete="off"
                />
              </div>
              <button type="submit" disabled={busy || code.length < 4} className="btn-primary">
                {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Search className="w-4 h-4" />} {tr("Check code")}
              </button>
            </form>
          </div>

          {/* Result */}
          {result && (
            <div
              className={cn(
                "card p-6 animate-pop-in border-2",
                result.kind === "error" || (result.kind === "member" && !result.scan.success) || (result.kind === "reward" && !result.done && result.scan.reward.status !== "available")
                  ? "border-red-200"
                  : result.kind === "success" || result.kind === "member" || (result.kind === "reward" && result.done)
                    ? "border-secondary-400"
                    : "border-primary-200"
              )}
            >
              {result.kind === "member" ? (
                <MemberResult scan={result.scan} onNext={reset} />
              ) : result.kind === "reward" ? (
                <RewardResult
                  scan={result.scan}
                  done={!!result.done}
                  otherStore={result.scan.reward.business_id !== business?.id ? result.scan.reward.business_name : undefined}
                  busy={busy}
                  onConfirm={() => confirmReward(result.scan)}
                  onNext={reset}
                />
              ) : result.kind === "error" ? (
                <div className="flex items-start gap-4">
                  <XCircle className="w-10 h-10 text-red-500 flex-shrink-0" />
                  <div className="flex-1">
                    <div className="font-semibold text-lg">{tr("Can't redeem {code}", { code })}</div>
                    <p className="text-ink-500 mt-1">{result.message}</p>
                  </div>
                  <button onClick={reset} className="btn-secondary">
                    <RotateCcw className="w-4 h-4" /> {tr("Try again")}
                  </button>
                </div>
              ) : (
                <CustomerResult
                  kind={result.kind}
                  r={result.r}
                  customer={customer}
                  loyalty={result.kind === "success" ? result.loyalty : undefined}
                  otherStore={result.r.business_id !== business?.id ? result.r.businesses?.name : undefined}
                  busy={busy}
                  onConfirm={() => confirmRedeem(result.r)}
                  onNext={reset}
                />
              )}
            </div>
          )}
        </section>

        {/* Side */}
        <aside className="xl:col-span-2 space-y-6">
          <div className="grid grid-cols-2 gap-4">
            <div className="card p-5">
              <div className="text-3xl font-semibold text-secondary-600">{today.length}</div>
              <div className="text-sm text-ink-500 mt-1">{tr("Redeemed today")}</div>
            </div>
            <div className="card p-5">
              <div className="text-3xl font-semibold text-primary-600">{pending.length}</div>
              <div className="text-sm text-ink-500 mt-1">{tr("Waiting to redeem")}</div>
            </div>
          </div>

          <div className="card">
            <div className="p-5 pb-3 flex items-center justify-between">
              <h2 className="card-title">{tr("Recent codes")}</h2>
              <button onClick={loadHistory} className="btn-ghost" aria-label={tr("Refresh")}>
                <RotateCcw className="w-4 h-4" />
              </button>
            </div>
            {history.length === 0 ? (
              <EmptyState icon={Ticket} title={tr("No codes yet")} text={tr("Codes your customers claim will appear here.")} />
            ) : (
              <ul className="px-2 pb-2 max-h-[520px] overflow-y-auto scrollbar-thin">
                {history.map((h) => {
                  const expired = h.status === "expired" || (h.status === "claimed" && new Date(h.expires_at) < new Date());
                  const st = expired ? "expired" : h.status;
                  return (
                    <li key={h.id}>
                      <button
                        onClick={() => st === "claimed" && lookup(h.redemption_code)}
                        className={cn("w-full text-left flex items-center gap-3 p-3 rounded-xl", st === "claimed" ? "hover:bg-primary-50" : "cursor-default")}
                      >
                        <span className="relative flex-shrink-0">
                          <CustomerAvatar name={h.customer_name || h.profiles?.full_name} url={h.customer_avatar_url} size={34} />
                          <span
                            className={cn(
                              "absolute -bottom-0.5 -right-0.5 w-3 h-3 rounded-full ring-2 ring-white",
                              st === "redeemed" ? "bg-secondary-500" : st === "claimed" ? "bg-primary-500" : "bg-ink-200"
                            )}
                          />
                        </span>
                        <div className="min-w-0 flex-1">
                          <div className="text-sm font-semibold truncate">{h.promotions?.title ?? tr("Promotion")}</div>
                          <div className="text-xs text-ink-400">
                            {h.customer_name || h.profiles?.full_name || tr("Customer")} · {fmt(new Date(h.redeemed_at || h.claimed_at), "MMM d, HH:mm")}
                          </div>
                        </div>
                        <div className="text-right">
                          <div className="font-mono text-xs text-ink-600">{h.redemption_code}</div>
                          <div
                            className={cn(
                              "text-[11px] font-semibold capitalize",
                              st === "redeemed" ? "text-secondary-600" : st === "claimed" ? "text-primary-600" : "text-ink-300"
                            )}
                          >
                            {st === "claimed" ? tr("Tap to redeem") : tr(st)}
                          </div>
                        </div>
                      </button>
                    </li>
                  );
                })}
              </ul>
            )}
          </div>
        </aside>
      </div>
    </div>
  );
}

/** The person redeeming: photo and name from their account, then the offer. */
function CustomerResult({
  kind,
  r,
  customer,
  loyalty,
  otherStore,
  busy,
  onConfirm,
  onNext,
}: {
  kind: "found" | "success";
  r: Redemption;
  customer: CustomerCard | null;
  /** What the stamp card did when this coupon was validated. */
  loyalty?: StampOutcome | null;
  /** Store name, when the coupon is for another of this account's stores. */
  otherStore?: string;
  busy: boolean;
  onConfirm: () => void;
  onNext: () => void;
}) {
  const done = kind === "success";
  const name = customer?.name || r.customer_name || r.profiles?.full_name || tr("Promofy customer");
  const photo = customer?.avatar_url || r.customer_avatar_url;
  const meta: string[] = [];
  if (customer?.member_since) meta.push(tr("Customer since {date}", { date: fmt(new Date(customer.member_since), "MMM yyyy") }));
  if (customer) {
    const n = customer.previous_visits;
    meta.push(n === 0 ? tr("First visit here") : n === 1 ? tr("{n} previous visit here", { n }) : tr("{n} previous visits here", { n }));
    if (customer.level && customer.level > 1) meta.push(tr("Level {n} · {name}", { n: customer.level, name: tr(LEVEL_NAMES[customer.level - 1]) }));
  }

  return (
    <div className="flex flex-col gap-5">
      <div className="flex items-center gap-4">
        <span className="relative">
          <CustomerAvatar name={name} url={photo} size={68} />
          <span
            className={cn(
              "absolute -bottom-1 -right-1 w-7 h-7 rounded-full ring-4 ring-white flex items-center justify-center text-white",
              done ? "bg-secondary-500" : "bg-primary-500"
            )}
          >
            {done ? <CheckCircle2 className="w-4 h-4" /> : <Ticket className="w-3.5 h-3.5" />}
          </span>
        </span>
        <div className="min-w-0 flex-1">
          <div className="text-xs font-semibold uppercase tracking-[0.1em] text-ink-400">
            {tr(done ? "Redeemed successfully" : "Valid code")}
          </div>
          <div className="font-semibold text-2xl tracking-[-0.02em] truncate mt-0.5">{name}</div>
          {meta.length > 0 && <div className="text-sm text-ink-500 mt-0.5">{meta.join(" · ")}</div>}
        </div>
      </div>

      <div className="rounded-2xl bg-ink-50 border border-ink-100 px-4 py-3 flex flex-wrap items-center gap-x-5 gap-y-1.5 text-sm">
        <span className="flex items-center gap-2 font-semibold text-ink-900 min-w-0">
          <Ticket className="w-4 h-4 text-ink-400 flex-shrink-0" />
          <span className="truncate">{r.promotions?.title ?? tr("Promotion")}</span>
        </span>
        <span className="font-mono text-ink-600">{r.redemption_code}</span>
        {otherStore && (
          <span className="flex items-center gap-1 text-ink-500 min-w-0">
            <Store className="w-3.5 h-3.5 flex-shrink-0" /> <span className="truncate">{otherStore}</span>
          </span>
        )}
        {!done && (
          <span className="flex items-center gap-1 text-ink-500">
            <Clock className="w-3.5 h-3.5" /> {tr("expires {when}", { when: fromNow(new Date(r.expires_at)) })}
          </span>
        )}
      </div>

      {done && loyalty && <LoyaltyLine loyalty={loyalty} />}

      {customer?.birthday && (
        <div className="rounded-2xl bg-primary-50 border border-primary-100 px-4 py-3 flex items-center gap-3 text-sm text-primary-800">
          <Cake className="w-5 h-5 flex-shrink-0" />
          <span>
            {tr("Birthday coupon. The customer's birthday is on {date}; you can ask for an ID to check it.", { date: customer.birthday })}
          </span>
        </div>
      )}

      <div className="flex flex-col sm:flex-row sm:items-center gap-3">
        <p className="text-xs text-ink-400 flex-1">
          {done
            ? tr("The customer's coupon now shows it as used.")
            : tr("Check that the name and photo match the coupon on the customer's phone.")}
        </p>
        {done ? (
          <button onClick={onNext} className="btn-secondary">
            {tr("Next customer")}
          </button>
        ) : (
          <button onClick={onConfirm} disabled={busy} className="btn-success py-3 px-6">
            {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <CheckCircle2 className="w-4 h-4" />} {tr("Confirm redemption")}
          </button>
        )}
      </div>
    </div>
  );
}

/** Stamp-card progress after a coupon or a member QR. */
function LoyaltyLine({ loyalty }: { loyalty: StampOutcome }) {
  if (loyalty.reason === "no_program") return null;
  const stamps = loyalty.stamps ?? 0;
  const required = loyalty.required ?? 0;
  return (
    <div className="rounded-2xl bg-ink-50 border border-ink-100 px-4 py-3 text-sm space-y-2">
      <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
        <Stamp className="w-4 h-4 text-ink-400" />
        <span className="font-semibold text-ink-900">
          {loyalty.reward
            ? tr("Card full! The customer earned: {reward}", { reward: loyalty.reward.title })
            : loyalty.stamped
              ? tr("+1 stamp · {n} of {m}", { n: stamps, m: required })
              : tr("Already stamped this visit · {n} of {m}", { n: stamps, m: required })}
        </span>
        {required > 0 && <StampDots stamps={stamps} required={required} />}
      </div>
      {loyalty.reward && (
        <p className="text-ink-500">
          {tr("The reward code {code} is now in the customer's app. Scan it on their next visit to hand it over.", { code: loyalty.reward.code })}
        </p>
      )}
      {!loyalty.stamped && loyalty.next_at && (
        <p className="text-ink-500">{tr("One stamp per visit. The next one can be added {when}.", { when: fromNow(new Date(loyalty.next_at)) })}</p>
      )}
    </div>
  );
}

function ScanPerson({ customer, badge, tone, label }: { customer: ScanCustomer | null; badge: React.ReactNode; tone: "ok" | "warn" | "info"; label: string }) {
  const name = customer?.name || tr("Promofy customer");
  return (
    <div className="flex items-center gap-4">
      <span className="relative">
        <CustomerAvatar name={name} url={customer?.avatar_url} size={68} />
        <span
          className={cn(
            "absolute -bottom-1 -right-1 w-7 h-7 rounded-full ring-4 ring-white flex items-center justify-center text-white",
            tone === "ok" ? "bg-secondary-500" : tone === "warn" ? "bg-red-500" : "bg-primary-500"
          )}
        >
          {badge}
        </span>
      </span>
      <div className="min-w-0 flex-1">
        <div className="text-xs font-semibold uppercase tracking-[0.1em] text-ink-400">{label}</div>
        <div className="font-semibold text-2xl tracking-[-0.02em] truncate mt-0.5">{name}</div>
        {customer?.member_since && (
          <div className="text-sm text-ink-500 mt-0.5">{tr("Customer since {date}", { date: fmt(new Date(customer.member_since), "MMM yyyy") })}</div>
        )}
      </div>
    </div>
  );
}

/** The customer's own QR: the stamp is added straight away. */
function MemberResult({ scan, onNext }: { scan: MemberScan; onNext: () => void }) {
  const l = scan.loyalty;
  const noProgram = l.reason === "no_program";
  return (
    <div className="flex flex-col gap-5">
      <ScanPerson
        customer={scan.customer}
        tone={scan.success ? "ok" : "warn"}
        badge={scan.success ? <Stamp className="w-3.5 h-3.5" /> : <Clock className="w-3.5 h-3.5" />}
        label={scan.success ? tr("Stamp added") : noProgram ? tr("Stamp card is off") : tr("Already stamped")}
      />
      {noProgram ? (
        <div className="rounded-2xl bg-ink-50 border border-ink-100 px-4 py-3 text-sm text-ink-600">
          {tr("This is the customer's stamp-card QR, but this store has no stamp card yet.")}{" "}
          <Link href="/dashboard/loyalty" className="font-semibold text-ink-900 underline">
            {tr("Turn it on")}
          </Link>
        </div>
      ) : (
        <LoyaltyLine loyalty={l} />
      )}
      <div className="flex justify-end">
        <button onClick={onNext} className="btn-secondary">
          {tr("Next customer")}
        </button>
      </div>
    </div>
  );
}

/** A reward from a full card: check it, then hand it over. */
function RewardResult({
  scan,
  done,
  otherStore,
  busy,
  onConfirm,
  onNext,
}: {
  scan: RewardScan;
  done: boolean;
  otherStore?: string;
  busy: boolean;
  onConfirm: () => void;
  onNext: () => void;
}) {
  const rw = scan.reward;
  const usable = rw.status === "available";
  return (
    <div className="flex flex-col gap-5">
      <ScanPerson
        customer={scan.customer}
        tone={done ? "ok" : usable ? "info" : "warn"}
        badge={done ? <CheckCircle2 className="w-4 h-4" /> : usable ? <Gift className="w-3.5 h-3.5" /> : <XCircle className="w-4 h-4" />}
        label={
          done
            ? tr("Reward handed over")
            : usable
              ? tr("Stamp card reward")
              : rw.status === "redeemed"
                ? tr("Reward already used {when}", { when: rw.redeemed_at ? fromNow(new Date(rw.redeemed_at)) : "" })
                : tr("Reward expired")
        }
      />
      <div className="rounded-2xl bg-ink-50 border border-ink-100 px-4 py-3 flex flex-wrap items-center gap-x-5 gap-y-1.5 text-sm">
        <span className="flex items-center gap-2 font-semibold text-ink-900 min-w-0">
          <Gift className="w-4 h-4 text-ink-400 flex-shrink-0" />
          <span className="truncate">{rw.title}</span>
        </span>
        <span className="font-mono text-ink-600">{rw.code}</span>
        {otherStore && (
          <span className="flex items-center gap-1 text-ink-500 min-w-0">
            <Store className="w-3.5 h-3.5 flex-shrink-0" /> <span className="truncate">{otherStore}</span>
          </span>
        )}
        {usable && !done && (
          <span className="flex items-center gap-1 text-ink-500">
            <Clock className="w-3.5 h-3.5" /> {tr("expires {when}", { when: fromNow(new Date(rw.expires_at)) })}
          </span>
        )}
      </div>
      {rw.description && <p className="text-sm text-ink-500 -mt-2">{rw.description}</p>}
      <div className="flex flex-col sm:flex-row sm:items-center gap-3">
        <p className="text-xs text-ink-400 flex-1">
          {done
            ? tr("The reward now shows as used in the customer's app.")
            : usable
              ? tr("Check that the name and photo match the customer, then hand over the reward.")
              : tr("This reward can't be used again.")}
        </p>
        {usable && !done ? (
          <button onClick={onConfirm} disabled={busy} className="btn-success py-3 px-6">
            {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Gift className="w-4 h-4" />} {tr("Hand over reward")}
          </button>
        ) : (
          <button onClick={onNext} className="btn-secondary">
            {tr("Next customer")}
          </button>
        )}
      </div>
    </div>
  );
}

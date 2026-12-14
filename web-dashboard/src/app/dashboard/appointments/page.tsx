"use client";

import { fmt, tr } from "@/lib/i18n";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import toast from "react-hot-toast";
import { CalendarClock, Check, Clock, Loader2, MessageCircle, Phone, Settings2, Tag, UserRound, X } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import { EmptyState, PageHeader, PageSkeleton, Segmented } from "@/components/ui";
import {
  APPOINTMENT_STATUS, chime, fetchAppointments, fetchStaff, hasOrdering, money, setAppointmentStatus, telLink, whatsappLink,
} from "@/lib/orders";
import type { Appointment, AppointmentStatus, StaffMember } from "@/types";

type View = "requests" | "upcoming" | "past";

const DECLINE_REASONS = ["That time is no longer free", "The professional isn't available", "We're closed that day"];

function dayKey(d: Date) {
  return `${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`;
}

function dayTitle(d: Date): string {
  const today = new Date();
  const tomorrow = new Date(Date.now() + 86400000);
  const yesterday = new Date(Date.now() - 86400000);
  if (dayKey(d) === dayKey(today)) return tr("Today");
  if (dayKey(d) === dayKey(tomorrow)) return tr("Tomorrow");
  if (dayKey(d) === dayKey(yesterday)) return tr("Yesterday");
  return fmt(d, "EEE, MMM d");
}

export default function AppointmentsPage() {
  const { business, loading: bizLoading } = useBusiness();
  const [list, setList] = useState<Appointment[]>([]);
  const [staff, setStaff] = useState<StaffMember[]>([]);
  const [loading, setLoading] = useState(true);
  const [missing, setMissing] = useState(false);
  const [view, setView] = useState<View | null>(null);
  const known = useRef<Set<string>>(new Set());

  const range = useMemo(() => {
    const from = new Date(Date.now() - 30 * 86400000);
    from.setHours(0, 0, 0, 0);
    return { from, to: new Date(Date.now() + 200 * 86400000) };
  }, []);

  const load = useCallback(async () => {
    if (!business) return;
    const [{ list, missing }, staff] = await Promise.all([fetchAppointments(business.id, range.from, range.to), fetchStaff(business.id)]);
    setMissing(missing);
    setList(list);
    setStaff(staff);
    list.forEach((a) => known.current.add(a.id));
    setLoading(false);
  }, [business, range]);

  useEffect(() => {
    load();
  }, [load]);

  useEffect(() => {
    if (!business) return;
    const channel = supabase
      .channel(`appointments-${business.id}`)
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "appointments", filter: `business_id=eq.${business.id}` },
        (payload) => {
          const row = payload.new as Appointment;
          if (!row?.id) return;
          setList((xs) => {
            const i = xs.findIndex((a) => a.id === row.id);
            if (i >= 0) {
              const next = xs.slice();
              next[i] = row;
              return next;
            }
            return [...xs, row].sort((a, b) => a.starts_at.localeCompare(b.starts_at));
          });
          if (payload.eventType === "INSERT" && !known.current.has(row.id)) {
            known.current.add(row.id);
            chime();
            toast.success(
              tr("New booking: {service} · {when}", {
                service: row.service_name,
                when: dayTitle(new Date(row.starts_at)) + " " + fmt(new Date(row.starts_at), "HH:mm"),
              }),
              { duration: 6000 }
            );
          }
        }
      )
      .subscribe();
    const every = setInterval(load, 120_000);
    return () => {
      supabase.removeChannel(channel);
      clearInterval(every);
    };
  }, [business, load]);

  const now = Date.now();
  const requests = list.filter((a) => a.status === "requested" && new Date(a.ends_at).getTime() > now);
  const upcoming = list.filter((a) => a.status === "confirmed" && new Date(a.ends_at).getTime() > now - 3 * 3600000);
  const past = list
    .filter((a) => !requests.includes(a) && !upcoming.includes(a) && new Date(a.starts_at).getTime() <= now + 86400000 * 365)
    .filter((a) => new Date(a.starts_at).getTime() < now || !["requested", "confirmed"].includes(a.status))
    .reverse();
  const current: View = view ?? (requests.length ? "requests" : "upcoming");
  const shown = current === "requests" ? requests : current === "upcoming" ? upcoming : past;

  const groups = useMemo(() => {
    const out: { title: string; items: Appointment[] }[] = [];
    for (const a of shown) {
      const t = dayTitle(new Date(a.starts_at));
      const last = out[out.length - 1];
      if (last && last.title === t) last.items.push(a);
      else out.push({ title: t, items: [a] });
    }
    return out;
  }, [shown]);

  async function move(a: Appointment, status: AppointmentStatus, note?: string, staffId?: string | null) {
    const r = await setAppointmentStatus(a.id, status, note, staffId);
    if (!r.success) {
      toast.error(r.error ? tr(r.error) : tr("Couldn't save. Try again."));
      load();
      return;
    }
    toast.success(tr(status === "confirmed" ? "Confirmed. The customer gets a notice." : "Saved"));
    load();
  }

  if (bizLoading || (loading && business && !missing && hasOrdering(business))) return <PageSkeleton />;
  if (!business) {
    return <EmptyState icon={CalendarClock} title={tr("Set up your business first")} text={tr("You need a business profile before you can take bookings.")} />;
  }
  if (!hasOrdering(business) || missing) {
    return (
      <div>
        <PageHeader title={tr("Appointments")} />
        <div className="card p-6 text-sm text-ink-700">
          {tr("Appointments need the latest database update (020). Run supabase/apply_pending.sql in Supabase, then reload this page.")}
        </div>
      </div>
    );
  }

  return (
    <div>
      <PageHeader
        title={tr("Appointments")}
        subtitle={tr("Bookings from the app with your professionals. Confirm requests so customers know they're set.")}
        actions={
          <Link href="/dashboard/ordering#appointments" className="btn-secondary">
            <Settings2 className="w-4 h-4" /> {tr("Settings")}
          </Link>
        }
      />

      {!business.offers_appointments && list.length === 0 ? (
        <div className="card">
          <EmptyState
            icon={CalendarClock}
            title={tr("Let customers book with you")}
            text={tr("Turn on appointments, add the duration of your services and your team. Customers pick a free time in the app.")}
            action={
              <Link href="/dashboard/ordering#appointments" className="btn-primary">
                {tr("Turn on appointments")}
              </Link>
            }
          />
        </div>
      ) : (
        <>
          <div className="flex flex-wrap items-center gap-3 mb-5">
            <Segmented<View>
              value={current}
              onChange={setView}
              options={[
                { value: "requests", label: `${tr("Requests")} · ${requests.length}` },
                { value: "upcoming", label: `${tr("Upcoming")} · ${upcoming.length}` },
                { value: "past", label: tr("History") },
              ]}
            />
          </div>

          {groups.length === 0 ? (
            <div className="card">
              <EmptyState
                icon={CalendarClock}
                title={tr(current === "requests" ? "No requests waiting" : current === "upcoming" ? "No confirmed appointments" : "Nothing here yet")}
                text={tr(current === "requests" ? "New bookings show up here with a sound." : "")}
              />
            </div>
          ) : (
            <div className="space-y-6">
              {groups.map((g) => (
                <section key={g.title}>
                  <h2 className="text-sm font-bold text-ink-500 mb-2 capitalize">{g.title}</h2>
                  <div className="card divide-y divide-ink-100">
                    {g.items.map((a) => (
                      <AppointmentRow key={a.id} a={a} staff={staff} onMove={move} />
                    ))}
                  </div>
                </section>
              ))}
            </div>
          )}
        </>
      )}
    </div>
  );
}

function AppointmentRow({
  a,
  staff,
  onMove,
}: {
  a: Appointment;
  staff: StaffMember[];
  onMove: (a: Appointment, s: AppointmentStatus, note?: string, staffId?: string | null) => Promise<void>;
}) {
  const [busy, setBusy] = useState<AppointmentStatus | null>(null);
  const [declining, setDeclining] = useState<"declined" | "cancelled" | null>(null);
  const [reason, setReason] = useState(DECLINE_REASONS[0]);
  const [who, setWho] = useState(a.staff_id ?? "");
  const start = new Date(a.starts_at);
  const end = new Date(a.ends_at);
  const started = start.getTime() <= Date.now();

  async function go(s: AppointmentStatus, note?: string) {
    setBusy(s);
    await onMove(a, s, note, s === "confirmed" && who && who !== a.staff_id ? who : null);
    setBusy(null);
    setDeclining(null);
  }

  const tone =
    a.status === "confirmed" || a.status === "completed"
      ? "bg-emerald-50 text-emerald-700"
      : a.status === "requested"
      ? "bg-ink-900 text-white"
      : "bg-red-50 text-red-600";

  return (
    <div className="p-5 flex flex-col lg:flex-row gap-4">
      <div className="w-28 shrink-0">
        <div className="text-xl font-bold tabular-nums">{fmt(start, "HH:mm")}</div>
        <div className="text-xs text-ink-400 flex items-center gap-1">
          <Clock className="w-3 h-3" /> {fmt(end, "HH:mm")} · {a.duration_minutes} min
        </div>
      </div>
      <div className="flex-1 min-w-0">
        <div className="flex flex-wrap items-center gap-2">
          <span className="font-semibold text-ink-900">{a.service_name}</span>
          <span className={cn("chip text-[11px]", tone)}>{tr(APPOINTMENT_STATUS[a.status])}</span>
        </div>
        <div className="text-sm text-ink-600 mt-1 flex flex-wrap items-center gap-x-4 gap-y-1">
          <span className="inline-flex items-center gap-1">
            <UserRound className="w-3.5 h-3.5" /> {a.customer_name}
          </span>
          {a.customer_phone && (
            <>
              <a href={telLink(a.customer_phone)} className="inline-flex items-center gap-1 hover:text-ink-900">
                <Phone className="w-3.5 h-3.5" /> {a.customer_phone}
              </a>
              <a
                href={whatsappLink(a.customer_phone, tr("Hi {name}, about your appointment on {when}: ", { name: a.customer_name.split(" ")[0], when: fmt(start, "EEE, MMM d") + " " + fmt(start, "HH:mm") }))}
                target="_blank"
                rel="noreferrer"
                className="inline-flex items-center gap-1 text-xs font-semibold text-ink-500 hover:text-ink-900"
              >
                <MessageCircle className="w-3.5 h-3.5" /> WhatsApp
              </a>
            </>
          )}
          {a.staff_name && <span className="text-ink-500">{tr("with {name}", { name: a.staff_name })}</span>}
        </div>
        {(a.price != null || a.promotion_title) && (
          <div className="text-sm mt-1.5 flex flex-wrap items-center gap-x-3 text-ink-700">
            {a.price != null && (
              <span className="font-semibold tabular-nums">
                {Number(a.discount) > 0 && <span className="line-through text-ink-300 font-normal mr-1.5">{money(a.price, a.currency)}</span>}
                {money(a.total ?? a.price, a.currency)}
              </span>
            )}
            {a.promotion_title && (
              <span className="inline-flex items-center gap-1 text-ink-500">
                <Tag className="w-3.5 h-3.5" /> {a.promotion_title}
                {a.promotion_manual && ` · ${tr("Apply this deal when you charge")}`}
              </span>
            )}
          </div>
        )}
        {a.notes && <p className="mt-2 rounded-2xl bg-tint-sand px-3 py-2 text-sm text-ink-800">“{a.notes}”</p>}
        {a.status_note && !["requested", "confirmed"].includes(a.status) && <p className="text-xs text-ink-400 mt-1">{a.status_note}</p>}
      </div>

      <div className="lg:w-72 shrink-0">
        {declining ? (
          <div className="space-y-2">
            <select value={reason} onChange={(e) => setReason(e.target.value)} className="input !py-2 text-sm">
              {DECLINE_REASONS.map((r) => (
                <option key={r} value={r}>
                  {tr(r)}
                </option>
              ))}
            </select>
            <div className="flex gap-2">
              <button onClick={() => setDeclining(null)} className="btn-secondary flex-1 justify-center">
                {tr("Back")}
              </button>
              <button onClick={() => go(declining, tr(reason))} disabled={!!busy} className="btn-primary flex-1 justify-center !bg-red-600">
                {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <X className="w-4 h-4" />}
                {tr(declining === "declined" ? "Decline" : "Cancel")}
              </button>
            </div>
          </div>
        ) : a.status === "requested" ? (
          <div className="space-y-2">
            {staff.length > 1 && (
              <select value={who} onChange={(e) => setWho(e.target.value)} className="input !py-2 text-sm" aria-label={tr("Professional")}>
                {!a.staff_id && <option value="">{tr("Anyone")}</option>}
                {staff
                  .filter((s) => s.active)
                  .map((s) => (
                    <option key={s.id} value={s.id}>
                      {s.name}
                    </option>
                  ))}
              </select>
            )}
            <div className="flex gap-2">
              <button onClick={() => setDeclining("declined")} className="btn-secondary">
                {tr("Decline")}
              </button>
              <button onClick={() => go("confirmed")} disabled={!!busy} className="btn-primary flex-1 justify-center">
                {busy === "confirmed" ? <Loader2 className="w-4 h-4 animate-spin" /> : <Check className="w-4 h-4" />}
                {tr("Confirm")}
              </button>
            </div>
          </div>
        ) : a.status === "confirmed" ? (
          <div className="flex flex-wrap gap-2 lg:justify-end">
            {started ? (
              <>
                <button onClick={() => go("no_show")} disabled={!!busy} className="btn-secondary">
                  {busy === "no_show" && <Loader2 className="w-4 h-4 animate-spin" />}
                  {tr("No-show")}
                </button>
                <button onClick={() => go("completed")} disabled={!!busy} className="btn-primary">
                  {busy === "completed" ? <Loader2 className="w-4 h-4 animate-spin" /> : <Check className="w-4 h-4" />}
                  {tr("Done")}
                </button>
              </>
            ) : (
              <button onClick={() => setDeclining("cancelled")} className="btn-secondary">
                {tr("Cancel appointment")}
              </button>
            )}
          </div>
        ) : null}
      </div>
    </div>
  );
}

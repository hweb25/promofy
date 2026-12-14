"use client";

import { tr } from "@/lib/i18n";

import { useCallback, useEffect, useRef, useState } from "react";
import Link from "next/link";
import toast from "react-hot-toast";
import {
  Bike, CalendarClock, Clock, ImagePlus, Loader2, MapPin, Pencil, Plus, ShoppingBag, Trash2, UserRound, Wallet, X,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import { EmptyState, PageHeader, PageSkeleton } from "@/components/ui";
import HoursEditor, { DEFAULT_HOURS, hasAnyHours, Toggle, type Hours } from "@/components/HoursEditor";
import { currencyOf, fetchStaff, hasOrdering, money, PAYMENT } from "@/lib/orders";
import type { Business, PaymentMethod, StaffMember } from "@/types";

interface Service {
  id: string;
  name: string;
  price: number | null;
  duration_minutes: number | null;
}

const SLOT_STEPS = [10, 15, 20, 30, 45, 60, 90, 120];
const LEAD_TIMES = [0, 30, 60, 120, 240, 1440, 2880];
const DAYS_AHEAD = [7, 14, 30, 60, 90, 180];

function leadLabel(m: number): string {
  if (m === 0) return tr("No minimum");
  if (m < 60) return tr("{n} min before", { n: m });
  if (m < 1440) return tr("{n} h before", { n: m / 60 });
  return m === 1440 ? tr("1 day before") : tr("{n} days before", { n: m / 1440 });
}

function num(s: string): number {
  return Number(s.replace(",", "."));
}

export default function OrderingPage() {
  const { business, loading, refresh } = useBusiness();

  if (loading) return <PageSkeleton />;
  if (!business) {
    return <EmptyState icon={ShoppingBag} title={tr("Set up your business first")} text={tr("You need a business profile before you can take orders.")} />;
  }
  if (!hasOrdering(business)) {
    return (
      <div>
        <PageHeader title={tr("Ordering & bookings")} />
        <div className="card p-6 text-sm text-ink-700">
          {tr("Pickup, delivery and appointments need the latest database update (020). Run supabase/apply_pending.sql in Supabase, then reload this page.")}
        </div>
      </div>
    );
  }
  return <Settings key={business.id} business={business} refresh={refresh} />;
}

function Settings({ business, refresh }: { business: Business; refresh: () => Promise<void> }) {
  const euro = currencyOf(business) === "EUR";
  const cur = currencyOf(business);
  const hasLocation = !!(business as { location?: unknown }).location;

  const [pickup, setPickup] = useState(!!business.offers_pickup);
  const [delivery, setDelivery] = useState(!!business.offers_delivery);
  const [appointments, setAppointments] = useState(!!business.offers_appointments);
  const [pickupMin, setPickupMin] = useState(String(business.pickup_minutes ?? 20));
  const [deliveryMin, setDeliveryMin] = useState(String(business.delivery_minutes ?? 45));
  const [radius, setRadius] = useState(String(business.delivery_radius_km ?? 3));
  const [fee, setFee] = useState(String(business.delivery_fee ?? 0));
  const [minOrder, setMinOrder] = useState(String(business.delivery_min_order ?? 0));
  const [payments, setPayments] = useState<PaymentMethod[]>(business.payment_methods?.length ? business.payment_methods : ["cash", "card"]);
  const [hours, setHours] = useState<Hours>((business.operating_hours as Hours) ?? {});
  const [slot, setSlot] = useState(business.slot_minutes ?? 30);
  const [lead, setLead] = useState(business.booking_lead_minutes ?? 60);
  const [ahead, setAhead] = useState(business.booking_days_ahead ?? 30);
  const [autoConfirm, setAutoConfirm] = useState(!!business.auto_confirm_appointments);
  const [saving, setSaving] = useState(false);
  const [dirty, setDirty] = useState(false);

  const [services, setServices] = useState<Service[]>([]);
  const [staff, setStaff] = useState<StaffMember[]>([]);
  const [editing, setEditing] = useState<StaffMember | "new" | null>(null);

  const touch = <T,>(set: (v: T) => void) => (v: T) => {
    set(v);
    setDirty(true);
  };

  const loadTeam = useCallback(async () => {
    const [{ data }, team] = await Promise.all([
      supabase
        .from("menu_items")
        .select("id, name, price, duration_minutes")
        .eq("business_id", business.id)
        .not("duration_minutes", "is", null)
        .order("sort_order"),
      fetchStaff(business.id),
    ]);
    setServices((data as Service[]) ?? []);
    setStaff(team);
  }, [business.id]);

  useEffect(() => {
    loadTeam();
  }, [loadTeam]);

  useEffect(() => {
    if (window.location.hash === "#appointments") {
      setTimeout(() => document.getElementById("appointments")?.scrollIntoView({ behavior: "smooth", block: "start" }), 200);
    }
  }, []);

  useEffect(() => {
    if (!dirty) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    window.addEventListener("beforeunload", warn);
    return () => window.removeEventListener("beforeunload", warn);
  }, [dirty]);

  function togglePayment(p: PaymentMethod) {
    setDirty(true);
    setPayments((xs) => (xs.includes(p) ? (xs.length > 1 ? xs.filter((x) => x !== p) : xs) : [...xs, p]));
  }

  async function save() {
    const pm = Math.round(num(pickupMin));
    const dm = Math.round(num(deliveryMin));
    const r = num(radius);
    const f = num(fee);
    const mo = num(minOrder);
    if (!(pm >= 5 && pm <= 240)) return toast.error(tr("Pickup time must be between 5 and 240 minutes"));
    if (!(dm >= 10 && dm <= 240)) return toast.error(tr("Delivery time must be between 10 and 240 minutes"));
    if (!(r >= 0.5 && r <= 50)) return toast.error(tr("Delivery area must be between 0.5 and 50 km"));
    if (!(f >= 0 && f < 10000)) return toast.error(tr("Check the delivery fee"));
    if (!(mo >= 0 && mo < 100000)) return toast.error(tr("Check the minimum order"));
    for (const [day, v] of Object.entries(hours)) {
      if (v && v.open === v.close) return toast.error(tr("Opening and closing time are the same on {day}", { day: tr(day.charAt(0).toUpperCase() + day.slice(1)) }));
    }
    setSaving(true);
    const { error } = await supabase
      .from("businesses")
      .update({
        offers_pickup: pickup,
        offers_delivery: delivery,
        offers_appointments: appointments,
        pickup_minutes: pm,
        delivery_minutes: dm,
        delivery_radius_km: Math.round(r * 10) / 10,
        delivery_fee: Math.round(f * 100) / 100,
        delivery_min_order: Math.round(mo * 100) / 100,
        payment_methods: payments,
        operating_hours: hours,
        slot_minutes: slot,
        booking_lead_minutes: lead,
        booking_days_ahead: ahead,
        auto_confirm_appointments: autoConfirm,
      })
      .eq("id", business.id);
    setSaving(false);
    if (error) return toast.error(tr("Couldn't save. Try again."));
    setDirty(false);
    toast.success(tr("Saved. The app shows it right away."));
    refresh();
  }

  const unit = euro ? "€" : "$";

  return (
    <div>
      <PageHeader
        title={tr("Ordering & bookings")}
        subtitle={tr("Choose how customers can buy from you in the app. They pay you directly when they pick up or receive their order: Promofy charges no commission.")}
        actions={
          <>
            <Link href="/dashboard/orders" className="btn-secondary">
              <ShoppingBag className="w-4 h-4" /> {tr("Orders")}
            </Link>
            <Link href="/dashboard/appointments" className="btn-secondary">
              <CalendarClock className="w-4 h-4" /> {tr("Appointments")}
            </Link>
          </>
        }
      />

      <div className="grid lg:grid-cols-2 gap-5">
        {/* Pickup */}
        <section className="card p-6">
          <Head icon={ShoppingBag} title={tr("Pickup")} text={tr("Customers order in the app and come to collect it. Great for cafés, bakeries and restaurants.")} on={pickup} onChange={touch(setPickup)} />
          {pickup && (
            <div className="mt-5 grid grid-cols-2 gap-3">
              <Field label={tr("Usual prep time")} suffix="min">
                <input inputMode="numeric" value={pickupMin} onChange={(e) => touch(setPickupMin)(e.target.value.replace(/[^0-9]/g, ""))} className="input pr-12" />
              </Field>
            </div>
          )}
        </section>

        {/* Delivery */}
        <section className="card p-6">
          <Head
            icon={Bike}
            title={tr("Delivery")}
            text={tr("You deliver with your own staff or couriers. You set the area and the fee, and you keep 100% of it.")}
            on={delivery}
            onChange={touch(setDelivery)}
          />
          {delivery && (
            <>
              {!hasLocation && (
                <p className="mt-4 rounded-2xl bg-tint-coral px-4 py-3 text-sm text-ink-800 flex gap-2">
                  <MapPin className="w-4 h-4 shrink-0 mt-0.5" />
                  <span>
                    {tr("Put your business on the map first, so we can check the delivery area.")}{" "}
                    <Link href="/dashboard/settings" className="font-semibold underline">
                      {tr("Settings")}
                    </Link>
                  </span>
                </p>
              )}
              <div className="mt-5 grid grid-cols-2 gap-3">
                <Field label={tr("Delivery area")} suffix="km">
                  <input inputMode="decimal" value={radius} onChange={(e) => touch(setRadius)(e.target.value.replace(/[^0-9.,]/g, ""))} className="input pr-12" />
                </Field>
                <Field label={tr("Usual delivery time")} suffix="min">
                  <input inputMode="numeric" value={deliveryMin} onChange={(e) => touch(setDeliveryMin)(e.target.value.replace(/[^0-9]/g, ""))} className="input pr-12" />
                </Field>
                <Field label={tr("Delivery fee")} suffix={unit}>
                  <input inputMode="decimal" value={fee} onChange={(e) => touch(setFee)(e.target.value.replace(/[^0-9.,]/g, ""))} className="input pr-12" />
                </Field>
                <Field label={tr("Minimum order")} suffix={unit}>
                  <input inputMode="decimal" value={minOrder} onChange={(e) => touch(setMinOrder)(e.target.value.replace(/[^0-9.,]/g, ""))} className="input pr-12" />
                </Field>
              </div>
              <p className="text-xs text-ink-400 mt-3">
                {num(fee) > 0
                  ? tr("Customers pay {fee} for delivery, unless a promotion gives free delivery.", { fee: money(num(fee), cur) })
                  : tr("Delivery is free for customers.")}
              </p>
            </>
          )}
        </section>

        {/* Payment */}
        <section className="card p-6">
          <Head icon={Wallet} title={tr("How customers pay you")} text={tr("They pay when they pick up or receive their order, or at the appointment. Nothing goes through Promofy.")} />
          <div className="mt-5 flex flex-wrap gap-2">
            {(Object.keys(PAYMENT) as PaymentMethod[]).map((p) => (
              <button
                key={p}
                type="button"
                onClick={() => togglePayment(p)}
                className={cn("chip !px-4 !py-2 text-sm font-semibold border", payments.includes(p) ? "bg-ink-900 text-white border-ink-900" : "bg-white text-ink-600 border-ink-200")}
              >
                {tr(PAYMENT[p])}
              </button>
            ))}
          </div>
        </section>

        {/* Hours */}
        <section className="card p-6 lg:row-span-2">
          <Head icon={Clock} title={tr("Opening hours")} text={tr("Orders come in only while you're open; customers can also order ahead for later.")} />
          <div className="mt-4">
            <HoursEditor value={hours} onChange={touch(setHours)} />
          </div>
          {!hasAnyHours(hours) && (
            <div className="mt-3 flex flex-wrap items-center gap-2 text-xs text-ink-500">
              <span>{tr("No hours set: orders are accepted at any time and appointments use Monday to Saturday, 9:00 to 19:00.")}</span>
              <button type="button" onClick={() => touch(setHours)({ ...DEFAULT_HOURS })} className="font-semibold text-ink-900 underline">
                {tr("Use these hours")}
              </button>
            </div>
          )}
        </section>

        {/* Appointments */}
        <section id="appointments" className="card p-6 lg:col-span-2 scroll-mt-6">
          <Head
            icon={CalendarClock}
            title={tr("Appointments")}
            text={tr("Customers pick a service, a professional and a free time. Perfect for barbers, salons, spas, dentists and clinics.")}
            on={appointments}
            onChange={touch(setAppointments)}
          />
          {appointments && (
            <div className="mt-6 space-y-6">
              <div className="grid sm:grid-cols-2 lg:grid-cols-4 gap-3">
                <div>
                  <label className="label" htmlFor="slot">{tr("Times every")}</label>
                  <select id="slot" value={slot} onChange={(e) => touch(setSlot)(Number(e.target.value))} className="input">
                    {SLOT_STEPS.map((s) => (
                      <option key={s} value={s}>
                        {s} min
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="label" htmlFor="lead">{tr("Book at least")}</label>
                  <select id="lead" value={lead} onChange={(e) => touch(setLead)(Number(e.target.value))} className="input">
                    {LEAD_TIMES.map((m) => (
                      <option key={m} value={m}>
                        {leadLabel(m)}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="label" htmlFor="ahead">{tr("Book up to")}</label>
                  <select id="ahead" value={ahead} onChange={(e) => touch(setAhead)(Number(e.target.value))} className="input">
                    {DAYS_AHEAD.map((d) => (
                      <option key={d} value={d}>
                        {tr("{n} days ahead", { n: d })}
                      </option>
                    ))}
                  </select>
                </div>
                <div>
                  <span className="label">{tr("Confirm automatically")}</span>
                  <div className="flex items-center gap-3 h-[46px]">
                    <Toggle on={autoConfirm} onChange={touch(setAutoConfirm)} label={tr("Confirm automatically")} />
                    <span className="text-sm text-ink-500">{tr(autoConfirm ? "Bookings are confirmed at once" : "You confirm each request")}</span>
                  </div>
                </div>
              </div>

              {/* Services */}
              <div>
                <div className="flex items-center justify-between gap-3 mb-2">
                  <h3 className="font-semibold text-ink-900">{tr("Services")}</h3>
                  <Link href="/dashboard/menu" className="text-xs font-semibold text-ink-500 hover:text-ink-900">
                    {tr("Edit in Menu & prices")}
                  </Link>
                </div>
                {services.length === 0 ? (
                  <p className="rounded-2xl bg-tint-sand px-4 py-3 text-sm text-ink-800">
                    {tr("Add a duration (for example 45 min) to your services in Menu & prices. Items with a duration can be booked.")}
                  </p>
                ) : (
                  <div className="flex flex-wrap gap-2">
                    {services.map((s) => (
                      <span key={s.id} className="chip bg-ink-50 text-ink-700 !px-3 !py-1.5 text-sm">
                        {s.name} · {s.duration_minutes} min{s.price != null ? ` · ${money(s.price, cur)}` : ""}
                      </span>
                    ))}
                  </div>
                )}
              </div>

              {/* Team */}
              <div>
                <div className="flex items-center justify-between gap-3 mb-2">
                  <div>
                    <h3 className="font-semibold text-ink-900">{tr("Your team")}</h3>
                    <p className="text-xs text-ink-400">{tr("Without a team, you take one appointment at a time.")}</p>
                  </div>
                  <button type="button" onClick={() => setEditing("new")} className="btn-secondary">
                    <Plus className="w-4 h-4" /> {tr("Add professional")}
                  </button>
                </div>
                {staff.length > 0 && (
                  <div className="divide-y divide-ink-100 rounded-3xl border border-ink-100">
                    {staff.map((s) => (
                      <div key={s.id} className="flex items-center gap-3 px-4 py-3">
                        <StaffPhoto s={s} />
                        <div className="flex-1 min-w-0">
                          <div className="font-semibold text-ink-900 flex items-center gap-2">
                            {s.name}
                            {!s.active && <span className="chip bg-ink-100 text-ink-500 text-[11px]">{tr("Hidden")}</span>}
                          </div>
                          <div className="text-xs text-ink-500 truncate">
                            {[s.title, s.service_ids.length ? tr("{n} services", { n: s.service_ids.length }) : tr("All services"), hasAnyHours(s.hours as Hours) ? tr("Own hours") : null]
                              .filter(Boolean)
                              .join(" · ")}
                          </div>
                        </div>
                        <button type="button" onClick={() => setEditing(s)} className="btn-ghost" aria-label={tr("Edit")}>
                          <Pencil className="w-4 h-4" />
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            </div>
          )}
        </section>
      </div>

      <div className="sticky bottom-5 z-30 mt-6 flex justify-end pointer-events-none">
        <button onClick={save} disabled={saving || !dirty} className="btn-primary pointer-events-auto shadow-lg disabled:opacity-60">
          {saving && <Loader2 className="w-4 h-4 animate-spin" />}
          {tr(dirty ? "Save changes" : "Saved")}
        </button>
      </div>

      {editing && (
        <StaffEditor
          business={business}
          member={editing === "new" ? null : editing}
          services={services}
          nextOrder={staff.length}
          onClose={() => setEditing(null)}
          onSaved={() => {
            setEditing(null);
            loadTeam();
          }}
        />
      )}
    </div>
  );
}

function Head({
  icon: Icon,
  title,
  text,
  on,
  onChange,
}: {
  icon: typeof ShoppingBag;
  title: string;
  text: string;
  on?: boolean;
  onChange?: (v: boolean) => void;
}) {
  return (
    <div className="flex items-start gap-4">
      <span className="w-11 h-11 rounded-full bg-tint-peach flex items-center justify-center shrink-0">
        <Icon className="w-5 h-5 text-ink-900" />
      </span>
      <div className="flex-1 min-w-0">
        <h2 className="card-title">{title}</h2>
        <p className="text-sm text-ink-500 mt-0.5">{text}</p>
      </div>
      {onChange && <Toggle on={!!on} onChange={onChange} label={title} />}
    </div>
  );
}

function Field({ label, suffix, children }: { label: string; suffix: string; children: React.ReactNode }) {
  return (
    <div>
      <span className="label">{label}</span>
      <div className="relative">
        {children}
        <span className="absolute right-4 top-1/2 -translate-y-1/2 text-sm text-ink-400 pointer-events-none">{suffix}</span>
      </div>
    </div>
  );
}

function StaffPhoto({ s, size = 40 }: { s: Pick<StaffMember, "name" | "photo_url">; size?: number }) {
  if (s.photo_url) {
    // eslint-disable-next-line @next/next/no-img-element
    return <img src={s.photo_url} alt="" style={{ width: size, height: size }} className="rounded-full object-cover bg-ink-50 shrink-0" />;
  }
  return (
    <span style={{ width: size, height: size }} className="rounded-full bg-tint-blush flex items-center justify-center shrink-0 text-ink-700">
      <UserRound className="w-1/2 h-1/2" />
    </span>
  );
}

function StaffEditor({
  business,
  member,
  services,
  nextOrder,
  onClose,
  onSaved,
}: {
  business: Business;
  member: StaffMember | null;
  services: Service[];
  nextOrder: number;
  onClose: () => void;
  onSaved: () => void;
}) {
  const [name, setName] = useState(member?.name ?? "");
  const [title, setTitle] = useState(member?.title ?? "");
  const [bio, setBio] = useState(member?.bio ?? "");
  const [photo, setPhoto] = useState(member?.photo_url ?? "");
  const [serviceIds, setServiceIds] = useState<string[]>(member?.service_ids ?? []);
  const [ownHours, setOwnHours] = useState(hasAnyHours(member?.hours as Hours));
  const [hours, setHours] = useState<Hours>(
    hasAnyHours(member?.hours as Hours) ? (member!.hours as Hours) : hasAnyHours(business.operating_hours as Hours) ? (business.operating_hours as Hours) : DEFAULT_HOURS
  );
  const [active, setActive] = useState(member?.active ?? true);
  const [busy, setBusy] = useState<"save" | "delete" | "upload" | null>(null);
  const fileRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    document.body.style.overflow = "hidden";
    return () => {
      window.removeEventListener("keydown", onKey);
      document.body.style.overflow = "";
    };
  }, [onClose]);

  async function upload(file: File) {
    if (!file.type.startsWith("image/")) return toast.error(tr("Please choose an image file"));
    if (file.size > 5 * 1024 * 1024) return toast.error(tr("Image must be under 5 MB"));
    setBusy("upload");
    const ext = file.name.split(".").pop()?.toLowerCase().replace(/[^a-z0-9]/g, "") || "jpg";
    const path = `businesses/${business.id}/staff_${Date.now()}.${ext}`;
    const { error } = await supabase.storage.from("business-assets").upload(path, file, { upsert: true, contentType: file.type });
    setBusy(null);
    if (error) return toast.error(tr("Upload failed: {msg}", { msg: error.message }));
    setPhoto(supabase.storage.from("business-assets").getPublicUrl(path).data.publicUrl);
  }

  async function save() {
    const n = name.trim();
    if (!n) return toast.error(tr("Write a name"));
    const row = {
      name: n.slice(0, 80),
      title: title.trim().slice(0, 80) || null,
      bio: bio.trim().slice(0, 300) || null,
      photo_url: photo || null,
      service_ids: serviceIds.filter((id) => services.some((s) => s.id === id)),
      hours: ownHours ? hours : {},
      active,
    };
    setBusy("save");
    const { error } = member
      ? await supabase.from("business_staff").update(row).eq("id", member.id)
      : await supabase.from("business_staff").insert({ ...row, business_id: business.id, sort_order: nextOrder });
    setBusy(null);
    if (error) return toast.error(/50/.test(error.message) ? tr("You can have up to 50 professionals.") : tr("Couldn't save. Try again."));
    toast.success(tr(member ? "Saved" : "Added"));
    onSaved();
  }

  async function remove() {
    if (!member) return;
    if (!window.confirm(tr("Remove {name} from your team? Their past appointments stay in your history.", { name: member.name }))) return;
    setBusy("delete");
    const { error } = await supabase.from("business_staff").delete().eq("id", member.id);
    setBusy(null);
    if (error) return toast.error(tr("Couldn't delete. Try again."));
    toast.success(tr("Removed"));
    onSaved();
  }

  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center p-0 sm:p-6">
      <div className="absolute inset-0 bg-ink-950/50 backdrop-blur-sm" onClick={onClose} />
      <div className="relative bg-white w-full sm:max-w-xl rounded-t-[26px] sm:rounded-[26px] max-h-[92vh] overflow-y-auto p-6 animate-fade-up">
        <div className="flex items-center justify-between mb-5">
          <h2 className="text-xl font-semibold tracking-[-0.02em] text-ink-900">{tr(member ? "Edit professional" : "New professional")}</h2>
          <button onClick={onClose} className="btn-ghost" aria-label={tr("Close")}>
            <X className="w-5 h-5" />
          </button>
        </div>

        <div className="space-y-4">
          <div className="flex items-center gap-4">
            <StaffPhoto s={{ name, photo_url: photo }} size={64} />
            <input ref={fileRef} type="file" accept="image/*" className="hidden" onChange={(e) => e.target.files?.[0] && upload(e.target.files[0])} />
            <button type="button" onClick={() => fileRef.current?.click()} disabled={busy === "upload"} className="btn-secondary">
              {busy === "upload" ? <Loader2 className="w-4 h-4 animate-spin" /> : <ImagePlus className="w-4 h-4" />}
              {tr(photo ? "Change photo" : "Add photo")}
            </button>
            {photo && (
              <button type="button" onClick={() => setPhoto("")} className="btn-ghost text-xs">
                {tr("Remove")}
              </button>
            )}
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="label" htmlFor="st-name">{tr("Name *")}</label>
              <input id="st-name" autoFocus value={name} onChange={(e) => setName(e.target.value)} maxLength={80} className="input" placeholder={tr("e.g. María")} />
            </div>
            <div>
              <label className="label" htmlFor="st-title">{tr("Role")}</label>
              <input id="st-title" value={title} onChange={(e) => setTitle(e.target.value)} maxLength={80} className="input" placeholder={tr("e.g. Barber, Therapist")} />
            </div>
          </div>
          <div>
            <label className="label" htmlFor="st-bio">{tr("About (optional)")}</label>
            <textarea id="st-bio" value={bio} onChange={(e) => setBio(e.target.value)} maxLength={300} rows={2} className="input resize-none" placeholder={tr("Experience, specialties…")} />
          </div>

          <div>
            <span className="label">{tr("Services")}</span>
            {services.length === 0 ? (
              <p className="text-sm text-ink-500">{tr("Add a duration to your services in Menu & prices first.")}</p>
            ) : (
              <>
                <div className="flex flex-wrap gap-2">
                  <button
                    type="button"
                    onClick={() => setServiceIds([])}
                    className={cn("chip !px-3 !py-1.5 text-sm border", serviceIds.length === 0 ? "bg-ink-900 text-white border-ink-900" : "bg-white text-ink-600 border-ink-200")}
                  >
                    {tr("All")}
                  </button>
                  {services.map((s) => {
                    const on = serviceIds.includes(s.id);
                    return (
                      <button
                        key={s.id}
                        type="button"
                        onClick={() => setServiceIds((xs) => (on ? xs.filter((x) => x !== s.id) : [...xs, s.id]))}
                        className={cn("chip !px-3 !py-1.5 text-sm border", on ? "bg-ink-900 text-white border-ink-900" : "bg-white text-ink-600 border-ink-200")}
                      >
                        {s.name}
                      </button>
                    );
                  })}
                </div>
              </>
            )}
          </div>

          <div>
            <div className="flex items-center justify-between gap-3">
              <div>
                <span className="label !mb-0">{tr("Own schedule")}</span>
                <p className="text-xs text-ink-400">{tr(ownHours ? "Only these hours can be booked with this person." : "Uses your opening hours.")}</p>
              </div>
              <Toggle on={ownHours} onChange={setOwnHours} label={tr("Own schedule")} />
            </div>
            {ownHours && (
              <div className="mt-2">
                <HoursEditor value={hours} onChange={setHours} />
              </div>
            )}
          </div>

          <label className="flex items-center gap-3 text-sm text-ink-800 cursor-pointer select-none">
            <input type="checkbox" checked={active} onChange={(e) => setActive(e.target.checked)} className="w-4 h-4 accent-ink-900" />
            {tr("Customers can book with this person")}
          </label>
        </div>

        <div className="flex items-center gap-2 mt-6">
          {member && (
            <button onClick={remove} disabled={!!busy} className="btn-ghost text-red-600 mr-auto">
              {busy === "delete" ? <Loader2 className="w-4 h-4 animate-spin" /> : <Trash2 className="w-4 h-4" />}
              {tr("Remove")}
            </button>
          )}
          <button onClick={onClose} className="btn-secondary ml-auto">{tr("Cancel")}</button>
          <button onClick={save} disabled={!!busy} className="btn-primary">
            {busy === "save" && <Loader2 className="w-4 h-4 animate-spin" />}
            {tr("Save")}
          </button>
        </div>
      </div>
    </div>
  );
}

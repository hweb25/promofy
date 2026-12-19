"use client";

import { tr } from "@/lib/i18n";

import { useEffect, useRef, useState } from "react";
import { format } from "date-fns";
import toast from "react-hot-toast";
import { Bike, CalendarClock, Cake, Clock, ImagePlus, Loader2, MapPin, ShoppingBag, Store, Trash2, UtensilsCrossed, X } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { cn, formatDistance, offerLabel } from "@/lib/utils";
import type { Business, Channel, MenuItem, Promotion, Weekday } from "@/types";
import { hasOrdering } from "@/lib/orders";
import { LEVEL_NAMES, LEVEL_POINTS } from "@/lib/levels";
import { statusOf } from "@/lib/application";

const DAYS: { key: Weekday; short: string }[] = [
  { key: "monday", short: "Mon" },
  { key: "tuesday", short: "Tue" },
  { key: "wednesday", short: "Wed" },
  { key: "thursday", short: "Thu" },
  { key: "friday", short: "Fri" },
  { key: "saturday", short: "Sat" },
  { key: "sunday", short: "Sun" },
];

const TEMPLATES = [
  { t: "Happy Hour 2x1", d: "Two drinks for the price of one, every afternoon.", dt: "bogo", dv: "", from: "17:00", to: "19:00" },
  { t: "20% Off Your Bill", d: "Show this offer and get 20% off your total.", dt: "percentage", dv: "20", from: "", to: "" },
  { t: "Free Dessert", d: "Free dessert with any main course.", dt: "free_item", dv: "", from: "", to: "" },
  { t: "$5 Off Lunch", d: "Get $5 off any lunch combo.", dt: "fixed", dv: "5", from: "12:00", to: "16:00" },
  { t: "Weekend Special", d: "15% off everything this weekend only.", dt: "percentage", dv: "15", from: "", to: "", days: ["saturday", "sunday"] as Weekday[] },
  { t: "3x2 on drinks", d: "Take three drinks and pay for two.", dt: "three_for_two", dv: "", from: "", to: "" },
  { t: "Birthday gift", d: "A free dessert in the week of your birthday.", dt: "birthday", dv: "", from: "", to: "" },
];

type DiscountType = Promotion["discount_type"];

export const OFFER_KINDS: { v: DiscountType; l: string }[] = [
  { v: "percentage", l: "% off" },
  { v: "fixed", l: "$ off" },
  { v: "bogo", l: "2x1" },
  { v: "three_for_two", l: "3x2" },
  { v: "free_item", l: "Free item" },
  { v: "birthday", l: "Birthday" },
];

/** Where a deal can be used (migration 020). */
const CHANNELS: { v: Channel; l: string; icon: typeof Store; flag?: keyof Business }[] = [
  { v: "in_store", l: "In store", icon: Store },
  { v: "pickup", l: "Pickup", icon: ShoppingBag, flag: "offers_pickup" },
  { v: "delivery", l: "Delivery", icon: Bike, flag: "offers_delivery" },
  { v: "appointment", l: "Appointments", icon: CalendarClock, flag: "offers_appointments" },
];

/** Title and description for a deal on one menu item. */
export function itemDealText(type: DiscountType, name: string, value?: string): { title: string; description: string } {
  const v = value && parseFloat(value) > 0 ? String(parseFloat(value)) : "";
  switch (type) {
    case "percentage":
      return { title: tr(v ? "{v}% off {name}" : "Discount on {name}", { v, name }), description: tr("Show this coupon and get {v}% off your {name}.", { v: v || "…", name }) };
    case "fixed":
      return { title: tr(v ? "${v} off {name}" : "Discount on {name}", { v, name }), description: tr("Show this coupon and get ${v} off your {name}.", { v: v || "…", name }) };
    case "bogo":
      return { title: tr("2x1 on {name}", { name }), description: tr("Order two {name} and pay for one.", { name }) };
    case "three_for_two":
      return { title: tr("3x2 on {name}", { name }), description: tr("Take three {name} and pay for two.", { name }) };
    case "free_item":
      return { title: tr("Free {name}", { name }), description: tr("Show this coupon and get your {name} free.", { name }) };
    case "birthday":
      return {
        title: tr("Free {name} on your birthday", { name }),
        description: tr("For your birthday: {name} on the house. Valid from 7 days before to 7 days after your birthday.", { name }),
      };
    default:
      return { title: name, description: "" };
  }
}

const toLocal = (iso: string) => format(new Date(iso), "yyyy-MM-dd'T'HH:mm");

export interface EditorProps {
  business: Business;
  promo: Promotion | null; // null = create
  onClose: () => void;
  onSaved: () => void;
  canActivate: boolean;
  /** Start a new deal from a menu item (Menu page → "Create promotion"). */
  seed?: { item: MenuItem; type: DiscountType };
}

export default function PromotionEditor({ business, promo, onClose, onSaved, canActivate, seed }: EditorProps) {
  const seeded = seed ? itemDealText(seed.type, seed.item.name) : null;
  const [title, setTitle] = useState(promo?.title ?? seeded?.title ?? "");
  const [description, setDescription] = useState(promo?.description ?? seeded?.description ?? "");
  const [discountType, setDiscountType] = useState<DiscountType>(promo?.discount_type ?? seed?.type ?? "percentage");
  const [menuItemId, setMenuItemId] = useState<string | null>(promo?.menu_item_id ?? seed?.item.id ?? null);
  const [menu, setMenu] = useState<MenuItem[] | null>(null);
  const [discountValue, setDiscountValue] = useState(promo?.discount_value != null ? String(promo.discount_value) : "");
  const [originalPrice, setOriginalPrice] = useState(
    promo?.original_price != null ? String(promo.original_price) : seed?.item.price != null ? String(seed.item.price) : ""
  );
  const [startsAt, setStartsAt] = useState(promo ? toLocal(promo.starts_at) : format(new Date(), "yyyy-MM-dd'T'HH:mm"));
  const [endsAt, setEndsAt] = useState(
    promo ? toLocal(promo.ends_at) : format(new Date(Date.now() + (seed?.type === "birthday" ? 365 : 7) * 86400000), "yyyy-MM-dd'T'HH:mm")
  );
  const [days, setDays] = useState<Weekday[]>(promo?.active_days?.length ? promo.active_days : DAYS.map((d) => d.key));
  const [timeStart, setTimeStart] = useState(promo?.active_time_start?.slice(0, 5) ?? "");
  const [timeEnd, setTimeEnd] = useState(promo?.active_time_end?.slice(0, 5) ?? "");
  const [maxTotal, setMaxTotal] = useState(promo?.max_total_redemptions != null ? String(promo.max_total_redemptions) : "");
  const [maxPerUser, setMaxPerUser] = useState(String(promo?.max_per_user ?? 1));
  const [minLevel, setMinLevel] = useState<number>(promo?.min_level ?? 1);
  const [imageUrl, setImageUrl] = useState<string | null>(promo?.image_url ?? seed?.item.image_url ?? null);
  const ordering = hasOrdering(business);
  const [channels, setChannels] = useState<Channel[]>(
    promo?.channels?.length
      ? promo.channels
      : seed?.item.duration_minutes && business.offers_appointments
      ? ["appointment"]
      : ["in_store"]
  );
  const [minOrder, setMinOrder] = useState(promo?.min_order != null ? String(promo.min_order) : "");
  const [uploading, setUploading] = useState(false);
  const [saving, setSaving] = useState<"draft" | "publish" | null>(null);
  const fileRef = useRef<HTMLInputElement>(null);

  // The menu, for "From your menu" (new deals only).
  useEffect(() => {
    if (promo) return;
    supabase
      .from("menu_items")
      .select("*")
      .eq("business_id", business.id)
      .order("section")
      .order("sort_order")
      .then(({ data }) => setMenu((data as MenuItem[]) ?? []));
  }, [business.id, promo]);

  const linkedItem = menu?.find((m) => m.id === menuItemId) ?? (seed && seed.item.id === menuItemId ? seed.item : null);

  /** Pick a dish: fill in its name, photo and price for the chosen offer. */
  function pickItem(id: string) {
    const item = menu?.find((m) => m.id === id) ?? null;
    setMenuItemId(item?.id ?? null);
    if (!item) return;
    const t = itemDealText(discountType, item.name, discountValue);
    setTitle(t.title.slice(0, 60));
    setDescription(t.description.slice(0, 240));
    if (item.price != null) setOriginalPrice(String(item.price));
    if (item.image_url) setImageUrl(item.image_url);
  }

  /** Changing the kind of offer rewrites the text when it came from a dish. */
  function chooseType(t: DiscountType) {
    setDiscountType(t);
    if (t === "free_delivery") {
      setChannels(["delivery"]);
      if (!title.trim()) setTitle(tr("Free delivery"));
      if (!description.trim()) setDescription(tr("Order delivery in the app and we bring it to you at no delivery cost."));
    } else if (discountType === "free_delivery") {
      setChannels(["in_store"]);
    }
    if (t === "birthday" && !promo) setEndsAt(format(new Date(Date.now() + 365 * 86400000), "yyyy-MM-dd'T'HH:mm"));
    if (linkedItem) {
      const x = itemDealText(t, linkedItem.name, discountValue);
      setTitle(x.title.slice(0, 60));
      setDescription(x.description.slice(0, 240));
    }
  }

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
    setUploading(true);
    const ext = file.name.split(".").pop()?.toLowerCase() || "jpg";
    const path = `businesses/${business.id}/promo_${Date.now()}.${ext}`;
    const { error } = await supabase.storage.from("business-assets").upload(path, file, { upsert: true, contentType: file.type });
    setUploading(false);
    if (error) return toast.error(tr("Upload failed: {msg}", { msg: error.message }));
    setImageUrl(supabase.storage.from("business-assets").getPublicUrl(path).data.publicUrl);
  }

  function applyTemplate(t: (typeof TEMPLATES)[number]) {
    setTitle(tr(t.t));
    setDescription(tr(t.d));
    setDiscountType(t.dt as DiscountType);
    if (t.dt === "birthday") setEndsAt(format(new Date(Date.now() + 365 * 86400000), "yyyy-MM-dd'T'HH:mm"));
    setDiscountValue(t.dv);
    setTimeStart(t.from);
    setTimeEnd(t.to);
    setDays(t.days ?? DAYS.map((d) => d.key));
  }

  async function save(mode: "draft" | "publish") {
    if (!title.trim() || !description.trim()) return toast.error(tr("Add a title and description"));
    if (new Date(endsAt) <= new Date(startsAt)) return toast.error(tr("End date must be after the start date"));
    if (!days.length) return toast.error(tr("Pick at least one active day"));
    if (ordering && !channels.length) return toast.error(tr("Choose where the deal can be used"));
    if (minOrder && !(parseFloat(minOrder) >= 0)) return toast.error(tr("Check the minimum order"));
    if ((discountType === "percentage" || discountType === "fixed") && !(parseFloat(discountValue) > 0))
      return toast.error(tr("Enter the discount amount"));
    if ((discountType === "percentage" || discountType === "birthday") && parseFloat(discountValue) > 100)
      return toast.error(tr("A percentage can't exceed 100"));
    if (mode === "publish" && statusOf(business) !== "live")
      return toast.error(tr("Your business isn't approved yet. Save it as a draft: you can publish once we approve your application and you accept the contract."), { duration: 6000 });
    if (mode === "publish" && promo?.status !== "active" && !canActivate)
      return toast.error(tr("You've reached your plan's active promotion limit. Pause one or upgrade your plan."));

    setSaving(mode);
    const payload = {
      business_id: business.id,
      title: title.trim(),
      description: description.trim(),
      discount_type: discountType,
      discount_value: discountValue ? parseFloat(discountValue) : null,
      original_price: originalPrice ? parseFloat(originalPrice) : null,
      starts_at: new Date(startsAt).toISOString(),
      ends_at: new Date(endsAt).toISOString(),
      active_days: days,
      active_time_start: timeStart || null,
      active_time_end: timeEnd || null,
      max_total_redemptions: maxTotal ? parseInt(maxTotal) : null,
      max_per_user: Math.max(1, parseInt(maxPerUser) || 1),
      // Only sent when used, so saving still works before migration 023.
      ...(minLevel > 1 || (promo?.min_level ?? 1) > 1 ? { min_level: minLevel } : {}),
      image_url: imageUrl,
      // Only sent when set, so saving still works before migration 017.
      ...(menuItemId || promo?.menu_item_id ? { menu_item_id: menuItemId } : {}),
      // Only on databases with migration 020.
      ...(ordering ? { channels: discountType === "free_delivery" ? ["delivery"] : channels, min_order: minOrder ? parseFloat(minOrder) : null } : {}),
      status: mode === "publish" ? "active" : promo?.status === "active" ? "paused" : "draft",
    };
    const { error } = promo
      ? await supabase.from("promotions").update(payload).eq("id", promo.id)
      : await supabase.from("promotions").insert(payload);
    setSaving(null);
    if (error) {
      if (/business_not_live|aún no está aprobado/.test(error.message + ((error as { hint?: string }).hint ?? "")))
        return toast.error(tr("Your business isn't approved yet. Save it as a draft: you can publish once we approve your application and you accept the contract."), { duration: 6000 });
      if (/channels|min_order/.test(error.message))
        return toast.error(tr("Pickup, delivery and appointments need the latest database update (020)."));
      if (/min_level/.test(error.message))
        return toast.error(tr("Exclusive deals need the latest database update (supabase/apply_pending.sql)."));
      if (/menu_item_id|discount_type_check/.test(error.message))
        return toast.error(tr("3x2, birthday and menu deals need the latest database update (supabase/apply_pending.sql)."));
      return toast.error(error.message);
    }
    toast.success(tr(mode === "publish" ? (promo ? "Promotion updated & live" : "Promotion published!") : "Saved as draft"));
    onSaved();
  }

  const preview = { discount_type: discountType, discount_value: discountValue ? parseFloat(discountValue) : null };
  const showValue = discountType === "percentage" || discountType === "fixed" || discountType === "birthday";

  return (
    <div className="fixed inset-0 z-[60] flex justify-end">
      <div className="absolute inset-0 bg-ink-950/50 backdrop-blur-sm animate-fade-up" onClick={onClose} />
      <div className="relative w-full max-w-5xl h-full bg-ink-50 shadow-lift flex flex-col animate-slide-in">
        {/* Header */}
        <div className="flex items-center justify-between px-6 h-16 bg-white border-b border-ink-100 flex-shrink-0">
          <div>
            <h2 className="card-title">{tr(promo ? "Edit promotion" : "New promotion")}</h2>
          </div>
          <button onClick={onClose} className="btn-ghost" aria-label={tr("Close")}>
            <X className="w-5 h-5" />
          </button>
        </div>

        <div className="flex-1 overflow-y-auto scrollbar-thin">
          <div className="grid lg:grid-cols-[1fr_320px] gap-6 p-6">
            {/* Form */}
            <div className="space-y-5">
              {!promo && (
                <div className="card p-5">
                  <div className="label">{tr("Start from a template")}</div>
                  <div className="flex gap-2 flex-wrap">
                    {TEMPLATES.map((t) => (
                      <button key={t.t} type="button" onClick={() => applyTemplate(t)} className="chip bg-primary-50 text-primary-600 hover:bg-primary-100">
                        {tr(t.t)}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              {!promo && menu && menu.length > 0 && (
                <div className="card p-5">
                  <label className="label flex items-center gap-2" htmlFor="pe-item">
                    <UtensilsCrossed className="w-4 h-4" /> {tr("From your menu")}
                  </label>
                  <select id="pe-item" value={menuItemId ?? ""} onChange={(e) => pickItem(e.target.value)} className="input">
                    <option value="">{tr("Not about one item")}</option>
                    {menu.map((m) => (
                      <option key={m.id} value={m.id}>
                        {(m.section ? m.section + " · " : "") + m.name + (m.price != null ? ` · $${Number(m.price)}` : "")}
                      </option>
                    ))}
                  </select>
                  <p className="text-xs text-ink-400 mt-2">{tr("Fills in the name, photo and price. You can still change everything.")}</p>
                </div>
              )}

              <div className="card p-5 space-y-4">
                <div>
                  <label className="label">{tr("Title")}</label>
                  <input value={title} onChange={(e) => setTitle(e.target.value)} className="input" placeholder={tr("e.g. Happy Hour 2x1")} maxLength={60} />
                </div>
                <div>
                  <label className="label">{tr("Description")}</label>
                  <textarea value={description} onChange={(e) => setDescription(e.target.value)} className="input" rows={3} placeholder={tr("What does the customer get?")} maxLength={240} />
                  <div className="text-right text-xs text-ink-300 mt-1">{description.length}/240</div>
                </div>

                <div>
                  <label className="label">{tr("Image")}</label>
                  <input ref={fileRef} type="file" accept="image/*" className="hidden" onChange={(e) => e.target.files?.[0] && upload(e.target.files[0])} />
                  {imageUrl ? (
                    <div className="relative rounded-xl overflow-hidden h-40 group">
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      <img src={imageUrl} alt="" className="w-full h-full object-cover" />
                      <div className="absolute inset-0 bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center gap-2">
                        <button type="button" onClick={() => fileRef.current?.click()} className="btn-secondary">
                          {tr("Replace")}
                        </button>
                        <button type="button" onClick={() => setImageUrl(null)} className="btn-secondary text-red-600">
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </div>
                  ) : (
                    <button
                      type="button"
                      onClick={() => fileRef.current?.click()}
                      onDragOver={(e) => e.preventDefault()}
                      onDrop={(e) => {
                        e.preventDefault();
                        const f = e.dataTransfer.files?.[0];
                        if (f) upload(f);
                      }}
                      className="w-full h-32 rounded-xl border-2 border-dashed border-ink-200 hover:border-primary-400 hover:bg-primary-50/40 transition-colors flex flex-col items-center justify-center text-ink-400"
                    >
                      {uploading ? <Loader2 className="w-6 h-6 animate-spin" /> : <ImagePlus className="w-6 h-6" />}
                      <span className="text-sm mt-2">{tr(uploading ? "Uploading…" : "Click or drop an image (max 5 MB)")}</span>
                    </button>
                  )}
                </div>
              </div>

              <div className="card p-5 space-y-4">
                <div className="label">{tr("Offer")}</div>
                <div className={cn("grid grid-cols-3 gap-2", ordering ? "sm:grid-cols-4" : "sm:grid-cols-6")}>
                  {(ordering ? [...OFFER_KINDS, { v: "free_delivery" as DiscountType, l: "Free delivery" }] : OFFER_KINDS).map((o) => (
                    <button
                      key={o.v}
                      type="button"
                      onClick={() => chooseType(o.v)}
                      className={cn(
                        "py-2.5 rounded-xl text-sm font-semibold border transition-all",
                        discountType === o.v ? "bg-ink-900 text-white border-ink-900" : "bg-white border-ink-100 text-ink-600 hover:border-ink-300"
                      )}
                    >
                      {tr(o.l)}
                    </button>
                  ))}
                </div>
                {discountType === "birthday" && (
                  <p className="flex gap-2 rounded-xl bg-primary-50 text-primary-700 text-sm p-3">
                    <Cake className="w-4 h-4 mt-0.5 shrink-0" />
                    {tr("Customers can claim it from 7 days before to 7 days after their birthday, once a year. You'll see the date when you scan it.")}
                  </p>
                )}
                {discountType === "free_delivery" && (
                  <p className="flex gap-2 rounded-xl bg-primary-50 text-primary-700 text-sm p-3">
                    <Bike className="w-4 h-4 mt-0.5 shrink-0" />
                    {business.offers_delivery
                      ? tr("Customers don't pay the delivery fee on their order. Add a minimum order below if you like.")
                      : tr("Turn on delivery in Ordering & bookings so customers can use it.")}
                  </p>
                )}
                {discountType === "three_for_two" && (
                  <p className="text-sm text-ink-500">{tr("They take three and pay for two. Put the price of one in Regular price.")}</p>
                )}
                <div className="grid grid-cols-2 gap-4">
                  {showValue && (
                    <div>
                      <label className="label">
                        {tr(discountType === "percentage" ? "Discount %" : discountType === "birthday" ? "Discount % (empty = it's free)" : "Discount $")}
                      </label>
                      <input type="number" min="0" step="0.5" value={discountValue} onChange={(e) => setDiscountValue(e.target.value)} className="input" />
                    </div>
                  )}
                  {discountType !== "free_delivery" && (
                    <div>
                      <label className="label">{tr("Regular price (optional)")}</label>
                      <input type="number" min="0" step="0.5" value={originalPrice} onChange={(e) => setOriginalPrice(e.target.value)} className="input" placeholder="$" />
                    </div>
                  )}
                </div>
              </div>

              {ordering && (
                <div className="card p-5 space-y-4">
                  <div>
                    <div className="label !mb-1">{tr("Where it can be used")}</div>
                    <p className="text-xs text-ink-400">{tr("In store = a coupon they show at your counter. Pickup, delivery and appointments = applied to their order or booking in the app.")}</p>
                  </div>
                  <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                    {CHANNELS.map((c) => {
                      const on = channels.includes(c.v);
                      const offered = !c.flag || !!business[c.flag];
                      const locked = discountType === "free_delivery";
                      return (
                        <button
                          key={c.v}
                          type="button"
                          disabled={locked || (!offered && !on)}
                          title={!offered ? tr("Turn it on in Ordering & bookings") : undefined}
                          onClick={() => setChannels(on ? channels.filter((x) => x !== c.v) : [...channels, c.v])}
                          className={cn(
                            "flex items-center justify-center gap-2 py-2.5 rounded-xl text-sm font-semibold border transition-all disabled:cursor-not-allowed",
                            on ? "bg-ink-900 text-white border-ink-900" : "bg-white border-ink-100 text-ink-600 hover:border-ink-300",
                            !offered && !on && "opacity-40"
                          )}
                        >
                          <c.icon className="w-4 h-4" /> {tr(c.l)}
                        </button>
                      );
                    })}
                  </div>
                  {CHANNELS.some((c) => c.flag && !business[c.flag]) && (
                    <p className="text-xs text-ink-400">
                      {tr("Greyed out: you don't offer it yet.")}{" "}
                      <a href="/dashboard/ordering" className="font-semibold text-ink-700 underline">
                        {tr("Ordering & bookings")}
                      </a>
                    </p>
                  )}
                  {(channels.some((c) => c !== "in_store") || discountType === "free_delivery") && (
                    <div className="grid grid-cols-2 gap-4">
                      <div>
                        <label className="label">{tr("Minimum order (optional)")}</label>
                        <input type="number" min="0" step="1" value={minOrder} onChange={(e) => setMinOrder(e.target.value)} className="input" placeholder={tr("No minimum")} />
                      </div>
                    </div>
                  )}
                </div>
              )}

              <div className="card p-5 space-y-4">
                <div className="label">{tr("Schedule")}</div>
                <div className="grid sm:grid-cols-2 gap-4">
                  <div>
                    <label className="text-xs text-ink-500 mb-1 block">{tr("Starts")}</label>
                    <input type="datetime-local" value={startsAt} onChange={(e) => setStartsAt(e.target.value)} className="input" />
                  </div>
                  <div>
                    <label className="text-xs text-ink-500 mb-1 block">{tr("Ends")}</label>
                    <input type="datetime-local" value={endsAt} onChange={(e) => setEndsAt(e.target.value)} className="input" />
                  </div>
                </div>
                <div>
                  <label className="text-xs text-ink-500 mb-2 block">{tr("Active days")}</label>
                  <div className="flex flex-wrap gap-2">
                    {DAYS.map((d) => {
                      const on = days.includes(d.key);
                      return (
                        <button
                          key={d.key}
                          type="button"
                          onClick={() => setDays(on ? days.filter((x) => x !== d.key) : [...days, d.key])}
                          className={cn(
                            "w-12 h-10 rounded-xl text-sm font-semibold transition-all",
                            on ? "bg-primary-500 text-white shadow-glow" : "bg-white border border-ink-100 text-ink-400 hover:border-ink-300"
                          )}
                        >
                          {tr(d.short)}
                        </button>
                      );
                    })}
                    <button type="button" onClick={() => setDays(DAYS.map((d) => d.key))} className="text-xs font-semibold text-primary-600 px-2">
                      {tr("Every day")}
                    </button>
                  </div>
                </div>
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <label className="text-xs text-ink-500 mb-1 block">{tr("Daily from (optional)")}</label>
                    <input type="time" value={timeStart} onChange={(e) => setTimeStart(e.target.value)} className="input" />
                  </div>
                  <div>
                    <label className="text-xs text-ink-500 mb-1 block">{tr("Daily until")}</label>
                    <input type="time" value={timeEnd} onChange={(e) => setTimeEnd(e.target.value)} className="input" />
                  </div>
                </div>
              </div>

              <div className="card p-5 space-y-3">
                <div>
                  <div className="label !mb-1">{tr("Who can use it")}</div>
                  <p className="text-xs text-ink-400">
                    {tr("Reward your best customers: customers level up by using Promofy (coupons, visits, orders, stamps). An exclusive deal is seen by everyone but only usable from that level, so it gives people a reason to come back.")}
                  </p>
                </div>
                <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                  {[1, 2, 3, 4].map((n) => (
                    <button
                      key={n}
                      type="button"
                      onClick={() => setMinLevel(n)}
                      className={cn(
                        "py-2.5 px-2 rounded-xl text-sm font-semibold border transition-all text-center leading-tight",
                        minLevel === n ? "bg-ink-900 text-white border-ink-900" : "bg-white border-ink-100 text-ink-600 hover:border-ink-300"
                      )}
                    >
                      {n === 1 ? tr("Everyone") : tr("Level {n}+", { n })}
                      {n > 1 && (
                        <span className={cn("block text-[11px] font-medium mt-0.5", minLevel === n ? "text-white/70" : "text-ink-400")}>
                          {tr(LEVEL_NAMES[n - 1])} · {LEVEL_POINTS[n - 1]} pts
                        </span>
                      )}
                    </button>
                  ))}
                </div>
              </div>

              <div className="card p-5">
                <div className="label">{tr("Limits")}</div>
                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <label className="text-xs text-ink-500 mb-1 block">{tr("Total redemptions")}</label>
                    <input type="number" min="1" value={maxTotal} onChange={(e) => setMaxTotal(e.target.value)} className="input" placeholder={tr("Unlimited")} />
                  </div>
                  <div>
                    <label className="text-xs text-ink-500 mb-1 block">{tr("Per customer")}</label>
                    <input type="number" min="1" value={maxPerUser} onChange={(e) => setMaxPerUser(e.target.value)} className="input" />
                  </div>
                </div>
              </div>
            </div>

            {/* Live preview */}
            <div className="lg:sticky lg:top-6 h-fit">
              <div className="label text-center">{tr("Live preview in the app")}</div>
              <div className="mx-auto w-[280px] rounded-[2.5rem] bg-ink-900 p-3 shadow-lift">
                <div className="rounded-[2rem] bg-[#f6f6f9] overflow-hidden h-[540px] flex flex-col">
                  {/* Notification */}
                  <div className="bg-gradient-to-b from-ink-800 to-ink-700 px-3 pt-6 pb-4">
                    <div className="mx-auto w-16 h-1.5 rounded-full bg-black/40 -mt-3 mb-4" />
                    <div className="bg-white/95 rounded-2xl p-3 shadow-soft">
                      <div className="flex items-center justify-between text-[10px] text-ink-400">
                        <span className="font-semibold">PROMOFY</span>
                        <span>{tr("now")}</span>
                      </div>
                      <div className="text-[13px] font-semibold text-ink-900 mt-0.5 truncate">
                        {title || tr("Your promotion title")}
                      </div>
                      <div className="text-[11px] text-ink-500 truncate">
                        {tr("{name} · {d} away", { name: business.name, d: formatDistance(Math.min(120, business.geofence_radius_meters || 120)) })}
                      </div>
                    </div>
                  </div>
                  {/* Card */}
                  <div className="p-3 flex-1">
                    <div className="bg-white rounded-2xl overflow-hidden shadow-soft">
                      <div className="relative h-36 bg-gradient-to-br from-primary-400 to-primary-700">
                        {imageUrl && (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img src={imageUrl} alt="" className="absolute inset-0 w-full h-full object-cover" />
                        )}
                        <span className="absolute top-3 left-3 bg-primary-500 text-white text-xs font-semibold px-2.5 py-1 rounded-lg shadow">
                          {offerLabel(preview)}
                        </span>
                      </div>
                      <div className="p-3">
                        <div className="text-[11px] text-ink-400 flex items-center gap-1">
                          <MapPin className="w-3 h-3" /> {business.name}
                        </div>
                        <div className="font-bold text-ink-900 mt-0.5 leading-tight">{title || tr("Your promotion title")}</div>
                        {minLevel > 1 && (
                          <span className="inline-flex items-center mt-1.5 rounded-full bg-ink-900 text-white text-[10px] font-semibold px-2 py-0.5">
                            {tr("Exclusive · level {n}", { n: minLevel })}
                          </span>
                        )}
                        <div className="text-xs text-ink-500 mt-1 line-clamp-3">{description || tr("Describe your offer so customers know what they get.")}</div>
                        {originalPrice && showValue && discountValue && (
                          <div className="mt-2 text-sm">
                            <span className="line-through text-ink-300 mr-2">${originalPrice}</span>
                            <span className="font-bold text-secondary-600">
                              $
                              {Math.max(
                                0,
                                discountType === "percentage"
                                  ? parseFloat(originalPrice) * (1 - parseFloat(discountValue) / 100)
                                  : parseFloat(originalPrice) - parseFloat(discountValue)
                              ).toFixed(2)}
                            </span>
                          </div>
                        )}
                        {timeStart && timeEnd && (
                          <div className="text-[11px] text-ink-400 mt-2 flex items-center gap-1">
                            <Clock className="w-3 h-3" /> {timeStart} – {timeEnd}
                          </div>
                        )}
                        {ordering && channels.some((c) => c !== "in_store") && (
                          <div className="mt-2 flex flex-wrap gap-1">
                            {CHANNELS.filter((c) => channels.includes(c.v)).map((c) => (
                              <span key={c.v} className="inline-flex items-center gap-1 rounded-full bg-ink-100 px-2 py-0.5 text-[10px] font-semibold text-ink-600">
                                <c.icon className="w-3 h-3" /> {tr(c.l)}
                              </span>
                            ))}
                          </div>
                        )}
                        <div className="mt-3 bg-secondary-500 text-white text-center text-sm font-semibold rounded-xl py-2">
                          {tr(
                            !ordering || channels.includes("in_store")
                              ? "Claim offer"
                              : channels.includes("appointment") && channels.length === 1
                              ? "Book now"
                              : "Order now"
                          )}
                        </div>
                      </div>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>

        {/* Footer */}
        <div className="flex items-center justify-end gap-2 px-6 h-20 bg-white border-t border-ink-100 flex-shrink-0">
          <button onClick={onClose} className="btn-ghost px-4 text-sm font-semibold">
            {tr("Cancel")}
          </button>
          <button onClick={() => save("draft")} disabled={!!saving || uploading} className="btn-secondary">
            {saving === "draft" && <Loader2 className="w-4 h-4 animate-spin" />} {tr(promo?.status === "active" ? "Save & pause" : "Save draft")}
          </button>
          <button onClick={() => save("publish")} disabled={!!saving || uploading} className="btn-primary">
            {saving === "publish" && <Loader2 className="w-4 h-4 animate-spin" />} {tr(promo?.status === "active" ? "Save changes" : "Publish")}
          </button>
        </div>
      </div>
    </div>
  );
}

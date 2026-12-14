"use client";

import { tr } from "@/lib/i18n";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import toast from "react-hot-toast";
import {
  ClipboardList,
  Eye,
  EyeOff,
  FileUp,
  ImagePlus,
  Loader2,
  Pencil,
  Plus,
  Tag,
  Clock,
  Trash2,
  UtensilsCrossed,
  X,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import type { Business, MenuItem, Promotion } from "@/types";
import { EmptyState, PageHeader, PageSkeleton } from "@/components/ui";
import PromotionEditor, { OFFER_KINDS } from "@/components/PromotionEditor";
import { PLANS } from "@/lib/plans";
import { ACCEPT, importMenuFile, type ImportedRow } from "@/lib/menu-import";

const MAX_ITEMS = 300;
const FOOD = new Set(["restaurant", "bar", "cafe", "food_truck", "bakery", "pastry", "ice_cream"]);
const SERVICES = new Set(["spa", "massage", "beauty", "chiropractor", "dentist", "gym", "hotel", "attraction"]);

/** Same wording as the tab on the business page in the app. */
function kindOf(b: Business): "menu" | "services" | "products" {
  if (FOOD.has(b.category)) return "menu";
  if (SERVICES.has(b.category)) return "services";
  return "products";
}

const TITLES = { menu: "Menu", services: "Services", products: "Products" } as const;

function money(b: Business, n: number | null | undefined): string {
  if (n === null || n === undefined) return "";
  if (Number(n) === 0) return tr("Free");
  const country = (b.country ?? "").toUpperCase();
  if (country === "ES" || country === "FR") {
    return `${Number(n).toFixed(2).replace(".", ",").replace(",00", "")} €`;
  }
  return `$${Number.isInteger(Number(n)) ? Number(n) : Number(n).toFixed(2)}`;
}

/** "Tacos al pastor ... 25" / "Agua de horchata $30" / "Café 2,50 €" → name + price. */
function parseLine(line: string): { name: string; price: number | null } | null {
  const text = line.replace(/\s+/g, " ").trim();
  if (!text) return null;
  const m = text.match(/^(.*?)[\s.·:\-–—]*\$?\s*(\d{1,6}(?:[.,]\d{1,2})?)\s*(?:€|eur|mxn|pesos?)?$/i);
  if (m && m[1].trim().length >= 1) {
    return { name: m[1].trim().slice(0, 120), price: Number(m[2].replace(",", ".")) };
  }
  return { name: text.slice(0, 120), price: null };
}

export default function MenuPage() {
  const { business, loading: bizLoading } = useBusiness();
  const [items, setItems] = useState<MenuItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [missing, setMissing] = useState(false);
  const [editing, setEditing] = useState<MenuItem | null | undefined>(undefined); // undefined = closed, null = new
  const [pasting, setPasting] = useState(false);
  const [importing, setImporting] = useState(false);
  const [promoFor, setPromoFor] = useState<MenuItem | null>(null);
  const [seed, setSeed] = useState<{ item: MenuItem; type: Promotion["discount_type"] } | null>(null);
  const [canActivate, setCanActivate] = useState(true);

  const load = useCallback(async () => {
    if (!business) return;
    const { data, error } = await supabase
      .from("menu_items")
      .select("*")
      .eq("business_id", business.id)
      .order("section", { ascending: true, nullsFirst: true })
      .order("sort_order", { ascending: true })
      .order("name", { ascending: true });
    // 42P01: the table isn't there yet (apply_pending.sql not run).
    setMissing(!!error && (error.code === "42P01" || /menu_items/.test(error.message ?? "")));
    setItems((data as MenuItem[]) ?? []);
    setLoading(false);
  }, [business]);

  useEffect(() => {
    if (bizLoading) return;
    if (!business) setLoading(false);
    else load();
  }, [business, bizLoading, load]);

  const sections = useMemo(() => {
    const map = new Map<string, MenuItem[]>();
    for (const it of items) {
      const key = it.section?.trim() || "";
      if (!map.has(key)) map.set(key, []);
      map.get(key)!.push(it);
    }
    return Array.from(map.entries());
  }, [items]);

  const sectionNames = useMemo(() => sections.map(([s]) => s).filter(Boolean), [sections]);

  if (bizLoading || loading) return <PageSkeleton />;
  if (!business)
    return <EmptyState icon={UtensilsCrossed} title={tr("Set up your business first")} text={tr("Go to Settings to create your business profile.")} />;

  const kind = kindOf(business);
  const title = tr(TITLES[kind]);
  const full = items.length >= MAX_ITEMS;

  /** Open the promotion editor for a dish, after checking the plan's live-deal limit. */
  async function startPromo(item: MenuItem, type: Promotion["discount_type"]) {
    setPromoFor(null);
    const limit = PLANS.find((p) => p.tier === (business!.subscription_tier ?? "free"))?.maxLive ?? 1;
    const { count } = await supabase
      .from("promotions")
      .select("id", { count: "exact", head: true })
      .eq("business_id", business!.id)
      .eq("status", "active")
      .gte("ends_at", new Date().toISOString());
    setCanActivate((count ?? 0) < limit);
    setSeed({ item, type });
  }

  async function toggle(it: MenuItem) {
    const next = !it.is_available;
    setItems((xs) => xs.map((x) => (x.id === it.id ? { ...x, is_available: next } : x)));
    const { error } = await supabase.from("menu_items").update({ is_available: next }).eq("id", it.id);
    if (error) {
      toast.error(tr("Couldn't save. Try again."));
      load();
    }
  }

  async function remove(it: MenuItem) {
    if (!window.confirm(tr("Delete “{name}”?", { name: it.name }))) return;
    const { error } = await supabase.from("menu_items").delete().eq("id", it.id);
    if (error) return toast.error(tr("Couldn't delete. Try again."));
    setItems((xs) => xs.filter((x) => x.id !== it.id));
    toast.success(tr("Deleted"));
  }

  return (
    <div>
      <PageHeader
        title={title}
        subtitle={tr(
          kind === "menu"
            ? "What customers see in the Menu tab of your page in the app. Group dishes into sections like Tacos or Drinks."
            : kind === "services"
              ? "What customers see in the Services tab of your page in the app, with your prices."
              : "What customers see in the Products tab of your page in the app, with your prices."
        )}
        actions={
          !missing && (
            <>
              <button onClick={() => setImporting(true)} disabled={full} className="btn-secondary">
                <FileUp className="w-4 h-4" />
                {tr("Upload menu")}
              </button>
              <button onClick={() => setPasting(true)} disabled={full} className="btn-secondary hidden sm:inline-flex">
                <ClipboardList className="w-4 h-4" />
                {tr("Paste a list")}
              </button>
              <button onClick={() => setEditing(null)} disabled={full} className="btn-primary">
                <Plus className="w-4 h-4" />
                {tr("Add item")}
              </button>
            </>
          )
        }
      />

      {missing ? (
        <div className="card">
          <EmptyState
            icon={UtensilsCrossed}
            title={tr("Menus aren't switched on yet")}
            text={tr("Run supabase/apply_pending.sql in the Supabase SQL editor, then reload this page.")}
          />
        </div>
      ) : items.length === 0 ? (
        <div className="card">
          <EmptyState
            icon={UtensilsCrossed}
            title={tr("Nothing here yet")}
            text={tr("Upload a photo, PDF or Excel of your menu and check the list, or add items one by one. Customers see it on your page in the app, next to your deals.")}
            action={
              <div className="flex flex-wrap gap-2 justify-center">
                <button onClick={() => setImporting(true)} className="btn-primary">
                  <FileUp className="w-4 h-4" />
                  {tr("Upload menu")}
                </button>
                <button onClick={() => setEditing(null)} className="btn-secondary">
                  <Plus className="w-4 h-4" />
                  {tr("Add item")}
                </button>
                <button onClick={() => setPasting(true)} className="btn-secondary">
                  <ClipboardList className="w-4 h-4" />
                  {tr("Paste a list")}
                </button>
              </div>
            }
          />
        </div>
      ) : (
        <div className="space-y-5">
          <p className="text-xs text-ink-400">
            {tr("{n} of {max} items", { n: items.length, max: MAX_ITEMS })}
            {" · "}
            {tr("Hidden items don't show in the app.")}
          </p>
          {sections.map(([section, list]) => (
            <div key={section || "_"} className="card p-2 sm:p-3 animate-fade-up">
              <div className="flex items-center justify-between px-3 pt-2 pb-1">
                <h2 className="card-title">{section || tr("No section")}</h2>
                <span className="text-xs text-ink-400">{list.length}</span>
              </div>
              <ul className="divide-y divide-ink-100">
                {list.map((it) => (
                  <li key={it.id} className="flex items-center gap-3 px-3 py-3">
                    <div className={cn("flex items-center gap-3 min-w-0 flex-1", !it.is_available && "opacity-45")}>
                    {it.image_url ? (
                      // eslint-disable-next-line @next/next/no-img-element
                      <img src={it.image_url} alt="" className="w-12 h-12 rounded-xl object-cover shrink-0 bg-ink-50" />
                    ) : (
                      <div className="w-12 h-12 rounded-xl bg-tint-peach shrink-0 flex items-center justify-center">
                        <UtensilsCrossed className="w-5 h-5 text-ink-400" />
                      </div>
                    )}
                    <button onClick={() => setEditing(it)} className="min-w-0 flex-1 text-left">
                      <div className="font-semibold text-ink-900 text-sm truncate">{it.name}</div>
                      {(it.duration_minutes || it.description) && (
                        <div className="text-xs text-ink-400 truncate">
                          {it.duration_minutes ? (
                            <span className="inline-flex items-center gap-1 font-semibold text-ink-600 mr-1.5">
                              <Clock className="w-3 h-3" /> {it.duration_minutes} min
                            </span>
                          ) : null}
                          {it.description}
                        </div>
                      )}
                    </button>
                    <div className="text-sm font-semibold text-ink-900 tabular-nums shrink-0">{money(business, it.price)}</div>
                    </div>
                    <div className="flex items-center shrink-0">
                      <button
                        onClick={() => setPromoFor(it)}
                        className="btn-ghost text-primary-600 text-xs font-semibold gap-1"
                        title={tr("Create a promotion with this item")}
                      >
                        <Tag className="w-4 h-4" />
                        <span className="hidden md:inline">{tr("Promotion")}</span>
                      </button>
                      <button
                        onClick={() => toggle(it)}
                        className="btn-ghost"
                        title={tr(it.is_available ? "Hide from the app" : "Show in the app")}
                        aria-label={tr(it.is_available ? "Hide from the app" : "Show in the app")}
                      >
                        {it.is_available ? <Eye className="w-4 h-4" /> : <EyeOff className="w-4 h-4" />}
                      </button>
                      <button onClick={() => setEditing(it)} className="btn-ghost hidden sm:inline-flex" aria-label={tr("Edit")}>
                        <Pencil className="w-4 h-4" />
                      </button>
                      <button onClick={() => remove(it)} className="btn-ghost hover:text-red-600" aria-label={tr("Delete")}>
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>
      )}

      {editing !== undefined && (
        <ItemEditor
          business={business}
          item={editing}
          sections={sectionNames}
          nextOrder={items.length}
          onClose={() => setEditing(undefined)}
          onSaved={() => {
            setEditing(undefined);
            load();
          }}
        />
      )}
      {importing && (
        <ImportMenu
          business={business}
          room={MAX_ITEMS - items.length}
          nextOrder={items.length}
          onClose={() => setImporting(false)}
          onSaved={() => {
            setImporting(false);
            load();
          }}
        />
      )}
      {promoFor && (
        <Modal title={tr("Promotion with {name}", { name: promoFor.name })} onClose={() => setPromoFor(null)}>
          <p className="text-sm text-ink-500 mb-4">{tr("What do you want to offer? You can adjust everything on the next screen.")}</p>
          <div className="grid grid-cols-2 gap-2">
            {OFFER_KINDS.map((k) => (
              <button
                key={k.v}
                onClick={() => startPromo(promoFor, k.v)}
                className="rounded-2xl border border-ink-100 hover:border-ink-900 hover:bg-ink-50 transition-colors p-4 text-left"
              >
                <div className="text-lg font-bold text-ink-900">{tr(k.l)}</div>
                <div className="text-xs text-ink-500 mt-0.5">{tr(OFFER_HINTS[k.v] ?? "")}</div>
              </button>
            ))}
          </div>
        </Modal>
      )}
      {seed && (
        <PromotionEditor
          business={business}
          promo={null}
          seed={seed}
          canActivate={canActivate}
          onClose={() => setSeed(null)}
          onSaved={() => {
            setSeed(null);
            toast.success(tr("You'll find it in Promotions."));
          }}
        />
      )}
      {pasting && (
        <PasteList
          business={business}
          room={MAX_ITEMS - items.length}
          nextOrder={items.length}
          onClose={() => setPasting(false)}
          onSaved={() => {
            setPasting(false);
            load();
          }}
        />
      )}
    </div>
  );
}

const OFFER_HINTS: Partial<Record<Promotion["discount_type"], string>> = {
  percentage: "A percentage off this item",
  fixed: "An amount off this item",
  bogo: "Two for the price of one",
  three_for_two: "Three for the price of two",
  free_item: "This item at no cost",
  birthday: "On the house in their birthday week",
};

function Modal({ title, onClose, children, wide }: { title: string; onClose: () => void; children: React.ReactNode; wide?: boolean }) {
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    document.body.style.overflow = "hidden";
    return () => {
      window.removeEventListener("keydown", onKey);
      document.body.style.overflow = "";
    };
  }, [onClose]);
  return (
    <div className="fixed inset-0 z-50 flex items-end sm:items-center justify-center p-0 sm:p-6">
      <div className="absolute inset-0 bg-ink-950/50 backdrop-blur-sm" onClick={onClose} />
      <div className={cn("relative bg-white w-full rounded-t-[26px]", wide ? "sm:max-w-3xl" : "sm:max-w-lg", " sm:rounded-[26px] max-h-[92vh] overflow-y-auto p-6 animate-fade-up")}>
        <div className="flex items-center justify-between mb-5">
          <h2 className="text-xl font-semibold tracking-[-0.02em] text-ink-900">{title}</h2>
          <button onClick={onClose} className="btn-ghost" aria-label={tr("Close")}>
            <X className="w-5 h-5" />
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}

function ItemEditor({
  business,
  item,
  sections,
  nextOrder,
  onClose,
  onSaved,
}: {
  business: Business;
  item: MenuItem | null;
  sections: string[];
  nextOrder: number;
  onClose: () => void;
  onSaved: () => void;
}) {
  const [section, setSection] = useState(item?.section ?? sections[0] ?? "");
  const [name, setName] = useState(item?.name ?? "");
  const [description, setDescription] = useState(item?.description ?? "");
  const [price, setPrice] = useState(item?.price != null ? String(item.price) : "");
  const [imageUrl, setImageUrl] = useState(item?.image_url ?? "");
  const [available, setAvailable] = useState(item?.is_available ?? true);
  const [duration, setDuration] = useState(item?.duration_minutes ? String(item.duration_minutes) : "");
  const [uploading, setUploading] = useState(false);
  const [saving, setSaving] = useState(false);
  const fileRef = useRef<HTMLInputElement>(null);
  const euro = ["ES", "FR"].includes((business.country ?? "").toUpperCase());

  async function upload(file: File) {
    if (!file.type.startsWith("image/")) return toast.error(tr("Please choose an image file"));
    if (file.size > 5 * 1024 * 1024) return toast.error(tr("Image must be under 5 MB"));
    setUploading(true);
    const ext = file.name.split(".").pop()?.toLowerCase().replace(/[^a-z0-9]/g, "") || "jpg";
    const path = `businesses/${business.id}/menu_${Date.now()}.${ext}`;
    const { error } = await supabase.storage.from("business-assets").upload(path, file, { upsert: true, contentType: file.type });
    setUploading(false);
    if (error) return toast.error(tr("Upload failed: {msg}", { msg: error.message }));
    setImageUrl(supabase.storage.from("business-assets").getPublicUrl(path).data.publicUrl);
  }

  async function save() {
    const n = name.trim();
    if (!n) return toast.error(tr("Write a name"));
    const p = price.trim() === "" ? null : Number(price.replace(",", "."));
    if (p !== null && (!Number.isFinite(p) || p < 0 || p > 99999999)) return toast.error(tr("Check the price"));
    const d = duration.trim() === "" ? null : Math.round(Number(duration));
    if (d !== null && (!Number.isFinite(d) || d < 5 || d > 600)) return toast.error(tr("Duration must be between 5 and 600 minutes"));
    const row: Record<string, unknown> = {
      section: section.trim().slice(0, 60) || null,
      name: n.slice(0, 120),
      description: description.trim().slice(0, 500) || null,
      price: p,
      image_url: imageUrl || null,
      is_available: available,
    };
    // Only databases with migration 020 have the column.
    if (d !== null || (item && "duration_minutes" in item)) row.duration_minutes = d;
    setSaving(true);
    const { error } = item
      ? await supabase.from("menu_items").update(row).eq("id", item.id)
      : await supabase.from("menu_items").insert({ ...row, business_id: business.id, sort_order: nextOrder });
    setSaving(false);
    if (error) {
      if (/duration_minutes/.test(error.message)) return toast.error(tr("Durations need the latest database update (020)."));
      return toast.error(/300/.test(error.message) ? tr("You can have up to 300 items.") : tr("Couldn't save. Try again."));
    }
    toast.success(tr(item ? "Saved" : "Added"));
    onSaved();
  }

  return (
    <Modal title={tr(item ? "Edit item" : "New item")} onClose={onClose}>
      <div className="space-y-4">
        <div>
          <label className="label" htmlFor="mi-name">{tr("Name *")}</label>
          <input id="mi-name" autoFocus value={name} onChange={(e) => setName(e.target.value)} maxLength={120} className="input" placeholder={tr("e.g. Tacos al pastor")} />
        </div>
        <div className="grid grid-cols-2 gap-3">
          <div>
            <label className="label" htmlFor="mi-section">{tr("Section")}</label>
            <input id="mi-section" list="mi-sections" value={section} onChange={(e) => setSection(e.target.value)} maxLength={60} className="input" placeholder={tr("e.g. Drinks")} />
            <datalist id="mi-sections">
              {sections.map((s) => (
                <option key={s} value={s} />
              ))}
            </datalist>
          </div>
          <div>
            <label className="label" htmlFor="mi-price">{tr(euro ? "Price (€)" : "Price ($)")}</label>
            <input
              id="mi-price"
              inputMode="decimal"
              value={price}
              onChange={(e) => setPrice(e.target.value.replace(/[^0-9.,]/g, ""))}
              className="input"
              placeholder={euro ? "3,50" : "45"}
            />
          </div>
        </div>
        <div>
          <label className="label" htmlFor="mi-duration">{tr("Duration (services only)")}</label>
          <div className="relative">
            <input
              id="mi-duration"
              inputMode="numeric"
              value={duration}
              onChange={(e) => setDuration(e.target.value.replace(/[^0-9]/g, "").slice(0, 3))}
              className="input pr-12"
              placeholder={tr("e.g. 45")}
            />
            <span className="absolute right-4 top-1/2 -translate-y-1/2 text-sm text-ink-400 pointer-events-none">min</span>
          </div>
          <p className="text-xs text-ink-400 mt-1">{tr("Haircut, massage, cleaning… With a duration, customers can book it as an appointment. Leave empty for food and products.")}</p>
        </div>
        <div>
          <label className="label" htmlFor="mi-desc">{tr("Description")}</label>
          <textarea id="mi-desc" value={description} onChange={(e) => setDescription(e.target.value)} maxLength={500} rows={3} className="input resize-none" placeholder={tr("What it comes with, size, ingredients…")} />
        </div>
        <div>
          <span className="label">{tr("Photo (optional)")}</span>
          <div className="flex items-center gap-3">
            {imageUrl ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img src={imageUrl} alt="" className="w-16 h-16 rounded-2xl object-cover bg-ink-50" />
            ) : (
              <div className="w-16 h-16 rounded-2xl bg-ink-50 flex items-center justify-center text-ink-300">
                <ImagePlus className="w-6 h-6" />
              </div>
            )}
            <input ref={fileRef} type="file" accept="image/*" className="hidden" onChange={(e) => e.target.files?.[0] && upload(e.target.files[0])} />
            <button type="button" onClick={() => fileRef.current?.click()} disabled={uploading} className="btn-secondary">
              {uploading ? <Loader2 className="w-4 h-4 animate-spin" /> : <ImagePlus className="w-4 h-4" />}
              {tr(imageUrl ? "Change" : "Upload")}
            </button>
            {imageUrl && (
              <button type="button" onClick={() => setImageUrl("")} className="btn-ghost text-xs">
                {tr("Remove")}
              </button>
            )}
          </div>
        </div>
        <label className="flex items-center gap-3 text-sm text-ink-800 cursor-pointer select-none">
          <input type="checkbox" checked={available} onChange={(e) => setAvailable(e.target.checked)} className="w-4 h-4 accent-ink-900" />
          {tr("Show it in the app")}
        </label>
      </div>
      <div className="flex justify-end gap-2 mt-6">
        <button onClick={onClose} className="btn-secondary">{tr("Cancel")}</button>
        <button onClick={save} disabled={saving || uploading} className="btn-primary">
          {saving && <Loader2 className="w-4 h-4 animate-spin" />}
          {tr("Save")}
        </button>
      </div>
    </Modal>
  );
}

function PasteList({
  business,
  room,
  nextOrder,
  onClose,
  onSaved,
}: {
  business: Business;
  room: number;
  nextOrder: number;
  onClose: () => void;
  onSaved: () => void;
}) {
  const [text, setText] = useState("");
  const [saving, setSaving] = useState(false);

  // A line ending in ":" starts a section; every other line is "name  price".
  const rows = useMemo(() => {
    const out: { section: string | null; name: string; price: number | null }[] = [];
    let section: string | null = null;
    for (const raw of text.split("\n")) {
      const line = raw.trim();
      if (!line) continue;
      if (line.endsWith(":")) {
        section = line.slice(0, -1).trim().slice(0, 60) || null;
        continue;
      }
      const p = parseLine(line);
      if (p) out.push({ section, ...p });
    }
    return out;
  }, [text]);

  async function save() {
    if (!rows.length) return;
    if (rows.length > room) return toast.error(tr("You can add {n} more items.", { n: room }));
    setSaving(true);
    const { error } = await supabase.from("menu_items").insert(
      rows.map((r, i) => ({ business_id: business.id, section: r.section, name: r.name, price: r.price, sort_order: nextOrder + i }))
    );
    setSaving(false);
    if (error) return toast.error(tr("Couldn't save. Try again."));
    toast.success(tr("{n} items added", { n: rows.length }));
    onSaved();
  }

  return (
    <Modal title={tr("Paste a list")} onClose={onClose}>
      <p className="text-sm text-ink-500 mb-3">
        {tr("One item per line with its price. A line ending in “:” starts a section.")}
      </p>
      <textarea
        autoFocus
        value={text}
        onChange={(e) => setText(e.target.value)}
        rows={9}
        className="input font-mono text-[13px] resize-y"
        placeholder={"Tacos:\nTaco al pastor 25\nTaco de suadero 28\n\nBebidas:\nAgua de horchata 30"}
      />
      {rows.length > 0 && (
        <div className="mt-4 rounded-2xl bg-ink-50 p-3 max-h-48 overflow-y-auto">
          <div className="eyebrow mb-2">{tr("{n} items", { n: rows.length })}</div>
          <ul className="space-y-1 text-sm">
            {rows.slice(0, 60).map((r, i) => (
              <li key={i} className="flex justify-between gap-3">
                <span className="truncate">
                  {r.section && <span className="text-ink-400">{r.section} · </span>}
                  {r.name}
                </span>
                <span className="tabular-nums font-semibold shrink-0">{money(business, r.price)}</span>
              </li>
            ))}
          </ul>
        </div>
      )}
      <div className="flex justify-end gap-2 mt-6">
        <button onClick={onClose} className="btn-secondary">{tr("Cancel")}</button>
        <button onClick={save} disabled={saving || !rows.length} className="btn-primary">
          {saving && <Loader2 className="w-4 h-4 animate-spin" />}
          {rows.length ? tr("Add {n} items", { n: rows.length }) : tr("Add")}
        </button>
      </div>
    </Modal>
  );
}

function ImportMenu({
  business,
  room,
  nextOrder,
  onClose,
  onSaved,
}: {
  business: Business;
  room: number;
  nextOrder: number;
  onClose: () => void;
  onSaved: () => void;
}) {
  const [step, setStep] = useState<"pick" | "reading" | "review">("pick");
  const [status, setStatus] = useState<{ key: string; ratio: number | null; vars?: Record<string, string | number> }>({ key: "", ratio: null });
  const [rows, setRows] = useState<(ImportedRow & { keep: boolean })[]>([]);
  const [fileName, setFileName] = useState("");
  const [saving, setSaving] = useState(false);
  const fileRef = useRef<HTMLInputElement>(null);
  const euro = ["ES", "FR"].includes((business.country ?? "").toUpperCase());

  async function read(file: File) {
    setFileName(file.name);
    setStep("reading");
    setStatus({ key: "Reading your menu", ratio: null });
    try {
      const found = await importMenuFile(file, (key, ratio, vars) => setStatus({ key, ratio, vars }));
      if (!found.length) {
        toast.error(tr("We couldn't find dishes with prices in that file. Try a sharper photo or paste the list."));
        setStep("pick");
        return;
      }
      setRows(found.map((r) => ({ ...r, keep: true })));
      setStep("review");
    } catch (e) {
      toast.error(tr(e instanceof Error ? e.message : "Couldn't read that file."));
      setStep("pick");
    }
  }

  const kept = rows.filter((r) => r.keep && r.name.trim());

  function update(i: number, patch: Partial<ImportedRow & { keep: boolean }>) {
    setRows((xs) => xs.map((x, j) => (j === i ? { ...x, ...patch } : x)));
  }

  async function save() {
    if (!kept.length) return;
    if (kept.length > room) return toast.error(tr("You can add {n} more items.", { n: room }));
    setSaving(true);
    const { error } = await supabase.from("menu_items").insert(
      kept.map((r, i) => ({
        business_id: business.id,
        section: r.section?.trim().slice(0, 60) || null,
        name: r.name.trim().slice(0, 120),
        description: r.description?.trim().slice(0, 500) || null,
        price: r.price,
        sort_order: nextOrder + i,
      }))
    );
    setSaving(false);
    if (error) return toast.error(tr("Couldn't save. Try again."));
    toast.success(tr("{n} items added", { n: kept.length }));
    onSaved();
  }

  return (
    <Modal title={tr("Upload your menu")} onClose={onClose} wide={step === "review"}>
      {step === "pick" && (
        <>
          <input ref={fileRef} type="file" accept={ACCEPT} className="hidden" onChange={(e) => e.target.files?.[0] && read(e.target.files[0])} />
          <button
            type="button"
            onClick={() => fileRef.current?.click()}
            onDragOver={(e) => e.preventDefault()}
            onDrop={(e) => {
              e.preventDefault();
              const f = e.dataTransfer.files?.[0];
              if (f) read(f);
            }}
            className="w-full rounded-2xl border-2 border-dashed border-ink-200 hover:border-ink-900 hover:bg-ink-50 transition-colors py-10 px-6 flex flex-col items-center text-center"
          >
            <FileUp className="w-8 h-8 text-ink-400" />
            <span className="font-semibold text-ink-900 mt-3">{tr("Choose or drop a file")}</span>
            <span className="text-sm text-ink-500 mt-1">{tr("A photo of your menu, a PDF, an Excel file (.xlsx) or a CSV")}</span>
          </button>
          <ul className="mt-4 space-y-1.5 text-xs text-ink-500">
            <li>{tr("Photos: take it straight on, with good light, one page per photo.")}</li>
            <li>{tr("Excel or CSV: columns Section, Name, Price and Description (only Name is required).")}</li>
            <li>{tr("The file is read on your computer and isn't stored. You check the list before anything is saved.")}</li>
          </ul>
        </>
      )}

      {step === "reading" && (
        <div className="py-10 text-center">
          <Loader2 className="w-8 h-8 animate-spin mx-auto text-ink-400" />
          <p className="font-semibold text-ink-900 mt-4">{tr(status.key, status.vars)}</p>
          <p className="text-xs text-ink-400 mt-1 truncate">{fileName}</p>
          <div className="mx-auto mt-4 h-1.5 w-56 rounded-full bg-ink-100 overflow-hidden">
            <div
              className={cn("h-full bg-ink-900 transition-all", status.ratio === null && "animate-pulse w-1/3")}
              style={status.ratio === null ? undefined : { width: `${Math.round(status.ratio * 100)}%` }}
            />
          </div>
          <p className="text-xs text-ink-400 mt-4">{tr("Photos can take up to a minute the first time.")}</p>
        </div>
      )}

      {step === "review" && (
        <>
          <p className="text-sm text-ink-500 mb-3">
            {tr("We found {n} items in {file}. Fix anything that was read wrong and untick what you don't want.", { n: rows.length, file: fileName })}
          </p>
          <div className="rounded-2xl border border-ink-100 overflow-hidden">
            <div className="max-h-[52vh] overflow-y-auto">
              <table className="w-full text-sm">
                <thead className="bg-ink-50 text-xs text-ink-500 sticky top-0">
                  <tr>
                    <th className="w-10 p-2" />
                    <th className="text-left font-semibold p-2">{tr("Section")}</th>
                    <th className="text-left font-semibold p-2">{tr("Name")}</th>
                    <th className="text-left font-semibold p-2 w-28">{tr(euro ? "Price (€)" : "Price ($)")}</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-ink-100">
                  {rows.map((r, i) => (
                    <tr key={i} className={cn(!r.keep && "opacity-40")}>
                      <td className="p-2 text-center">
                        <input type="checkbox" checked={r.keep} onChange={(e) => update(i, { keep: e.target.checked })} className="w-4 h-4 accent-ink-900" aria-label={tr("Keep")} />
                      </td>
                      <td className="p-1.5">
                        <input value={r.section ?? ""} onChange={(e) => update(i, { section: e.target.value })} maxLength={60} className="input py-1.5 text-sm" />
                      </td>
                      <td className="p-1.5">
                        <input value={r.name} onChange={(e) => update(i, { name: e.target.value })} maxLength={120} className="input py-1.5 text-sm" />
                      </td>
                      <td className="p-1.5">
                        <input
                          inputMode="decimal"
                          value={r.price ?? ""}
                          onChange={(e) => {
                            const v = e.target.value.replace(/[^0-9.,]/g, "");
                            update(i, { price: v === "" ? null : Number(v.replace(",", ".")) });
                          }}
                          className="input py-1.5 text-sm tabular-nums"
                        />
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
          <button
            type="button"
            onClick={() => setRows((xs) => [...xs, { section: xs[xs.length - 1]?.section ?? null, name: "", price: null, description: null, keep: true }])}
            className="btn-ghost text-sm mt-2"
          >
            <Plus className="w-4 h-4" /> {tr("Add a row")}
          </button>
          <div className="flex justify-between items-center gap-2 mt-5">
            <button onClick={() => setStep("pick")} className="btn-ghost text-sm">{tr("Another file")}</button>
            <div className="flex gap-2">
              <button onClick={onClose} className="btn-secondary">{tr("Cancel")}</button>
              <button onClick={save} disabled={saving || !kept.length} className="btn-primary">
                {saving && <Loader2 className="w-4 h-4 animate-spin" />}
                {tr("Add {n} items", { n: kept.length })}
              </button>
            </div>
          </div>
        </>
      )}
    </Modal>
  );
}

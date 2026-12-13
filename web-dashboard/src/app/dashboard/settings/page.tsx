"use client";

import { getLang, tr } from "@/lib/i18n";

import { useEffect, useRef, useState } from "react";
import toast from "react-hot-toast";
import dynamic from "next/dynamic";
import { Camera, Crosshair, Loader2, MapPin, Radar, Save, Search, Store, Trash2 } from "lucide-react";
import { CATEGORY_GROUPS, groupLabel } from "@/lib/categories";
import { geocodeOSM, parseLocation } from "@/components/LocationPicker";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";

const MX_STATES = [
  "Aguascalientes", "Baja California", "Baja California Sur", "Campeche", "Chiapas", "Chihuahua",
  "Ciudad de México", "Coahuila", "Colima", "Durango", "Estado de México", "Guanajuato", "Guerrero",
  "Hidalgo", "Jalisco", "Michoacán", "Morelos", "Nayarit", "Nuevo León", "Oaxaca", "Puebla", "Querétaro",
  "Quintana Roo", "San Luis Potosí", "Sinaloa", "Sonora", "Tabasco", "Tamaulipas", "Tlaxcala", "Veracruz",
  "Yucatán", "Zacatecas",
];
import { planFor } from "@/lib/plans";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { PageHeader, PageSkeleton } from "@/components/ui";

const LocationPicker = dynamic(() => import("@/components/LocationPicker"), {
  ssr: false,
  loading: () => <div className="h-80 w-full rounded-xl skeleton" />,
});


export default function SettingsPage() {
  const { business, user, loading, refresh } = useBusiness();
  const router = useRouter();
  const [saving, setSaving] = useState(false);
  const [uploading, setUploading] = useState(false);
  const fileRef = useRef<HTMLInputElement>(null);

  const [name, setName] = useState("");
  const [description, setDescription] = useState("");
  const [category, setCategory] = useState("restaurant");
  const [address, setAddress] = useState("");
  const [city, setCity] = useState("");
  const [stateName, setStateName] = useState("");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [logoUrl, setLogoUrl] = useState<string | null>(null);
  const [lat, setLat] = useState<number | null>(null);
  const [lng, setLng] = useState<number | null>(null);

  useEffect(() => {
    if (!business) return;
    setName(business.name);
    setDescription(business.description || "");
    setCategory(business.category);
    setAddress(business.address_line1 || "");
    setCity(business.city || "");
    setStateName(business.state || "");
    setPhone(business.phone || "");
    setEmail(business.email || "");
    setLogoUrl(business.logo_url || null);
    const loc = parseLocation((business as { location?: unknown }).location);
    if (loc) {
      setLat(loc.lat);
      setLng(loc.lng);
    }
  }, [business]);

  const [searching, setSearching] = useState(false);

  async function geocodeAddress(addr: string, cityName: string) {
    try {
      return await geocodeOSM([addr, cityName].filter(Boolean).join(", "));
    } catch (e) {
      console.error("Geocoding error:", e);
      return null;
    }
  }

  async function findOnMap() {
    if (!address && !city) return toast.error(tr("Type an address or city first"));
    setSearching(true);
    const g = await geocodeAddress(address, city);
    setSearching(false);
    if (!g) return toast.error(tr("Address not found — click the map to place your pin"));
    setLat(g.lat);
    setLng(g.lng);
    toast.success(tr("Found it. Drag the pin to adjust."));
  }

  function locateMe() {
    if (!navigator.geolocation) return toast.error(tr("Location isn't available in this browser"));
    navigator.geolocation.getCurrentPosition(
      (p) => {
        setLat(p.coords.latitude);
        setLng(p.coords.longitude);
      },
      () => toast.error(tr("Couldn't get your location")),
      { enableHighAccuracy: true, timeout: 10000 },
    );
  }

  async function uploadLogo(file: File) {
    if (!business) return toast.error(tr("Save your business first, then add a logo"));
    if (!file.type.startsWith("image/")) return toast.error(tr("Please choose an image"));
    setUploading(true);
    const ext = file.name.split(".").pop()?.toLowerCase() || "png";
    const path = `businesses/${business.id}/logo_${Date.now()}.${ext}`;
    const { error } = await supabase.storage.from("business-assets").upload(path, file, { upsert: true, contentType: file.type });
    if (error) {
      setUploading(false);
      return toast.error(tr("Upload failed: {msg}", { msg: error.message }));
    }
    const url = supabase.storage.from("business-assets").getPublicUrl(path).data.publicUrl;
    await supabase.from("businesses").update({ logo_url: url }).eq("id", business.id);
    setLogoUrl(url);
    setUploading(false);
    toast.success(tr("Logo updated"));
    refresh();
  }

  async function handleSave(e: React.FormEvent) {
    e.preventDefault();
    if (!user) return;
    setSaving(true);
    try {
      // The pin on the map wins; only look the address up when no pin is set yet.
      let coords = lat != null && lng != null ? { lat, lng } : null;
      if (!coords && (address || city)) {
        const g = await geocodeAddress(address, city);
        if (g) {
          coords = { lat: g.lat, lng: g.lng };
          setLat(g.lat);
          setLng(g.lng);
        }
      }
      if (!coords && !business) {
        throw new Error(tr("Place your business on the map (search the address or click the map)"));
      }
      const payload: Record<string, unknown> = {
        name,
        description,
        category,
        address_line1: address,
        city,
        state: stateName || null,
        country: business?.country || "MX",
        phone,
        email,
      };
      if (coords) {
        payload.location = `SRID=4326;POINT(${coords.lng} ${coords.lat})`;
      }
      const { error } = business
        ? await supabase.from("businesses").update(payload).eq("id", business.id)
        : await supabase.from("businesses").insert({ ...payload, owner_id: user.id });
      if (error) throw error;
      toast.success(tr(business ? "Settings saved" : "Business created! Now send your application."));
      await refresh();
      if (!business) router.push("/dashboard/solicitud");
    } catch (err: any) {
      toast.error(err.message || tr("Failed to save"));
    } finally {
      setSaving(false);
    }
  }

  if (loading) return <PageSkeleton />;

  const radius = planFor(business?.subscription_tier).radiusMeters;

  return (
    <div className="max-w-5xl">
      <PageHeader
        title={tr(business ? "Business settings" : "Set up your business")}
        subtitle={tr(business ? "This is how customers see you in the Promofy app" : "Fill in your details to start publishing promotions")}
      />

      <form onSubmit={handleSave} className="grid lg:grid-cols-[1fr_340px] gap-6">
        <div className="space-y-6">
          <section className="card p-6">
            <div className="flex items-center gap-3 mb-6">
              <div className="w-11 h-11 bg-ink-900 rounded-2xl flex items-center justify-center">
                <Store className="w-5 h-5 text-white" strokeWidth={1.9} />
              </div>
              <h2 className="card-title">{tr("Basic information")}</h2>
            </div>

            <div className="flex items-center gap-5 mb-6">
              <input ref={fileRef} type="file" accept="image/*" className="hidden" onChange={(e) => e.target.files?.[0] && uploadLogo(e.target.files[0])} />
              <button
                type="button"
                onClick={() => fileRef.current?.click()}
                className="relative w-20 h-20 rounded-2xl overflow-hidden bg-gradient-to-br from-accent-400 to-primary-500 flex items-center justify-center text-white text-2xl font-semibold group"
              >
                {logoUrl ? (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img src={logoUrl} alt="" className="w-full h-full object-cover" />
                ) : (
                  (name || "?")[0]?.toUpperCase()
                )}
                <span className="absolute inset-0 bg-black/40 opacity-0 group-hover:opacity-100 flex items-center justify-center transition-opacity">
                  {uploading ? <Loader2 className="w-5 h-5 animate-spin" /> : <Camera className="w-5 h-5" />}
                </span>
              </button>
              <div className="text-sm">
                <div className="font-semibold">{tr("Logo")}</div>
                <div className="text-ink-500">{tr("Square image, at least 256×256")}</div>
              </div>
            </div>

            <div className="space-y-4">
              <div>
                <label className="label">{tr("Business name *")}</label>
                <input value={name} onChange={(e) => setName(e.target.value)} className="input" required placeholder={tr("e.g. La Esquina Bar")} />
              </div>
              <div>
                <label className="label">{tr("Description")}</label>
                <textarea value={description} onChange={(e) => setDescription(e.target.value)} className="input" rows={3} placeholder={tr("Tell customers about your business…")} />
              </div>
              <div>
                <label className="label">{tr("Category *")}</label>
                <div className="space-y-3">
                  {CATEGORY_GROUPS.map((g) => (
                    <div key={g.en}>
                      <div className="text-[11px] font-semibold text-ink-400 mb-1.5">{groupLabel(g)}</div>
                      <div className="flex flex-wrap gap-2">
                        {g.items.map((c) => {
                          const on = category === c.value;
                          return (
                            <button
                              key={c.value}
                              type="button"
                              aria-pressed={on}
                              onClick={() => setCategory(c.value)}
                              className={`inline-flex items-center gap-2 h-10 pl-3.5 pr-4 rounded-full text-sm font-medium border transition-colors ${
                                on ? "bg-ink-900 border-ink-900 text-white" : "bg-white border-ink-200 text-ink-700 hover:border-ink-400"
                              }`}
                            >
                              <c.icon className={`w-[17px] h-[17px] ${on ? "text-primary-300" : "text-ink-400"}`} strokeWidth={1.75} />
                              {getLang() === "es" ? c.es : c.en}
                            </button>
                          );
                        })}
                      </div>
                    </div>
                  ))}
                </div>
              </div>
              <div className="grid sm:grid-cols-2 gap-4">
                <div>
                  <label className="label">{tr("Phone")}</label>
                  <input value={phone} onChange={(e) => setPhone(e.target.value)} className="input" placeholder="+52 999 123 4567" />
                </div>
                <div>
                  <label className="label">{tr("Email")}</label>
                  <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} className="input" placeholder={tr("contact@business.com")} />
                </div>
              </div>
            </div>
          </section>

          <section className="card p-6">
            <div className="flex items-center gap-3 mb-6">
              <div className="w-11 h-11 bg-ink-900 rounded-2xl flex items-center justify-center">
                <MapPin className="w-5 h-5 text-white" strokeWidth={1.9} />
              </div>
              <h2 className="card-title">{tr("Location")}</h2>
            </div>
            <div className="grid sm:grid-cols-3 gap-4 mb-4">
              <div>
                <label className="label">{tr("Address *")}</label>
                <input value={address} onChange={(e) => setAddress(e.target.value)} className="input" required placeholder={tr("Street address")} />
              </div>
              <div>
                <label className="label">{tr("City *")}</label>
                <input value={city} onChange={(e) => setCity(e.target.value)} className="input" required placeholder={tr("e.g. Mérida")} />
              </div>
              <div>
                <label className="label">{tr("State")}</label>
                <select value={stateName} onChange={(e) => setStateName(e.target.value)} className="input">
                  <option value="">{tr("Choose…")}</option>
                  {MX_STATES.map((s) => (
                    <option key={s} value={s}>{s}</option>
                  ))}
                </select>
              </div>
            </div>
            <div className="flex flex-wrap gap-2 mb-3">
              <button type="button" onClick={findOnMap} disabled={searching} className="btn-secondary text-sm">
                {searching ? <Loader2 className="w-4 h-4 animate-spin" /> : <Search className="w-4 h-4" />}
                {tr("Find address on map")}
              </button>
              <button type="button" onClick={locateMe} className="btn-ghost text-sm">
                <Crosshair className="w-4 h-4" />
                {tr("Use my location")}
              </button>
            </div>
            <LocationPicker
              lat={lat}
              lng={lng}
              radius={radius}
              onChange={(la, ln) => {
                setLat(la);
                setLng(ln);
              }}
            />
            <p className="text-xs text-ink-400 mt-2">
              {lat != null && lng != null
                ? tr("Pin: {lat}, {lng} · drag the pin or click the map to adjust. The circle is your notification radius.", { lat: lat.toFixed(6), lng: lng.toFixed(6) })
                : tr("Search your address or click the map to place your business.")}
            </p>
          </section>
        </div>

        <aside className="space-y-6 lg:sticky lg:top-6 h-fit">
          <section className="card p-6">
            <div className="flex items-center gap-2 font-bold">
              <Radar className="w-5 h-5 text-primary-600" /> {tr("Notification radius")}
            </div>
            <div className="relative w-40 h-40 mx-auto my-6">
              {[1, 0.66, 0.33].map((s) => (
                <span
                  key={s}
                  className="absolute inset-0 m-auto rounded-full border-2 border-primary-300/60 bg-primary-500/5"
                  style={{ width: `${s * 100}%`, height: `${s * 100}%` }}
                />
              ))}
              <span className="absolute inset-0 m-auto w-4 h-4 rounded-full bg-primary-500 shadow-glow" />
            </div>
            <div className="text-center">
              <div className="text-3xl font-semibold">{tr(planFor(business?.subscription_tier).reach)}</div>
              <div className="text-sm text-ink-500">{tr("{tier} plan", { tier: tr(planFor(business?.subscription_tier).name) })}</div>
              {business?.subscription_tier !== "state" && (
                <Link href="/dashboard/subscription" className="inline-block mt-3 text-sm font-semibold text-primary-600 hover:underline">
                  {tr("Reach more people")} →
                </Link>
              )}
            </div>
          </section>

          <button type="submit" disabled={saving} className="btn-primary w-full py-3">
            {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : <Save className="w-4 h-4" />}
            {tr(saving ? "Saving…" : business ? "Save changes" : "Create business")}
          </button>
        </aside>
      </form>

      <DeleteAccount />
    </div>
  );
}

// Account deletion (required by Apple/Google; also linked from /eliminar-cuenta).
function DeleteAccount() {
  const [confirming, setConfirming] = useState(false);
  const [text, setText] = useState("");
  const [busy, setBusy] = useState(false);
  const word = tr("DELETE");

  async function remove() {
    setBusy(true);
    const { data, error } = await supabase.rpc("delete_my_account");
    if (error || !(data as { success?: boolean } | null)?.success) {
      setBusy(false);
      return toast.error(tr("Could not delete the account. Please try again."));
    }
    await supabase.auth.signOut();
    window.location.href = "/";
  }

  return (
    <section className="card p-6 mt-6 border border-red-100">
      <div className="flex items-center gap-2 font-bold text-red-600">
        <Trash2 className="w-5 h-5" /> {tr("Delete account")}
      </div>
      <p className="text-sm text-ink-500 mt-2 max-w-2xl">
        {tr("Deletes your account, your business, its promotions and statistics. This cannot be undone. Cancel any paid plan first under Subscription → Manage.")}
      </p>
      {!confirming ? (
        <button type="button" onClick={() => setConfirming(true)} className="btn-secondary mt-4 !text-red-600">
          {tr("Delete account")}
        </button>
      ) : (
        <div className="mt-4 flex flex-wrap items-center gap-3">
          <input
            value={text}
            onChange={(e) => setText(e.target.value)}
            placeholder={tr("Type {word} to confirm", { word })}
            className="input max-w-xs"
          />
          <button
            type="button"
            disabled={busy || text.trim().toUpperCase() !== word}
            onClick={remove}
            className="btn-primary !bg-red-600 hover:!bg-red-700 disabled:opacity-50"
          >
            {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Trash2 className="w-4 h-4" />}
            {tr("Delete forever")}
          </button>
          <button type="button" onClick={() => { setConfirming(false); setText(""); }} className="text-sm text-ink-500 hover:text-ink-900">
            {tr("Cancel")}
          </button>
        </div>
      )}
    </section>
  );
}

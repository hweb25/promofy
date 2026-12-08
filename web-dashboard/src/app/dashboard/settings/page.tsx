"use client";

import { useEffect, useRef, useState } from "react";
import toast from "react-hot-toast";
import { Camera, Loader2, MapPin, Radar, Save, Store } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { formatDistance } from "@/lib/utils";
import { PageHeader, PageSkeleton } from "@/components/ui";

const GOOGLE_MAPS_KEY = process.env.NEXT_PUBLIC_GOOGLE_MAPS_KEY || "";

const categories = [
  { value: "restaurant", label: "🍽️ Restaurant" },
  { value: "bar", label: "🍹 Bar" },
  { value: "cafe", label: "☕ Cafe" },
  { value: "food_truck", label: "🚚 Food Truck" },
  { value: "bakery", label: "🥐 Bakery" },
  { value: "other", label: "✨ Other" },
];

export default function SettingsPage() {
  const { business, user, loading, refresh } = useBusiness();
  const [saving, setSaving] = useState(false);
  const [uploading, setUploading] = useState(false);
  const fileRef = useRef<HTMLInputElement>(null);

  const [name, setName] = useState("");
  const [description, setDescription] = useState("");
  const [category, setCategory] = useState("restaurant");
  const [address, setAddress] = useState("");
  const [city, setCity] = useState("");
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
    setPhone(business.phone || "");
    setEmail(business.email || "");
    setLogoUrl(business.logo_url || null);
    if (business.latitude) setLat(business.latitude);
    if (business.longitude) setLng(business.longitude);
  }, [business]);

  async function geocodeAddress(addr: string, cityName: string) {
    if (!GOOGLE_MAPS_KEY) return null;
    try {
      const q = encodeURIComponent(`${addr}, ${cityName}`);
      const res = await fetch(`https://maps.googleapis.com/maps/api/geocode/json?address=${q}&key=${GOOGLE_MAPS_KEY}`);
      const data = await res.json();
      if (data.results?.length) return data.results[0].geometry.location as { lat: number; lng: number };
    } catch (e) {
      console.error("Geocoding error:", e);
    }
    return null;
  }

  async function uploadLogo(file: File) {
    if (!business) return toast.error("Save your business first, then add a logo");
    if (!file.type.startsWith("image/")) return toast.error("Please choose an image");
    setUploading(true);
    const ext = file.name.split(".").pop()?.toLowerCase() || "png";
    const path = `businesses/${business.id}/logo_${Date.now()}.${ext}`;
    const { error } = await supabase.storage.from("business-assets").upload(path, file, { upsert: true, contentType: file.type });
    if (error) {
      setUploading(false);
      return toast.error(`Upload failed: ${error.message}`);
    }
    const url = supabase.storage.from("business-assets").getPublicUrl(path).data.publicUrl;
    await supabase.from("businesses").update({ logo_url: url }).eq("id", business.id);
    setLogoUrl(url);
    setUploading(false);
    toast.success("Logo updated");
    refresh();
  }

  async function handleSave(e: React.FormEvent) {
    e.preventDefault();
    if (!user) return;
    setSaving(true);
    try {
      let coords = lat && lng ? { lat, lng } : null;
      if (address && city) {
        const g = await geocodeAddress(address, city);
        if (g) {
          coords = g;
          setLat(g.lat);
          setLng(g.lng);
        }
      }
      const payload: Record<string, unknown> = {
        name,
        description,
        category,
        address_line1: address,
        city,
        country: business?.country || "MX",
        phone,
        email,
      };
      if (coords) {
        payload.location = `POINT(${coords.lng} ${coords.lat})`;
        payload.latitude = coords.lat;
        payload.longitude = coords.lng;
      }
      const { error } = business
        ? await supabase.from("businesses").update(payload).eq("id", business.id)
        : await supabase.from("businesses").insert({ ...payload, owner_id: user.id });
      if (error) throw error;
      toast.success(business ? "Settings saved" : "Business created! 🎉");
      refresh();
    } catch (err: any) {
      toast.error(err.message || "Failed to save");
    } finally {
      setSaving(false);
    }
  }

  if (loading) return <PageSkeleton />;

  const mapQuery = encodeURIComponent(lat && lng ? `${lat},${lng}` : address && city ? `${address}, ${city}` : city || "Mexico");
  const radius = business?.geofence_radius_meters ?? 100;

  return (
    <div className="max-w-5xl">
      <PageHeader
        title={business ? "Business settings" : "Set up your business"}
        subtitle={business ? "This is how customers see you in the Promofy app" : "Fill in your details to start publishing promotions"}
      />

      <form onSubmit={handleSave} className="grid lg:grid-cols-[1fr_340px] gap-6">
        <div className="space-y-6">
          <section className="card p-6">
            <div className="flex items-center gap-3 mb-6">
              <div className="w-10 h-10 bg-primary-50 rounded-xl flex items-center justify-center">
                <Store className="w-5 h-5 text-primary-500" />
              </div>
              <h2 className="text-lg font-bold">Basic information</h2>
            </div>

            <div className="flex items-center gap-5 mb-6">
              <input ref={fileRef} type="file" accept="image/*" className="hidden" onChange={(e) => e.target.files?.[0] && uploadLogo(e.target.files[0])} />
              <button
                type="button"
                onClick={() => fileRef.current?.click()}
                className="relative w-20 h-20 rounded-2xl overflow-hidden bg-gradient-to-br from-accent-400 to-primary-500 flex items-center justify-center text-white text-2xl font-bold group"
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
                <div className="font-semibold">Logo</div>
                <div className="text-ink-500">Square image, at least 256×256</div>
              </div>
            </div>

            <div className="space-y-4">
              <div>
                <label className="label">Business name *</label>
                <input value={name} onChange={(e) => setName(e.target.value)} className="input" required placeholder="e.g. La Esquina Bar" />
              </div>
              <div>
                <label className="label">Description</label>
                <textarea value={description} onChange={(e) => setDescription(e.target.value)} className="input" rows={3} placeholder="Tell customers about your business…" />
              </div>
              <div>
                <label className="label">Category *</label>
                <div className="flex flex-wrap gap-2">
                  {categories.map((c) => (
                    <button
                      key={c.value}
                      type="button"
                      onClick={() => setCategory(c.value)}
                      className={`px-4 py-2 rounded-xl text-sm font-medium transition-all ${
                        category === c.value ? "bg-ink-900 text-white" : "bg-ink-50 border border-ink-100 text-ink-600 hover:border-ink-300"
                      }`}
                    >
                      {c.label}
                    </button>
                  ))}
                </div>
              </div>
              <div className="grid sm:grid-cols-2 gap-4">
                <div>
                  <label className="label">Phone</label>
                  <input value={phone} onChange={(e) => setPhone(e.target.value)} className="input" placeholder="+52 999 123 4567" />
                </div>
                <div>
                  <label className="label">Email</label>
                  <input type="email" value={email} onChange={(e) => setEmail(e.target.value)} className="input" placeholder="contact@business.com" />
                </div>
              </div>
            </div>
          </section>

          <section className="card p-6">
            <div className="flex items-center gap-3 mb-6">
              <div className="w-10 h-10 bg-blue-50 rounded-xl flex items-center justify-center">
                <MapPin className="w-5 h-5 text-blue-500" />
              </div>
              <h2 className="text-lg font-bold">Location</h2>
            </div>
            <div className="grid sm:grid-cols-2 gap-4 mb-4">
              <div>
                <label className="label">Address *</label>
                <input value={address} onChange={(e) => setAddress(e.target.value)} className="input" required placeholder="Street address" />
              </div>
              <div>
                <label className="label">City *</label>
                <input value={city} onChange={(e) => setCity(e.target.value)} className="input" required placeholder="e.g. Mérida" />
              </div>
            </div>
            {GOOGLE_MAPS_KEY && (
              <div className="h-72 rounded-xl overflow-hidden border border-ink-100">
                <iframe
                  title="Business location"
                  width="100%"
                  height="100%"
                  style={{ border: 0 }}
                  loading="lazy"
                  referrerPolicy="no-referrer-when-downgrade"
                  src={`https://www.google.com/maps/embed/v1/place?key=${GOOGLE_MAPS_KEY}&q=${mapQuery}&zoom=16`}
                />
              </div>
            )}
            {lat && lng && (
              <p className="text-xs text-ink-300 mt-2">
                Coordinates: {lat.toFixed(6)}, {lng.toFixed(6)}
              </p>
            )}
          </section>
        </div>

        <aside className="space-y-6 lg:sticky lg:top-6 h-fit">
          <section className="card p-6">
            <div className="flex items-center gap-2 font-bold">
              <Radar className="w-5 h-5 text-primary-500" /> Notification radius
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
              <div className="text-3xl font-bold">{formatDistance(radius)}</div>
              <div className="text-sm text-ink-500 capitalize">{business?.subscription_tier ?? "free"} plan</div>
            </div>
          </section>

          <button type="submit" disabled={saving} className="btn-primary w-full py-3">
            {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : <Save className="w-4 h-4" />}
            {saving ? "Saving…" : business ? "Save changes" : "Create business"}
          </button>
        </aside>
      </form>
    </div>
  );
}

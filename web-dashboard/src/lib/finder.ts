/**
 * Business finder for the admin panel.
 *
 * OpenStreetMap (free, open data under the ODbL): the place is found with
 * Nominatim and the businesses with the Overpass API, straight from the
 * admin's browser. Results can be saved as prospects (business_leads).
 *
 * Google Places (optional, official API, needs GOOGLE_PLACES_API_KEY on the
 * server): adds rating and number of reviews. Goes through
 * /api/admin/places so the key never reaches the browser. Google's terms
 * only allow keeping the place id, so that is all a saved Google prospect
 * stores; the rest is fetched live.
 */
import { supabase } from "@/lib/supabase";
import { tr } from "@/lib/i18n";

export type FinderSource = "osm" | "google";

export type FinderResult = {
  source: FinderSource;
  id: string; // "node/123" or a Google place id
  name: string;
  category: string;
  address: string;
  postal_code: string;
  city: string;
  phone: string;
  website: string;
  email: string;
  opening_hours: string;
  brand: string;
  lat: number | null;
  lng: number | null;
  distance: number | null; // meters from the searched point
  rating: number | null;
  reviews: number | null;
  mapsUrl: string;
};

export type Place = { lat: number; lng: number; label: string };

/** City, neighbourhood or postal code → a point on the map. */
export async function geocode(query: string, country: "es" | "mx"): Promise<Place | null> {
  const q = query.trim();
  if (!q) return null;
  const params = new URLSearchParams({ format: "jsonv2", limit: "1", countrycodes: country, "accept-language": "es" });
  if (/^\d{4,5}$/.test(q)) params.set("postalcode", q);
  else params.set("q", q);
  const res = await fetch(`https://nominatim.openstreetmap.org/search?${params}`, {
    headers: { Accept: "application/json" },
  });
  if (!res.ok) throw new Error(`Nominatim ${res.status}`);
  const rows = (await res.json()) as { lat: string; lon: string; display_name: string }[];
  if (!rows.length) return null;
  const label = rows[0].display_name.split(",").slice(0, 3).join(",").trim();
  return { lat: Number(rows[0].lat), lng: Number(rows[0].lon), label };
}

/* ── OpenStreetMap tags for each Promofy category ───────────────────────── */

const SELECTORS: Record<string, Record<string, string[]>> = {
  restaurant: { amenity: ["restaurant", "fast_food"] },
  cafe: { amenity: ["cafe"] },
  bar: { amenity: ["bar", "pub", "biergarten"] },
  bakery: { shop: ["bakery"] },
  pastry: { shop: ["pastry", "confectionery", "chocolate"] },
  ice_cream: { amenity: ["ice_cream"], shop: ["ice_cream"] },
  food_truck: { amenity: ["fast_food"], street_vendor: ["yes"] },
  supermarket: { shop: ["supermarket"] },
  grocery: { shop: ["convenience", "greengrocer", "grocery", "deli", "butcher"] },
  pharmacy: { amenity: ["pharmacy"], shop: ["chemist"] },
  spa: { leisure: ["sauna"], amenity: ["public_bath"], shop: ["beauty"] },
  massage: { shop: ["massage"] },
  beauty: { shop: ["beauty", "hairdresser"] },
  chiropractor: { healthcare: ["chiropractor"], "healthcare:speciality": ["chiropractic"] },
  dentist: { amenity: ["dentist"], healthcare: ["dentist"] },
  gym: { leisure: ["fitness_centre"] },
  womens_fashion: { shop: ["clothes"] },
  mens_fashion: { shop: ["clothes"] },
  perfumery: { shop: ["perfumery", "cosmetics"] },
  retail: {
    shop: ["clothes", "shoes", "gift", "department_store", "jewelry", "boutique", "fashion_accessories", "toys", "books", "variety_store"],
  },
  attraction: { tourism: ["attraction", "museum", "zoo", "theme_park", "aquarium", "gallery"], leisure: ["water_park"] },
  hotel: { tourism: ["hotel", "hostel", "guest_house"] },
};

export const FINDER_CATEGORIES = Object.keys(SELECTORS);

const esc = (s: string) => s.replace(/[\\"]/g, "\\$&").replace(/[.*+?^${}()|[\]]/g, "\\$&");

function overpassQuery(categories: string[], lat: number, lng: number, radius: number): string {
  const byKey = new Map<string, Set<string>>();
  for (const c of categories) {
    for (const [key, values] of Object.entries(SELECTORS[c] ?? {})) {
      const set = byKey.get(key) ?? new Set<string>();
      values.forEach((v) => set.add(v));
      byKey.set(key, set);
    }
  }
  const around = `(around:${Math.round(radius)},${lat.toFixed(6)},${lng.toFixed(6)})`;
  const parts = Array.from(byKey.entries()).map(
    ([key, values]) => `nwr["${key}"~"^(${Array.from(values).map(esc).join("|")})$"]["name"]${around};`
  );
  return `[out:json][timeout:90];(${parts.join("")});out center tags 4000;`;
}

/** Which Promofy category an OpenStreetMap place belongs to (or null). */
export function classify(t: Record<string, string>): string | null {
  const amenity = t.amenity ?? "";
  const shop = t.shop ?? "";
  const leisure = t.leisure ?? "";
  const tourism = t.tourism ?? "";
  const health = t.healthcare ?? "";
  const vendor = t.street_vendor === "yes";

  if (vendor && (!amenity || ["fast_food", "restaurant", "cafe", "ice_cream"].includes(amenity))) return "food_truck";
  if (amenity === "restaurant" || amenity === "fast_food") return "restaurant";
  if (amenity === "cafe") return "cafe";
  if (["bar", "pub", "biergarten"].includes(amenity)) return "bar";
  if (amenity === "ice_cream" || shop === "ice_cream") return "ice_cream";
  if (amenity === "pharmacy" || shop === "chemist") return "pharmacy";
  if (amenity === "dentist" || health === "dentist") return "dentist";
  if (health === "chiropractor" || /chiropract/.test(t["healthcare:speciality"] ?? "")) return "chiropractor";
  if (amenity === "public_bath" || leisure === "sauna") return "spa";
  if (shop === "bakery") return "bakery";
  if (["pastry", "confectionery", "chocolate"].includes(shop)) return "pastry";
  if (shop === "supermarket") return "supermarket";
  if (["convenience", "greengrocer", "grocery", "deli", "butcher"].includes(shop)) return "grocery";
  if (shop === "massage") return "massage";
  if (shop === "beauty") return /spa/.test(t.beauty ?? "") ? "spa" : "beauty";
  if (shop === "hairdresser") return "beauty";
  if (shop === "perfumery" || shop === "cosmetics") return "perfumery";
  if (shop === "clothes") {
    const kinds = new Set((t.clothes ?? "").split(";").map((s) => s.trim()));
    if (kinds.has("women") && !kinds.has("men")) return "womens_fashion";
    if (kinds.has("men") && !kinds.has("women")) return "mens_fashion";
    return "retail";
  }
  if (SELECTORS.retail.shop.includes(shop)) return "retail";
  if (leisure === "fitness_centre") return "gym";
  if (leisure === "water_park") return "attraction";
  if (["hotel", "hostel", "guest_house"].includes(tourism)) return "hotel";
  if (["attraction", "museum", "zoo", "theme_park", "aquarium", "gallery"].includes(tourism)) return "attraction";
  return null;
}

export function distanceMeters(a: { lat: number; lng: number }, b: { lat: number; lng: number }): number {
  const R = 6371000;
  const toRad = (d: number) => (d * Math.PI) / 180;
  const dLat = toRad(b.lat - a.lat);
  const dLng = toRad(b.lng - a.lng);
  const h = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

// Public Overpass servers, tried in order until one answers.
const OVERPASS = [
  "https://overpass-api.de/api/interpreter",
  "https://overpass.kumi.systems/api/interpreter",
  "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
];

type OsmElement = {
  type: string;
  id: number;
  lat?: number;
  lon?: number;
  center?: { lat: number; lon: number };
  tags?: Record<string, string>;
};

async function overpass(query: string): Promise<OsmElement[]> {
  let last = "";
  for (const url of OVERPASS) {
    const ctrl = new AbortController();
    const timer = setTimeout(() => ctrl.abort(), 95_000);
    try {
      const res = await fetch(url, {
        method: "POST",
        body: new URLSearchParams({ data: query }),
        signal: ctrl.signal,
      });
      const text = await res.text();
      if (!res.ok) {
        last = `${new URL(url).host} ${res.status}`;
        continue;
      }
      const json = JSON.parse(text) as { elements?: OsmElement[]; remark?: string };
      if (!json.elements) {
        last = json.remark ?? "no data";
        continue;
      }
      return json.elements;
    } catch (e) {
      last = e instanceof Error ? e.message : String(e);
    } finally {
      clearTimeout(timer);
    }
  }
  throw new Error(tr("OpenStreetMap is busy right now ({detail}). Try again in a minute or with a smaller radius.", { detail: last }));
}

/** Every business of these categories within `radius` meters of the place. */
export async function searchOsm(place: Place, categories: string[], radius: number): Promise<FinderResult[]> {
  const elements = await overpass(overpassQuery(categories, place.lat, place.lng, radius));
  const wanted = new Set(categories);
  const seen = new Set<string>();
  const out: FinderResult[] = [];
  for (const el of elements) {
    const t = el.tags ?? {};
    const category = classify(t);
    if (!category || !wanted.has(category) || !t.name) continue;
    const id = `${el.type}/${el.id}`;
    if (seen.has(id)) continue;
    seen.add(id);
    const lat = el.lat ?? el.center?.lat ?? null;
    const lng = el.lon ?? el.center?.lon ?? null;
    const street = [t["addr:street"], t["addr:housenumber"]].filter(Boolean).join(" ");
    out.push({
      source: "osm",
      id,
      name: t.name,
      category,
      address: street,
      postal_code: t["addr:postcode"] ?? "",
      city: t["addr:city"] ?? "",
      phone: t.phone ?? t["contact:phone"] ?? t["contact:mobile"] ?? "",
      website: t.website ?? t["contact:website"] ?? t.url ?? "",
      email: t.email ?? t["contact:email"] ?? "",
      opening_hours: t.opening_hours ?? "",
      brand: t.brand ?? "",
      lat,
      lng,
      distance: lat != null && lng != null ? distanceMeters(place, { lat, lng }) : null,
      rating: null,
      reviews: null,
      mapsUrl: `https://www.openstreetmap.org/${id}`,
    });
  }
  return out;
}

/* ── Google Places, through our own API route ───────────────────────────── */

async function authHeader(): Promise<Record<string, string>> {
  const { data } = await supabase.auth.getSession();
  const token = data.session?.access_token;
  return token ? { Authorization: `Bearer ${token}` } : {};
}

export async function googleConfigured(): Promise<boolean> {
  try {
    const res = await fetch("/api/admin/places", { headers: await authHeader() });
    if (!res.ok) return false;
    return ((await res.json()) as { configured?: boolean }).configured === true;
  } catch {
    return false;
  }
}

async function postPlaces<T>(body: unknown): Promise<T> {
  const res = await fetch("/api/admin/places", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...(await authHeader()) },
    body: JSON.stringify(body),
  });
  const json = (await res.json().catch(() => ({}))) as { error?: string };
  if (!res.ok) throw new Error(json.error ?? `Google ${res.status}`);
  return json as T;
}

export async function searchGoogle(
  place: Place,
  category: string,
  text: string,
  radius: number,
  minRating: number
): Promise<FinderResult[]> {
  const { results } = await postPlaces<{ results: FinderResult[] }>({
    query: `${text} en ${place.label}`,
    lat: place.lat,
    lng: place.lng,
    radius,
    minRating,
    category,
  });
  return results.map((r) => ({
    ...r,
    distance: r.lat != null && r.lng != null ? distanceMeters(place, { lat: r.lat, lng: r.lng }) : null,
  }));
}

/** Live details of saved Google prospects (only their place id is stored). */
export async function googleDetails(ids: string[]): Promise<Record<string, FinderResult>> {
  if (!ids.length) return {};
  const { results } = await postPlaces<{ results: FinderResult[] }>({ details: ids.slice(0, 25) });
  return Object.fromEntries(results.map((r) => [r.id, r]));
}

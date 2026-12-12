import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";

/**
 * Google Places (official API) for the admin business finder: rating and
 * number of reviews. Needs GOOGLE_PLACES_API_KEY in the server's .env
 * (Places API (New) enabled, billing on). Admins only.
 *
 *   GET                         → { configured }
 *   POST { query, lat, lng, radius, minRating, category } → { results }
 *   POST { details: [placeId…] } → { results }   (live data for saved ids)
 */
const KEY = process.env.GOOGLE_PLACES_API_KEY ?? "";
const API = "https://places.googleapis.com/v1";
const FIELDS = [
  "id",
  "displayName",
  "formattedAddress",
  "location",
  "rating",
  "userRatingCount",
  "nationalPhoneNumber",
  "websiteUri",
  "googleMapsUri",
  "businessStatus",
];

async function isAdmin(req: NextRequest): Promise<boolean> {
  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return false;
  const client = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
  const { data, error } = await client.rpc("is_admin");
  return !error && data === true;
}

type GPlace = {
  id: string;
  displayName?: { text?: string };
  formattedAddress?: string;
  location?: { latitude: number; longitude: number };
  rating?: number;
  userRatingCount?: number;
  nationalPhoneNumber?: string;
  websiteUri?: string;
  googleMapsUri?: string;
  businessStatus?: string;
};

const toResult = (p: GPlace, category: string) => ({
  source: "google" as const,
  id: p.id,
  name: p.displayName?.text ?? "",
  category,
  address: p.formattedAddress ?? "",
  postal_code: "",
  city: "",
  phone: p.nationalPhoneNumber ?? "",
  website: p.websiteUri ?? "",
  email: "",
  opening_hours: "",
  brand: "",
  lat: p.location?.latitude ?? null,
  lng: p.location?.longitude ?? null,
  distance: null,
  rating: p.rating ?? null,
  reviews: p.userRatingCount ?? null,
  mapsUrl: p.googleMapsUri ?? `https://www.google.com/maps/place/?q=place_id:${p.id}`,
});

async function google<T>(url: string, init: RequestInit, mask: string): Promise<T> {
  const res = await fetch(url, {
    ...init,
    headers: { "Content-Type": "application/json", "X-Goog-Api-Key": KEY, "X-Goog-FieldMask": mask, ...init.headers },
    cache: "no-store",
  });
  const json = (await res.json().catch(() => ({}))) as T & { error?: { message?: string } };
  if (!res.ok) throw new Error(json.error?.message ?? `Google Places ${res.status}`);
  return json;
}

export async function GET(req: NextRequest) {
  if (!(await isAdmin(req))) return NextResponse.json({ error: "Admins only" }, { status: 403 });
  return NextResponse.json({ configured: KEY.length > 0 });
}

export async function POST(req: NextRequest) {
  if (!(await isAdmin(req))) return NextResponse.json({ error: "Admins only" }, { status: 403 });
  if (!KEY) {
    return NextResponse.json(
      { error: "Google ratings are off. Add GOOGLE_PLACES_API_KEY to the server's .env and restart the dashboard." },
      { status: 501 }
    );
  }
  const body = (await req.json().catch(() => ({}))) as Record<string, unknown>;

  try {
    // Live details for saved prospects (we only keep their place ids).
    if (Array.isArray(body.details)) {
      const ids = body.details.filter((x): x is string => typeof x === "string" && /^[\w-]{10,300}$/.test(x)).slice(0, 25);
      const places = await Promise.all(
        ids.map((id) =>
          google<GPlace>(`${API}/places/${encodeURIComponent(id)}?languageCode=es`, { method: "GET" }, FIELDS.join(",")).catch(
            () => null
          )
        )
      );
      return NextResponse.json({ results: places.filter((p): p is GPlace => !!p).map((p) => toResult(p, "")) });
    }

    const query = typeof body.query === "string" ? body.query.slice(0, 200) : "";
    const lat = Number(body.lat);
    const lng = Number(body.lng);
    const radius = Math.min(Math.max(Number(body.radius) || 2000, 100), 50000);
    const minRating = Math.min(Math.max(Number(body.minRating) || 0, 0), 5);
    const category = typeof body.category === "string" ? body.category.slice(0, 40) : "";
    if (!query || !Number.isFinite(lat) || !Number.isFinite(lng)) {
      return NextResponse.json({ error: "Missing search" }, { status: 400 });
    }

    // Up to 3 pages of 20 (Google's maximum for one search).
    const mask = FIELDS.map((f) => `places.${f}`).join(",") + ",nextPageToken";
    const results: ReturnType<typeof toResult>[] = [];
    let pageToken: string | undefined;
    for (let page = 0; page < 3; page++) {
      const json = await google<{ places?: GPlace[]; nextPageToken?: string }>(
        `${API}/places:searchText`,
        {
          method: "POST",
          body: JSON.stringify({
            textQuery: query,
            languageCode: "es",
            pageSize: 20,
            locationBias: { circle: { center: { latitude: lat, longitude: lng }, radius } },
            ...(minRating > 0 ? { minRating: Math.round(minRating * 2) / 2 } : {}),
            ...(pageToken ? { pageToken } : {}),
          }),
        },
        mask
      );
      for (const p of json.places ?? []) {
        if (p.businessStatus === "CLOSED_PERMANENTLY") continue;
        results.push(toResult(p, category));
      }
      pageToken = json.nextPageToken;
      if (!pageToken) break;
    }
    return NextResponse.json({ results });
  } catch (e) {
    return NextResponse.json({ error: e instanceof Error ? e.message : String(e) }, { status: 502 });
  }
}

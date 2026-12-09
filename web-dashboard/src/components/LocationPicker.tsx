"use client";

import { useEffect, useRef } from "react";
import "leaflet/dist/leaflet.css";
import type { Map as LeafletMap, Marker, Circle } from "leaflet";

type Props = {
  lat: number | null;
  lng: number | null;
  radius: number;
  onChange: (lat: number, lng: number) => void;
};

// Free OpenStreetMap tiles (CARTO Voyager style) — no API key needed.
const TILES = "https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png";
const FALLBACK: [number, number] = [19.4326, -99.1332]; // Mexico City

export default function LocationPicker({ lat, lng, radius, onChange }: Props) {
  const el = useRef<HTMLDivElement>(null);
  const map = useRef<LeafletMap | null>(null);
  const marker = useRef<Marker | null>(null);
  const circle = useRef<Circle | null>(null);
  const onChangeRef = useRef(onChange);
  onChangeRef.current = onChange;

  // Create the map once
  useEffect(() => {
    let cancelled = false;
    (async () => {
      const L = (await import("leaflet")).default;
      if (cancelled || !el.current || map.current) return;
      const start: [number, number] = lat != null && lng != null ? [lat, lng] : FALLBACK;
      const m = L.map(el.current, { zoomControl: true, attributionControl: true }).setView(start, lat != null ? 17 : 12);
      L.tileLayer(TILES, {
        subdomains: "abcd",
        maxZoom: 20,
        attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> &copy; <a href="https://carto.com/attributions">CARTO</a>',
      }).addTo(m);

      const icon = L.divIcon({
        className: "",
        html: `<div style="width:34px;height:34px">
          <svg viewBox="0 0 24 24" width="34" height="34" fill="#ff441f" stroke="white" stroke-width="1.5" style="filter:drop-shadow(0 2px 3px rgba(0,0,0,.35))">
            <path d="M12 22s7-6.2 7-12a7 7 0 1 0-14 0c0 5.8 7 12 7 12z"/><circle cx="12" cy="10" r="2.6" fill="white" stroke="none"/>
          </svg></div>`,
        iconSize: [34, 34],
        iconAnchor: [17, 34],
      });

      const mk = L.marker(start, { draggable: true, icon });
      const ci = L.circle(start, { radius, color: "#ff441f", weight: 2, opacity: 0.5, fillOpacity: 0.08 });
      if (lat != null && lng != null) {
        mk.addTo(m);
        ci.addTo(m);
      }
      mk.on("dragend", () => {
        const p = mk.getLatLng();
        ci.setLatLng(p);
        onChangeRef.current(p.lat, p.lng);
      });
      m.on("click", (e) => {
        if (!m.hasLayer(mk)) {
          mk.addTo(m);
          ci.addTo(m);
        }
        mk.setLatLng(e.latlng);
        ci.setLatLng(e.latlng);
        onChangeRef.current(e.latlng.lat, e.latlng.lng);
      });

      map.current = m;
      marker.current = mk;
      circle.current = ci;
      setTimeout(() => m.invalidateSize(), 50);
    })();
    return () => {
      cancelled = true;
      map.current?.remove();
      map.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Follow coordinates set from outside (address search, my location)
  useEffect(() => {
    const m = map.current, mk = marker.current, ci = circle.current;
    if (!m || !mk || !ci || lat == null || lng == null) return;
    const cur = mk.getLatLng();
    if (!m.hasLayer(mk)) {
      mk.addTo(m);
      ci.addTo(m);
    }
    if (Math.abs(cur.lat - lat) > 1e-7 || Math.abs(cur.lng - lng) > 1e-7) {
      mk.setLatLng([lat, lng]);
      ci.setLatLng([lat, lng]);
      m.setView([lat, lng], Math.max(m.getZoom(), 17));
    }
  }, [lat, lng]);

  useEffect(() => {
    circle.current?.setRadius(radius);
  }, [radius]);

  return <div ref={el} className="h-80 w-full rounded-xl overflow-hidden border border-ink-100 z-0" />;
}

/** Look up an address with OpenStreetMap Nominatim (free, no key). */
export async function geocodeOSM(query: string): Promise<{ lat: number; lng: number; label: string } | null> {
  const url = `https://nominatim.openstreetmap.org/search?format=json&limit=1&q=${encodeURIComponent(query)}`;
  const res = await fetch(url, { headers: { "Accept-Language": "es,en" } });
  if (!res.ok) return null;
  const data = await res.json();
  if (!Array.isArray(data) || !data.length) return null;
  return { lat: parseFloat(data[0].lat), lng: parseFloat(data[0].lon), label: data[0].display_name };
}

/** Read lat/lng from a PostGIS geography value as returned by Supabase (hex EWKB or GeoJSON). */
export function parseLocation(loc: unknown): { lat: number; lng: number } | null {
  if (!loc) return null;
  if (typeof loc === "object" && loc && "coordinates" in loc) {
    const [lng, lat] = (loc as { coordinates: number[] }).coordinates;
    return { lat, lng };
  }
  if (typeof loc !== "string" || loc.length < 42) return null;
  const hex = loc;
  const bytes = new Uint8Array(hex.length / 2);
  for (let i = 0; i < bytes.length; i++) bytes[i] = parseInt(hex.substr(i * 2, 2), 16);
  const dv = new DataView(bytes.buffer);
  const le = bytes[0] === 1;
  const type = dv.getUint32(1, le);
  const offset = type & 0x20000000 ? 9 : 5; // skip SRID if present
  const lng = dv.getFloat64(offset, le);
  const lat = dv.getFloat64(offset + 8, le);
  return Number.isFinite(lat) && Number.isFinite(lng) ? { lat, lng } : null;
}

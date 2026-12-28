"use client";

import { locale, tr } from "@/lib/i18n";
import { useEffect, useMemo, useState } from "react";
import toast from "react-hot-toast";
import {
  Check,
  ExternalLink,
  Globe,
  Loader2,
  Mail,
  MapPin,
  Phone,
  Search,
  Star,
} from "lucide-react";
import { adminApi, type NewLead } from "@/lib/admin";
import { CATEGORY_GROUPS, categoryFor, categoryLabel, groupLabel } from "@/lib/categories";
import {
  FINDER_CATEGORIES,
  geocode,
  googleConfigured,
  searchGoogle,
  searchOsm,
  type FinderResult,
  type FinderSource,
  type Place,
} from "@/lib/finder";
import { PageHeader } from "@/components/ui";
import { LeadBoard } from "@/components/admin/LeadBoard";
import {
  Badge,
  ErrorNote,
  FilterTabs,
  LoadingRows,
  NoRows,
  SearchBox,
  TableCard,
  Td,
  Th,
} from "@/components/admin/AdminKit";
import { cn } from "@/lib/utils";

const RADII = [500, 1000, 2000, 5000, 10000];
const km = (m: number | null) => (m == null ? "—" : m < 1000 ? `${Math.round(m)} m` : `${(m / 1000).toFixed(1)} km`);
const num = (n: number) => n.toLocaleString(locale());
const host = (url: string) => url.replace(/^https?:\/\/(www\.)?/, "").replace(/\/.*$/, "");
const href = (url: string) => (/^https?:\/\//.test(url) ? url : `https://${url}`);

export default function BusinessFinderPage() {
  const [tab, setTab] = useState("search");
  const [googleOn, setGoogleOn] = useState(false);

  useEffect(() => {
    googleConfigured().then(setGoogleOn);
  }, []);

  return (
    <div className="space-y-5">
      <PageHeader
        title={tr("Business finder")}
        subtitle={tr("Type a city or a postal code to see every business there, then save the ones to contact as prospects.")}
      />
      <FilterTabs
        value={tab}
        onChange={setTab}
        options={[
          { value: "search", label: tr("Search") },
          { value: "saved", label: tr("Saved prospects") },
        ]}
      />
      {tab === "search" ? <SearchTab googleOn={googleOn} /> : <LeadBoard googleOn={googleOn} />}
    </div>
  );
}

/* ───────────────────────────── Search ───────────────────────────── */

function SearchTab({ googleOn }: { googleOn: boolean }) {
  const [source, setSource] = useState<FinderSource>("osm");
  const [country, setCountry] = useState<"es" | "mx">("es");
  const [area, setArea] = useState("");
  const [radius, setRadius] = useState(2000);
  const [cats, setCats] = useState<Set<string>>(new Set(FINDER_CATEGORIES));
  const [gcat, setGcat] = useState("restaurant");
  const [minRating, setMinRating] = useState(0);

  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [place, setPlace] = useState<Place | null>(null);
  const [results, setResults] = useState<FinderResult[]>([]);
  const [searchedSource, setSearchedSource] = useState<FinderSource>("osm");
  const [saved, setSaved] = useState<Set<string>>(new Set());
  const [selected, setSelected] = useState<Set<string>>(new Set());
  const [saving, setSaving] = useState(false);

  // Filters on the results
  const [text, setText] = useState("");
  const [fcat, setFcat] = useState("");
  const [withPhone, setWithPhone] = useState(false);
  const [withWeb, setWithWeb] = useState(false);
  const [noChains, setNoChains] = useState(false);
  const [hideSaved, setHideSaved] = useState(false);
  const [rated, setRated] = useState(0);
  const [sort, setSort] = useState("distance");
  const [show, setShow] = useState(50);

  const allOn = cats.size === FINDER_CATEGORIES.length;

  function toggleCat(c: string) {
    if (source === "google") return setGcat(c);
    const next = new Set(cats);
    if (next.has(c)) next.delete(c);
    else next.add(c);
    setCats(next);
  }

  async function run(e: React.FormEvent) {
    e.preventDefault();
    if (!area.trim()) return;
    if (source === "osm" && cats.size === 0) return toast.error(tr("Pick at least one kind of business"));
    setLoading(true);
    setError(null);
    setResults([]);
    setSelected(new Set());
    setShow(50);
    try {
      const p = await geocode(area, country);
      if (!p) throw new Error(tr("We couldn't find that place. Try a city name or a postal code."));
      setPlace(p);
      const list =
        source === "osm"
          ? await searchOsm(p, Array.from(cats), radius)
          : (await searchGoogle(p, gcat, categoryFor(gcat).es, radius, minRating)).filter(
              (r) => !minRating || (r.rating ?? 0) >= minRating
            );
      setResults(list);
      setSearchedSource(source);
      setSort(source === "google" ? "rating" : "distance");
      setFcat("");
      const ids = list.map((r) => r.id);
      const already: string[] = [];
      for (let i = 0; i < ids.length; i += 500) {
        already.push(...(await adminApi.savedLeadIds(source, ids.slice(i, i + 500))));
      }
      setSaved(new Set(already));
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err));
    } finally {
      setLoading(false);
    }
  }

  const counts = useMemo(() => {
    const c: Record<string, number> = {};
    for (const r of results) c[r.category] = (c[r.category] ?? 0) + 1;
    return c;
  }, [results]);

  const visible = useMemo(() => {
    const q = text.trim().toLowerCase();
    const rows = results.filter(
      (r) =>
        (!fcat || r.category === fcat) &&
        (!withPhone || r.phone) &&
        (!withWeb || r.website) &&
        (!noChains || !r.brand) &&
        (!hideSaved || !saved.has(r.id)) &&
        (!rated || (r.rating ?? 0) >= rated) &&
        (!q || `${r.name} ${r.address} ${r.city} ${r.postal_code}`.toLowerCase().includes(q))
    );
    const by: Record<string, (a: FinderResult, b: FinderResult) => number> = {
      distance: (a, b) => (a.distance ?? 1e12) - (b.distance ?? 1e12),
      name: (a, b) => a.name.localeCompare(b.name, locale()),
      rating: (a, b) => (b.rating ?? 0) - (a.rating ?? 0) || (b.reviews ?? 0) - (a.reviews ?? 0),
      reviews: (a, b) => (b.reviews ?? 0) - (a.reviews ?? 0),
    };
    return [...rows].sort(by[sort] ?? by.distance);
  }, [results, text, fcat, withPhone, withWeb, noChains, hideSaved, rated, saved, sort]);

  const shown = visible.slice(0, show);
  const selectable = visible.filter((r) => !saved.has(r.id));
  const allSelected = selectable.length > 0 && selectable.every((r) => selected.has(r.id));

  function toggle(id: string) {
    const next = new Set(selected);
    if (next.has(id)) next.delete(id);
    else next.add(id);
    setSelected(next);
  }

  function toggleAll() {
    setSelected(allSelected ? new Set() : new Set(selectable.map((r) => r.id)));
  }

  async function saveSelected() {
    const picked = results.filter((r) => selected.has(r.id));
    if (!picked.length) return;
    setSaving(true);
    try {
      const leads: NewLead[] = picked.map((r) =>
        r.source === "osm"
          ? {
              source: "osm",
              source_id: r.id,
              name: r.name,
              category: r.category,
              address: r.address,
              postal_code: r.postal_code,
              city: r.city,
              phone: r.phone,
              website: r.website,
              email: r.email,
              opening_hours: r.opening_hours,
              lat: r.lat,
              lng: r.lng,
              search_area: area.trim(),
            }
          : // Google: only the place id may be stored (Google Maps Platform terms).
            { source: "google", source_id: r.id, category: r.category, search_area: area.trim() }
      );
      let savedN = 0;
      let skipped = 0;
      for (let i = 0; i < leads.length; i += 500) {
        const res = await adminApi.importLeads(leads.slice(i, i + 500));
        savedN += res.saved;
        skipped += res.skipped;
      }
      toast.success(
        (savedN === 1 ? tr("Saved 1 prospect") : tr("Saved {n} prospects", { n: savedN })) +
          (skipped ? " " + tr("({m} were already saved)", { m: skipped }) : "")
      );
      setSaved(new Set(Array.from(saved).concat(picked.map((r) => r.id))));
      setSelected(new Set());
    } catch (err) {
      toast.error(err instanceof Error ? err.message : String(err));
    } finally {
      setSaving(false);
    }
  }

  const isGoogle = searchedSource === "google";

  return (
    <div className="space-y-5">
      {/* ── Search form ── */}
      <form onSubmit={run} className="card p-4 sm:p-5 space-y-4">
        <div className="flex flex-wrap gap-2">
          <SourceButton active={source === "osm"} onClick={() => setSource("osm")}>
            OpenStreetMap <span className="opacity-60 font-normal">· {tr("free")}</span>
          </SourceButton>
          <SourceButton
            active={source === "google"}
            onClick={() => (googleOn ? setSource("google") : toast(tr("Add GOOGLE_PLACES_API_KEY to the server's .env to turn on Google ratings.")))}
            muted={!googleOn}
          >
            <Star className="w-3.5 h-3.5" /> Google <span className="opacity-60 font-normal">· {tr("ratings")}</span>
          </SourceButton>
        </div>

        <div className="grid gap-3 sm:grid-cols-[1fr_auto_auto] lg:grid-cols-[1fr_auto_auto_auto]">
          <label className="block">
            <span className="label">{tr("City, neighbourhood or postal code")}</span>
            <div className="relative">
              <MapPin className="w-4 h-4 text-ink-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
              <input
                className="input !pl-10"
                value={area}
                onChange={(e) => setArea(e.target.value)}
                placeholder={country === "es" ? "46004, Russafa, València…" : "11560, Polanco, Guadalajara…"}
                required
              />
            </div>
          </label>
          <label className="block">
            <span className="label">{tr("Country")}</span>
            <select className="input" value={country} onChange={(e) => setCountry(e.target.value as "es" | "mx")}>
              <option value="es">España</option>
              <option value="mx">México</option>
            </select>
          </label>
          <label className="block">
            <span className="label">{tr("Around")}</span>
            <select className="input" value={radius} onChange={(e) => setRadius(Number(e.target.value))}>
              {RADII.map((r) => (
                <option key={r} value={r}>
                  {km(r)}
                </option>
              ))}
            </select>
          </label>
          {source === "google" && (
            <label className="block">
              <span className="label">{tr("Minimum rating")}</span>
              <select className="input" value={minRating} onChange={(e) => setMinRating(Number(e.target.value))}>
                <option value={0}>{tr("Any")}</option>
                {[3.5, 4, 4.5].map((v) => (
                  <option key={v} value={v}>
                    ★ {v.toFixed(1)}+
                  </option>
                ))}
              </select>
            </label>
          )}
        </div>

        <div>
          <div className="flex items-center justify-between gap-3 mb-2">
            <span className="label !mb-0">
              {source === "google" ? tr("Kind of business (one per Google search)") : tr("Kinds of business")}
            </span>
            {source === "osm" && (
              <button
                type="button"
                className="text-xs font-semibold text-primary-600 hover:underline"
                onClick={() => setCats(allOn ? new Set() : new Set(FINDER_CATEGORIES))}
              >
                {allOn ? tr("Clear all") : tr("Select all")}
              </button>
            )}
          </div>
          <div className="space-y-2.5">
            {CATEGORY_GROUPS.map((g) => (
              <div key={g.en} className="flex flex-col sm:flex-row sm:items-start gap-1.5 sm:gap-3">
                <span className="text-[11px] font-semibold text-ink-400 sm:w-36 sm:pt-1.5 shrink-0">{groupLabel(g)}</span>
                <div className="flex flex-wrap gap-1.5">
                  {g.items.map((c) => {
                    const on = source === "google" ? gcat === c.value : cats.has(c.value);
                    const Icon = c.icon;
                    return (
                      <button
                        key={c.value}
                        type="button"
                        onClick={() => toggleCat(c.value)}
                        className={cn(
                          "inline-flex items-center gap-1.5 rounded-full border px-3 py-1.5 text-xs font-semibold transition",
                          on ? "bg-ink-900 text-white border-ink-900" : "bg-white text-ink-600 border-ink-100 hover:border-ink-300"
                        )}
                      >
                        <Icon className="w-3.5 h-3.5" />
                        {categoryLabel(c.value)}
                      </button>
                    );
                  })}
                </div>
              </div>
            ))}
          </div>
        </div>

        <div className="flex flex-col-reverse sm:flex-row sm:items-center justify-between gap-3 pt-1">
          <p className="text-[11px] text-ink-400 leading-relaxed">
            {source === "osm" ? (
              <>
                {tr("Data")} ©{" "}
                <a className="underline" href="https://www.openstreetmap.org/copyright" target="_blank" rel="noreferrer">
                  {tr("OpenStreetMap contributors")}
                </a>{" "}
                (ODbL).
              </>
            ) : (
              tr("Google charges each search (up to 3 pages of 20) to your Google Maps Platform account. Only the place id is saved.")
            )}
          </p>
          <button className="btn-primary shrink-0" disabled={loading}>
            {loading ? <Loader2 className="w-4 h-4 animate-spin" /> : <Search className="w-4 h-4" />}
            {loading ? tr("Searching…") : tr("Search")}
          </button>
        </div>
      </form>

      {error && <ErrorNote error={error} onRetry={() => setError(null)} />}

      {/* ── Results ── */}
      {(loading || results.length > 0 || place) && !error && (
        <div className="space-y-3">
          {place && !loading && (
            <p className="text-sm text-ink-600">
              {tr("{n} businesses within {r} of {place}", { n: num(results.length), r: km(radius), place: place.label })}
            </p>
          )}

          {results.length > 0 && (
            <div className="card p-3 sm:p-4 space-y-3">
              <div className="grid gap-2 sm:grid-cols-2 md:grid-cols-[1fr_auto_auto]">
                <div className="sm:col-span-2 md:col-span-1">
                  <SearchBox value={text} onChange={setText} placeholder={tr("Filter by name or street…")} />
                </div>
                <select className="input !py-2 !rounded-full text-sm" value={fcat} onChange={(e) => setFcat(e.target.value)}>
                  <option value="">
                    {tr("All kinds")} ({num(results.length)})
                  </option>
                  {Object.entries(counts)
                    .sort((a, b) => b[1] - a[1])
                    .map(([c, n]) => (
                      <option key={c} value={c}>
                        {categoryLabel(c)} ({num(n)})
                      </option>
                    ))}
                </select>
                <select className="input !py-2 !rounded-full text-sm" value={sort} onChange={(e) => setSort(e.target.value)}>
                  {isGoogle && <option value="rating">{tr("Best rated")}</option>}
                  {isGoogle && <option value="reviews">{tr("Most reviews")}</option>}
                  <option value="distance">{tr("Closest")}</option>
                  <option value="name">{tr("Name A–Z")}</option>
                </select>
              </div>
              <div className="flex flex-wrap gap-1.5">
                <Toggle on={withPhone} onClick={() => setWithPhone(!withPhone)}>
                  <Phone className="w-3.5 h-3.5" /> {tr("With phone")}
                </Toggle>
                <Toggle on={withWeb} onClick={() => setWithWeb(!withWeb)}>
                  <Globe className="w-3.5 h-3.5" /> {tr("With website")}
                </Toggle>
                {!isGoogle && (
                  <Toggle on={noChains} onClick={() => setNoChains(!noChains)}>
                    {tr("Local only (no chains)")}
                  </Toggle>
                )}
                {isGoogle &&
                  [4, 4.5].map((v) => (
                    <Toggle key={v} on={rated === v} onClick={() => setRated(rated === v ? 0 : v)}>
                      <Star className="w-3.5 h-3.5" /> {v.toFixed(1)}+
                    </Toggle>
                  ))}
                <Toggle on={hideSaved} onClick={() => setHideSaved(!hideSaved)}>
                  {tr("Hide saved")}
                </Toggle>
              </div>
            </div>
          )}

          {loading ? (
            <TableCard>
              <tbody>
                <LoadingRows cols={5} rows={8} />
              </tbody>
            </TableCard>
          ) : results.length === 0 ? (
            <div className="card p-10 text-center text-sm text-ink-400">
              {tr("No businesses found there. Try a bigger radius or more kinds of business.")}
            </div>
          ) : (
            <>
              <div className="flex items-center justify-between gap-3 px-1">
                <label className="inline-flex items-center gap-2 text-sm font-medium cursor-pointer">
                  <Checkbox checked={allSelected} onChange={toggleAll} />
                  {tr("Select all {n}", { n: num(selectable.length) })}
                </label>
                <span className="text-xs text-ink-400">{tr("{n} shown", { n: num(visible.length) })}</span>
              </div>

              {/* Phones: cards */}
              <div className="grid gap-2.5 md:hidden">
                {shown.map((r) => (
                  <ResultCard key={r.id} r={r} saved={saved.has(r.id)} selected={selected.has(r.id)} onToggle={() => toggle(r.id)} />
                ))}
              </div>

              {/* Tablets and computers: table */}
              <div className="hidden md:block">
                <TableCard>
                  <thead>
                    <tr>
                      <Th className="w-10" />
                      <Th>{tr("Business")}</Th>
                      <Th>{tr("Contact")}</Th>
                      {isGoogle && <Th>{tr("Rating")}</Th>}
                      <Th className="text-right">{tr("Distance")}</Th>
                    </tr>
                  </thead>
                  <tbody>
                    {shown.length === 0 ? (
                      <NoRows cols={isGoogle ? 5 : 4} text={tr("Nothing matches these filters")} />
                    ) : (
                      shown.map((r) => {
                        const isSaved = saved.has(r.id);
                        return (
                          <tr key={r.id} className={cn(selected.has(r.id) && "bg-primary-50/50")}>
                            <Td>
                              {isSaved ? (
                                <Check className="w-4 h-4 text-emerald-600" aria-label={tr("Saved")} />
                              ) : (
                                <Checkbox checked={selected.has(r.id)} onChange={() => toggle(r.id)} />
                              )}
                            </Td>
                            <Td>
                              <BusinessCell r={r} saved={isSaved} />
                            </Td>
                            <Td>
                              <ContactLinks phone={r.phone} website={r.website} email={r.email} />
                            </Td>
                            {isGoogle && (
                              <Td>
                                <RatingCell rating={r.rating} reviews={r.reviews} />
                              </Td>
                            )}
                            <Td className="text-right whitespace-nowrap text-ink-500">{km(r.distance)}</Td>
                          </tr>
                        );
                      })
                    )}
                  </tbody>
                </TableCard>
              </div>

              {visible.length > show && (
                <div className="text-center">
                  <button className="btn-secondary" onClick={() => setShow(show + 100)}>
                    {tr("Show more ({n} left)", { n: num(visible.length - show) })}
                  </button>
                </div>
              )}
              {isGoogle && <p className="text-[11px] text-ink-400 px-1">{tr("Ratings and reviews from Google Maps.")}</p>}
            </>
          )}
        </div>
      )}

      {/* ── Save bar ── */}
      {selected.size > 0 && (
        <div className="sticky bottom-4 z-20 flex justify-center">
          <div className="flex items-center gap-3 rounded-full bg-ink-900 text-white pl-5 pr-2 py-2 shadow-xl">
            <span className="text-sm font-semibold whitespace-nowrap">{tr("{n} selected", { n: num(selected.size) })}</span>
            <button className="text-xs text-white/70 hover:text-white" onClick={() => setSelected(new Set())}>
              {tr("Clear")}
            </button>
            <button className="btn-primary !py-2 !bg-primary-500" onClick={saveSelected} disabled={saving}>
              {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : <Check className="w-4 h-4" />}
              {tr("Save as prospects")}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}

function SourceButton({
  active,
  muted,
  onClick,
  children,
}: {
  active: boolean;
  muted?: boolean;
  onClick: () => void;
  children: React.ReactNode;
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={cn(
        "inline-flex items-center gap-1.5 rounded-full px-4 py-2 text-sm font-semibold border transition",
        active ? "bg-ink-900 text-white border-ink-900" : "bg-white border-ink-100 text-ink-600 hover:border-ink-300",
        muted && !active && "opacity-60"
      )}
    >
      {children}
    </button>
  );
}

function Toggle({ on, onClick, children }: { on: boolean; onClick: () => void; children: React.ReactNode }) {
  return (
    <button
      type="button"
      onClick={onClick}
      className={cn(
        "inline-flex items-center gap-1.5 rounded-full px-3 py-1.5 text-xs font-semibold border transition",
        on ? "bg-primary-500 text-white border-primary-500" : "bg-white text-ink-600 border-ink-100 hover:border-ink-300"
      )}
    >
      {children}
    </button>
  );
}

function Checkbox({ checked, onChange }: { checked: boolean; onChange: () => void }) {
  return (
    <input
      type="checkbox"
      checked={checked}
      onChange={onChange}
      className="w-[18px] h-[18px] rounded-md accent-primary-500 cursor-pointer"
    />
  );
}

function BusinessCell({ r, saved }: { r: FinderResult; saved: boolean }) {
  const Icon = categoryFor(r.category).icon;
  const where = [r.address, r.postal_code, r.city].filter(Boolean).join(", ");
  return (
    <div className="flex items-start gap-3 min-w-[240px]">
      <span className="w-9 h-9 rounded-xl bg-ink-100 text-ink-700 flex items-center justify-center shrink-0">
        <Icon className="w-4 h-4" />
      </span>
      <div className="min-w-0">
        <div className="font-semibold flex flex-wrap items-center gap-1.5">
          <span>{r.name}</span>
          {r.brand && <Badge>{tr("Chain")}</Badge>}
          {saved && <Badge tone="green">{tr("Saved")}</Badge>}
        </div>
        <div className="text-xs text-ink-400">
          {categoryLabel(r.category)}
          {where && <> · {where}</>}
        </div>
        <a href={r.mapsUrl} target="_blank" rel="noreferrer" className="text-[11px] text-primary-600 inline-flex items-center gap-0.5 hover:underline">
          <ExternalLink className="w-3 h-3" /> {r.source === "google" ? "Google Maps" : "OpenStreetMap"}
        </a>
      </div>
    </div>
  );
}

function ContactLinks({ phone, website, email }: { phone?: string | null; website?: string | null; email?: string | null }) {
  if (!phone && !website && !email) return <span className="text-ink-300">—</span>;
  return (
    <div className="flex flex-col gap-0.5 text-xs min-w-[150px]">
      {phone && (
        <a href={`tel:${phone.replace(/[^\d+]/g, "")}`} className="inline-flex items-center gap-1.5 hover:text-primary-600">
          <Phone className="w-3.5 h-3.5 text-ink-400" /> {phone}
        </a>
      )}
      {website && (
        <a href={href(website)} target="_blank" rel="noreferrer" className="inline-flex items-center gap-1.5 hover:text-primary-600 truncate max-w-[220px]">
          <Globe className="w-3.5 h-3.5 text-ink-400 shrink-0" /> <span className="truncate">{host(website)}</span>
        </a>
      )}
      {email && (
        <a href={`mailto:${email}`} className="inline-flex items-center gap-1.5 hover:text-primary-600 truncate max-w-[220px]">
          <Mail className="w-3.5 h-3.5 text-ink-400 shrink-0" /> <span className="truncate">{email}</span>
        </a>
      )}
    </div>
  );
}

function RatingCell({ rating, reviews }: { rating: number | null; reviews: number | null }) {
  if (rating == null) return <span className="text-ink-300">—</span>;
  return (
    <div className="whitespace-nowrap">
      <span className="inline-flex items-center gap-1 font-semibold">
        <Star className="w-3.5 h-3.5 fill-amber-400 text-amber-400" /> {rating.toFixed(1)}
      </span>
      <span className="text-xs text-ink-400"> ({num(reviews ?? 0)})</span>
    </div>
  );
}

function ResultCard({ r, saved, selected, onToggle }: { r: FinderResult; saved: boolean; selected: boolean; onToggle: () => void }) {
  return (
    <div className={cn("card p-3.5 flex gap-3", selected && "ring-2 ring-primary-500")}>
      <div className="pt-1">
        {saved ? <Check className="w-4 h-4 text-emerald-600" /> : <Checkbox checked={selected} onChange={onToggle} />}
      </div>
      <div className="min-w-0 flex-1 space-y-2">
        <BusinessCell r={r} saved={saved} />
        <div className="flex flex-wrap items-end justify-between gap-2">
          <ContactLinks phone={r.phone} website={r.website} email={r.email} />
          <div className="text-right text-xs text-ink-500 space-y-0.5">
            {r.source === "google" && <RatingCell rating={r.rating} reviews={r.reviews} />}
            <div>{km(r.distance)}</div>
          </div>
        </div>
      </div>
    </div>
  );
}

/* ───────────────────────────── Saved prospects ───────────────────────────── */

"use client";

import { LangSwitch, tr } from "@/lib/i18n";

import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { ArrowRight, Bell, Check, ChevronDown, Clock, FileSignature, Menu, Plus, QrCode, Search, Settings } from "lucide-react";
import { statusOf, type OnboardingStatus } from "@/lib/application";
import { cn } from "@/lib/utils";
import { supabase } from "@/lib/supabase";
import { BusinessProvider, useBusiness } from "@/lib/business";
import Sidebar, { Wordmark } from "@/components/layout/Sidebar";
import { BrandLogo, Spinner } from "@/components/ui";

const initialsOf = (text: string) =>
  text
    .split(/[\s@]+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((s) => s[0]?.toUpperCase())
    .join("");

function StoreLogo({ url, name, size = 40 }: { url?: string | null; name: string; size?: number }) {
  return url ? (
    // eslint-disable-next-line @next/next/no-img-element
    <img src={url} alt="" className="rounded-full object-cover flex-shrink-0" style={{ width: size, height: size }} />
  ) : (
    <span
      className="rounded-full bg-ink-900 text-tint-peach flex items-center justify-center text-xs font-bold flex-shrink-0"
      style={{ width: size, height: size }}
    >
      {initialsOf(name)}
    </span>
  );
}

/** Store picker: an account can own many stores; the dashboard shows one. */
function StoreSwitcher() {
  const { business, user, stores, selectBusiness } = useBusiness();
  const [open, setOpen] = useState(false);
  const [q, setQ] = useState("");
  const ref = useRef<HTMLDivElement>(null);
  const name = business?.name || user?.email || "Promofy";

  useEffect(() => {
    if (!open) return;
    const close = (e: MouseEvent) => {
      if (ref.current && !ref.current.contains(e.target as Node)) setOpen(false);
    };
    document.addEventListener("mousedown", close);
    return () => document.removeEventListener("mousedown", close);
  }, [open]);

  const term = q.trim().toLowerCase();
  const shown = term
    ? stores.filter((s) => s.name.toLowerCase().includes(term) || (s.city ?? "").toLowerCase().includes(term))
    : stores;

  if (stores.length <= 1) {
    return (
      <Link href="/dashboard/settings" aria-label={tr("Business settings")} className="shrink-0">
        <StoreLogo url={business?.logo_url} name={name} />
      </Link>
    );
  }

  return (
    <div ref={ref} className="relative">
      <button
        onClick={() => setOpen((o) => !o)}
        className="flex items-center gap-1 sm:gap-2 rounded-full bg-white pl-1 pr-2 sm:pr-3 h-10 sm:h-12 max-w-[240px]"
        aria-label={tr("Switch store")}
        aria-expanded={open}
      >
        <span className="sm:hidden">
          <StoreLogo url={business?.logo_url} name={name} size={32} />
        </span>
        <span className="hidden sm:block">
          <StoreLogo url={business?.logo_url} name={name} />
        </span>
        <span className="hidden md:block text-sm font-semibold truncate">{name}</span>
        <ChevronDown className="w-4 h-4 text-ink-400 flex-shrink-0" />
      </button>
      {open && (
        <div className="absolute right-0 mt-2 w-[320px] max-w-[calc(100vw-2rem)] bg-white rounded-3xl shadow-lift border border-ink-100 p-2 z-50">
          <div className="px-3 pt-2 pb-1 text-xs font-semibold uppercase tracking-[0.1em] text-ink-400">
            {tr("Your stores ({n})", { n: stores.length })}
          </div>
          <div className="flex items-center gap-2 bg-ink-50 rounded-full px-3 h-10 m-2">
            <Search className="w-4 h-4 text-ink-400" />
            <input
              autoFocus
              value={q}
              onChange={(e) => setQ(e.target.value)}
              placeholder={tr("Search a store…")}
              className="bg-transparent outline-none text-sm flex-1 placeholder:text-ink-300"
            />
          </div>
          <ul className="max-h-[50vh] overflow-y-auto">
            {shown.map((s) => (
              <li key={s.id}>
                <button
                  onClick={async () => {
                    setOpen(false);
                    setQ("");
                    if (s.id !== business?.id) await selectBusiness(s.id);
                  }}
                  className="w-full flex items-center gap-3 rounded-2xl px-3 py-2 hover:bg-ink-50 text-left"
                >
                  <StoreLogo url={s.logo_url} name={s.name} size={34} />
                  <span className="min-w-0 flex-1">
                    <span className="block text-sm font-semibold truncate">{s.name}</span>
                    {s.city && <span className="block text-xs text-ink-400 truncate">{s.city}</span>}
                  </span>
                  {s.id === business?.id && <Check className="w-4 h-4 text-primary-500" />}
                </button>
              </li>
            ))}
            {shown.length === 0 && <li className="px-3 py-4 text-sm text-ink-400">{tr("No store matches.")}</li>}
          </ul>
          <Link
            href="/dashboard/settings"
            onClick={() => setOpen(false)}
            className="flex items-center gap-2 rounded-2xl px-3 py-2.5 mt-1 border-t border-ink-100 text-sm font-semibold hover:bg-ink-50"
          >
            <Settings className="w-4 h-4" /> {tr("Business settings")}
          </Link>
        </div>
      )}
    </div>
  );
}

/** Shown on every page until the business is live (migration 018). */
function OnboardingBanner() {
  const { business } = useBusiness();
  const pathname = usePathname();
  const status = statusOf(business);
  if (business?.is_demo) {
    return (
      <div className="mb-4 rounded-2xl px-4 py-3 text-sm font-medium bg-primary-50 text-primary-800 border border-primary-100 flex flex-wrap items-center gap-x-3 gap-y-1">
        <span className="chip bg-primary-500 text-white">{tr("Demo account")}</span>
        <span>{tr("This is a demo: sample data, hidden from customers, deleted after 24 hours.")}</span>
        <Link href="/auth?mode=signup" onClick={() => supabase.auth.signOut()} className="ml-auto font-semibold underline">
          {tr("Create account")}
        </Link>
      </div>
    );
  }
  if (!business || status === "live" || pathname.startsWith("/dashboard/solicitud")) return null;
  const copy: Record<Exclude<OnboardingStatus, "live">, { text: string; cta: string; tone: string }> = {
    draft: { text: "Your business isn't visible in the app yet. Send your application to go live.", cta: "Complete application", tone: "bg-ink-900 text-white" },
    changes: { text: "We need a change in your application before we can approve it.", cta: "See what's needed", tone: "bg-amber-100 text-amber-900" },
    pending: { text: "Your application is in review. We'll email you as soon as it's done.", cta: "See application", tone: "bg-white text-ink-900" },
    approved: { text: "Approved! Accept the contract and your business goes live.", cta: "Accept contract", tone: "bg-primary-500 text-white" },
    rejected: { text: "Your application wasn't approved.", cta: "See details", tone: "bg-red-50 text-red-800" },
  };
  const c = copy[status];
  return (
    <div className={cn("rounded-3xl px-4 sm:px-5 py-3.5 mb-5 flex flex-col sm:flex-row sm:items-center gap-3", c.tone)}>
      <span className="flex items-center gap-2.5 text-sm font-medium flex-1">
        {status === "pending" ? <Clock className="w-4 h-4 shrink-0" /> : <FileSignature className="w-4 h-4 shrink-0" />}
        {tr(c.text)}
      </span>
      <Link
        href="/dashboard/solicitud"
        className={cn(
          "inline-flex items-center gap-1.5 rounded-full px-4 py-2 text-sm font-semibold w-fit",
          status === "draft" || status === "approved" ? "bg-white text-ink-900" : "bg-ink-900 text-white",
        )}
      >
        {tr(c.cta)} <ArrowRight className="w-4 h-4" />
      </Link>
    </div>
  );
}

function TopBar({ onMenu }: { onMenu: () => void }) {
  const router = useRouter();
  const [q, setQ] = useState("");

  return (
    <header className="sticky top-0 z-30 bg-ink-100/85 backdrop-blur px-4 sm:px-6 lg:px-8 pt-4 pb-3">
      <div className="flex items-center gap-2 sm:gap-3 min-w-0">
        <button onClick={onMenu} className="icon-btn lg:hidden shrink-0" aria-label={tr("Open menu")}>
          <Menu className="w-[18px] h-[18px]" />
        </button>
        <Link href="/dashboard" className="lg:hidden min-w-0 shrink" aria-label="Promofy">
          <BrandLogo size="sm" className="sm:hidden" />
          <Wordmark className="hidden sm:inline-flex text-xl" />
        </Link>

        <form
          onSubmit={(e) => {
            e.preventDefault();
            router.push(q.trim() ? `/dashboard/promotions?q=${encodeURIComponent(q.trim())}` : "/dashboard/promotions");
          }}
          className="hidden md:flex items-center gap-2 bg-white rounded-full pl-2 pr-4 h-11 w-full max-w-sm"
        >
          <span className="w-7 h-7 rounded-full bg-tint-peach flex items-center justify-center">
            <Search className="w-3.5 h-3.5 text-ink-900" />
          </span>
          <input
            value={q}
            onChange={(e) => setQ(e.target.value)}
            placeholder={tr("Search promotions…")}
            className="bg-transparent outline-none text-sm flex-1 placeholder:text-ink-300"
          />
        </form>

        <div className="ml-auto flex items-center gap-2 shrink-0">
          {/* On phones the language switch lives in the side menu, so the bar fits. */}
          <LangSwitch className="hidden sm:inline-flex" />
          <Link href="/dashboard/promotions?new=1" className="btn-primary hidden sm:inline-flex !py-2.5">
            <Plus className="w-4 h-4" /> {tr("New promotion")}
          </Link>
          <Link href="/dashboard/redeem" className="icon-btn shrink-0" aria-label={tr("Redeem a code")}>
            <QrCode className="w-[18px] h-[18px]" />
          </Link>
          <Link href="/dashboard/analytics" className="icon-btn hidden sm:flex" aria-label={tr("Activity")}>
            <Bell className="w-[18px] h-[18px]" />
          </Link>
          <StoreSwitcher />
        </div>
      </div>
    </header>
  );
}

export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const router = useRouter();
  const pathname = usePathname();
  const [loading, setLoading] = useState(true);
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    supabase.auth.getSession().then(({ data: { session } }) => {
      if (!session) router.replace("/auth");
      else setLoading(false);
    });

    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((event) => {
      if (event === "SIGNED_OUT") router.replace("/auth");
    });
    return () => subscription.unsubscribe();
  }, [router]);

  useEffect(() => setMenuOpen(false), [pathname]);

  if (loading) {
    return (
      <div className="min-h-screen flex flex-col items-center justify-center gap-4">
        <Wordmark className="text-3xl animate-pulse" />
        <Spinner className="w-6 h-6" />
      </div>
    );
  }

  return (
    <BusinessProvider>
      <div className="flex min-h-screen bg-ink-100">
        <Sidebar open={menuOpen} onClose={() => setMenuOpen(false)} />

        <div className="flex-1 min-w-0 flex flex-col overflow-x-clip">
          <TopBar onMenu={() => setMenuOpen(true)} />
          <main className={cn("flex-1 min-w-0 px-4 sm:px-6 lg:px-8 pt-2 max-w-[1500px] w-full", pathname === "/dashboard" ? "pb-28 sm:pb-10" : "pb-10")}>
            <OnboardingBanner />
            {children}
          </main>
        </div>

        {/* Phone shortcut to a new promotion: home only, so it never covers working pages. */}
        {pathname === "/dashboard" && (
          <Link
            href="/dashboard/promotions?new=1"
            className="sm:hidden fixed bottom-5 right-5 z-30 w-14 h-14 rounded-full bg-ink-900 text-white shadow-lift flex items-center justify-center active:scale-95 transition-transform"
            aria-label={tr("New promotion")}
          >
            <Plus className="w-6 h-6" />
          </Link>
        )}
      </div>
    </BusinessProvider>
  );
}

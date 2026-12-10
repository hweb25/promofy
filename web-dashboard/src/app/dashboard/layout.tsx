"use client";

import { LangSwitch, tr } from "@/lib/i18n";

import { useEffect, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { Bell, Menu, Plus, QrCode, Search } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { BusinessProvider, useBusiness } from "@/lib/business";
import Sidebar, { Wordmark } from "@/components/layout/Sidebar";
import { Spinner } from "@/components/ui";

function TopBar({ onMenu }: { onMenu: () => void }) {
  const router = useRouter();
  const { business, user } = useBusiness();
  const [q, setQ] = useState("");
  const initials = (business?.name || user?.email || "P")
    .split(/[\s@]+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((s) => s[0]?.toUpperCase())
    .join("");

  return (
    <header className="sticky top-0 z-30 bg-ink-100/85 backdrop-blur px-4 sm:px-6 lg:px-8 pt-4 pb-3">
      <div className="flex items-center gap-3">
        <button onClick={onMenu} className="icon-btn lg:hidden" aria-label={tr("Open menu")}>
          <Menu className="w-[18px] h-[18px]" />
        </button>
        <Link href="/dashboard" className="lg:hidden">
          <Wordmark className="text-xl" />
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

        <div className="ml-auto flex items-center gap-2">
          <LangSwitch />
          <Link href="/dashboard/promotions?new=1" className="btn-primary hidden sm:inline-flex !py-2.5">
            <Plus className="w-4 h-4" /> {tr("New promotion")}
          </Link>
          <Link href="/dashboard/redeem" className="icon-btn" aria-label={tr("Redeem a code")}>
            <QrCode className="w-[18px] h-[18px]" />
          </Link>
          <Link href="/dashboard/analytics" className="icon-btn hidden sm:flex" aria-label={tr("Activity")}>
            <Bell className="w-[18px] h-[18px]" />
          </Link>
          <Link href="/dashboard/settings" aria-label={tr("Business settings")}>
            {business?.logo_url ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img src={business.logo_url} alt="" className="w-10 h-10 rounded-full object-cover" />
            ) : (
              <span className="w-10 h-10 rounded-full bg-ink-900 text-tint-peach flex items-center justify-center text-xs font-bold">
                {initials}
              </span>
            )}
          </Link>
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

        <div className="flex-1 min-w-0 flex flex-col">
          <TopBar onMenu={() => setMenuOpen(true)} />
          <main className="flex-1 px-4 sm:px-6 lg:px-8 pb-10 pt-2 max-w-[1500px] w-full">{children}</main>
        </div>

        {!pathname.startsWith("/dashboard/promotions") && (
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

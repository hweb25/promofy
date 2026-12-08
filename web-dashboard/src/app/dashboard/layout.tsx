"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { Menu, QrCode, Plus } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { BusinessProvider } from "@/lib/business";
import Sidebar from "@/components/layout/Sidebar";
import { LogoMark, Spinner } from "@/components/ui";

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
        <LogoMark className="w-14 h-14 animate-pulse" />
        <Spinner className="w-6 h-6" />
      </div>
    );
  }

  return (
    <BusinessProvider>
      <div className="flex min-h-screen bg-ink-50">
        <Sidebar open={menuOpen} onClose={() => setMenuOpen(false)} />

        <div className="flex-1 min-w-0 flex flex-col">
          {/* Mobile top bar */}
          <header className="lg:hidden sticky top-0 z-30 bg-white/80 backdrop-blur border-b border-ink-100 px-4 h-16 flex items-center justify-between">
            <button onClick={() => setMenuOpen(true)} className="btn-ghost" aria-label="Open menu">
              <Menu className="w-5 h-5" />
            </button>
            <Link href="/dashboard" className="flex items-center gap-2">
              <LogoMark className="w-8 h-8" />
              <span className="font-bold">Promofy</span>
            </Link>
            <Link href="/dashboard/redeem" className="btn-ghost" aria-label="Redeem a code">
              <QrCode className="w-5 h-5" />
            </Link>
          </header>

          <main className="flex-1 p-4 sm:p-6 lg:p-10 max-w-[1400px] w-full mx-auto">{children}</main>
        </div>

        {/* Mobile quick action */}
        {!pathname.startsWith("/dashboard/promotions") && (
          <Link
            href="/dashboard/promotions?new=1"
            className="lg:hidden fixed bottom-5 right-5 z-30 w-14 h-14 rounded-2xl bg-primary-500 text-white shadow-glow flex items-center justify-center active:scale-95 transition-transform"
            aria-label="New promotion"
          >
            <Plus className="w-6 h-6" />
          </Link>
        )}
      </div>
    </BusinessProvider>
  );
}

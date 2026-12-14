"use client";

import { LangSwitch, tr } from "@/lib/i18n";
import { useEffect, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import {
  ArrowLeft,
  LayoutGrid,
  LifeBuoy,
  LogOut,
  Megaphone,
  Menu,
  ShieldCheck,
  Store,
  Ticket,
  Users,
  X,
  SearchCheck,
  FileSignature,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { checkAdmin } from "@/lib/admin";
import { BrandLogo, Spinner } from "@/components/ui";
import { cn } from "@/lib/utils";

const NAV = [
  { href: "/admin", label: "Overview", icon: LayoutGrid },
  { href: "/admin/applications", label: "Applications", icon: FileSignature },
  { href: "/admin/businesses", label: "Businesses", icon: Store },
  { href: "/admin/users", label: "Users", icon: Users },
  { href: "/admin/promotions", label: "Promotions", icon: Megaphone },
  { href: "/admin/redemptions", label: "Coupons", icon: Ticket },
  { href: "/admin/support", label: "Support & reports", icon: LifeBuoy },
  { href: "/admin/finder", label: "Business finder", icon: SearchCheck },
];

function AdminSidebar({ open, onClose }: { open: boolean; onClose: () => void }) {
  const pathname = usePathname();
  const router = useRouter();
  return (
    <>
      <div
        className={cn(
          "fixed inset-0 bg-ink-950/50 backdrop-blur-sm z-40 lg:hidden transition-opacity",
          open ? "opacity-100" : "opacity-0 pointer-events-none"
        )}
        onClick={onClose}
      />
      <aside
        className={cn(
          "fixed lg:sticky z-50 flex flex-col bg-ink-900 text-white transition-transform duration-300",
          "top-0 left-0 h-screen w-[240px] lg:top-3 lg:left-auto lg:h-[calc(100vh-24px)] lg:m-3 lg:mr-0 lg:rounded-[28px] lg:translate-x-0",
          open ? "translate-x-0" : "-translate-x-full"
        )}
      >
        <div className="px-6 pt-7 pb-3 flex items-center justify-between">
          <Link href="/admin" onClick={onClose}>
            <BrandLogo dark />
          </Link>
          <button onClick={onClose} className="lg:hidden p-2 rounded-full hover:bg-white/10" aria-label={tr("Close menu")}>
            <X className="w-5 h-5" />
          </button>
        </div>
        <div className="px-6 pb-7">
          <span className="chip bg-primary-500 text-white !py-0.5">
            <ShieldCheck className="w-3.5 h-3.5" /> {tr("Super admin")}
          </span>
        </div>

        <nav className="flex-1 px-3 overflow-y-auto scrollbar-thin space-y-0.5">
          {NAV.map((item) => {
            const active = pathname === item.href || (item.href !== "/admin" && pathname.startsWith(item.href));
            return (
              <Link
                key={item.href}
                href={item.href}
                onClick={onClose}
                className={cn(
                  "flex items-center gap-3 px-3 py-2.5 rounded-full text-[13px] font-semibold transition-all",
                  active ? "bg-tint-peach text-ink-900" : "text-white/60 hover:text-white hover:bg-white/[0.06]"
                )}
              >
                <span className={cn("w-7 h-7 rounded-full flex items-center justify-center", active ? "bg-ink-900 text-tint-peach" : "bg-white/[0.06]")}>
                  <item.icon className="w-[15px] h-[15px]" />
                </span>
                {tr(item.label)}
              </Link>
            );
          })}
        </nav>

        <div className="px-3 pb-5 space-y-0.5">
          <Link
            href="/dashboard"
            className="flex items-center gap-3 px-3 py-2.5 rounded-full text-[13px] font-semibold text-white/50 hover:text-white hover:bg-white/[0.06]"
          >
            <span className="w-7 h-7 rounded-full flex items-center justify-center bg-white/[0.06]">
              <ArrowLeft className="w-[15px] h-[15px]" />
            </span>
            {tr("Business dashboard")}
          </Link>
          <button
            onClick={async () => {
              await supabase.auth.signOut();
              router.push("/auth");
            }}
            className="flex items-center gap-3 px-3 py-2.5 rounded-full text-[13px] font-semibold text-white/50 hover:text-white hover:bg-white/[0.06] w-full"
          >
            <span className="w-7 h-7 rounded-full flex items-center justify-center bg-white/[0.06]">
              <LogOut className="w-[15px] h-[15px]" />
            </span>
            {tr("Log out")}
          </button>
        </div>
      </aside>
    </>
  );
}

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  const router = useRouter();
  const pathname = usePathname();
  const [state, setState] = useState<"loading" | "ok" | "denied">("loading");
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    let alive = true;
    supabase.auth.getSession().then(async ({ data: { session } }) => {
      if (!session) {
        router.replace("/auth?next=/admin");
        return;
      }
      const ok = await checkAdmin();
      if (alive) setState(ok ? "ok" : "denied");
    });
    const {
      data: { subscription },
    } = supabase.auth.onAuthStateChange((event) => {
      if (event === "SIGNED_OUT") router.replace("/auth");
    });
    return () => {
      alive = false;
      subscription.unsubscribe();
    };
  }, [router]);

  useEffect(() => setMenuOpen(false), [pathname]);

  if (state === "loading") {
    return (
      <div className="min-h-screen flex flex-col items-center justify-center gap-4">
        <BrandLogo className="text-3xl animate-pulse" />
        <Spinner className="w-6 h-6" />
      </div>
    );
  }

  if (state === "denied") {
    return (
      <div className="min-h-screen flex items-center justify-center p-6 bg-ink-100">
        <div className="card p-8 max-w-md text-center">
          <div className="w-14 h-14 rounded-full bg-tint-peach flex items-center justify-center mx-auto mb-4">
            <ShieldCheck className="w-6 h-6 text-ink-900" />
          </div>
          <h1 className="card-title text-xl">{tr("Admins only")}</h1>
          <p className="text-sm text-ink-500 mt-2">
            {tr("This account isn't an admin. An admin can be added from the Supabase SQL editor with supabase/make_admin.sql.")}
          </p>
          <Link href="/dashboard" className="btn-primary mt-6 inline-flex">
            <ArrowLeft className="w-4 h-4" /> {tr("Business dashboard")}
          </Link>
        </div>
      </div>
    );
  }

  return (
    <div className="flex min-h-screen bg-ink-100">
      <AdminSidebar open={menuOpen} onClose={() => setMenuOpen(false)} />
      <div className="flex-1 min-w-0 flex flex-col overflow-x-clip">
        <header className="sticky top-0 z-30 bg-ink-100/85 backdrop-blur px-4 sm:px-6 lg:px-8 pt-4 pb-3 flex items-center gap-2 sm:gap-3">
          <button onClick={() => setMenuOpen(true)} className="icon-btn lg:hidden" aria-label={tr("Open menu")}>
            <Menu className="w-[18px] h-[18px]" />
          </button>
          <span className="lg:hidden">
            <BrandLogo className="text-xl" />
          </span>
          <div className="ml-auto">
            <LangSwitch />
          </div>
        </header>
        <main className="flex-1 min-w-0 px-4 sm:px-6 lg:px-8 pb-10 pt-2 max-w-[1500px] w-full">{children}</main>
      </div>
    </div>
  );
}

"use client";

import { LangSwitch, tr } from "@/lib/i18n";

import { useEffect, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { BrandLogo } from "@/components/ui";
import { planFor } from "@/lib/plans";
import { checkAdmin } from "@/lib/admin";
import { cn } from "@/lib/utils";
import {
  LayoutGrid, Megaphone, BarChart3, CreditCard, Settings, LogOut, QrCode, X, ArrowUpRight, ShieldCheck, UtensilsCrossed, FileSignature, Stamp,
  ShoppingBag, CalendarClock, Store,
} from "lucide-react";

const sections = [
  {
    title: "General",
    items: [
      { href: "/dashboard", label: "Dashboard", icon: LayoutGrid },
      { href: "/dashboard/promotions", label: "Promotions", icon: Megaphone },
      { href: "/dashboard/orders", label: "Orders", icon: ShoppingBag },
      { href: "/dashboard/appointments", label: "Appointments", icon: CalendarClock },
      { href: "/dashboard/menu", label: "Menu & prices", icon: UtensilsCrossed },
      { href: "/dashboard/redeem", label: "Redeem codes", icon: QrCode },
      { href: "/dashboard/loyalty", label: "Stamp card", icon: Stamp },
      { href: "/dashboard/analytics", label: "Analytics", icon: BarChart3 },
    ],
  },
  {
    title: "Account",
    items: [
      { href: "/dashboard/ordering", label: "Ordering setup", icon: Store },
      { href: "/dashboard/subscription", label: "Subscription", icon: CreditCard },
      { href: "/dashboard/solicitud", label: "Application & contract", icon: FileSignature },
      { href: "/dashboard/settings", label: "Settings", icon: Settings },
    ],
  },
];

export function Wordmark({ className, dark = false }: { className?: string; dark?: boolean }) {
  return <BrandLogo dark={dark} className={className} />;
}

export default function Sidebar({ open, onClose }: { open: boolean; onClose: () => void }) {
  const pathname = usePathname();
  const router = useRouter();
  const { business } = useBusiness();
  const [isAdmin, setIsAdmin] = useState(false);

  useEffect(() => {
    checkAdmin().then(setIsAdmin);
  }, []);

  async function handleSignOut() {
    await supabase.auth.signOut();
    router.push("/auth");
  }

  const tier = business?.subscription_tier ?? "free";

  return (
    <>
      {/* Mobile overlay */}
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
        <div className="px-6 pt-7 pb-8 flex items-center justify-between">
          <Link href="/dashboard" onClick={onClose}>
            <Wordmark dark />
          </Link>
          <button onClick={onClose} className="lg:hidden p-2 rounded-full hover:bg-white/10" aria-label={tr("Close menu")}>
            <X className="w-5 h-5" />
          </button>
        </div>

        <nav className="flex-1 px-3 overflow-y-auto scrollbar-thin space-y-7">
          {sections.map((s) => (
            <div key={s.title}>
              <div className="px-3 pb-2 text-[11px] text-white/35 font-medium">{tr(s.title)}</div>
              <div className="space-y-0.5">
                {s.items.map((item) => {
                  const isActive =
                    pathname === item.href || (item.href !== "/dashboard" && pathname.startsWith(item.href));
                  return (
                    <Link
                      key={item.href}
                      href={item.href}
                      onClick={onClose}
                      className={cn(
                        "group flex items-center gap-3 px-3 py-2.5 rounded-full text-[13px] font-semibold transition-all",
                        isActive ? "bg-tint-peach text-ink-900" : "text-white/60 hover:text-white hover:bg-white/[0.06]"
                      )}
                    >
                      <span
                        className={cn(
                          "w-7 h-7 rounded-full flex items-center justify-center",
                          isActive ? "bg-ink-900 text-tint-peach" : "bg-white/[0.06]"
                        )}
                      >
                        <item.icon className="w-[15px] h-[15px]" />
                      </span>
                      {tr(item.label)}
                    </Link>
                  );
                })}
              </div>
            </div>
          ))}
          {isAdmin && (
            <Link
              href="/admin"
              onClick={onClose}
              className="flex items-center gap-3 px-3 py-2.5 rounded-full text-[13px] font-semibold text-white/60 hover:text-white hover:bg-white/[0.06]"
            >
              <span className="w-7 h-7 rounded-full flex items-center justify-center bg-primary-500 text-white">
                <ShieldCheck className="w-[15px] h-[15px]" />
              </span>
              {tr("Super admin")}
            </Link>
          )}
        </nav>

        {tier !== "state" && (
          <Link
            href="/dashboard/subscription"
            onClick={onClose}
            className="mx-3 mb-3 p-4 rounded-[22px] bg-primary-500 text-white relative overflow-hidden group"
          >
            <div className="text-[10px] font-semibold uppercase tracking-[0.12em] text-white/70">{tr("{tier} plan", { tier: tr(planFor(tier).name) })}</div>
            <div className="font-semibold text-[15px] mt-1 leading-tight tracking-[-0.02em]">{tr("Reach your whole city or state")}</div>
            <span className="mt-3 inline-flex items-center gap-1 text-xs font-semibold bg-ink-900 text-white rounded-full px-3 py-1.5">
              {tr("Upgrade")} <ArrowUpRight className="w-3.5 h-3.5" />
            </span>
          </Link>
        )}

        {/* The top bar hides its language switch on phones, so it lives here. */}
        <div className="sm:hidden mx-3 mb-2 px-3 flex items-center justify-between">
          <span className="text-[13px] font-semibold text-white/50">{tr("Language")}</span>
          <LangSwitch dark />
        </div>

        <div className="px-3 pb-5">
          <button
            onClick={handleSignOut}
            className="flex items-center gap-3 px-3 py-2.5 rounded-full text-[13px] font-semibold text-white/50 hover:text-white hover:bg-white/[0.06] transition-colors w-full"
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

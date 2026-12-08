"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import { LogoMark } from "@/components/ui";
import {
  LayoutDashboard,
  Megaphone,
  BarChart3,
  CreditCard,
  Settings,
  LogOut,
  QrCode,
  Crown,
  X,
} from "lucide-react";

const navItems = [
  { href: "/dashboard", label: "Overview", icon: LayoutDashboard },
  { href: "/dashboard/promotions", label: "Promotions", icon: Megaphone },
  { href: "/dashboard/redeem", label: "Redeem codes", icon: QrCode },
  { href: "/dashboard/analytics", label: "Analytics", icon: BarChart3 },
  { href: "/dashboard/subscription", label: "Subscription", icon: CreditCard },
  { href: "/dashboard/settings", label: "Settings", icon: Settings },
];

export default function Sidebar({ open, onClose }: { open: boolean; onClose: () => void }) {
  const pathname = usePathname();
  const router = useRouter();
  const { business, user } = useBusiness();

  async function handleSignOut() {
    await supabase.auth.signOut();
    router.push("/auth");
  }

  const tier = business?.subscription_tier ?? "free";
  const initials = (business?.name || user?.email || "P")
    .split(/[\s@]+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((s) => s[0]?.toUpperCase())
    .join("");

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
          "fixed lg:sticky top-0 left-0 z-50 h-screen w-72 flex flex-col",
          "bg-ink-900 text-white transition-transform duration-300 lg:translate-x-0",
          open ? "translate-x-0" : "-translate-x-full"
        )}
      >
        {/* Glow */}
        <div className="pointer-events-none absolute -top-24 -left-24 w-72 h-72 rounded-full bg-primary-500/20 blur-3xl" />

        <div className="relative p-6 flex items-center justify-between">
          <Link href="/dashboard" className="flex items-center gap-3" onClick={onClose}>
            <LogoMark />
            <div>
              <div className="text-lg font-bold leading-none">Promofy</div>
              <div className="text-[11px] text-white/50 mt-1 tracking-wider uppercase">Business</div>
            </div>
          </Link>
          <button onClick={onClose} className="lg:hidden p-2 rounded-lg hover:bg-white/10" aria-label="Close menu">
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Business card */}
        <div className="relative mx-4 mb-4 p-3 rounded-2xl bg-white/5 border border-white/10 flex items-center gap-3">
          {business?.logo_url ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img src={business.logo_url} alt="" className="w-10 h-10 rounded-xl object-cover" />
          ) : (
            <div className="w-10 h-10 rounded-xl bg-gradient-to-br from-accent-400 to-primary-500 flex items-center justify-center font-bold text-sm">
              {initials}
            </div>
          )}
          <div className="min-w-0 flex-1">
            <div className="font-semibold text-sm truncate">{business?.name ?? "Your business"}</div>
            <div className="text-xs text-white/50 truncate">{user?.email}</div>
          </div>
        </div>

        <nav className="relative flex-1 px-3 space-y-1 overflow-y-auto scrollbar-thin">
          <div className="px-3 pb-2 text-[11px] uppercase tracking-wider text-white/30 font-semibold">Menu</div>
          {navItems.map((item) => {
            const isActive =
              pathname === item.href || (item.href !== "/dashboard" && pathname.startsWith(item.href));
            return (
              <Link
                key={item.href}
                href={item.href}
                onClick={onClose}
                className={cn(
                  "group flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all",
                  isActive
                    ? "bg-gradient-to-r from-primary-500 to-primary-600 text-white shadow-glow"
                    : "text-white/60 hover:bg-white/5 hover:text-white"
                )}
              >
                <item.icon className={cn("w-[18px] h-[18px]", !isActive && "group-hover:scale-110 transition-transform")} />
                {item.label}
              </Link>
            );
          })}
        </nav>

        {/* Plan card */}
        <div className="relative mx-4 mb-4 p-4 rounded-2xl bg-gradient-to-br from-white/10 to-white/[0.03] border border-white/10">
          <div className="flex items-center gap-2 text-sm font-semibold">
            <Crown className="w-4 h-4 text-accent-400" />
            <span className="capitalize">{tier} plan</span>
          </div>
          <p className="text-xs text-white/50 mt-1">
            {tier === "gold"
              ? "You have every feature unlocked."
              : "Reach more customers with a bigger radius."}
          </p>
          {tier !== "gold" && (
            <Link
              href="/dashboard/subscription"
              onClick={onClose}
              className="mt-3 block text-center text-xs font-semibold bg-white text-ink-900 rounded-lg py-2 hover:bg-white/90 transition-colors"
            >
              Upgrade
            </Link>
          )}
        </div>

        <div className="relative p-3 border-t border-white/10">
          <button
            onClick={handleSignOut}
            className="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm text-white/60 hover:bg-red-500/10 hover:text-red-400 transition-colors w-full"
          >
            <LogOut className="w-[18px] h-[18px]" />
            Sign out
          </button>
        </div>
      </aside>
    </>
  );
}

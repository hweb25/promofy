"use client";

import { tr } from "@/lib/i18n";

import { useEffect } from "react";
import { useRouter } from "next/navigation";
import { supabase } from "@/lib/supabase";
import { LogoMark } from "@/components/ui";

export default function Home() {
  const router = useRouter();

  useEffect(() => {
    supabase.auth.getSession().then(({ data: { session } }) => {
      router.replace(session ? "/dashboard" : "/auth");
    });
  }, [router]);

  return (
    <div className="min-h-screen flex items-center justify-center bg-ink-900 relative overflow-hidden">
      <div className="absolute w-96 h-96 rounded-full bg-primary-500/30 blur-3xl" />
      <div className="relative text-center text-white">
        <LogoMark className="w-20 h-20 mx-auto mb-6 animate-pop-in" />
        <h1 className="text-3xl font-bold">Promofy</h1>
        <p className="text-white/50 mt-1 text-sm">{tr("Loading your dashboard…")}</p>
      </div>
    </div>
  );
}

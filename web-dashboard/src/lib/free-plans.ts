"use client";

import { useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";

// Launch offer: while the "free_plans" switch is on (admin panel → Overview),
// every business can choose any plan without paying. See
// supabase/migrations/016_free_plans.sql.

/** true / false once known, null while loading. Falls back to false. */
export function usePlansFree(): boolean | null {
  const [free, setFree] = useState<boolean | null>(null);
  useEffect(() => {
    let alive = true;
    supabase.rpc("plans_are_free").then(
      ({ data, error }) => {
        if (alive) setFree(!error && data === true);
      },
      () => {
        if (alive) setFree(false);
      }
    );
    return () => {
      alive = false;
    };
  }, []);
  return free;
}

/** Moves one of the signed-in owner's stores to a plan. Throws with a readable message. */
export async function choosePlan(businessId: string, tier: string): Promise<void> {
  const { data, error } = await supabase.rpc("choose_plan", { p_business_id: businessId, p_tier: tier });
  if (error) throw new Error(error.message);
  const res = data as { success?: boolean; error?: string } | null;
  if (!res?.success) throw new Error(res?.error || "No se pudo cambiar el plan");
}

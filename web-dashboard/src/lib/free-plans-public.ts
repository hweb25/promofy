"use client";

import { useEffect, useState } from "react";

/**
 * usePlansFree() for public pages: one small request to the same
 * plans_are_free() function, without loading the Supabase client.
 * true / false once known, null while loading. Falls back to false.
 */
export function usePlansFreePublic(): boolean | null {
  const [free, setFree] = useState<boolean | null>(null);
  useEffect(() => {
    const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
    const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
    if (!url || !key) {
      setFree(false);
      return;
    }
    const ctrl = new AbortController();
    fetch(`${url}/rest/v1/rpc/plans_are_free`, {
      method: "POST",
      headers: { apikey: key, Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
      body: "{}",
      signal: ctrl.signal,
    })
      .then((r) => (r.ok ? r.json() : false))
      .then((d) => setFree(d === true))
      .catch((e) => {
        if (e?.name !== "AbortError") setFree(false);
      });
    return () => ctrl.abort();
  }, []);
  return free;
}

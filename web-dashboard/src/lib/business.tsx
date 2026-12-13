"use client";

import { createContext, useCallback, useContext, useEffect, useState } from "react";
import type { User } from "@supabase/supabase-js";
import { supabase } from "@/lib/supabase";
import type { Business } from "@/types";

/** Short row for the store switcher. */
export interface StoreSummary {
  id: string;
  name: string;
  logo_url: string | null;
  city: string | null;
}

interface BusinessState {
  user: User | null;
  /** The store the dashboard is showing. */
  business: Business | null;
  /** Every store this account owns, newest first. */
  stores: StoreSummary[];
  loading: boolean;
  refresh: () => Promise<void>;
  selectBusiness: (id: string) => Promise<void>;
}

const BusinessContext = createContext<BusinessState>({
  user: null,
  business: null,
  stores: [],
  loading: true,
  refresh: async () => {},
  selectBusiness: async () => {},
});

const pickKey = (uid: string) => `promofy.activeStore.${uid}`;

export function BusinessProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [business, setBusiness] = useState<Business | null>(null);
  const [stores, setStores] = useState<StoreSummary[]>([]);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async (wanted?: string) => {
    const {
      data: { user },
    } = await supabase.auth.getUser();
    setUser(user);
    if (!user) {
      setBusiness(null);
      setStores([]);
      setLoading(false);
      return;
    }
    const { data: list } = await supabase
      .from("businesses")
      .select("id, name, logo_url, city")
      .eq("owner_id", user.id)
      .order("created_at", { ascending: false });
    const all = (list as StoreSummary[]) ?? [];
    setStores(all);

    let id = wanted;
    if (!id) {
      try {
        id = localStorage.getItem(pickKey(user.id)) ?? undefined;
      } catch {}
    }
    // The remembered store, or the newest one.
    const chosen = all.find((s) => s.id === id) ?? all[0];
    if (!chosen) {
      setBusiness(null);
    } else {
      const { data } = await supabase.from("businesses").select("*").eq("id", chosen.id).maybeSingle();
      setBusiness((data as Business) ?? null);
    }
    setLoading(false);
  }, []);

  const refresh = useCallback(() => load(business?.id), [load, business?.id]);

  const selectBusiness = useCallback(
    async (id: string) => {
      if (user) {
        try {
          localStorage.setItem(pickKey(user.id), id);
        } catch {}
      }
      await load(id);
    },
    [load, user]
  );

  useEffect(() => {
    load();
  }, [load]);

  return (
    <BusinessContext.Provider value={{ user, business, stores, loading, refresh, selectBusiness }}>
      {children}
    </BusinessContext.Provider>
  );
}

export function useBusiness() {
  return useContext(BusinessContext);
}

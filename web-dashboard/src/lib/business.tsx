"use client";

import { createContext, useCallback, useContext, useEffect, useState } from "react";
import type { User } from "@supabase/supabase-js";
import { supabase } from "@/lib/supabase";
import type { Business } from "@/types";

interface BusinessState {
  user: User | null;
  business: Business | null;
  loading: boolean;
  refresh: () => Promise<void>;
}

const BusinessContext = createContext<BusinessState>({
  user: null,
  business: null,
  loading: true,
  refresh: async () => {},
});

export function BusinessProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [business, setBusiness] = useState<Business | null>(null);
  const [loading, setLoading] = useState(true);

  const refresh = useCallback(async () => {
    const {
      data: { user },
    } = await supabase.auth.getUser();
    setUser(user);
    if (user) {
      const { data } = await supabase
        .from("businesses")
        .select("*")
        .eq("owner_id", user.id)
        // An owner can have more than one row; use the newest instead of failing.
        .order("created_at", { ascending: false })
        .limit(1)
        .maybeSingle();
      setBusiness((data as Business) ?? null);
    } else {
      setBusiness(null);
    }
    setLoading(false);
  }, []);

  useEffect(() => {
    refresh();
  }, [refresh]);

  return (
    <BusinessContext.Provider value={{ user, business, loading, refresh }}>
      {children}
    </BusinessContext.Provider>
  );
}

export function useBusiness() {
  return useContext(BusinessContext);
}

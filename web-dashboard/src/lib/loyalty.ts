// Stamp card (migration 019): the owner's program, what a scan returns, and
// the owner's overview.
import { supabase } from "@/lib/supabase";

export interface LoyaltyProgram {
  id?: string;
  business_id: string;
  active: boolean;
  stamps_required: number;
  reward_title: string;
  reward_description: string | null;
  reward_valid_days: number;
}

export const DEFAULT_PROGRAM = {
  active: true,
  stamps_required: 8,
  reward_title: "",
  reward_description: null,
  reward_valid_days: 30,
} satisfies Omit<LoyaltyProgram, "business_id">;

/** What adding a stamp did (validate_redemption's `loyalty`, scan_code's `loyalty`). */
export interface StampOutcome {
  stamped: boolean;
  reason?: "no_program" | "too_soon";
  stamps?: number;
  required?: number;
  next_at?: string;
  reward_title?: string;
  reward?: { code: string; title: string; expires_at: string };
}

export interface ScanCustomer {
  name: string | null;
  avatar_url: string | null;
  member_since: string | null;
}

export interface RewardInfo {
  id: string;
  code: string;
  title: string;
  description: string | null;
  status: "available" | "redeemed" | "expired";
  expires_at: string;
  redeemed_at: string | null;
  created_at: string;
  business_id: string;
  business_name: string;
}

export type ScanResult =
  | { kind: "member"; success: boolean; business_id: string; customer: ScanCustomer | null; loyalty: StampOutcome }
  | { kind: "reward"; reward: RewardInfo; customer: ScanCustomer | null }
  | { kind: "none"; error?: string };

/** A member QR (stamps at businessId) or a reward code; null if the database lacks 019. */
export async function scanCode(code: string, businessId: string): Promise<ScanResult | null> {
  const { data, error } = await supabase.rpc("scan_code", { p_code: code, p_business_id: businessId });
  if (error || !data) return null;
  return data as ScanResult;
}

export async function redeemReward(code: string): Promise<{ success: boolean; error?: string; title?: string }> {
  const { data, error } = await supabase.rpc("redeem_loyalty_reward", { p_code: code });
  if (error || !data) return { success: false, error: error?.message };
  return data as { success: boolean; error?: string; title?: string };
}

export interface LoyaltyActivity {
  type: "stamp" | "reward_earned" | "reward_redeemed";
  source: "coupon" | "scan" | null;
  at: string;
  name: string | null;
  avatar_url: string | null;
  title: string | null;
}

export interface LoyaltyOverview {
  members: number;
  active_30d: number;
  stamps_30d: number;
  stamps_total: number;
  rewards_issued: number;
  rewards_redeemed: number;
  rewards_waiting: number;
  returning: number;
  recent: LoyaltyActivity[];
}

export async function fetchProgram(businessId: string): Promise<{ program: LoyaltyProgram | null; missing: boolean }> {
  const { data, error } = await supabase.from("loyalty_programs").select("*").eq("business_id", businessId).maybeSingle();
  // 42P01: the table isn't there yet (migration 019 not run).
  if (error) return { program: null, missing: error.code === "42P01" || /loyalty_programs/.test(error.message) };
  return { program: (data as LoyaltyProgram) ?? null, missing: false };
}

export async function fetchOverview(businessId: string): Promise<LoyaltyOverview | null> {
  const { data, error } = await supabase.rpc("loyalty_overview", { p_business_id: businessId });
  if (error || !data) return null;
  return data as LoyaltyOverview;
}

export async function saveProgram(p: LoyaltyProgram): Promise<{ error?: string }> {
  const row = {
    business_id: p.business_id,
    active: p.active,
    stamps_required: p.stamps_required,
    reward_title: p.reward_title.trim(),
    reward_description: p.reward_description?.trim() || null,
    reward_valid_days: p.reward_valid_days,
  };
  const { error } = await supabase.from("loyalty_programs").upsert(row, { onConflict: "business_id" });
  return { error: error?.message };
}

import { supabase } from "@/lib/supabase";

/**
 * Super-admin data. Everything goes through admin_* database functions
 * (migration 013), which only answer when the signed-in profile has role
 * 'admin'. Nothing here needs the service-role key.
 */

export type Overview = {
  users: number;
  consumers: number;
  owners: number;
  admins: number;
  users_7d: number;
  active_7d: number;
  businesses: number;
  businesses_active: number;
  businesses_verified: number;
  businesses_7d: number;
  tiers: Record<string, number>;
  paid: number;
  monthly_revenue: number;
  promotions: number;
  promotions_live: number;
  claims: number;
  redeemed: number;
  claims_7d: number;
  redeemed_7d: number;
  open_tickets: number;
  open_reports: number;
  daily: { day: string; users: number; claims: number; redeemed: number }[];
  cities: { city: string; n: number }[];
  categories: { category: string; n: number }[];
};

export type AdminUser = {
  id: string;
  email: string | null;
  full_name: string | null;
  avatar_url: string | null;
  role: string;
  phone: string | null;
  city: string | null;
  state: string | null;
  is_active: boolean;
  created_at: string;
  last_sign_in_at: string | null;
  last_seen_at: string | null;
  businesses: number;
  claims: number;
  total: number;
};

export type AdminBusiness = {
  id: string;
  name: string;
  category: string;
  logo_url: string | null;
  phone: string | null;
  address: string | null;
  city: string | null;
  state: string | null;
  lat: number | null;
  lng: number | null;
  tier: string;
  radius: number;
  has_stripe: boolean;
  is_active: boolean;
  is_verified: boolean;
  created_at: string;
  owner_id: string;
  owner_name: string | null;
  owner_email: string | null;
  promotions: number;
  live_promotions: number;
  claims: number;
  redeemed: number;
  open_reports: number;
  total: number;
};

export type AdminPromotion = {
  id: string;
  title: string;
  description: string;
  image_url: string | null;
  discount_type: string | null;
  discount_value: number | null;
  status: string;
  starts_at: string;
  ends_at: string;
  created_at: string;
  business_id: string;
  business_name: string;
  business_city: string | null;
  claims: number;
  redeemed: number;
  open_reports: number;
  total: number;
};

export type AdminRedemption = {
  id: string;
  code: string;
  status: string;
  claimed_at: string;
  redeemed_at: string | null;
  promotion_id: string;
  promotion_title: string;
  business_id: string;
  business_name: string;
  customer_id: string;
  customer_name: string | null;
  customer_email: string | null;
  total: number;
};

export type AdminTicket = {
  id: string;
  topic: string;
  message: string;
  email: string | null;
  platform: string | null;
  app_version: string | null;
  status: string;
  admin_note: string | null;
  created_at: string;
  closed_at: string | null;
  user_id: string;
  user_name: string | null;
  user_email: string | null;
  user_role: string | null;
  total: number;
};

export type AdminReport = {
  id: string;
  reason: string;
  details: string | null;
  status: string;
  created_at: string;
  resolved_at: string | null;
  promotion_id: string | null;
  promotion_title: string | null;
  promotion_status: string | null;
  promotion_image: string | null;
  business_id: string | null;
  business_name: string | null;
  reporter_name: string | null;
  reporter_email: string | null;
  total: number;
};

export type AdminLead = {
  id: string;
  source: "osm" | "google";
  source_id: string;
  name: string | null;
  category: string | null;
  address: string | null;
  postal_code: string | null;
  city: string | null;
  phone: string | null;
  website: string | null;
  email: string | null;
  opening_hours: string | null;
  lat: number | null;
  lng: number | null;
  search_area: string | null;
  status: string;
  notes: string | null;
  created_at: string;
  updated_at: string;
  total: number;
};

/** What the business finder sends when saving prospects. */
export type NewLead = {
  source: "osm" | "google";
  source_id: string;
  name?: string;
  category?: string;
  address?: string;
  postal_code?: string;
  city?: string;
  phone?: string;
  website?: string;
  email?: string;
  opening_hours?: string;
  lat?: number | null;
  lng?: number | null;
  search_area?: string;
};

export const LEAD_STATUSES = ["new", "contacted", "interested", "link_sent", "unpaid", "paid", "joined", "not_interested"] as const;

export type LeadChannel = "email" | "whatsapp" | "web" | "visit";
export const LEAD_CHANNELS: LeadChannel[] = ["email", "whatsapp", "web", "visit"];

export const PAGE_SIZE = 25;

async function call<T>(fn: string, args: Record<string, unknown> = {}): Promise<T> {
  const { data, error } = await supabase.rpc(fn, args);
  if (error) throw new Error(error.message);
  return data as T;
}

/** True only for admins. False (not an error) when the panel isn't set up yet. */
export async function checkAdmin(): Promise<boolean> {
  const { data, error } = await supabase.rpc("is_admin");
  return !error && data === true;
}

export const adminApi = {
  overview: () => call<Overview>("admin_overview"),
  users: (search: string, role: string, page: number) =>
    call<AdminUser[]>("admin_users", { p_search: search, p_role: role, p_limit: PAGE_SIZE, p_offset: page * PAGE_SIZE }),
  businesses: (search: string, tier: string, page: number) =>
    call<AdminBusiness[]>("admin_businesses", { p_search: search, p_tier: tier, p_limit: PAGE_SIZE, p_offset: page * PAGE_SIZE }),
  promotions: (search: string, status: string, page: number) =>
    call<AdminPromotion[]>("admin_promotions", { p_search: search, p_status: status, p_limit: PAGE_SIZE, p_offset: page * PAGE_SIZE }),
  redemptions: (search: string, page: number) =>
    call<AdminRedemption[]>("admin_redemptions", { p_search: search, p_limit: PAGE_SIZE, p_offset: page * PAGE_SIZE }),
  tickets: (status: string, page: number) =>
    call<AdminTicket[]>("admin_tickets", { p_status: status, p_limit: PAGE_SIZE, p_offset: page * PAGE_SIZE }),
  reports: (status: string, page: number) =>
    call<AdminReport[]>("admin_reports", { p_status: status, p_limit: PAGE_SIZE, p_offset: page * PAGE_SIZE }),

  updateBusiness: (id: string, change: { active?: boolean; verified?: boolean; tier?: string }) =>
    call<void>("admin_update_business", {
      p_id: id,
      p_active: change.active ?? null,
      p_verified: change.verified ?? null,
      p_tier: change.tier ?? null,
    }),
  setPromotionStatus: (id: string, status: string) => call<void>("admin_set_promotion_status", { p_id: id, p_status: status }),
  setRole: (id: string, role: string) => call<void>("admin_set_role", { p_id: id, p_role: role }),
  setTicket: (id: string, status: string, note?: string) =>
    call<void>("admin_set_ticket", { p_id: id, p_status: status, p_note: note ?? null }),
  setReport: (id: string, status: string, pausePromotion = false) =>
    call<void>("admin_set_report", { p_id: id, p_status: status, p_pause_promotion: pausePromotion }),

  // Business finder prospects (migration 014)
  leads: (search: string, status: string, page: number, pageSize = PAGE_SIZE) =>
    call<AdminLead[]>("admin_leads", { p_search: search, p_status: status, p_limit: pageSize, p_offset: page * pageSize }),
  importLeads: (leads: NewLead[]) => call<{ saved: number; skipped: number }>("admin_import_leads", { p_leads: leads }),
  savedLeadIds: (source: string, ids: string[]) => call<string[]>("admin_saved_lead_ids", { p_source: source, p_ids: ids }),
  setLead: (id: string, change: { status?: string; notes?: string }) =>
    call<void>("admin_set_lead", { p_id: id, p_status: change.status ?? null, p_notes: change.notes ?? null }),
  leadBoard: (search: string, status: string, channel: string, page: number, pageSize = 50) =>
    call<(AdminLead & { channel: LeadChannel })[]>("admin_lead_board", {
      p_search: search,
      p_status: status,
      p_channel: channel,
      p_limit: pageSize,
      p_offset: page * pageSize,
    }),
  leadCounts: (search: string, channel: string) =>
    call<{ status: string; n: number; stale: number }[]>("admin_lead_counts", { p_search: search, p_channel: channel }),
  deleteLeads: (ids: string[]) => call<number>("admin_delete_leads", { p_ids: ids }),
};

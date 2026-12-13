export interface Business {
  id: string;
  owner_id: string;
  name: string;
  description?: string;
  category: string;
  logo_url?: string;
  cover_image_url?: string;
  phone?: string;
  email?: string;
  address_line1: string;
  city: string;
  state?: string | null;
  country: string;
  latitude?: number;
  longitude?: number;
  operating_hours: Record<string, { open: string; close: string }>;
  subscription_tier: "free" | "premium" | "gold" | "state";
  geofence_radius_meters: number;
  stripe_customer_id?: string;
  stripe_subscription_id?: string;
  is_verified: boolean;
  is_active: boolean;
  /** Where the business is in the application process (migration 018). Missing before 018 = live. */
  onboarding_status?: "draft" | "pending" | "changes" | "rejected" | "approved" | "live" | null;
  created_at: string;
}

export type Weekday =
  | "monday"
  | "tuesday"
  | "wednesday"
  | "thursday"
  | "friday"
  | "saturday"
  | "sunday";

export interface Promotion {
  id: string;
  business_id: string;
  title: string;
  description: string;
  image_url?: string | null;
  discount_type: "percentage" | "fixed" | "bogo" | "three_for_two" | "free_item" | "birthday" | "custom";
  discount_value?: number | null;
  original_price?: number | null;
  status: "draft" | "active" | "paused" | "expired";
  starts_at: string;
  ends_at: string;
  active_days: Weekday[];
  active_time_start?: string | null;
  active_time_end?: string | null;
  max_total_redemptions?: number | null;
  max_per_user: number;
  current_redemptions: number;
  /** The dish or service the deal is about (migration 017). */
  menu_item_id?: string | null;
  created_at: string;
}

export interface Redemption {
  id: string;
  promotion_id: string;
  consumer_id: string;
  business_id: string;
  redemption_code: string;
  status: "claimed" | "redeemed" | "expired";
  claimed_at: string;
  redeemed_at?: string | null;
  expires_at: string;
  promotions?: { title: string } | null;
  businesses?: { name: string } | null;
  customer_name?: string | null;
  customer_avatar_url?: string | null;
  profiles?: { full_name: string | null } | null;
}

/** What redemption_customer() tells the business about the person redeeming. */
export interface CustomerCard {
  name: string | null;
  avatar_url: string | null;
  member_since: string | null;
  previous_visits: number;
  /** "14/12", only on birthday coupons (migration 017). */
  birthday?: string | null;
}

export interface AnalyticsEvent {
  id?: string;
  event_type:
    | "notification_sent"
    | "notification_opened"
    | "promotion_viewed"
    | "offer_claimed"
    | "offer_redeemed"
    | string;
  promotion_id: string | null;
  created_at: string;
}

export interface AnalyticsSummary {
  business_id: string;
  business_name: string;
  active_promotions: number;
  total_notifications_sent: number;
  notifications_opened: number;
  total_redemptions: number;
  confirmed_redemptions: number;
  open_rate: number;
  conversion_rate: number;
}

export interface MenuItem {
  id: string;
  business_id: string;
  section: string | null;
  name: string;
  description: string | null;
  price: number | null;
  image_url: string | null;
  is_available: boolean;
  sort_order: number;
  created_at?: string;
  updated_at?: string;
}

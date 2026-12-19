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
  /** Throwaway demo business (migration 021): hidden from customers. */
  is_demo?: boolean;
  onboarding_status?: "draft" | "pending" | "changes" | "rejected" | "approved" | "live" | null;
  // Pickup, delivery and appointments (migration 020). Missing before 020.
  offers_pickup?: boolean;
  offers_delivery?: boolean;
  offers_appointments?: boolean;
  orders_paused?: boolean;
  delivery_radius_km?: number;
  delivery_fee?: number;
  delivery_min_order?: number;
  pickup_minutes?: number;
  delivery_minutes?: number;
  payment_methods?: PaymentMethod[];
  slot_minutes?: number;
  booking_lead_minutes?: number;
  booking_days_ahead?: number;
  auto_confirm_appointments?: boolean;
  created_at: string;
}

export type PaymentMethod = "cash" | "card" | "transfer";
export type Channel = "in_store" | "pickup" | "delivery" | "appointment";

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
  discount_type: "percentage" | "fixed" | "bogo" | "three_for_two" | "free_item" | "birthday" | "free_delivery" | "custom";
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
  /** Exclusive to customers from this level up; 1 = everyone (migration 023). */
  min_level?: number;
  current_redemptions: number;
  /** The dish or service the deal is about (migration 017). */
  menu_item_id?: string | null;
  /** Where it applies (migration 020): in the store, pickup, delivery, appointments. */
  channels?: Channel[];
  /** Minimum order for pickup/delivery deals (migration 020). */
  min_order?: number | null;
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
  /** Promofy level 1..5 (migration 023). */
  level?: number | null;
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
  /** Set on services that can be booked (migration 020). */
  duration_minutes?: number | null;
  created_at?: string;
  updated_at?: string;
}

export interface OrderLine {
  id: string;
  name: string;
  price: number;
  qty: number;
  total: number;
}

export type OrderStatus = "pending" | "accepted" | "ready" | "on_the_way" | "completed" | "rejected" | "cancelled";

export interface Order {
  id: string;
  business_id: string;
  consumer_id: string;
  number: number;
  mode: "pickup" | "delivery";
  status: OrderStatus;
  items: OrderLine[];
  item_count: number;
  subtotal: number;
  discount: number;
  delivery_fee: number;
  total: number;
  currency: string;
  promotion_id: string | null;
  promotion_title: string | null;
  promotion_manual: boolean;
  scheduled_for: string | null;
  eta: string | null;
  customer_name: string;
  customer_phone: string | null;
  delivery_address: string | null;
  delivery_reference: string | null;
  delivery_distance_m: number | null;
  payment_method: PaymentMethod;
  pay_with: number | null;
  notes: string | null;
  status_note: string | null;
  accepted_at: string | null;
  ready_at: string | null;
  completed_at: string | null;
  cancelled_at: string | null;
  created_at: string;
  updated_at: string;
}

export type AppointmentStatus = "requested" | "confirmed" | "completed" | "no_show" | "declined" | "cancelled";

export interface Appointment {
  id: string;
  business_id: string;
  consumer_id: string;
  staff_id: string | null;
  staff_name: string | null;
  service_id: string | null;
  service_name: string;
  duration_minutes: number;
  price: number | null;
  discount: number;
  total: number | null;
  currency: string;
  promotion_id: string | null;
  promotion_title: string | null;
  promotion_manual: boolean;
  starts_at: string;
  ends_at: string;
  status: AppointmentStatus;
  customer_name: string;
  customer_phone: string | null;
  notes: string | null;
  status_note: string | null;
  created_at: string;
  updated_at: string;
}

export interface StaffMember {
  id: string;
  business_id: string;
  name: string;
  title: string | null;
  bio: string | null;
  photo_url: string | null;
  hours: Record<string, { open: string; close: string }>;
  service_ids: string[];
  active: boolean;
  sort_order: number;
}

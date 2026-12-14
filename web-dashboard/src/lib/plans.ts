// One source of truth for plans, used by the landing page, the Subscription
// page, promotion limits and the Stripe webhook. Text is English; Spanish
// comes from tr()/i18n-es.ts.
//
// Each package is a reach level for push notifications:
//   Local (free) 2 km · Zone 5 km · City (whole city) · State (whole state)
// Tier keys match the database enum `subscription_tier`. The radii must match
// tier_radius() in supabase/migrations/011_package_reach.sql and the app's
// AppConfig.tierRadiusMeters. Checkout charges these prices (see
// api/stripe/checkout), so what people see is what they pay.
export type PlanTier = "free" | "premium" | "gold" | "state";

export const PLANS: {
  tier: PlanTier;
  name: string;
  price: number; // USD per month
  blurb: string;
  reach: string; // short label for the reach
  radiusMeters: number; // notification radius stored on the business
  maxLive: number; // live promotions allowed at once
  popular?: boolean;
  features: string[];
}[] = [
  {
    tier: "free",
    name: "Local",
    price: 0,
    blurb: "Reach people around your door.",
    reach: "2 km",
    radiusMeters: 2_000,
    maxLive: 1,
    features: ["Notifications within 2 km", "1 live promotion", "Basic analytics", "QR code redemption", "Stamp card for regulars"],
  },
  {
    tier: "premium",
    name: "Zone",
    price: 19,
    blurb: "Cover your whole neighbourhood and beyond.",
    reach: "5 km",
    radiusMeters: 5_000,
    maxLive: 3,
    popular: true,
    features: ["Notifications within 5 km", "Up to 3 live promotions", "Advanced analytics & ROI", "QR code redemption", "Stamp card for regulars", "Priority support"],
  },
  {
    tier: "gold",
    name: "City",
    price: 49,
    blurb: "Every customer in your city hears about you.",
    reach: "Whole city",
    radiusMeters: 30_000,
    maxLive: Infinity,
    features: ["Notifications to your whole city", "Unlimited promotions", "Full analytics suite", "Priority listing in the feed", "QR code redemption", "Stamp card for regulars"],
  },
  {
    tier: "state",
    name: "State",
    price: 99,
    blurb: "For brands with branches across the state.",
    reach: "Whole state",
    radiusMeters: 250_000,
    maxLive: Infinity,
    features: ["Notifications to your whole state", "Unlimited promotions", "Full analytics suite", "Top placement in the feed", "Stamp card for regulars", "Dedicated account manager"],
  },
];

export const planFor = (tier?: string | null) => PLANS.find((p) => p.tier === tier) ?? PLANS[0];

// One source of truth for plans, used by the landing page and the
// Subscription page. Text is English; Spanish comes from tr()/i18n-es.ts.
export type PlanTier = "free" | "premium" | "gold";

export const PLANS: {
  tier: PlanTier;
  name: string;
  price: number; // USD per month
  blurb: string;
  radius: string;
  popular?: boolean;
  features: string[];
}[] = [
  {
    tier: "free",
    name: "Basic",
    price: 0,
    blurb: "Try Promofy with your first offer.",
    radius: "50 – 100 m",
    features: ["1 live promotion", "Basic analytics", "QR code redemption", "50–100 m radius"],
  },
  {
    tier: "premium",
    name: "Premium",
    price: 49,
    blurb: "For shops that want a steady flow of walk-ins.",
    radius: "500 m – 1 km",
    popular: true,
    features: ["Up to 3 live promotions", "Advanced analytics & ROI", "QR code redemption", "500 m – 1 km radius", "Priority support"],
  },
  {
    tier: "gold",
    name: "Gold",
    price: 129,
    blurb: "For busy venues and multi-location brands.",
    radius: "2 – 5 km",
    features: ["Unlimited promotions", "Full analytics suite", "QR code redemption", "2–5 km city-wide radius", "Priority listing in the feed", "Dedicated account manager"],
  },
];

// Promofy customer levels (migration 023). Same rules as the app: customers
// earn points by using Promofy, and a business can make a promotion exclusive
// to customers from a level up (promotions.min_level).
export const LEVEL_NAMES = ["Explorer", "Deal hunter", "Connoisseur", "Local expert", "Promofy legend"] as const;
export const LEVEL_POINTS = [0, 100, 300, 700, 1500] as const;

import type { LucideIcon } from "lucide-react";
import {
  Activity,
  BedDouble,
  CakeSlice,
  Coffee,
  Croissant,
  Dumbbell,
  FerrisWheel,
  Flower2,
  Hand,
  IceCreamCone,
  Martini,
  Pill,
  Scissors,
  Shirt,
  ShoppingBag,
  ShoppingBasket,
  ShoppingCart,
  Sparkles,
  Stethoscope,
  Store,
  Truck,
  UtensilsCrossed,
  Gem,
} from "lucide-react";
import { getLang } from "@/lib/i18n";

/** Kinds of business (same keys as the business_category enum in Supabase). */
export type Category = { value: string; en: string; es: string; icon: LucideIcon };
export type CategoryGroup = { en: string; es: string; items: Category[] };

export const CATEGORY_GROUPS: CategoryGroup[] = [
  {
    en: "Food & drink",
    es: "Comida y bebida",
    items: [
      { value: "restaurant", en: "Restaurant", es: "Restaurante", icon: UtensilsCrossed },
      { value: "cafe", en: "Café", es: "Cafetería", icon: Coffee },
      { value: "bar", en: "Bar", es: "Bar", icon: Martini },
      { value: "bakery", en: "Bakery", es: "Panadería", icon: Croissant },
      { value: "pastry", en: "Pastry shop", es: "Pastelería", icon: CakeSlice },
      { value: "ice_cream", en: "Ice cream", es: "Heladería / cremería", icon: IceCreamCone },
      { value: "food_truck", en: "Food truck", es: "Food truck", icon: Truck },
    ],
  },
  {
    en: "Groceries",
    es: "Súper y tiendas",
    items: [
      { value: "supermarket", en: "Supermarket", es: "Supermercado", icon: ShoppingCart },
      { value: "grocery", en: "Grocery store", es: "Abarrotes / minisúper", icon: ShoppingBasket },
      { value: "pharmacy", en: "Pharmacy", es: "Farmacia", icon: Pill },
    ],
  },
  {
    en: "Health & beauty",
    es: "Salud y belleza",
    items: [
      { value: "spa", en: "Spa", es: "Spa", icon: Flower2 },
      { value: "massage", en: "Massage", es: "Masajes", icon: Hand },
      { value: "beauty", en: "Beauty & barber", es: "Belleza y barbería", icon: Scissors },
      { value: "chiropractor", en: "Chiropractor", es: "Quiropráctico", icon: Activity },
      { value: "dentist", en: "Dentist", es: "Dentista", icon: Stethoscope },
      { value: "gym", en: "Gym", es: "Gimnasio", icon: Dumbbell },
    ],
  },
  {
    en: "Fashion & shopping",
    es: "Moda y compras",
    items: [
      { value: "womens_fashion", en: "Women's fashion", es: "Moda mujer", icon: Gem },
      { value: "mens_fashion", en: "Men's fashion", es: "Moda hombre", icon: Shirt },
      { value: "perfumery", en: "Perfumery", es: "Perfumería", icon: Sparkles },
      { value: "retail", en: "Shop", es: "Tienda", icon: ShoppingBag },
    ],
  },
  {
    en: "Leisure",
    es: "Ocio",
    items: [
      { value: "attraction", en: "Attraction", es: "Atracciones", icon: FerrisWheel },
      { value: "hotel", en: "Hotel", es: "Hotel", icon: BedDouble },
      { value: "other", en: "Other", es: "Otro", icon: Store },
    ],
  },
];

export const CATEGORIES: Category[] = CATEGORY_GROUPS.flatMap((g) => g.items);

export function categoryFor(value?: string | null): Category {
  return CATEGORIES.find((c) => c.value === value) ?? CATEGORIES[CATEGORIES.length - 1];
}

export function categoryLabel(value?: string | null): string {
  const c = categoryFor(value);
  return getLang() === "es" ? c.es : c.en;
}

export function groupLabel(g: CategoryGroup): string {
  return getLang() === "es" ? g.es : g.en;
}

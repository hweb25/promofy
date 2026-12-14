import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { CategoryView } from "@/components/blog/BlogPages";
import { CATEGORIES, findCategory } from "@/lib/blog";
import { categoryMetadata } from "@/lib/blog/seo";

type Props = { params: Promise<{ category: string }> };

export const dynamicParams = false;

export function generateStaticParams() {
  return CATEGORIES.map((c) => ({ category: c.en.slug }));
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const c = findCategory("en", (await params).category);
  return c ? categoryMetadata(c, "en") : {};
}

export default async function Page({ params }: Props) {
  const c = findCategory("en", (await params).category);
  if (!c) notFound();
  return <CategoryView c={c} lang="en" />;
}

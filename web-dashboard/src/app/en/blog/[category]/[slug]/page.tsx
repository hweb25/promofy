import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { PostView } from "@/components/blog/BlogPages";
import { categoryById, findPost, POSTS } from "@/lib/blog";
import { postMetadata } from "@/lib/blog/seo";

type Props = { params: Promise<{ category: string; slug: string }> };

export const dynamicParams = false;

export function generateStaticParams() {
  return POSTS.map((p) => ({ category: categoryById(p.category).en.slug, slug: p.en.slug }));
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { category, slug } = await params;
  const p = findPost("en", category, slug);
  return p ? postMetadata(p, "en") : {};
}

export default async function Page({ params }: Props) {
  const { category, slug } = await params;
  const p = findPost("en", category, slug);
  if (!p) notFound();
  return <PostView p={p} lang="en" />;
}

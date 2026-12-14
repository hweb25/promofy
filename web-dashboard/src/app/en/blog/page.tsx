import type { Metadata } from "next";
import { BlogHome } from "@/components/blog/BlogPages";
import { blogHomeMetadata } from "@/lib/blog/seo";

export const metadata: Metadata = blogHomeMetadata("en");

export default function Page() {
  return <BlogHome lang="en" />;
}

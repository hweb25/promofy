import Link from "next/link";
import { Fragment, type ReactNode } from "react";
import { affiliate } from "@/lib/blog/monetize";
import { categoryById, CATEGORIES, postById, postPath, categoryPath, SIGNUP_URL, type BlogLang, type CategoryId } from "@/lib/blog";

/*
 * A small Markdown renderer for the blog posts (no dependency, no HTML
 * strings): "## "/"### " headings, paragraphs, "- " and "1. " lists,
 * "> " tips, "|" tables, **bold** and [links](…).
 * Link targets: post:<id>, cat:<id>, aff:<id>, signup, /path, https://…
 */

export const headingId = (text: string) =>
  text
    .toLowerCase()
    .normalize("NFD")
    .replace(/[̀-ͯ]/g, "")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");

export function headings(md: string) {
  return md
    .split("\n")
    .filter((l) => l.startsWith("## "))
    .map((l) => {
      const text = plain(l.slice(3));
      return { id: headingId(text), text };
    });
}

/** Text without the inline marks. */
const plain = (s: string) => s.replace(/\*\*([^*]+)\*\*/g, "$1").replace(/\[([^\]]+)\]\([^)]+\)/g, "$1").trim();

function resolveHref(href: string, lang: BlogLang): { href: string; external: boolean; sponsored?: boolean } {
  if (href.startsWith("aff:")) {
    const a = affiliate(href.slice(4));
    if (!a) throw new Error(`Blog link to unknown affiliate: ${href}`);
    return { href: a.url, external: true, sponsored: true };
  }
  if (href.startsWith("post:")) {
    const p = postById(href.slice(5));
    if (!p) throw new Error(`Blog link to unknown post: ${href}`);
    return { href: postPath(p, lang), external: false };
  }
  if (href.startsWith("cat:")) {
    const id = href.slice(4) as CategoryId;
    if (!CATEGORIES.some((c) => c.id === id)) throw new Error(`Blog link to unknown category: ${href}`);
    return { href: categoryPath(categoryById(id), lang), external: false };
  }
  if (href === "signup") return { href: SIGNUP_URL, external: SIGNUP_URL.startsWith("http") };
  return { href, external: /^https?:\/\//.test(href) };
}

const linkClass = "font-medium text-black underline decoration-neutral-300 underline-offset-4 hover:decoration-black transition-colors";

function Inline({ text, lang }: { text: string; lang: BlogLang }) {
  const parts = text.split(/(\*\*[^*]+\*\*|\[[^\]]+\]\([^)]+\))/g).filter(Boolean);
  return (
    <>
      {parts.map((part, i) => {
        if (part.startsWith("**") && part.endsWith("**")) {
          return (
            <strong key={i} className="font-semibold text-black">
              {part.slice(2, -2)}
            </strong>
          );
        }
        const m = part.match(/^\[([^\]]+)\]\(([^)]+)\)$/);
        if (m) {
          const { href, external, sponsored } = resolveHref(m[2], lang);
          if (sponsored && !href) return <span key={i}>{m[1]}</span>;
          return external ? (
            <a key={i} href={href} className={linkClass} target="_blank" rel={sponsored ? "sponsored nofollow noopener" : "noopener"}>
              {m[1]}
            </a>
          ) : (
            <Link key={i} href={href} className={linkClass}>
              {m[1]}
            </Link>
          );
        }
        return <span key={i}>{part}</span>;
      })}
    </>
  );
}

/** before: extra blocks (ads, calls to action) shown before the n-th "## " heading, counting from 0. */
export function Markdown({ source, lang, before = {} }: { source: string; lang: BlogLang; before?: Record<number, ReactNode> }) {
  const blocks = source
    .trim()
    .split(/\n\s*\n/)
    .map((b) => b.trim())
    .filter(Boolean);

  let h2 = -1;
  return (
    <>
      {blocks.map((block, i) => {
        const lines = block.split("\n").map((l) => l.trim());
        if (block.startsWith("## ")) {
          const text = block.slice(3).trim();
          h2 += 1;
          return (
            <Fragment key={i}>
            {before[h2]}
            <h2 id={headingId(plain(text))} className="mt-14 scroll-mt-28 text-[26px] md:text-[30px] leading-tight tracking-[-0.03em] text-black">
              <Inline text={text} lang={lang} />
            </h2>
            </Fragment>
          );
        }
        if (block.startsWith("### ")) {
          return (
            <h3 key={i} className="mt-9 text-xl tracking-[-0.02em] text-black">
              <Inline text={block.slice(4).trim()} lang={lang} />
            </h3>
          );
        }
        if (lines.every((l) => l.startsWith("- "))) {
          return (
            <ul key={i} className="mt-5 space-y-2.5 pl-5 list-disc marker:text-neutral-400 text-[17px] leading-[1.7] text-neutral-700">
              {lines.map((l, k) => (
                <li key={k} className="pl-1">
                  <Inline text={l.slice(2)} lang={lang} />
                </li>
              ))}
            </ul>
          );
        }
        if (lines.every((l) => /^\d+\.\s/.test(l))) {
          return (
            <ol key={i} className="mt-5 space-y-2.5 pl-5 list-decimal marker:font-semibold marker:text-black text-[17px] leading-[1.7] text-neutral-700">
              {lines.map((l, k) => (
                <li key={k} className="pl-1">
                  <Inline text={l.replace(/^\d+\.\s/, "")} lang={lang} />
                </li>
              ))}
            </ol>
          );
        }
        if (lines.every((l) => l.startsWith(">"))) {
          return (
            <aside key={i} className="mt-8 rounded-[22px] bg-neutral-100 px-6 py-5 text-[16px] leading-[1.7] text-neutral-800">
              <Inline text={lines.map((l) => l.replace(/^>\s?/, "")).join(" ")} lang={lang} />
            </aside>
          );
        }
        if (lines.every((l) => l.startsWith("|"))) {
          const rows = lines
            .filter((l) => !/^\|[\s:|-]+\|$/.test(l))
            .map((l) => l.replace(/^\||\|$/g, "").split("|").map((c) => c.trim()));
          const [head, ...body] = rows;
          return (
            <div key={i} className="mt-7 overflow-x-auto rounded-[18px] ring-1 ring-black/[0.08]">
              <table className="w-full text-left text-[15px]">
                <thead className="bg-neutral-100">
                  <tr>
                    {head.map((c, k) => (
                      <th key={k} scope="col" className="px-4 py-3 font-semibold text-black whitespace-nowrap">
                        <Inline text={c} lang={lang} />
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody className="divide-y divide-black/[0.06]">
                  {body.map((r, k) => (
                    <tr key={k}>
                      {r.map((c, j) => (
                        <td key={j} className="px-4 py-3 align-top text-neutral-700">
                          <Inline text={c} lang={lang} />
                        </td>
                      ))}
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          );
        }
        return (
          <p key={i} className="mt-5 text-[17px] leading-[1.75] text-neutral-700">
            <Inline text={lines.join(" ")} lang={lang} />
          </p>
        );
      })}
    </>
  );
}

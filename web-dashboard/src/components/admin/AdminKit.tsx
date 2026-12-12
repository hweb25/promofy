"use client";

import { fmt, tr } from "@/lib/i18n";
import { useCallback, useEffect, useRef, useState } from "react";
import { ChevronLeft, ChevronRight, Search } from "lucide-react";
import { PAGE_SIZE } from "@/lib/admin";
import { cn } from "@/lib/utils";

/** Rows of one admin list, with search, a filter and pages. */
export function useAdminList<T extends { total: number }>(
  load: (search: string, filter: string, page: number) => Promise<T[]>,
  initialFilter = ""
) {
  const [search, setSearch] = useState("");
  const [filter, setFilter] = useState(initialFilter);
  const [page, setPage] = useState(0);
  const [rows, setRows] = useState<T[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const loadRef = useRef(load);
  loadRef.current = load;
  const seq = useRef(0);

  const reload = useCallback(async () => {
    const mine = ++seq.current;
    setLoading(true);
    try {
      const data = await loadRef.current(search.trim(), filter, page);
      if (mine === seq.current) {
        setRows(data ?? []);
        setError(null);
      }
    } catch (e) {
      if (mine === seq.current) setError(e instanceof Error ? e.message : String(e));
    } finally {
      if (mine === seq.current) setLoading(false);
    }
  }, [search, filter, page]);

  // Typing waits a moment before searching; filters and pages load at once.
  useEffect(() => {
    const t = setTimeout(reload, 250);
    return () => clearTimeout(t);
  }, [reload]);

  const total = rows[0]?.total ?? 0;
  return {
    rows,
    total,
    loading,
    error,
    reload,
    search,
    setSearch: (s: string) => {
      setSearch(s);
      setPage(0);
    },
    filter,
    setFilter: (f: string) => {
      setFilter(f);
      setPage(0);
    },
    page,
    setPage,
  };
}

export function SearchBox({ value, onChange, placeholder }: { value: string; onChange: (v: string) => void; placeholder: string }) {
  return (
    <label className="flex items-center gap-2 bg-white rounded-full pl-2 pr-4 h-11 w-full sm:max-w-xs">
      <span className="w-7 h-7 rounded-full bg-tint-peach flex items-center justify-center shrink-0">
        <Search className="w-3.5 h-3.5 text-ink-900" />
      </span>
      <input
        value={value}
        onChange={(e) => onChange(e.target.value)}
        placeholder={placeholder}
        className="bg-transparent outline-none text-sm flex-1 min-w-0 placeholder:text-ink-300"
      />
    </label>
  );
}

export function FilterTabs({
  value,
  onChange,
  options,
}: {
  value: string;
  onChange: (v: string) => void;
  options: { value: string; label: string }[];
}) {
  return (
    <div className="flex gap-1.5 overflow-x-auto scrollbar-thin pb-1 -mb-1">
      {options.map((o) => (
        <button
          key={o.value}
          type="button"
          onClick={() => onChange(o.value)}
          className={cn("whitespace-nowrap", value === o.value ? "pill-tab-active" : "pill-tab bg-white")}
        >
          {o.label}
        </button>
      ))}
    </div>
  );
}

export function Pager({ page, total, onPage }: { page: number; total: number; onPage: (p: number) => void }) {
  const pages = Math.max(1, Math.ceil(total / PAGE_SIZE));
  if (total <= PAGE_SIZE) return <div className="text-xs text-ink-400 px-1">{tr("{n} results", { n: total })}</div>;
  return (
    <div className="flex items-center justify-between gap-3 px-1">
      <span className="text-xs text-ink-400">
        {tr("{from}–{to} of {n}", {
          from: page * PAGE_SIZE + 1,
          to: Math.min(total, (page + 1) * PAGE_SIZE),
          n: total,
        })}
      </span>
      <div className="flex gap-1.5">
        <button className="icon-btn !w-9 !h-9" disabled={page === 0} onClick={() => onPage(page - 1)} aria-label={tr("Previous page")}>
          <ChevronLeft className="w-4 h-4" />
        </button>
        <button className="icon-btn !w-9 !h-9" disabled={page + 1 >= pages} onClick={() => onPage(page + 1)} aria-label={tr("Next page")}>
          <ChevronRight className="w-4 h-4" />
        </button>
      </div>
    </div>
  );
}

const TONES: Record<string, string> = {
  green: "bg-emerald-50 text-emerald-700",
  blue: "bg-primary-50 text-primary-700",
  amber: "bg-amber-50 text-amber-700",
  red: "bg-red-50 text-red-600",
  gray: "bg-ink-100 text-ink-500",
  dark: "bg-ink-900 text-white",
};

export function Badge({ tone = "gray", children }: { tone?: keyof typeof TONES; children: React.ReactNode }) {
  return <span className={cn("chip !py-0.5 whitespace-nowrap", TONES[tone])}>{children}</span>;
}

export function ErrorNote({ error, onRetry }: { error: string; onRetry: () => void }) {
  return (
    <div className="card p-5 text-sm flex items-center justify-between gap-4">
      <span className="text-red-600">{error}</span>
      <button className="btn-secondary !py-2" onClick={onRetry}>
        {tr("Try again")}
      </button>
    </div>
  );
}

/** A card holding a scrollable table. */
export function TableCard({ children }: { children: React.ReactNode }) {
  return (
    <div className="card overflow-hidden">
      <div className="overflow-x-auto scrollbar-thin">
        <table className="w-full text-sm">{children}</table>
      </div>
    </div>
  );
}

export function Th({ children, className }: { children?: React.ReactNode; className?: string }) {
  return <th className={cn("text-left text-[11px] font-semibold text-ink-400 px-4 py-3 whitespace-nowrap", className)}>{children}</th>;
}

export function Td({ children, className }: { children?: React.ReactNode; className?: string }) {
  return <td className={cn("px-4 py-3 align-middle border-t border-ink-100", className)}>{children}</td>;
}

export function LoadingRows({ cols, rows = 6 }: { cols: number; rows?: number }) {
  return (
    <>
      {Array.from({ length: rows }).map((_, i) => (
        <tr key={i}>
          {Array.from({ length: cols }).map((__, j) => (
            <Td key={j}>
              <div className="skeleton h-4 !rounded-full" />
            </Td>
          ))}
        </tr>
      ))}
    </>
  );
}

export function NoRows({ cols, text }: { cols: number; text: string }) {
  return (
    <tr>
      <td colSpan={cols} className="text-center text-ink-400 py-12 border-t border-ink-100">
        {text}
      </td>
    </tr>
  );
}

export const when = (iso?: string | null) => (iso ? fmt(new Date(iso), "MMM d, yyyy") : "—");
export const whenTime = (iso?: string | null) => (iso ? fmt(new Date(iso), "MMM d, HH:mm") : "—");

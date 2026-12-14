"use client";

import { tr } from "@/lib/i18n";
import { cn } from "@/lib/utils";

export type Hours = Record<string, { open: string; close: string }>;

export const WEEK = [
  { key: "monday", label: "Monday" },
  { key: "tuesday", label: "Tuesday" },
  { key: "wednesday", label: "Wednesday" },
  { key: "thursday", label: "Thursday" },
  { key: "friday", label: "Friday" },
  { key: "saturday", label: "Saturday" },
  { key: "sunday", label: "Sunday" },
] as const;

/** Monday to Saturday, 9:00 to 19:00: what appointments use when nothing is set. */
export const DEFAULT_HOURS: Hours = Object.fromEntries(
  WEEK.filter((d) => d.key !== "sunday").map((d) => [d.key, { open: "09:00", close: "19:00" }])
);

export function hasAnyHours(h: Hours | null | undefined): boolean {
  return !!h && WEEK.some((d) => h[d.key]?.open && h[d.key]?.close);
}

/** On/off switch used by the hours editor and the ordering settings. */
export function Toggle({ on, onChange, label, disabled }: { on: boolean; onChange: (v: boolean) => void; label: string; disabled?: boolean }) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={on}
      aria-label={label}
      disabled={disabled}
      onClick={() => onChange(!on)}
      className={cn("relative w-11 h-6 rounded-full transition-colors shrink-0 disabled:opacity-40", on ? "bg-ink-900" : "bg-ink-200")}
    >
      <span className={cn("absolute top-1 w-4 h-4 rounded-full bg-white shadow transition-all", on ? "left-6" : "left-1")} />
    </button>
  );
}

/** One row per day: open or closed, and from–to. Closing before opening = past midnight. */
export default function HoursEditor({ value, onChange }: { value: Hours; onChange: (h: Hours) => void }) {
  function setDay(key: string, v: { open: string; close: string } | null) {
    const next = { ...value };
    if (v) next[key] = v;
    else delete next[key];
    onChange(next);
  }

  function copyToAll(key: string) {
    const v = value[key];
    if (!v) return;
    onChange(Object.fromEntries(WEEK.map((d) => [d.key, { ...v }])));
  }

  return (
    <div className="divide-y divide-ink-100">
      {WEEK.map((d) => {
        const v = value[d.key];
        const open = !!(v?.open && v?.close);
        return (
          <div key={d.key} className="flex flex-wrap items-center gap-3 py-2.5">
            <label className="flex items-center gap-3 w-32 cursor-pointer select-none">
              <button
                type="button"
                role="switch"
                aria-checked={open}
                aria-label={tr(d.label)}
                onClick={() => setDay(d.key, open ? null : { open: "09:00", close: "19:00" })}
                className={cn("relative w-10 h-6 rounded-full transition-colors shrink-0", open ? "bg-ink-900" : "bg-ink-200")}
              >
                <span className={cn("absolute top-1 w-4 h-4 rounded-full bg-white shadow transition-all", open ? "left-5" : "left-1")} />
              </button>
              <span className="text-sm font-semibold text-ink-800">{tr(d.label)}</span>
            </label>
            {open ? (
              <div className="flex items-center gap-2">
                <input
                  type="time"
                  value={v.open}
                  onChange={(e) => setDay(d.key, { open: e.target.value, close: v.close })}
                  className="input !w-[8.75rem] !py-2 !px-3"
                  aria-label={tr("Opens")}
                />
                <span className="text-ink-400">–</span>
                <input
                  type="time"
                  value={v.close}
                  onChange={(e) => setDay(d.key, { open: v.open, close: e.target.value })}
                  className="input !w-[8.75rem] !py-2 !px-3"
                  aria-label={tr("Closes")}
                />
              </div>
            ) : (
              <span className="text-sm text-ink-400">{tr("Closed")}</span>
            )}
          </div>
        );
      })}
      {(() => {
        const first = WEEK.find((d) => value[d.key]?.open && value[d.key]?.close);
        return first ? (
          <div className="pt-3">
            <button type="button" onClick={() => copyToAll(first.key)} className="text-xs font-semibold text-ink-500 hover:text-ink-900">
              {tr("Use {day}'s hours every day", { day: tr(first.label) })}
            </button>
          </div>
        ) : null;
      })()}
    </div>
  );
}

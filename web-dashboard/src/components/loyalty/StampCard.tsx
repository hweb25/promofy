"use client";

/* eslint-disable @next/next/no-img-element */
import { Check, Gift } from "lucide-react";
import { tr } from "@/lib/i18n";
import { cn } from "@/lib/utils";

/** The stamp card as customers see it: one circle per stamp, the last one is the reward. */
export function StampCard({
  businessName,
  logoUrl,
  stamps,
  required,
  rewardTitle,
  className,
}: {
  businessName: string;
  logoUrl?: string | null;
  stamps: number;
  required: number;
  rewardTitle: string;
  className?: string;
}) {
  const filled = Math.min(stamps, required);
  const cols = required <= 5 ? required : required <= 10 ? 5 : required <= 12 ? 6 : 7;
  return (
    <div className={cn("rounded-[28px] bg-ink-900 text-white p-6 shadow-lift", className)}>
      <div className="flex items-center gap-3">
        <span className="w-11 h-11 rounded-2xl bg-white/10 overflow-hidden flex items-center justify-center text-lg font-semibold shrink-0">
          {logoUrl ? <img src={logoUrl} alt="" className="w-full h-full object-cover" /> : (businessName || "?")[0]?.toUpperCase()}
        </span>
        <div className="min-w-0">
          <div className="font-semibold truncate">{businessName}</div>
          <div className="text-xs text-white/55">{tr("Stamp card")}</div>
        </div>
        <span className="ml-auto text-sm font-semibold tabular-nums text-white/80">
          {filled}/{required}
        </span>
      </div>

      <div className="mt-6 grid gap-2.5" style={{ gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))` }}>
        {Array.from({ length: required }, (_, i) => {
          const on = i < filled;
          const last = i === required - 1;
          return (
            <span
              key={i}
              className={cn(
                "aspect-square rounded-full flex items-center justify-center transition-colors",
                on ? "bg-white text-ink-900" : last ? "border-2 border-dashed border-white/40 text-white/70" : "border-2 border-white/20"
              )}
            >
              {last ? <Gift className="w-1/2 h-1/2" strokeWidth={2} /> : on ? <Check className="w-1/2 h-1/2" strokeWidth={3} /> : null}
            </span>
          );
        })}
      </div>

      <div className="mt-6 rounded-2xl bg-white/[0.08] px-4 py-3 text-sm">
        <span className="text-white/60">{tr("Reward")}: </span>
        <span className="font-semibold">{rewardTitle || tr("Your reward")}</span>
      </div>
    </div>
  );
}

/** Small progress dots for a scan result: ● ● ● ○ ○ */
export function StampDots({ stamps, required }: { stamps: number; required: number }) {
  return (
    <span className="inline-flex flex-wrap gap-1" aria-label={tr("{n} of {m} stamps", { n: stamps, m: required })}>
      {Array.from({ length: required }, (_, i) => (
        <span key={i} className={cn("w-3 h-3 rounded-full", i < stamps ? "bg-ink-900" : "bg-ink-100")} />
      ))}
    </span>
  );
}

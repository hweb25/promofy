"use client";

import { useMemo, useState } from "react";
import type { LucideIcon } from "lucide-react";
import { cn, effectiveStatus } from "@/lib/utils";
import type { Promotion } from "@/types";

/* ---------- Brand ---------- */

export function LogoMark({ className }: { className?: string }) {
  return (
    <div
      className={cn(
        "rounded-xl bg-gradient-to-br from-primary-400 to-primary-600 flex items-center justify-center shadow-glow",
        className ?? "w-10 h-10"
      )}
    >
      <svg className="w-1/2 h-1/2 text-white" fill="currentColor" viewBox="0 0 24 24" aria-hidden>
        <path d="M21.41 11.58l-9-9C12.05 2.22 11.55 2 11 2H4c-1.1 0-2 .9-2 2v7c0 .55.22 1.05.59 1.42l9 9c.36.36.86.58 1.41.58.55 0 1.05-.22 1.41-.59l7-7c.37-.36.59-.86.59-1.41 0-.55-.23-1.06-.59-1.42zM5.5 7C4.67 7 4 6.33 4 5.5S4.67 4 5.5 4 7 4.67 7 5.5 6.33 7 5.5 7z" />
      </svg>
    </div>
  );
}

/* ---------- Loading ---------- */

export function Spinner({ className }: { className?: string }) {
  return (
    <div
      className={cn(
        "animate-spin w-8 h-8 border-[3px] border-primary-500 border-t-transparent rounded-full",
        className
      )}
    />
  );
}

export function Skeleton({ className }: { className?: string }) {
  return <div className={cn("skeleton", className)} />;
}

export function PageSkeleton() {
  return (
    <div className="space-y-6">
      <Skeleton className="h-10 w-64" />
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        {[0, 1, 2, 3].map((i) => (
          <Skeleton key={i} className="h-32" />
        ))}
      </div>
      <Skeleton className="h-72" />
    </div>
  );
}

/* ---------- Layout bits ---------- */

export function PageHeader({
  title,
  subtitle,
  actions,
}: {
  title: React.ReactNode;
  subtitle?: React.ReactNode;
  actions?: React.ReactNode;
}) {
  return (
    <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4 mb-8 animate-fade-up">
      <div>
        <h1 className="text-2xl md:text-3xl font-bold tracking-tight text-ink-900">{title}</h1>
        {subtitle && <p className="text-ink-500 mt-1">{subtitle}</p>}
      </div>
      {actions && <div className="flex items-center gap-2 flex-wrap">{actions}</div>}
    </div>
  );
}

export function EmptyState({
  icon: Icon,
  title,
  text,
  action,
}: {
  icon: LucideIcon;
  title: string;
  text?: string;
  action?: React.ReactNode;
}) {
  return (
    <div className="py-14 px-6 text-center flex flex-col items-center">
      <div className="w-16 h-16 rounded-2xl bg-primary-50 flex items-center justify-center mb-4">
        <Icon className="w-8 h-8 text-primary-500" />
      </div>
      <p className="font-semibold text-ink-900">{title}</p>
      {text && <p className="text-sm text-ink-500 mt-1 max-w-sm">{text}</p>}
      {action && <div className="mt-5">{action}</div>}
    </div>
  );
}

/* ---------- Stat card with optional sparkline + delta ---------- */

const tones = {
  primary: { bg: "bg-primary-50", fg: "text-primary-500", stroke: "#ff441f" },
  green: { bg: "bg-secondary-50", fg: "text-secondary-600", stroke: "#00c26e" },
  blue: { bg: "bg-blue-50", fg: "text-blue-500", stroke: "#3b82f6" },
  amber: { bg: "bg-amber-50", fg: "text-amber-500", stroke: "#f59e0b" },
  violet: { bg: "bg-violet-50", fg: "text-violet-500", stroke: "#8b5cf6" },
} as const;
export type Tone = keyof typeof tones;

export function StatCard({
  label,
  value,
  icon: Icon,
  tone = "primary",
  series,
  delta,
  hint,
}: {
  label: string;
  value: React.ReactNode;
  icon: LucideIcon;
  tone?: Tone;
  series?: number[];
  delta?: number | null;
  hint?: string;
}) {
  const t = tones[tone];
  return (
    <div className="stat-card animate-fade-up hover:shadow-lift transition-shadow">
      <div className="flex items-center justify-between">
        <div className={cn("w-10 h-10 rounded-xl flex items-center justify-center", t.bg)}>
          <Icon className={cn("w-5 h-5", t.fg)} />
        </div>
        {delta !== undefined && delta !== null && (
          <span
            className={cn(
              "chip",
              delta > 0
                ? "bg-secondary-50 text-secondary-700"
                : delta < 0
                ? "bg-red-50 text-red-600"
                : "bg-ink-100 text-ink-500"
            )}
          >
            {delta > 0 ? "▲" : delta < 0 ? "▼" : "•"} {Math.abs(delta)}%
          </span>
        )}
      </div>
      <div className="flex items-end justify-between gap-2">
        <div>
          <div className="text-2xl font-bold text-ink-900 leading-none">{value}</div>
          <div className="text-sm text-ink-500 mt-1.5">{label}</div>
          {hint && <div className="text-xs text-ink-300 mt-0.5">{hint}</div>}
        </div>
        {series && series.length > 1 && <Sparkline data={series} color={t.stroke} />}
      </div>
    </div>
  );
}

export function Sparkline({ data, color }: { data: number[]; color: string }) {
  const w = 80;
  const h = 32;
  const max = Math.max(...data, 1);
  const step = w / (data.length - 1);
  const pts = data.map((v, i) => `${(i * step).toFixed(1)},${(h - (v / max) * (h - 4) - 2).toFixed(1)}`);
  const id = `sg${color.replace("#", "")}`;
  return (
    <svg width={w} height={h} className="flex-shrink-0" aria-hidden>
      <defs>
        <linearGradient id={id} x1="0" x2="0" y1="0" y2="1">
          <stop offset="0%" stopColor={color} stopOpacity="0.25" />
          <stop offset="100%" stopColor={color} stopOpacity="0" />
        </linearGradient>
      </defs>
      <polygon points={`0,${h} ${pts.join(" ")} ${w},${h}`} fill={`url(#${id})`} />
      <polyline points={pts.join(" ")} fill="none" stroke={color} strokeWidth="2" strokeLinejoin="round" strokeLinecap="round" />
    </svg>
  );
}

/* ---------- Status badge ---------- */

export function StatusBadge({ promo }: { promo: Pick<Promotion, "status" | "starts_at" | "ends_at"> }) {
  const s = effectiveStatus(promo);
  const map: Record<string, string> = {
    active: "bg-secondary-50 text-secondary-700",
    paused: "bg-amber-50 text-amber-700",
    expired: "bg-ink-100 text-ink-500",
    draft: "bg-blue-50 text-blue-600",
    scheduled: "bg-violet-50 text-violet-600",
  };
  return (
    <span className={cn("chip capitalize", map[s])}>
      <span
        className={cn(
          "w-1.5 h-1.5 rounded-full",
          s === "active" ? "bg-secondary-500 animate-pulse" : "bg-current opacity-60"
        )}
      />
      {s}
    </span>
  );
}

/* ---------- Multi-series area chart ---------- */

export interface ChartSeries {
  key: string;
  label: string;
  color: string;
  values: number[];
}

export function AreaChart({
  labels,
  series,
  height = 260,
}: {
  labels: string[];
  series: ChartSeries[];
  height?: number;
}) {
  const [hover, setHover] = useState<number | null>(null);
  const [hidden, setHidden] = useState<Record<string, boolean>>({});
  const visible = series.filter((s) => !hidden[s.key]);

  const W = 800;
  const H = height;
  const pad = { l: 36, r: 12, t: 12, b: 28 };
  const iw = W - pad.l - pad.r;
  const ih = H - pad.t - pad.b;
  const n = labels.length;

  const max = useMemo(() => {
    const m = Math.max(1, ...visible.flatMap((s) => s.values));
    const mag = Math.pow(10, Math.floor(Math.log10(m)));
    return Math.ceil(m / mag) * mag;
  }, [visible]);

  const x = (i: number) => pad.l + (n <= 1 ? iw / 2 : (i / (n - 1)) * iw);
  const y = (v: number) => pad.t + ih - (v / max) * ih;
  const ticks = [0, 0.25, 0.5, 0.75, 1].map((f) => Math.round(max * f));
  const labelEvery = Math.max(1, Math.ceil(n / 8));

  return (
    <div>
      <div className="flex flex-wrap gap-2 mb-4">
        {series.map((s) => (
          <button
            key={s.key}
            onClick={() => setHidden((h) => ({ ...h, [s.key]: !h[s.key] }))}
            className={cn(
              "chip border",
              hidden[s.key] ? "border-ink-100 text-ink-300 bg-white" : "border-transparent bg-ink-50 text-ink-700"
            )}
          >
            <span className="w-2.5 h-2.5 rounded-full" style={{ background: hidden[s.key] ? "#dcd8e8" : s.color }} />
            {s.label}
          </button>
        ))}
      </div>
      <div className="relative">
        <svg
          viewBox={`0 0 ${W} ${H}`}
          className="w-full h-auto"
          onMouseLeave={() => setHover(null)}
          onMouseMove={(e) => {
            const r = (e.currentTarget as SVGSVGElement).getBoundingClientRect();
            const px = ((e.clientX - r.left) / r.width) * W;
            const i = Math.round(((px - pad.l) / iw) * (n - 1));
            setHover(Math.max(0, Math.min(n - 1, i)));
          }}
        >
          <defs>
            {series.map((s) => (
              <linearGradient key={s.key} id={`ag-${s.key}`} x1="0" x2="0" y1="0" y2="1">
                <stop offset="0%" stopColor={s.color} stopOpacity="0.22" />
                <stop offset="100%" stopColor={s.color} stopOpacity="0" />
              </linearGradient>
            ))}
          </defs>
          {ticks.map((t) => (
            <g key={t}>
              <line x1={pad.l} x2={W - pad.r} y1={y(t)} y2={y(t)} stroke="#edeaf5" strokeDasharray="4 4" />
              <text x={pad.l - 8} y={y(t) + 4} textAnchor="end" fontSize="11" fill="#ada7c0">
                {t}
              </text>
            </g>
          ))}
          {labels.map((l, i) =>
            i % labelEvery === 0 || i === n - 1 ? (
              <text key={i} x={x(i)} y={H - 8} textAnchor="middle" fontSize="11" fill="#ada7c0">
                {l}
              </text>
            ) : null
          )}
          {visible.map((s) => {
            const pts = s.values.map((v, i) => `${x(i)},${y(v)}`).join(" ");
            return (
              <g key={s.key}>
                <polygon points={`${x(0)},${y(0)} ${pts} ${x(n - 1)},${y(0)}`} fill={`url(#ag-${s.key})`} />
                <polyline points={pts} fill="none" stroke={s.color} strokeWidth="2.5" strokeLinejoin="round" strokeLinecap="round" />
              </g>
            );
          })}
          {hover !== null && (
            <g>
              <line x1={x(hover)} x2={x(hover)} y1={pad.t} y2={pad.t + ih} stroke="#ada7c0" strokeDasharray="3 3" />
              {visible.map((s) => (
                <circle key={s.key} cx={x(hover)} cy={y(s.values[hover] ?? 0)} r="4.5" fill="#fff" stroke={s.color} strokeWidth="2.5" />
              ))}
            </g>
          )}
        </svg>
        {hover !== null && (
          <div
            className="absolute top-2 pointer-events-none bg-ink-900 text-white text-xs rounded-xl px-3 py-2 shadow-lift min-w-[140px]"
            style={{
              left: `${(x(hover) / W) * 100}%`,
              transform: hover > n / 2 ? "translateX(calc(-100% - 12px))" : "translateX(12px)",
            }}
          >
            <div className="font-semibold mb-1">{labels[hover]}</div>
            {visible.map((s) => (
              <div key={s.key} className="flex items-center justify-between gap-4">
                <span className="flex items-center gap-1.5 text-white/70">
                  <span className="w-2 h-2 rounded-full" style={{ background: s.color }} />
                  {s.label}
                </span>
                <span className="font-semibold">{s.values[hover] ?? 0}</span>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}

/* ---------- Segmented control ---------- */

export function Segmented<T extends string | number>({
  value,
  onChange,
  options,
}: {
  value: T;
  onChange: (v: T) => void;
  options: { value: T; label: string }[];
}) {
  return (
    <div className="inline-flex bg-white border border-ink-100 rounded-xl p-1 shadow-soft">
      {options.map((o) => (
        <button
          key={String(o.value)}
          onClick={() => onChange(o.value)}
          className={cn(
            "px-3 py-1.5 rounded-lg text-sm font-semibold transition-colors",
            value === o.value ? "bg-ink-900 text-white" : "text-ink-500 hover:text-ink-900"
          )}
        >
          {o.label}
        </button>
      ))}
    </div>
  );
}

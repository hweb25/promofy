"use client";

import { getLang, tr } from "@/lib/i18n";

import { useMemo, useState } from "react";
import type { LucideIcon } from "lucide-react";
import { cn, effectiveStatus } from "@/lib/utils";
import type { Promotion } from "@/types";

/* ---------- Brand ---------- */

/** Full logo: symbol + "Promofy". Blue symbol on light backgrounds, white symbol on dark ones.
 *  `mono` draws it in black only (white only with `dark`): the landing page uses that. */
export function BrandLogo({ dark = false, mono = false, size = "md", className }: { dark?: boolean; mono?: boolean; size?: "sm" | "md" | "lg"; className?: string }) {
  const sym = { sm: "w-7 h-7", md: "w-9 h-9", lg: "w-11 h-11" }[size];
  const txt = { sm: "text-xl", md: "text-2xl", lg: "text-[28px]" }[size];
  return (
    <span className={cn("inline-flex items-center gap-2 font-bold tracking-[-0.035em] leading-none", txt, className)}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={dark ? "/brand/promofy-symbol-white.png" : "/brand/promofy-symbol-blue.png"}
        srcSet={dark ? "/brand/promofy-symbol-white-64.png 64w, /brand/promofy-symbol-white.png 160w" : "/brand/promofy-symbol-blue-64.png 64w, /brand/promofy-symbol-blue.png 160w"}
        sizes={{ sm: "28px", md: "36px", lg: "44px" }[size]}
        width={160}
        height={160}
        alt=""
        className={cn(sym, "object-contain shrink-0", mono && !dark && "brightness-0")}
      />
      <span>
        <span className={mono ? (dark ? "text-white" : "text-black") : dark ? "text-primary-400" : "text-primary-600"}>Promo</span>
        <span className={mono ? (dark ? "text-white" : "text-black") : dark ? "text-white" : "text-ink-900"}>fy</span>
      </span>
    </span>
  );
}

export function LogoMark({ className }: { className?: string }) {
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img
      src="/brand/promofy-icon.png"
      alt="Promofy"
      className={cn("rounded-2xl object-cover shrink-0", className ?? "w-10 h-10")}
    />
  );
}

/* ---------- Loading ---------- */

export function Spinner({ className }: { className?: string }) {
  return (
    <div
      className={cn(
        "animate-spin w-8 h-8 border-[3px] border-ink-900 border-t-transparent rounded-full",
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
    <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4 mb-7 animate-fade-up">
      <div>
        <h1 className="page-title">{title}</h1>
        {subtitle && <p className="text-ink-400 mt-1.5 text-sm max-w-xl">{subtitle}</p>}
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
      <div className="w-16 h-16 rounded-full bg-tint-peach flex items-center justify-center mb-4">
        <Icon className="w-7 h-7 text-ink-900" />
      </div>
      <p className="font-semibold text-ink-900">{typeof title === "string" ? tr(title) : title}</p>
      {text && <p className="text-sm text-ink-500 mt-1 max-w-sm">{typeof text === "string" ? tr(text) : text}</p>}
      {action && <div className="mt-5">{action}</div>}
    </div>
  );
}

/* ---------- Stat card with optional sparkline + delta ---------- */

// One colour family: pastel steps of Promofy blue + white, black ink on top.
const tones = {
  primary: { card: "bg-tint-peach" },
  green: { card: "bg-tint-sand" },
  blue: { card: "bg-tint-blush" },
  amber: { card: "bg-tint-coral" },
  violet: { card: "bg-white" },
} as const;
export type Tone = keyof typeof tones;
export const toneCard = (t: Tone) => tones[t].card;

/* ---------- Icon badge for card corners (clean, no decorative shapes) ---------- */

export function CardIcon({
  icon: Icon,
  className,
  light,
}: {
  icon: LucideIcon;
  className?: string;
  light?: boolean;
}) {
  return (
    <span
      className={cn(
        "absolute right-5 top-5 w-11 h-11 rounded-2xl flex items-center justify-center",
        light ? "bg-white text-ink-900" : "bg-ink-900 text-white",
        className
      )}
      aria-hidden
    >
      <Icon className="w-[20px] h-[20px]" strokeWidth={1.9} />
    </span>
  );
}

/* ---------- Black bar chart (Intelly "Patients" card) ---------- */

export function MiniBars({
  data,
  labels,
  height = 110,
  highlight,
}: {
  data: number[];
  labels?: string[];
  height?: number;
  highlight?: number;
}) {
  const max = Math.max(1, ...data);
  const hi = highlight ?? data.length - 1;
  return (
    <div>
      <div className="flex items-end gap-[5px]" style={{ height }}>
        {data.map((v, i) => (
          <div key={i} className="flex-1 flex flex-col justify-end h-full group relative">
            <div
              className={cn("w-full rounded-full transition-all", i === hi ? "bg-ink-900" : "bg-ink-900/80")}
              style={{ height: `${Math.max(4, (v / max) * 100)}%`, minHeight: 4 }}
            />
            <span className="absolute -top-6 left-1/2 -translate-x-1/2 text-[10px] font-bold bg-ink-900 text-white rounded-full px-1.5 opacity-0 group-hover:opacity-100 transition-opacity">
              {v}
            </span>
          </div>
        ))}
      </div>
      {labels && (
        <div className="flex gap-[5px] mt-1.5">
          {labels.map((l, i) => (
            <div key={i} className="flex-1 text-center text-[9px] text-ink-900/50 truncate">
              {i % Math.ceil(labels.length / 7) === 0 ? l : ""}
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

/* ---------- Thin black line chart (Intelly "Visits summary" card) ---------- */

export function MiniLine({ data, height = 90 }: { data: number[]; height?: number }) {
  const w = 300;
  const h = height;
  const max = Math.max(1, ...data);
  const n = data.length;
  const pts = data.map((v, i) => [n <= 1 ? w / 2 : (i / (n - 1)) * w, h - 8 - (v / max) * (h - 20)] as const);
  // smooth path
  const d = pts.reduce((acc, [x, y], i) => {
    if (i === 0) return `M${x},${y}`;
    const [px, py] = pts[i - 1];
    const cx = (px + x) / 2;
    return `${acc} C${cx},${py} ${cx},${y} ${x},${y}`;
  }, "");
  const last = pts[pts.length - 1];
  return (
    <svg viewBox={`0 0 ${w} ${h}`} className="w-full" style={{ height }} preserveAspectRatio="none" aria-hidden>
      <path d={d} fill="none" stroke="#111215" strokeWidth="2" strokeLinecap="round" vectorEffect="non-scaling-stroke" />
      {last && <circle cx={last[0]} cy={last[1]} r="4" fill="#111215" />}
    </svg>
  );
}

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
    <div className={cn("card-tint p-5 flex flex-col gap-4 animate-fade-up min-h-[150px]", t.card)}>
      <CardIcon icon={Icon} />
      <div className="relative pr-14">
        <span className="card-title">{tr(label)}</span>
      </div>
      <div className="relative flex items-end justify-between gap-2 mt-auto">
        <div>
          <div className="big-num text-ink-900">{value}</div>
          <div className="flex items-center gap-2 mt-2">
            {delta !== undefined && delta !== null && (
              <span className="chip bg-ink-900 text-white !py-0.5">
                {delta > 0 ? "↑" : delta < 0 ? "↓" : "•"} {Math.abs(delta)}%
              </span>
            )}
            {hint && <span className="text-xs text-ink-900/60">{tr(hint)}</span>}
          </div>
        </div>
        {series && series.length > 1 && <Sparkline data={series} color="#111215" />}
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
    active: "bg-ink-900 text-white",
    paused: "bg-tint-peach text-ink-900",
    expired: "bg-ink-100 text-ink-400",
    draft: "bg-white text-ink-700 border border-ink-200",
    scheduled: "bg-tint-blush text-primary-700",
  };
  return (
    <span className={cn("chip capitalize", map[s])}>
      <span
        className={cn(
          "w-1.5 h-1.5 rounded-full",
          s === "active" ? "bg-primary-400 animate-pulse" : "bg-current opacity-60"
        )}
      />
      {getLang() === "es" ? BADGE_ES[s] ?? s : s}
    </span>
  );
}

const BADGE_ES: Record<string, string> = {
  active: "activa",
  paused: "pausada",
  expired: "expirada",
  draft: "borrador",
  scheduled: "programada",
};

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
            {tr(s.label)}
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
                  {tr(s.label)}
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
    <div className="inline-flex gap-1.5">
      {options.map((o) => (
        <button
          key={String(o.value)}
          type="button"
          onClick={() => onChange(o.value)}
          className={value === o.value ? "pill-tab-active" : "pill-tab bg-white"}
        >
          {tr(o.label)}
        </button>
      ))}
    </div>
  );
}

/** A customer's photo from their login, or their initials when there is none. */
export function CustomerAvatar({ name, url, size = 40, className }: { name?: string | null; url?: string | null; size?: number; className?: string }) {
  const [failed, setFailed] = useState(false);
  const initials =
    (name || "")
      .split(/\s+/)
      .filter(Boolean)
      .slice(0, 2)
      .map((w) => w[0]?.toUpperCase())
      .join("") || "?";
  return (
    <span
      className={cn("relative inline-flex items-center justify-center rounded-full bg-ink-900 text-white font-semibold overflow-hidden flex-shrink-0", className)}
      style={{ width: size, height: size, fontSize: Math.round(size * 0.36) }}
      aria-hidden
    >
      {url && !failed ? (
        // eslint-disable-next-line @next/next/no-img-element
        <img src={url} alt="" referrerPolicy="no-referrer" onError={() => setFailed(true)} className="absolute inset-0 w-full h-full object-cover" />
      ) : (
        initials
      )}
    </span>
  );
}

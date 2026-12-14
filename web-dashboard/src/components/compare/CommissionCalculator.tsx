"use client";

import { useId, useState } from "react";
import type { CompareLang } from "@/lib/compare";

const IVA = 0.16;

const TEXT = {
  ticket: { es: "Ticket promedio", en: "Average order" },
  orders: { es: "Pedidos al mes por la app", en: "Orders a month through the app" },
  rate: { es: "Comisión de la app", en: "App fee" },
  month: { es: "Se lleva la app cada mes", en: "The app takes every month" },
  year: { es: "Al año", en: "A year" },
  detail: { es: "comisión + IVA sobre la comisión", en: "fee + VAT on the fee" },
  orderEq: {
    es: (n: string) => `Es como regalarle ${n} pedidos cada mes.`,
    en: (n: string) => `Like giving away ${n} orders every month.`,
  },
  gain: { es: "Tu ganancia con Promofy", en: "What you keep with Promofy" },
  perMonth: { es: "al mes", en: "a month" },
  perYear: { es: "más al año en tu bolsillo", en: "more a year in your pocket" },
  perOrder: { es: (t: string) => `De cada pedido de ${t} te queda:`, en: (t: string) => `From each ${t} order you keep:` },
  withApp: { es: "Con la app de delivery", en: "With the delivery app" },
  withPromofy: { es: "Con Promofy", en: "With Promofy" },
  promofyNote: {
    es: "0 % de comisión por venta. El plan Local es gratis y la promoción la decides tú.",
    en: "0% fee per sale. The Local plan is free and you choose the deal.",
  },
  note: {
    es: "Cálculo aproximado en pesos mexicanos. No incluye retenciones fiscales ni comisiones de pago.",
    en: "Rough estimate in Mexican pesos. Excludes tax withholdings and payment fees.",
  },
};

export function CommissionCalculator({ lang }: { lang: CompareLang }) {
  const [ticket, setTicket] = useState(250);
  const [orders, setOrders] = useState(300);
  const [rate, setRate] = useState(30);
  const id = useId();

  const money = new Intl.NumberFormat(lang === "es" ? "es-MX" : "en-US", { style: "currency", currency: "MXN", maximumFractionDigits: 0 });
  const fee = ticket * orders * (rate / 100);
  const month = fee * (1 + IVA);
  const keptApp = ticket - ticket * (rate / 100) * (1 + IVA);
  const giftOrders = Math.round(month / ticket);

  return (
    <div className="grid gap-6 rounded-3xl border border-black/[0.08] bg-neutral-50 p-6 md:grid-cols-[1.1fr_1fr] md:p-10">
      <div className="flex flex-col gap-7">
        <Slider id={`${id}-t`} label={TEXT.ticket[lang]} value={ticket} display={money.format(ticket)} min={50} max={1000} step={10} onChange={setTicket} />
        <Slider id={`${id}-o`} label={TEXT.orders[lang]} value={orders} display={String(orders)} min={10} max={2000} step={10} onChange={setOrders} />
        <Slider id={`${id}-r`} label={TEXT.rate[lang]} value={rate} display={lang === "es" ? `${rate} %` : `${rate}%`} min={15} max={35} step={1} onChange={setRate} />
        <p className="text-xs leading-relaxed text-neutral-500">{TEXT.note[lang]}</p>
      </div>

      <div className="flex flex-col gap-4" aria-live="polite">
        <div className="rounded-2xl bg-white p-6 shadow-[0_1px_2px_rgba(0,0,0,0.04)] ring-1 ring-black/[0.06]">
          <div className="text-sm font-medium text-neutral-600">{TEXT.month[lang]}</div>
          <div className="mt-2 text-4xl font-semibold tracking-[-0.03em] text-black md:text-5xl">{money.format(month)}</div>
          <div className="mt-1 text-xs text-neutral-500">{TEXT.detail[lang]}</div>
          <div className="mt-4 border-t border-black/[0.06] pt-4 text-sm text-neutral-700">
            {TEXT.year[lang]}: <strong className="font-semibold text-black">{money.format(month * 12)}</strong>
            <span className="mt-1 block text-neutral-500">{TEXT.orderEq[lang](giftOrders.toLocaleString(lang === "es" ? "es-MX" : "en-US"))}</span>
          </div>
        </div>
        <div className="rounded-2xl bg-black p-6 text-white">
          <div className="text-sm font-medium text-white/70">{TEXT.gain[lang]}</div>
          <div className="mt-2 flex flex-wrap items-baseline gap-x-2">
            <span className="text-4xl font-semibold tracking-[-0.03em] tabular-nums md:text-5xl">+{money.format(month)}</span>
            <span className="text-sm text-white/60">{TEXT.perMonth[lang]}</span>
          </div>
          <div className="mt-1 text-sm text-white/75">
            <strong className="font-semibold text-white">+{money.format(month * 12)}</strong> {TEXT.perYear[lang]}
          </div>

          <div className="mt-5 border-t border-white/10 pt-5">
            <div className="text-sm text-white/70">{TEXT.perOrder[lang](money.format(ticket))}</div>
            <Bar label={TEXT.withApp[lang]} value={money.format(keptApp)} pct={(keptApp / ticket) * 100} muted />
            <Bar label={TEXT.withPromofy[lang]} value={money.format(ticket)} pct={100} />
          </div>
          <p className="mt-5 text-xs leading-relaxed text-white/60">{TEXT.promofyNote[lang]}</p>
        </div>
      </div>
    </div>
  );
}

function Bar({ label, value, pct, muted }: { label: string; value: string; pct: number; muted?: boolean }) {
  return (
    <div className="mt-3">
      <div className="flex items-baseline justify-between gap-3 text-sm">
        <span className={muted ? "text-white/60" : "text-white"}>{label}</span>
        <span className={`font-semibold tabular-nums ${muted ? "text-white/60" : "text-white"}`}>{value}</span>
      </div>
      <div className="mt-1.5 h-2 overflow-hidden rounded-full bg-white/10">
        <div
          className={`h-full rounded-full transition-[width] duration-300 ${muted ? "bg-white/35" : "bg-white"}`}
          style={{ width: `${Math.max(0, Math.min(100, pct))}%` }}
        />
      </div>
    </div>
  );
}

function Slider({
  id,
  label,
  value,
  display,
  min,
  max,
  step,
  onChange,
}: {
  id: string;
  label: string;
  value: number;
  display: string;
  min: number;
  max: number;
  step: number;
  onChange: (v: number) => void;
}) {
  return (
    <div>
      <div className="flex items-baseline justify-between gap-4">
        <label htmlFor={id} className="text-sm font-medium text-neutral-700">
          {label}
        </label>
        <output htmlFor={id} className="text-lg font-semibold tabular-nums text-black">
          {display}
        </output>
      </div>
      <input
        id={id}
        type="range"
        min={min}
        max={max}
        step={step}
        value={value}
        onChange={(e) => onChange(Number(e.target.value))}
        className="mt-3 h-2 w-full cursor-pointer appearance-none rounded-full bg-neutral-200 accent-black"
      />
    </div>
  );
}

"use client";

import { fmt, fromNow, tr } from "@/lib/i18n";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import Link from "next/link";
import toast from "react-hot-toast";
import {
  Bike, CalendarClock, Check, ChevronDown, Clock, CreditCard, Loader2, MapPin, MessageCircle, Package, Pause, Phone, Play,
  Settings2, ShoppingBag, Store, Tag, X,
} from "lucide-react";
import { supabase } from "@/lib/supabase";
import { useBusiness } from "@/lib/business";
import { cn } from "@/lib/utils";
import { EmptyState, PageHeader, PageSkeleton } from "@/components/ui";
import {
  OPEN_ORDER, ORDER_STATUS, PAYMENT, chime, fetchOrders, hasOrdering, mapsLink, modeLabel, money, setOrderStatus, telLink, whatsappLink,
} from "@/lib/orders";
import type { Order, OrderStatus } from "@/types";

const REJECT_REASONS = ["Out of stock", "Too busy right now", "We're closing", "Outside our delivery area"];
const MINUTES = [10, 15, 20, 30, 45, 60];

export default function OrdersPage() {
  const { business, loading: bizLoading, refresh } = useBusiness();
  const [orders, setOrders] = useState<Order[]>([]);
  const [loading, setLoading] = useState(true);
  const [missing, setMissing] = useState(false);
  const [, setTick] = useState(0);
  const [pausing, setPausing] = useState(false);
  const known = useRef<Set<string>>(new Set());

  const startOfDay = useMemo(() => {
    const d = new Date();
    d.setHours(0, 0, 0, 0);
    return d;
  }, []);

  const load = useCallback(async () => {
    if (!business) return;
    const { orders, missing } = await fetchOrders(business.id, startOfDay);
    setMissing(missing);
    setOrders(orders);
    orders.forEach((o) => known.current.add(o.id));
    setLoading(false);
  }, [business, startOfDay]);

  useEffect(() => {
    load();
  }, [load]);

  // Live: new orders ring and pop up; changes update the cards.
  useEffect(() => {
    if (!business) return;
    const channel = supabase
      .channel(`orders-${business.id}`)
      .on(
        "postgres_changes",
        { event: "*", schema: "public", table: "orders", filter: `business_id=eq.${business.id}` },
        (payload) => {
          const row = payload.new as Order;
          if (!row?.id) return;
          setOrders((list) => {
            const i = list.findIndex((o) => o.id === row.id);
            if (i >= 0) {
              const next = list.slice();
              next[i] = row;
              return next;
            }
            return [row, ...list];
          });
          if (payload.eventType === "INSERT" && !known.current.has(row.id)) {
            known.current.add(row.id);
            chime();
            toast.success(tr("New order #{n} · {who}", { n: row.number, who: row.customer_name }), { duration: 6000 });
          }
          if (payload.eventType === "UPDATE" && row.status === "cancelled" && row.status_note === "Cancelado por el cliente") {
            toast(tr("Order #{n} was cancelled by the customer", { n: row.number }), { icon: "↩️" });
          }
        }
      )
      .subscribe();
    const every = setInterval(load, 60_000);
    const clock = setInterval(() => setTick((t) => t + 1), 30_000);
    return () => {
      supabase.removeChannel(channel);
      clearInterval(every);
      clearInterval(clock);
    };
  }, [business, load]);

  const pending = orders.filter((o) => o.status === "pending");
  const preparing = orders.filter((o) => o.status === "accepted");
  const ready = orders.filter((o) => o.status === "ready" || o.status === "on_the_way");
  const closed = orders.filter((o) => !OPEN_ORDER.includes(o.status) && new Date(o.created_at) >= startOfDay);
  const sales = closed.filter((o) => o.status === "completed").reduce((s, o) => s + Number(o.total), 0);

  // "(2) Pedidos" in the browser tab while orders wait.
  useEffect(() => {
    const base = tr("Orders") + " · Promofy";
    document.title = pending.length ? `(${pending.length}) ${base}` : base;
    return () => {
      document.title = "Promofy";
    };
  }, [pending.length]);

  async function togglePause() {
    if (!business) return;
    setPausing(true);
    const { error } = await supabase.from("businesses").update({ orders_paused: !business.orders_paused }).eq("id", business.id);
    setPausing(false);
    if (error) return toast.error(tr("Couldn't save. Try again."));
    toast.success(tr(business.orders_paused ? "You're receiving orders again" : "Orders paused. Customers can't order until you turn them back on."));
    refresh();
  }

  async function move(o: Order, status: OrderStatus, note?: string, minutes?: number) {
    const r = await setOrderStatus(o.id, status, note, minutes);
    if (!r.success) {
      toast.error(r.error ? tr(r.error) : tr("Couldn't save. Try again."));
      load();
      return false;
    }
    setOrders((list) => list.map((x) => (x.id === o.id ? { ...x, status } : x)));
    load();
    return true;
  }

  if (bizLoading || (loading && business && !missing && hasOrdering(business))) return <PageSkeleton />;
  if (!business) {
    return <EmptyState icon={ShoppingBag} title={tr("Set up your business first")} text={tr("You need a business profile before you can take orders.")} />;
  }
  if (!hasOrdering(business) || missing) {
    return (
      <div>
        <PageHeader title={tr("Orders")} />
        <div className="card p-6 text-sm text-ink-700">
          {tr("Orders need the latest database update (020). Run supabase/apply_pending.sql in Supabase, then reload this page.")}
        </div>
      </div>
    );
  }

  const takesOrders = business.offers_pickup || business.offers_delivery;

  return (
    <div>
      <PageHeader
        title={tr("Orders")}
        subtitle={tr("Pickup and delivery orders from the app, live. Customers pay you when they pick up or receive their order: no commission.")}
        actions={
          <>
            {takesOrders && (
              <button onClick={togglePause} disabled={pausing} className={business.orders_paused ? "btn-primary" : "btn-secondary"}>
                {pausing ? <Loader2 className="w-4 h-4 animate-spin" /> : business.orders_paused ? <Play className="w-4 h-4" /> : <Pause className="w-4 h-4" />}
                {tr(business.orders_paused ? "Resume orders" : "Pause orders")}
              </button>
            )}
            <Link href="/dashboard/ordering" className="btn-secondary">
              <Settings2 className="w-4 h-4" /> {tr("Settings")}
            </Link>
          </>
        }
      />

      {!takesOrders ? (
        <div className="card">
          <EmptyState
            icon={ShoppingBag}
            title={tr("Take orders from the app")}
            text={tr("Turn on pickup or delivery and customers can order from your menu. You deliver with your own staff; Promofy charges no commission.")}
            action={
              <Link href="/dashboard/ordering" className="btn-primary">
                {tr("Turn on pickup or delivery")}
              </Link>
            }
          />
        </div>
      ) : (
        <>
          {business.orders_paused && (
            <div className="card p-4 mb-5 flex items-center gap-3 text-sm bg-tint-coral">
              <Pause className="w-4 h-4 shrink-0" />
              {tr("Orders are paused. Customers see that you're not taking orders right now.")}
            </div>
          )}

          <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 mb-6">
            <Stat label={tr("New")} value={pending.length} strong={pending.length > 0} />
            <Stat label={tr("Preparing")} value={preparing.length} />
            <Stat label={tr("Ready / on the way")} value={ready.length} />
            <Stat label={tr("Sales today")} value={money(sales, orders[0]?.currency)} />
          </div>

          <div className="grid grid-cols-1 xl:grid-cols-3 gap-5 items-start">
            <Column title={tr("New")} count={pending.length} empty={tr("New orders show up here with a sound.")}>
              {pending.map((o) => (
                <OrderCard key={o.id} order={o} defaultMinutes={o.mode === "delivery" ? business.delivery_minutes ?? 45 : business.pickup_minutes ?? 20} onMove={move} />
              ))}
            </Column>
            <Column title={tr("Preparing")} count={preparing.length} empty={tr("Accepted orders you're preparing.")}>
              {preparing.map((o) => (
                <OrderCard key={o.id} order={o} onMove={move} />
              ))}
            </Column>
            <Column title={tr("Ready / on the way")} count={ready.length} empty={tr("Orders waiting for pickup or out for delivery.")}>
              {ready.map((o) => (
                <OrderCard key={o.id} order={o} onMove={move} />
              ))}
            </Column>
          </div>

          {closed.length > 0 && (
            <section className="mt-8">
              <h2 className="card-title mb-3">{tr("Earlier today")}</h2>
              <div className="card divide-y divide-ink-100">
                {closed.map((o) => (
                  <div key={o.id} className="flex items-center gap-3 px-5 py-3 text-sm">
                    <span className="font-bold tabular-nums w-12">#{o.number}</span>
                    <span className="flex-1 min-w-0 truncate text-ink-700">
                      {o.customer_name} · {modeLabel(o.mode)} · {o.item_count} {tr(o.item_count === 1 ? "item" : "items")}
                    </span>
                    <span className="text-ink-400 hidden sm:inline">{fmt(new Date(o.created_at), "HH:mm")}</span>
                    <StatusChip status={o.status} />
                    <span className="font-semibold tabular-nums w-20 text-right">{money(o.total, o.currency)}</span>
                  </div>
                ))}
              </div>
            </section>
          )}
        </>
      )}
    </div>
  );
}

function Stat({ label, value, strong }: { label: string; value: React.ReactNode; strong?: boolean }) {
  return (
    <div className={cn("rounded-3xl p-5", strong ? "bg-ink-900 text-white" : "bg-white border border-ink-100")}>
      <div className={cn("text-xs font-semibold", strong ? "text-white/60" : "text-ink-400")}>{label}</div>
      <div className="text-3xl font-bold tracking-tight mt-1 tabular-nums">{value}</div>
    </div>
  );
}

function Column({ title, count, empty, children }: { title: string; count: number; empty: string; children: React.ReactNode }) {
  return (
    <section className="rounded-[28px] bg-ink-50 p-3">
      <div className="flex items-center justify-between px-2 pt-1 pb-3">
        <h2 className="text-sm font-bold text-ink-900">{title}</h2>
        <span className="min-w-6 h-6 px-2 rounded-full bg-white text-xs font-bold flex items-center justify-center">{count}</span>
      </div>
      <div className="space-y-3">
        {count === 0 ? <p className="text-sm text-ink-400 px-2 pb-3">{empty}</p> : children}
      </div>
    </section>
  );
}

function StatusChip({ status }: { status: OrderStatus }) {
  const tone =
    status === "completed"
      ? "bg-emerald-50 text-emerald-700"
      : status === "rejected" || status === "cancelled"
      ? "bg-red-50 text-red-600"
      : status === "pending"
      ? "bg-ink-900 text-white"
      : "bg-tint-peach text-ink-900";
  return <span className={cn("chip text-[11px]", tone)}>{tr(ORDER_STATUS[status])}</span>;
}

function OrderCard({
  order: o,
  defaultMinutes,
  onMove,
}: {
  order: Order;
  defaultMinutes?: number;
  onMove: (o: Order, s: OrderStatus, note?: string, minutes?: number) => Promise<boolean>;
}) {
  const [busy, setBusy] = useState<OrderStatus | null>(null);
  const [minutes, setMinutes] = useState(defaultMinutes ?? 20);
  const [rejecting, setRejecting] = useState<"rejected" | "cancelled" | null>(null);
  const [reason, setReason] = useState(REJECT_REASONS[0]);
  const [open, setOpen] = useState(true);
  const delivery = o.mode === "delivery";
  const change = o.pay_with != null ? Number(o.pay_with) - Number(o.total) : null;

  async function go(s: OrderStatus, note?: string, mins?: number) {
    setBusy(s);
    await onMove(o, s, note, mins);
    setBusy(null);
    setRejecting(null);
  }

  return (
    <article className={cn("bg-white rounded-3xl border p-4 shadow-soft animate-fade-up", o.status === "pending" ? "border-ink-900" : "border-ink-100")}>
      <header className="flex items-start gap-3">
        <div className={cn("w-10 h-10 rounded-2xl flex items-center justify-center shrink-0", delivery ? "bg-ink-900 text-white" : "bg-tint-peach text-ink-900")}>
          {delivery ? <Bike className="w-5 h-5" /> : <Store className="w-5 h-5" />}
        </div>
        <div className="flex-1 min-w-0">
          <div className="flex items-center gap-2">
            <span className="text-lg font-bold tabular-nums">#{o.number}</span>
            <span className="text-xs font-semibold text-ink-500">{modeLabel(o.mode)}</span>
          </div>
          <div className="text-xs text-ink-400">{fromNow(new Date(o.created_at))}</div>
        </div>
        <button onClick={() => setOpen((v) => !v)} className="btn-ghost !p-1.5" aria-label={tr(open ? "Hide details" : "Show details")}>
          <ChevronDown className={cn("w-4 h-4 transition-transform", !open && "-rotate-90")} />
        </button>
      </header>

      {(o.scheduled_for || (o.eta && o.status !== "pending")) && (
        <div className="mt-3 flex items-center gap-2 text-xs font-semibold rounded-2xl bg-ink-50 px-3 py-2">
          {o.scheduled_for ? <CalendarClock className="w-4 h-4" /> : <Clock className="w-4 h-4" />}
          {o.scheduled_for
            ? tr("Scheduled for {t}", { t: fmt(new Date(o.scheduled_for), "EEE, MMM d") + " · " + fmt(new Date(o.scheduled_for), "HH:mm") })
            : tr(delivery ? "Deliver by {t}" : "Ready by {t}", { t: fmt(new Date(o.eta!), "HH:mm") })}
        </div>
      )}

      <div className="mt-3">
        <div className="font-semibold text-ink-900">{o.customer_name}</div>
        {o.customer_phone && (
          <div className="flex items-center gap-3 mt-1 text-sm">
            <a href={telLink(o.customer_phone)} className="inline-flex items-center gap-1 text-ink-700 hover:text-ink-900">
              <Phone className="w-3.5 h-3.5" /> {o.customer_phone}
            </a>
            <a
              href={whatsappLink(o.customer_phone, tr("Hi {name}, about your Promofy order #{n}: ", { name: o.customer_name.split(" ")[0], n: o.number }))}
              target="_blank"
              rel="noreferrer"
              className="inline-flex items-center gap-1 text-ink-500 hover:text-ink-900 text-xs font-semibold"
            >
              <MessageCircle className="w-3.5 h-3.5" /> WhatsApp
            </a>
          </div>
        )}
      </div>

      {open && (
        <>
          {delivery && o.delivery_address && (
            <a href={mapsLink(o.delivery_address)} target="_blank" rel="noreferrer" className="mt-3 flex gap-2 rounded-2xl bg-ink-50 p-3 text-sm hover:bg-ink-100">
              <MapPin className="w-4 h-4 mt-0.5 shrink-0" />
              <span className="min-w-0">
                <span className="block font-semibold text-ink-900">{o.delivery_address}</span>
                {o.delivery_reference && <span className="block text-ink-500">{o.delivery_reference}</span>}
                {o.delivery_distance_m != null && (
                  <span className="block text-xs text-ink-400 mt-0.5">
                    {o.delivery_distance_m >= 1000 ? `${(o.delivery_distance_m / 1000).toFixed(1)} km` : `${o.delivery_distance_m} m`} · {tr("Open in Maps")}
                  </span>
                )}
              </span>
            </a>
          )}

          <ul className="mt-3 space-y-1.5 text-sm">
            {o.items.map((l) => (
              <li key={l.id} className="flex gap-2">
                <span className="font-bold tabular-nums w-7">{l.qty}×</span>
                <span className="flex-1 min-w-0">{l.name}</span>
                <span className="tabular-nums text-ink-500">{money(l.total, o.currency)}</span>
              </li>
            ))}
          </ul>

          {o.notes && <p className="mt-3 rounded-2xl bg-tint-sand px-3 py-2 text-sm text-ink-800">“{o.notes}”</p>}

          <div className="mt-3 border-t border-ink-100 pt-3 space-y-1 text-sm">
            {(Number(o.discount) > 0 || Number(o.delivery_fee) > 0 || o.promotion_title) && (
              <Row label={tr("Subtotal")} value={money(o.subtotal, o.currency)} />
            )}
            {o.promotion_title && (
              <div className="flex items-start gap-2 text-ink-700">
                <Tag className="w-3.5 h-3.5 mt-1 shrink-0" />
                <span className="flex-1 min-w-0">
                  {o.promotion_title}
                  {o.promotion_manual && <span className="block text-xs text-ink-500">{tr("Apply this deal when you charge")}</span>}
                </span>
                {Number(o.discount) > 0 && <span className="tabular-nums">−{money(o.discount, o.currency)}</span>}
              </div>
            )}
            {delivery && <Row label={tr("Delivery fee")} value={Number(o.delivery_fee) > 0 ? money(o.delivery_fee, o.currency) : tr("Free")} />}
            <Row label={tr("Total to charge")} value={money(o.total, o.currency)} bold />
            <div className="flex items-center gap-2 text-xs text-ink-500 pt-1">
              <CreditCard className="w-3.5 h-3.5" />
              {tr(PAYMENT[o.payment_method])}
              {o.pay_with != null && change != null && (
                <span>
                  · {tr("pays with {a}, change {c}", { a: money(o.pay_with, o.currency), c: money(change, o.currency) })}
                </span>
              )}
            </div>
          </div>
        </>
      )}

      {rejecting ? (
        <div className="mt-4 space-y-2">
          <select value={reason} onChange={(e) => setReason(e.target.value)} className="input !py-2 text-sm">
            {REJECT_REASONS.map((r) => (
              <option key={r} value={r}>
                {tr(r)}
              </option>
            ))}
          </select>
          <div className="flex gap-2">
            <button onClick={() => setRejecting(null)} className="btn-secondary flex-1 justify-center">
              {tr("Back")}
            </button>
            <button onClick={() => go(rejecting, tr(reason))} disabled={!!busy} className="btn-primary flex-1 justify-center !bg-red-600">
              {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <X className="w-4 h-4" />}
              {tr(rejecting === "rejected" ? "Reject order" : "Cancel order")}
            </button>
          </div>
        </div>
      ) : (
        <div className="mt-4 space-y-2">
          {o.status === "pending" && (
            <>
              {!o.scheduled_for && (
                <div className="flex flex-wrap gap-1.5" role="group" aria-label={tr("Ready in")}>
                  {MINUTES.map((m) => (
                    <button
                      key={m}
                      type="button"
                      onClick={() => setMinutes(m)}
                      className={cn(
                        "h-8 px-3 rounded-full text-xs font-semibold border",
                        minutes === m ? "bg-ink-900 text-white border-ink-900" : "bg-white border-ink-200 text-ink-600"
                      )}
                    >
                      {m} min
                    </button>
                  ))}
                </div>
              )}
              <div className="flex gap-2">
                <button onClick={() => setRejecting("rejected")} className="btn-secondary">
                  {tr("Reject")}
                </button>
                <button onClick={() => go("accepted", undefined, o.scheduled_for ? undefined : minutes)} disabled={!!busy} className="btn-primary flex-1 justify-center">
                  {busy === "accepted" ? <Loader2 className="w-4 h-4 animate-spin" /> : <Check className="w-4 h-4" />}
                  {o.scheduled_for ? tr("Accept") : tr("Accept · {m} min", { m: minutes })}
                </button>
              </div>
            </>
          )}
          {o.status === "accepted" && (
            <div className="flex gap-2">
              <button onClick={() => setRejecting("cancelled")} className="btn-secondary">
                {tr("Cancel")}
              </button>
              <button onClick={() => go(delivery ? "on_the_way" : "ready")} disabled={!!busy} className="btn-primary flex-1 justify-center">
                {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : delivery ? <Bike className="w-4 h-4" /> : <Package className="w-4 h-4" />}
                {tr(delivery ? "On the way" : "Ready for pickup")}
              </button>
            </div>
          )}
          {o.status === "ready" && (
            <div className="flex gap-2">
              <button onClick={() => setRejecting("cancelled")} className="btn-secondary">
                {tr("Cancel")}
              </button>
              <button onClick={() => go(delivery ? "on_the_way" : "completed")} disabled={!!busy} className="btn-primary flex-1 justify-center">
                {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Check className="w-4 h-4" />}
                {tr(delivery ? "On the way" : "Picked up")}
              </button>
            </div>
          )}
          {o.status === "on_the_way" && (
            <div className="flex gap-2">
              <button onClick={() => setRejecting("cancelled")} className="btn-secondary">
                {tr("Cancel")}
              </button>
              <button onClick={() => go("completed")} disabled={!!busy} className="btn-primary flex-1 justify-center">
                {busy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Check className="w-4 h-4" />}
                {tr("Delivered")}
              </button>
            </div>
          )}
        </div>
      )}
    </article>
  );
}

function Row({ label, value, bold }: { label: string; value: string; bold?: boolean }) {
  return (
    <div className={cn("flex justify-between", bold ? "font-bold text-ink-900 text-base pt-1" : "text-ink-600")}>
      <span>{label}</span>
      <span className="tabular-nums">{value}</span>
    </div>
  );
}

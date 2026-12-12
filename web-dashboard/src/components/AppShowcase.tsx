"use client";

/* eslint-disable @next/next/no-img-element */
import { useEffect, useState } from "react";
import {
  ArrowLeft, BadgeCheck, CakeSlice, CalendarDays, Check, Coffee, ChevronUp, Clock, Download, Home, LayoutGrid, Map as MapIcon,
  MapPin, Navigation, QrCode, RotateCcw, Share, Ticket, User, UtensilsCrossed,
} from "lucide-react";

type T = (es: string, en: string) => string;
const img = (id: string, w = 700) => `https://images.unsplash.com/photo-${id}?auto=format&fit=crop&q=80&w=${w}`;

/** iPhone-style frame around a screen. */
function Frame({ children, className = "" }: { children: React.ReactNode; className?: string }) {
  return (
    <div className={"relative shrink-0 w-[264px] h-[548px] rounded-[46px] bg-ink-950 p-[9px] shadow-[0_40px_80px_-30px_rgba(17,18,21,0.55)] ring-1 ring-black/5 " + className}>
      <div className="absolute top-[17px] left-1/2 -translate-x-1/2 w-[86px] h-[24px] rounded-full bg-black z-30" />
      <div className="relative w-full h-full rounded-[37px] overflow-hidden bg-white font-sans">
        <div className="absolute top-0 inset-x-0 h-11 flex items-center justify-between px-6 text-[11px] font-semibold text-ink-900 z-20">
          <span>9:41</span>
          <span className="flex gap-1 items-center">
            <span className="w-4 h-2.5 rounded-[3px] border border-ink-900/80 relative after:absolute after:inset-[1.5px] after:right-[4px] after:bg-ink-900 after:rounded-[1px]" />
          </span>
        </div>
        {children}
      </div>
    </div>
  );
}

function Round({ children }: { children: React.ReactNode }) {
  return <span className="w-8 h-8 rounded-full bg-ink-100 flex items-center justify-center text-ink-900">{children}</span>;
}

/* 1 · Swipe cards: the whole promotion is a card. */
function SwipeScreen({ t }: { t: T }) {
  const cards = [
    { photo: "1495474472287-4d71bcdd2085", icon: Coffee, tag: "2×1", biz: "Café Lago", cat: t("Cafetería · a 350 m", "Café · 350 m away"), title: t("2×1 en cafés de especialidad", "2-for-1 specialty coffee"), desc: t("Trae a alguien y el segundo café va por nuestra cuenta.", "Bring someone and the second coffee is on us."), hours: "08:00–12:00", until: t("Hasta 20 dic", "Until Dec 20") },
    { photo: "1504674900247-0877df9cc836", icon: UtensilsCrossed, tag: "-20%", biz: "Cocina Juanico", cat: t("Restaurante · a 900 m", "Restaurant · 900 m away"), title: t("20% en tu comida", "20% off your lunch"), desc: t("En cualquier plato de la carta, de lunes a viernes.", "On any dish on the menu, Monday to Friday."), hours: "13:00–16:00", until: t("Hasta 31 dic", "Until Dec 31") },
    { photo: "1578985545062-69928b1d9587", icon: CakeSlice, tag: t("Gratis", "Free"), biz: "Dulce Lago", cat: t("Pastelería · a 1,2 km", "Pastry shop · 1.2 km away"), title: t("Porción de tarta gratis", "Free slice of cake"), desc: t("Con cualquier café o bebida caliente.", "With any coffee or hot drink."), hours: "", until: t("Hasta 15 ene", "Until Jan 15") },
  ];
  const [i, setI] = useState(0);
  const [leaving, setLeaving] = useState(false);
  useEffect(() => {
    const id = setInterval(() => {
      setLeaving(true);
      setTimeout(() => {
        setI((x) => (x + 1) % cards.length);
        setLeaving(false);
      }, 520);
    }, 3200);
    return () => clearInterval(id);
  }, [cards.length]);
  const at = (k: number) => cards[(i + k) % cards.length];

  const Card = ({ c, depth }: { c: (typeof cards)[number]; depth: number }) => (
    <div
      className="absolute inset-0 rounded-[22px] bg-white border border-ink-100 overflow-hidden transition-all duration-500 ease-out"
      style={{
        transform:
          depth === 0 && leaving
            ? "translateX(-130%) rotate(-14deg)"
            : `translateY(${(leaving ? depth - 1 : depth) * 10}px) scale(${1 - (leaving ? depth - 1 : depth) * 0.05})`,
        transformOrigin: "50% 140%",
        zIndex: 10 - depth,
        boxShadow: depth === 0 ? "0 18px 30px -16px rgba(17,18,21,.45)" : "0 6px 12px -8px rgba(17,18,21,.2)",
        opacity: depth === 2 && !leaving ? 0.6 : 1,
      }}
    >
      <div className="relative h-[52%]">
        <img src={img(c.photo, 520)} alt="" className="w-full h-full object-cover" />
        <span className="absolute top-2.5 left-2.5 rounded-full bg-primary-500 text-white text-[10px] font-bold px-2 py-0.5">{c.tag}</span>
      </div>
      <div className="p-3">
        <div className="flex items-center gap-2">
          <span className="w-6 h-6 rounded-md bg-primary-50 text-primary-600 flex items-center justify-center"><c.icon className="w-3.5 h-3.5" /></span>
          <div className="leading-tight">
            <p className="text-[11px] font-semibold">{c.biz}</p>
            <p className="text-[9px] text-ink-400">{c.cat}</p>
          </div>
        </div>
        <p className="mt-2 text-[14px] font-bold leading-tight tracking-[-0.01em]">{c.title}</p>
        <p className="mt-1 text-[10px] text-ink-500 leading-snug line-clamp-2">{c.desc}</p>
        <div className="mt-2 flex flex-wrap gap-1">
          {c.hours && <span className="inline-flex items-center gap-1 rounded-full bg-ink-100 px-2 py-0.5 text-[9px] font-semibold"><Clock className="w-2.5 h-2.5" />{c.hours}</span>}
          {c.until && <span className="inline-flex items-center gap-1 rounded-full bg-ink-100 px-2 py-0.5 text-[9px] font-semibold"><CalendarDays className="w-2.5 h-2.5" />{c.until}</span>}
        </div>
        <p className="mt-2 text-[10px] font-semibold text-ink-900 inline-flex items-center gap-0.5">{t("Ver detalles y condiciones", "Details and conditions")} <ChevronUp className="w-3 h-3" /></p>
      </div>
    </div>
  );

  return (
    <Frame>
      <div className="absolute inset-0 pt-12 flex flex-col">
        <div className="px-3.5 flex items-center gap-1.5">
          <Round><ArrowLeft className="w-4 h-4" /></Round>
          <span className="ml-auto text-[11px] font-bold">{(i % cards.length) + 1} / 3</span>
          <Round><RotateCcw className="w-3.5 h-3.5" /></Round>
          <Round><Share className="w-3.5 h-3.5" /></Round>
        </div>
        <div className="relative mx-3.5 mt-3 flex-1 mb-7">
          <Card c={at(2)} depth={2} />
          <Card c={at(1)} depth={1} />
          <Card c={at(0)} depth={0} key={i} />
        </div>
        <div className="border-t border-ink-100 px-3.5 py-2.5 flex items-center gap-3">
          <div className="leading-tight">
            <p className="text-[15px] font-bold">{at(0).tag}</p>
            <p className="text-[9px] text-ink-400">{t("Cupón gratis", "Free coupon")}</p>
          </div>
          <span className="flex-1 rounded-xl bg-ink-900 text-white text-[12px] font-semibold text-center py-2.5">{t("Obtener cupón", "Get coupon")}</span>
        </div>
      </div>
    </Frame>
  );
}

/* 2 · Coupon with QR, saved for offline use. */
function CouponScreen({ t }: { t: T }) {
  const cells = Array.from({ length: 21 * 21 }, (_, k) => {
    const x = k % 21, y = Math.floor(k / 21);
    const finder = (a: number, b: number) => x >= a && x < a + 7 && y >= b && y < b + 7;
    if (finder(0, 0) || finder(14, 0) || finder(0, 14)) {
      const fx = x >= 14 ? x - 14 : x, fy = y >= 14 ? y - 14 : y;
      return fx === 0 || fx === 6 || fy === 0 || fy === 6 || (fx >= 2 && fx <= 4 && fy >= 2 && fy <= 4);
    }
    return ((x * 7 + y * 13 + x * y) % 5) < 2;
  });
  return (
    <Frame>
      <div className="absolute inset-0 pt-12 bg-primary-500">
        <div className="absolute -top-24 -right-20 w-64 h-64 rounded-full bg-white/10" />
        <div className="relative px-4 text-white">
          <p className="text-[11px] font-semibold opacity-70">{t("Tu cupón", "Your coupon")}</p>
          <p className="text-[18px] font-bold leading-tight">{t("Muéstralo en caja", "Show it at the till")}</p>
        </div>
        <div className="relative mx-3.5 mt-4 rounded-[22px] bg-white p-4">
          <div className="flex items-center gap-2">
            <img src={img("1495474472287-4d71bcdd2085", 120)} alt="" className="w-9 h-9 rounded-lg object-cover" />
            <div className="leading-tight min-w-0">
              <p className="text-[12px] font-bold truncate">{t("2×1 en cafés de especialidad", "2-for-1 specialty coffee")}</p>
              <p className="text-[10px] text-ink-400">Café Lago · Lago Chiem 44</p>
            </div>
          </div>
          <div className="mt-4 mx-auto w-[150px] h-[150px] grid grid-cols-[repeat(21,1fr)] p-2 rounded-xl border border-ink-100">
            {cells.map((on, k) => <span key={k} className={on ? "bg-ink-900" : ""} />)}
          </div>
          <p className="mt-3 text-center font-mono text-[18px] font-bold tracking-[0.25em]">PRM-7K4Q</p>
          <div className="my-3 border-t border-dashed border-ink-200" />
          <div className="flex justify-between text-[10px]">
            <span className="text-ink-400">{t("Válido hasta", "Valid until")}</span>
            <span className="font-semibold">{t("20 de diciembre", "December 20")}</span>
          </div>
          <div className="mt-1.5 flex justify-between text-[10px]">
            <span className="text-ink-400">{t("Funciona sin internet", "Works offline")}</span>
            <span className="font-semibold text-emerald-600 inline-flex items-center gap-0.5"><Check className="w-3 h-3" /> {t("Guardado", "Saved")}</span>
          </div>
        </div>
        <div className="relative mx-3.5 mt-3 grid grid-cols-2 gap-2">
          <span className="rounded-xl bg-white/15 text-white text-[11px] font-semibold py-2.5 text-center inline-flex items-center justify-center gap-1"><Download className="w-3.5 h-3.5" /> {t("Imagen", "Image")}</span>
          <span className="rounded-xl bg-white/15 text-white text-[11px] font-semibold py-2.5 text-center inline-flex items-center justify-center gap-1"><Download className="w-3.5 h-3.5" /> PDF</span>
        </div>
      </div>
    </Frame>
  );
}

/* 3 · Map of deals nearby. */
function MapScreen({ t }: { t: T }) {
  const pins = [
    { x: 30, y: 30, tag: "-20%" }, { x: 66, y: 24, tag: "2×1" }, { x: 40, y: 40, tag: "-15%" },
    { x: 22, y: 58, tag: t("Gratis", "Free") }, { x: 74, y: 60, tag: "3×2" },
  ];
  return (
    <Frame>
      <div className="absolute inset-0 bg-[#EEF1F5]">
        <svg className="absolute inset-0 w-full h-full" viewBox="0 0 100 200" preserveAspectRatio="none">
          <path d="M-5 70 C 30 60, 60 90, 105 75" stroke="#fff" strokeWidth="5" fill="none" />
          <path d="M40 -5 C 45 60, 30 120, 50 205" stroke="#fff" strokeWidth="4" fill="none" />
          <path d="M-5 140 L 105 120" stroke="#fff" strokeWidth="3" fill="none" />
          <path d="M70 -5 L 85 205" stroke="#fff" strokeWidth="2.5" fill="none" />
          <rect x="58" y="88" width="22" height="18" rx="3" fill="#DDEFE0" />
          <rect x="8" y="96" width="18" height="24" rx="3" fill="#DDEFE0" />
        </svg>
        <div className="absolute top-12 inset-x-3 flex gap-1.5 overflow-hidden">
          {[t("Todas", "All"), t("Café", "Café"), t("Postres", "Desserts"), "Spa", t("Moda", "Fashion")].map((c, k) => (
            <span key={c} className={"shrink-0 rounded-full px-2.5 py-1 text-[10px] font-semibold shadow-sm " + (k === 0 ? "bg-ink-900 text-white" : "bg-white text-ink-700")}>{c}</span>
          ))}
        </div>
        {pins.map((p) => (
          <span key={p.x} className="absolute -translate-x-1/2 -translate-y-full" style={{ left: `${p.x}%`, top: `${p.y}%` }}>
            <span className="block rounded-full bg-primary-500 text-white text-[9px] font-bold px-2 py-1 shadow-md ring-2 ring-white">{p.tag}</span>
          </span>
        ))}
        <span className="absolute left-1/2 top-[44%] -translate-x-1/2 w-4 h-4 rounded-full bg-primary-500 ring-4 ring-primary-500/25" />
        <span className="absolute right-3 bottom-[42%] w-8 h-8 rounded-full bg-white shadow flex items-center justify-center"><Navigation className="w-4 h-4 text-primary-600" /></span>
        <div className="absolute inset-x-0 bottom-0 rounded-t-[24px] bg-white p-3.5 pb-14 shadow-[0_-10px_30px_-12px_rgba(0,0,0,.2)]">
          <div className="mx-auto w-8 h-1 rounded-full bg-ink-200 mb-2.5" />
          <p className="text-[12px] font-bold">{t("12 ofertas a menos de 2 km", "12 deals within 2 km")}</p>
          <div className="mt-2 flex gap-2">
            {["1504674900247-0877df9cc836", "1578985545062-69928b1d9587"].map((ph, k) => (
              <div key={ph} className="flex-1 rounded-xl border border-ink-100 overflow-hidden">
                <img src={img(ph, 300)} alt="" className="h-14 w-full object-cover" />
                <p className="px-2 py-1.5 text-[9px] font-semibold truncate">{k ? t("Pastel gratis", "Free cake") : t("20% en tu comida", "20% off lunch")}</p>
              </div>
            ))}
          </div>
        </div>
        <div className="absolute bottom-2.5 inset-x-3 rounded-full bg-ink-900 text-white/50 flex justify-around py-2.5">
          <Home className="w-4 h-4" /><MapIcon className="w-4 h-4 text-white" /><Ticket className="w-4 h-4" /><User className="w-4 h-4" />
        </div>
      </div>
    </Frame>
  );
}

/* 4 · Business: validate a code and see who the customer is. */
function RedeemScreen({ t }: { t: T }) {
  return (
    <Frame>
      <div className="absolute inset-0 pt-12 bg-white">
        <div className="px-4">
          <p className="text-[11px] text-ink-400">Café Lago</p>
          <p className="text-[18px] font-bold leading-tight">{t("Validar código", "Validate code")}</p>
        </div>
        <div className="mx-3.5 mt-3 relative h-[170px] rounded-[22px] bg-ink-900 overflow-hidden">
          <img src={img("1501339847302-ac426a4a7cbb", 520)} alt="" className="w-full h-full object-cover opacity-50" />
          <div className="absolute inset-0 flex items-center justify-center">
            <div className="w-24 h-24 rounded-2xl border-[3px] border-white/90 relative">
              <span className="absolute inset-x-2 top-1/2 h-0.5 bg-primary-400 shadow-[0_0_12px_2px_rgba(92,143,255,.8)] animate-pulse" />
            </div>
          </div>
          <span className="absolute bottom-2.5 left-1/2 -translate-x-1/2 rounded-full bg-white/15 backdrop-blur text-white text-[10px] font-semibold px-2.5 py-1 inline-flex items-center gap-1"><QrCode className="w-3 h-3" /> {t("Escanea el QR", "Scan the QR")}</span>
        </div>
        <div className="mx-3.5 mt-3 rounded-[22px] border border-ink-100 p-3.5">
          <div className="flex items-center gap-2.5">
            <img src={img("1544005313-94ddf0286df2", 120)} alt="" className="w-11 h-11 rounded-full object-cover" />
            <div className="leading-tight">
              <p className="text-[13px] font-bold">Ana M.</p>
              <p className="text-[10px] text-ink-400">{t("Cliente desde marzo · 4 visitas", "Customer since March · 4 visits")}</p>
            </div>
            <BadgeCheck className="ml-auto w-5 h-5 text-primary-500" />
          </div>
          <div className="mt-3 rounded-xl bg-emerald-50 px-3 py-2.5 flex items-center gap-2">
            <span className="w-6 h-6 rounded-full bg-emerald-500 text-white flex items-center justify-center"><Check className="w-3.5 h-3.5" /></span>
            <div className="leading-tight">
              <p className="text-[12px] font-bold text-emerald-700">{t("Promoción aplicada", "Promotion applied")}</p>
              <p className="text-[10px] text-emerald-700/70">{t("2×1 en cafés · PRM-7K4Q", "2-for-1 coffee · PRM-7K4Q")}</p>
            </div>
          </div>
        </div>
        <div className="mx-3.5 mt-3 grid grid-cols-3 gap-2">
          {[["38", t("Hoy", "Today")], ["212", t("Semana", "Week")], ["64%", t("Canje", "Redeemed")]].map(([v, l]) => (
            <div key={l} className="rounded-xl bg-ink-50 py-2 text-center">
              <p className="text-[14px] font-bold">{v}</p>
              <p className="text-[9px] text-ink-400">{l}</p>
            </div>
          ))}
        </div>
        <div className="absolute bottom-2.5 inset-x-3 rounded-full bg-ink-900 text-white/50 flex justify-around py-2.5">
          <LayoutGrid className="w-4 h-4" /><QrCode className="w-4 h-4 text-white" /><MapPin className="w-4 h-4" /><User className="w-4 h-4" />
        </div>
      </div>
    </Frame>
  );
}

/** "See the app": four real screens of Promofy, side by side (scrolls on phones). */
export function AppShowcase({ t }: { t: T }) {
  const screens = [
    { el: <SwipeScreen t={t} />, title: t("Desliza entre ofertas", "Swipe through deals"), text: t("Cada promoción es una tarjeta. Desliza y aparece la siguiente.", "Every promotion is a card. Swipe and the next one comes up.") },
    { el: <CouponScreen t={t} />, title: t("Cupón al instante", "Instant coupon"), text: t("Con QR y código, guardado para usarlo sin internet.", "With QR and code, saved to use offline.") },
    { el: <MapScreen t={t} />, title: t("Mapa de ofertas", "Deals map"), text: t("Todos los negocios con promoción cerca de ti.", "Every business with a deal near you.") },
    { el: <RedeemScreen t={t} />, title: t("Valida en segundos", "Validate in seconds"), text: t("El negocio escanea y ve quién es su cliente.", "The business scans and sees who the customer is.") },
  ];
  return (
    <section id="pantallas" className="scroll-mt-24 py-24 md:py-28 bg-gradient-to-b from-white via-primary-50/40 to-white overflow-hidden">
      <div className="mx-auto max-w-6xl px-6 text-center">
        <p className="text-sm font-bold text-primary-600">{t("Así se ve", "See it")}</p>
        <h2 className="mt-3 text-4xl md:text-5xl [text-wrap:balance]">
          {t("Diseñada para usarse ", "Designed to be used ")}
          <span className="font-serif italic font-normal text-primary-600">{t("todos los días", "every day")}</span>
        </h2>
        <p className="mt-4 text-lg text-ink-500 max-w-2xl mx-auto">
          {t("Pantallas reales de Promofy: para quien busca ofertas y para el negocio que las publica.", "Real Promofy screens: for people looking for deals and for the business that posts them.")}
        </p>
      </div>
      <div className="mt-14 flex gap-8 overflow-x-auto snap-x snap-mandatory px-6 pb-8 lg:pb-16 lg:justify-center scrollbar-thin">
        {screens.map((s, k) => (
          <figure key={k} className={"snap-center shrink-0 flex flex-col items-center " + (k % 2 ? "lg:translate-y-10" : "")}>
            {s.el}
            <figcaption className="mt-6 text-center max-w-[240px]">
              <p className="font-semibold">{s.title}</p>
              <p className="text-sm text-ink-500 mt-1">{s.text}</p>
            </figcaption>
          </figure>
        ))}
      </div>
    </section>
  );
}

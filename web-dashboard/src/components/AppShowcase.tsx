"use client";

/* eslint-disable @next/next/no-img-element */

type T = (es: string, en: string) => string;

/**
 * A phone with a real screenshot of the app inside. The screenshots in
 * /public/landing/app-*.webp are 780×1688 and keep room at the top for the
 * status bar drawn here, so they fill the screen without cropping.
 */
export function PhoneShot({ src, alt, className = "w-[236px]" }: { src: string; alt: string; className?: string }) {
  return (
    <div className={"relative shrink-0 rounded-[44px] bg-neutral-950 p-[9px] shadow-[0_40px_80px_-30px_rgba(0,0,0,0.5)] ring-1 ring-black/5 " + className}>
      <div className="relative overflow-hidden rounded-[36px] bg-white aspect-[780/1688]">
        <img src={src} alt={alt} loading="lazy" className="absolute inset-0 w-full h-full object-cover" />
        <div aria-hidden className="absolute top-0 inset-x-0 h-[5.9%] flex items-center justify-between px-[9%] text-[11px] font-semibold text-black">
          <span>9:41</span>
          <span className="w-4 h-2.5 rounded-[3px] border border-black/80 relative after:absolute after:inset-[1.5px] after:right-[4px] after:bg-black after:rounded-[1px]" />
        </div>
        <div aria-hidden className="absolute top-[1.3%] left-1/2 -translate-x-1/2 w-[32%] h-[3.9%] rounded-full bg-black" />
      </div>
    </div>
  );
}

/** "See the app": real screens of Promofy, side by side (scrolls sideways on small screens). */
export function AppShowcase({ t }: { t: T }) {
  const screens = [
    {
      src: "/landing/app-deal.webp",
      alt: t("Tarjeta de una oferta con botones Otro día y ¡Me late!", "Offer card with the Not today and Love it buttons"),
      title: t("Desliza entre ofertas", "Swipe through deals"),
      text: t("Cada promoción es una tarjeta: ¡Me late! la guarda y Otro día pasa a la siguiente.", "Every promotion is a card: Love it saves it, Not today shows the next one."),
    },
    {
      src: "/landing/app-coupon.webp",
      alt: t("Cupón con código QR a nombre del cliente", "Coupon with a QR code in the customer's name"),
      title: t("Cupón al instante", "Instant coupon"),
      text: t("QR y código a nombre del cliente, guardado para usarlo sin internet.", "A QR and code in the customer's name, saved to use offline."),
    },
    {
      src: "/landing/app-map.webp",
      alt: t("Mapa con los negocios que tienen ofertas cerca", "Map of the businesses with deals nearby"),
      title: t("Mapa de ofertas", "Deals map"),
      text: t("Todos los negocios con promoción cerca de ti.", "Every business with a deal near you."),
    },
    {
      src: "/landing/app-wallet.webp",
      alt: t("Lista de cupones guardados", "List of saved coupons"),
      title: t("Mis cupones", "My coupons"),
      text: t("Activos, favoritos y usados, siempre a la mano.", "Active, saved and used, always at hand."),
    },
    {
      src: "/landing/app-scanner.webp",
      alt: t("Pantalla del negocio con un código válido y el nombre del cliente", "Business screen with a valid code and the customer's name"),
      title: t("Valida en segundos", "Validate in seconds"),
      text: t("El negocio escanea y ve el nombre y la foto del cliente.", "The business scans and sees the customer's name and photo."),
    },
  ];
  return (
    <section id="pantallas" className="scroll-mt-24 py-24 md:py-28 bg-white overflow-hidden">
      <div className="mx-auto max-w-6xl px-6 text-center">
        <p className="text-sm font-semibold text-neutral-500">{t("Así se ve", "See it")}</p>
        <h2 className="mt-3 text-4xl md:text-5xl tracking-[-0.035em] text-black [text-wrap:balance]">
          {t("Diseñada para usarse ", "Designed to be used ")}
          <span className="font-serif italic font-normal text-neutral-500">{t("todos los días", "every day")}</span>
        </h2>
        <p className="mt-4 text-lg text-neutral-600 max-w-2xl mx-auto">
          {t("Pantallas reales de la app: para quien busca ofertas y para el negocio que las publica.", "Real screens from the app: for people looking for deals and for the business that posts them.")}
        </p>
      </div>
      <div className="mt-14 overflow-x-auto snap-x snap-mandatory scrollbar-thin">
        <div className="mx-auto flex w-max gap-6 px-6 pb-8 lg:pb-16">
          {screens.map((s, k) => (
            <figure key={s.src} className={"snap-center shrink-0 flex flex-col items-center " + (k % 2 ? "lg:translate-y-10" : "")}>
              <PhoneShot src={s.src} alt={s.alt} />
              <figcaption className="mt-6 text-center max-w-[236px]">
                <p className="font-semibold text-black">{s.title}</p>
                <p className="text-sm text-neutral-600 mt-1">{s.text}</p>
              </figcaption>
            </figure>
          ))}
        </div>
      </div>
    </section>
  );
}

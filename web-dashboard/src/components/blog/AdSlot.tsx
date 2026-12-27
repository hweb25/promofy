"use client";
import { useEffect, useRef } from "react";

/** One responsive AdSense unit. A fixed min-height keeps the layout from jumping (CLS). */
export function AdSlot({ client, slot, label }: { client: string; slot: string; label: string }) {
  const ref = useRef<HTMLModElement>(null);
  useEffect(() => {
    if (!ref.current || ref.current.dataset.adsbygoogleStatus) return;
    try {
      ((window as unknown as { adsbygoogle?: unknown[] }).adsbygoogle ||= []).push({});
    } catch {
      /* blocked by an ad blocker: leave the box empty */
    }
  }, []);
  return (
    <div className="my-10">
      <p className="mb-2 text-center text-[11px] uppercase tracking-[0.14em] text-neutral-400">{label}</p>
      <ins
        ref={ref}
        className="adsbygoogle block min-h-[280px] w-full rounded-[18px] bg-neutral-50"
        style={{ display: "block" }}
        data-ad-client={client}
        data-ad-slot={slot}
        data-ad-format="auto"
        data-full-width-responsive="true"
      />
    </div>
  );
}

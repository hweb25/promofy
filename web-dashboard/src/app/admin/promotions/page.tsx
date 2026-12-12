"use client";

import { tr } from "@/lib/i18n";
import { useState } from "react";
import toast from "react-hot-toast";
import { Flag, Pause, Play } from "lucide-react";
import { adminApi, type AdminPromotion } from "@/lib/admin";
import { offerLabel } from "@/lib/utils";
import { PageHeader, StatusBadge } from "@/components/ui";
import {
  Badge,
  ErrorNote,
  FilterTabs,
  LoadingRows,
  NoRows,
  Pager,
  SearchBox,
  TableCard,
  Td,
  Th,
  useAdminList,
  when,
} from "@/components/admin/AdminKit";

export default function AdminPromotionsPage() {
  const list = useAdminList<AdminPromotion>((s, f, p) => adminApi.promotions(s, f, p));
  const [busy, setBusy] = useState<string | null>(null);

  async function setStatus(p: AdminPromotion, status: string) {
    if (status === "paused" && !confirm(tr("Pause “{title}”? Customers stop seeing it.", { title: p.title }))) return;
    setBusy(p.id);
    try {
      await adminApi.setPromotionStatus(p.id, status);
      toast.success(status === "paused" ? tr("Promotion paused") : tr("Promotion active"));
      await list.reload();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  return (
    <div className="space-y-5">
      <PageHeader title={tr("Promotions")} subtitle={tr("Every deal published by every business.")} />

      <div className="flex flex-col md:flex-row md:items-center gap-3 justify-between">
        <FilterTabs
          value={list.filter}
          onChange={list.setFilter}
          options={[
            { value: "", label: tr("All") },
            { value: "active", label: tr("Active") },
            { value: "paused", label: tr("Paused") },
            { value: "draft", label: tr("Drafts") },
            { value: "expired", label: tr("Expired") },
          ]}
        />
        <SearchBox value={list.search} onChange={list.setSearch} placeholder={tr("Title, business, city…")} />
      </div>

      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : (
        <TableCard>
          <thead>
            <tr>
              <Th>{tr("Promotion")}</Th>
              <Th>{tr("Business")}</Th>
              <Th>{tr("Offer")}</Th>
              <Th>{tr("Dates")}</Th>
              <Th>{tr("Coupons")}</Th>
              <Th>{tr("Status")}</Th>
              <Th className="text-right">{tr("Actions")}</Th>
            </tr>
          </thead>
          <tbody>
            {list.loading && !list.rows.length ? (
              <LoadingRows cols={7} />
            ) : !list.rows.length ? (
              <NoRows cols={7} text={tr("No promotions found")} />
            ) : (
              list.rows.map((p) => (
                <tr key={p.id} className={busy === p.id ? "opacity-50" : ""}>
                  <Td>
                    <div className="flex items-center gap-3 min-w-[240px]">
                      {p.image_url ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img src={p.image_url} alt="" className="w-12 h-12 rounded-xl object-cover" />
                      ) : (
                        <span className="w-12 h-12 rounded-xl bg-tint-peach" />
                      )}
                      <div className="min-w-0">
                        <div className="font-semibold truncate max-w-[260px]">{p.title}</div>
                        <div className="text-xs text-ink-400 truncate max-w-[260px]">{p.description}</div>
                        {p.open_reports > 0 && (
                          <Badge tone="red">
                            <Flag className="w-3 h-3" /> {tr("{n} reports", { n: p.open_reports })}
                          </Badge>
                        )}
                      </div>
                    </div>
                  </Td>
                  <Td>
                    <div className="font-medium">{p.business_name}</div>
                    <div className="text-xs text-ink-400">{p.business_city}</div>
                  </Td>
                  <Td className="whitespace-nowrap font-semibold">
                    {offerLabel({ discount_type: p.discount_type as never, discount_value: p.discount_value })}
                  </Td>
                  <Td className="whitespace-nowrap text-ink-500 text-xs">
                    {when(p.starts_at)}
                    <br />→ {when(p.ends_at)}
                  </Td>
                  <Td>
                    <span className="font-semibold">{p.redeemed}</span>
                    <span className="text-ink-400"> / {p.claims}</span>
                  </Td>
                  <Td>
                    <StatusBadge promo={{ status: p.status as never, starts_at: p.starts_at, ends_at: p.ends_at }} />
                  </Td>
                  <Td className="text-right">
                    {p.status === "active" ? (
                      <button className="btn-secondary !py-1.5 !px-3 text-xs" disabled={busy === p.id} onClick={() => setStatus(p, "paused")}>
                        <Pause className="w-3.5 h-3.5" /> {tr("Pause")}
                      </button>
                    ) : (
                      <button className="btn-secondary !py-1.5 !px-3 text-xs" disabled={busy === p.id} onClick={() => setStatus(p, "active")}>
                        <Play className="w-3.5 h-3.5" /> {tr("Activate")}
                      </button>
                    )}
                  </Td>
                </tr>
              ))
            )}
          </tbody>
        </TableCard>
      )}
      <Pager page={list.page} total={list.total} onPage={list.setPage} />
    </div>
  );
}

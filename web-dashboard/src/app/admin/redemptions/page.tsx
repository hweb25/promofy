"use client";

import { tr } from "@/lib/i18n";
import { adminApi, type AdminRedemption } from "@/lib/admin";
import { CustomerAvatar, PageHeader } from "@/components/ui";
import {
  Badge,
  ErrorNote,
  LoadingRows,
  NoRows,
  Pager,
  SearchBox,
  TableCard,
  Td,
  Th,
  useAdminList,
  whenTime,
} from "@/components/admin/AdminKit";

const STATUS: Record<string, { tone: "green" | "blue" | "gray"; label: string }> = {
  redeemed: { tone: "green", label: "Redeemed" },
  claimed: { tone: "blue", label: "Claimed" },
  expired: { tone: "gray", label: "Expired" },
};

export default function AdminRedemptionsPage() {
  const list = useAdminList<AdminRedemption>((s, _f, p) => adminApi.redemptions(s, p));

  return (
    <div className="space-y-5">
      <PageHeader title={tr("Coupons")} subtitle={tr("Every coupon customers claimed, and whether the business applied it.")} />

      <div className="flex justify-end">
        <SearchBox value={list.search} onChange={list.setSearch} placeholder={tr("Code, customer, business…")} />
      </div>

      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : (
        <TableCard>
          <thead>
            <tr>
              <Th>{tr("Customer")}</Th>
              <Th>{tr("Promotion")}</Th>
              <Th>{tr("Business")}</Th>
              <Th>{tr("Code")}</Th>
              <Th>{tr("Claimed")}</Th>
              <Th>{tr("Redeemed")}</Th>
              <Th>{tr("Status")}</Th>
            </tr>
          </thead>
          <tbody>
            {list.loading && !list.rows.length ? (
              <LoadingRows cols={7} />
            ) : !list.rows.length ? (
              <NoRows cols={7} text={tr("No coupons yet")} />
            ) : (
              list.rows.map((r) => {
                const s = STATUS[r.status] ?? STATUS.expired;
                return (
                  <tr key={r.id}>
                    <Td>
                      <div className="flex items-center gap-3 min-w-[200px]">
                        <CustomerAvatar name={r.customer_name || r.customer_email} size={34} />
                        <div className="min-w-0">
                          <div className="font-semibold truncate">{r.customer_name || "—"}</div>
                          <div className="text-xs text-ink-400 truncate">{r.customer_email}</div>
                        </div>
                      </div>
                    </Td>
                    <Td className="font-medium max-w-[240px] truncate">{r.promotion_title}</Td>
                    <Td className="text-ink-600">{r.business_name}</Td>
                    <Td className="font-mono text-xs">{r.code}</Td>
                    <Td className="whitespace-nowrap text-ink-500">{whenTime(r.claimed_at)}</Td>
                    <Td className="whitespace-nowrap text-ink-500">{whenTime(r.redeemed_at)}</Td>
                    <Td>
                      <Badge tone={s.tone}>{tr(s.label)}</Badge>
                    </Td>
                  </tr>
                );
              })
            )}
          </tbody>
        </TableCard>
      )}
      <Pager page={list.page} total={list.total} onPage={list.setPage} />
    </div>
  );
}

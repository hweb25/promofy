"use client";

import { tr } from "@/lib/i18n";
import { useState } from "react";
import toast from "react-hot-toast";
import { BadgeCheck, Eye, EyeOff, Flag, MapPin } from "lucide-react";
import { adminApi, type AdminBusiness } from "@/lib/admin";
import { categoryFor, categoryLabel } from "@/lib/categories";
import { PLANS, planFor } from "@/lib/plans";
import { PageHeader } from "@/components/ui";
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

export default function AdminBusinessesPage() {
  const list = useAdminList<AdminBusiness>((s, f, p) => adminApi.businesses(s, f, p));
  const [busy, setBusy] = useState<string | null>(null);

  async function change(b: AdminBusiness, c: { active?: boolean; verified?: boolean; tier?: string }, done: string) {
    setBusy(b.id);
    try {
      await adminApi.updateBusiness(b.id, c);
      toast.success(done);
      await list.reload();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  return (
    <div className="space-y-5">
      <PageHeader title={tr("Businesses")} subtitle={tr("Every business on Promofy. Verify them, hide them or change their package.")} />

      <div className="flex flex-col md:flex-row md:items-center gap-3 justify-between">
        <FilterTabs
          value={list.filter}
          onChange={list.setFilter}
          options={[{ value: "", label: tr("All") }, ...PLANS.map((p) => ({ value: p.tier, label: tr(p.name) }))]}
        />
        <SearchBox value={list.search} onChange={list.setSearch} placeholder={tr("Name, city, owner…")} />
      </div>

      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : (
        <TableCard>
          <thead>
            <tr>
              <Th>{tr("Business")}</Th>
              <Th>{tr("Owner")}</Th>
              <Th>{tr("Package")}</Th>
              <Th>{tr("Promotions")}</Th>
              <Th>{tr("Coupons")}</Th>
              <Th>{tr("Since")}</Th>
              <Th>{tr("Status")}</Th>
              <Th className="text-right">{tr("Actions")}</Th>
            </tr>
          </thead>
          <tbody>
            {list.loading && !list.rows.length ? (
              <LoadingRows cols={8} />
            ) : !list.rows.length ? (
              <NoRows cols={8} text={tr("No businesses found")} />
            ) : (
              list.rows.map((b) => {
                const Icon = categoryFor(b.category).icon;
                return (
                  <tr key={b.id} className={busy === b.id ? "opacity-50" : ""}>
                    <Td>
                      <div className="flex items-center gap-3 min-w-[220px]">
                        {b.logo_url ? (
                          // eslint-disable-next-line @next/next/no-img-element
                          <img src={b.logo_url} alt="" className="w-10 h-10 rounded-xl object-cover" />
                        ) : (
                          <span className="w-10 h-10 rounded-xl bg-ink-900 text-white flex items-center justify-center">
                            <Icon className="w-[18px] h-[18px]" />
                          </span>
                        )}
                        <div className="min-w-0">
                          <div className="font-semibold flex items-center gap-1">
                            <span className="truncate">{b.name}</span>
                            {b.is_verified && <BadgeCheck className="w-4 h-4 text-primary-500 shrink-0" />}
                            {b.owner_email?.endsWith("@demo.promofy.com.mx") && <Badge tone="amber">{tr("Demo")}</Badge>}
                          </div>
                          <div className="text-xs text-ink-400 truncate">
                            {categoryLabel(b.category)} · {b.city}
                          </div>
                          {b.lat != null && b.lng != null && (
                            <a
                              href={`https://www.openstreetmap.org/?mlat=${b.lat}&mlon=${b.lng}#map=17/${b.lat}/${b.lng}`}
                              target="_blank"
                              rel="noreferrer"
                              className="text-[11px] text-primary-600 inline-flex items-center gap-0.5 hover:underline"
                            >
                              <MapPin className="w-3 h-3" /> {b.address || tr("Map")}
                            </a>
                          )}
                        </div>
                      </div>
                    </Td>
                    <Td>
                      <div className="min-w-[160px]">
                        <div className="font-medium">{b.owner_name || "—"}</div>
                        <div className="text-xs text-ink-400">{b.owner_email}</div>
                      </div>
                    </Td>
                    <Td>
                      <select
                        value={b.tier}
                        disabled={busy === b.id}
                        onChange={(e) =>
                          change(b, { tier: e.target.value }, tr("Package changed to {plan}", { plan: tr(planFor(e.target.value).name) }))
                        }
                        className="input !py-1.5 !px-3 !rounded-full !w-auto text-xs font-semibold"
                      >
                        {PLANS.map((p) => (
                          <option key={p.tier} value={p.tier}>
                            {tr(p.name)} · {tr(p.reach)}
                          </option>
                        ))}
                      </select>
                      {b.has_stripe && <div className="text-[11px] text-ink-400 mt-1">{tr("Pays with Stripe")}</div>}
                    </Td>
                    <Td>
                      <span className="font-semibold">{b.live_promotions}</span>
                      <span className="text-ink-400"> / {b.promotions}</span>
                      {b.open_reports > 0 && (
                        <div className="mt-1">
                          <Badge tone="red">
                            <Flag className="w-3 h-3" /> {b.open_reports}
                          </Badge>
                        </div>
                      )}
                    </Td>
                    <Td>
                      <span className="font-semibold">{b.redeemed}</span>
                      <span className="text-ink-400"> / {b.claims}</span>
                    </Td>
                    <Td className="whitespace-nowrap text-ink-500">{when(b.created_at)}</Td>
                    <Td>
                      {b.is_active ? <Badge tone="green">{tr("Visible")}</Badge> : <Badge tone="gray">{tr("Hidden")}</Badge>}
                    </Td>
                    <Td className="text-right">
                      <div className="inline-flex gap-1.5">
                        <button
                          className="btn-secondary !py-1.5 !px-3 text-xs"
                          disabled={busy === b.id}
                          onClick={() =>
                            change(b, { verified: !b.is_verified }, b.is_verified ? tr("Verification removed") : tr("Business verified"))
                          }
                        >
                          <BadgeCheck className="w-3.5 h-3.5" /> {b.is_verified ? tr("Unverify") : tr("Verify")}
                        </button>
                        <button
                          className="btn-secondary !py-1.5 !px-3 text-xs"
                          disabled={busy === b.id}
                          onClick={() => {
                            if (b.is_active && !confirm(tr("Hide {name}? Its promotions stop showing in the app.", { name: b.name }))) return;
                            change(b, { active: !b.is_active }, b.is_active ? tr("Business hidden") : tr("Business visible again"));
                          }}
                        >
                          {b.is_active ? <EyeOff className="w-3.5 h-3.5" /> : <Eye className="w-3.5 h-3.5" />}
                          {b.is_active ? tr("Hide") : tr("Show")}
                        </button>
                      </div>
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

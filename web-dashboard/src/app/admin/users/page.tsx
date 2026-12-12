"use client";

import { fromNow, tr } from "@/lib/i18n";
import { useState } from "react";
import toast from "react-hot-toast";
import { adminApi, type AdminUser } from "@/lib/admin";
import { CustomerAvatar, PageHeader } from "@/components/ui";
import {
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

const ROLES = [
  { value: "consumer", label: "Customer" },
  { value: "business_owner", label: "Business owner" },
  { value: "admin", label: "Admin" },
];

export default function AdminUsersPage() {
  const list = useAdminList<AdminUser>((s, f, p) => adminApi.users(s, f, p));
  const [busy, setBusy] = useState<string | null>(null);

  async function setRole(u: AdminUser, role: string) {
    if (role === "admin" && !confirm(tr("Make {name} an admin? Admins can see and change everything.", { name: u.full_name || u.email || "" })))
      return;
    setBusy(u.id);
    try {
      await adminApi.setRole(u.id, role);
      toast.success(tr("Role updated"));
      await list.reload();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  return (
    <div className="space-y-5">
      <PageHeader title={tr("Users")} subtitle={tr("Everyone with a Promofy account: customers, business owners and admins.")} />

      <div className="flex flex-col md:flex-row md:items-center gap-3 justify-between">
        <FilterTabs
          value={list.filter}
          onChange={list.setFilter}
          options={[{ value: "", label: tr("All") }, ...ROLES.map((r) => ({ value: r.value, label: tr(r.label) }))]}
        />
        <SearchBox value={list.search} onChange={list.setSearch} placeholder={tr("Name, email, city…")} />
      </div>

      {list.error ? (
        <ErrorNote error={list.error} onRetry={list.reload} />
      ) : (
        <TableCard>
          <thead>
            <tr>
              <Th>{tr("Person")}</Th>
              <Th>{tr("City")}</Th>
              <Th>{tr("Businesses")}</Th>
              <Th>{tr("Coupons")}</Th>
              <Th>{tr("Joined")}</Th>
              <Th>{tr("Last seen")}</Th>
              <Th>{tr("Role")}</Th>
            </tr>
          </thead>
          <tbody>
            {list.loading && !list.rows.length ? (
              <LoadingRows cols={7} />
            ) : !list.rows.length ? (
              <NoRows cols={7} text={tr("No users found")} />
            ) : (
              list.rows.map((u) => {
                const seen = u.last_seen_at || u.last_sign_in_at;
                return (
                  <tr key={u.id} className={busy === u.id ? "opacity-50" : ""}>
                    <Td>
                      <div className="flex items-center gap-3 min-w-[220px]">
                        <CustomerAvatar name={u.full_name || u.email} url={u.avatar_url} size={38} />
                        <div className="min-w-0">
                          <div className="font-semibold truncate">{u.full_name || "—"}</div>
                          <div className="text-xs text-ink-400 truncate">{u.email}</div>
                          {u.phone && <div className="text-xs text-ink-400">{u.phone}</div>}
                        </div>
                      </div>
                    </Td>
                    <Td className="text-ink-600">{[u.city, u.state].filter(Boolean).join(", ") || "—"}</Td>
                    <Td className="font-semibold">{u.businesses}</Td>
                    <Td className="font-semibold">{u.claims}</Td>
                    <Td className="whitespace-nowrap text-ink-500">{when(u.created_at)}</Td>
                    <Td className="whitespace-nowrap text-ink-500">{seen ? fromNow(new Date(seen)) : "—"}</Td>
                    <Td>
                      <select
                        value={u.role}
                        disabled={busy === u.id}
                        onChange={(e) => setRole(u, e.target.value)}
                        className="input !py-1.5 !px-3 !rounded-full !w-auto text-xs font-semibold"
                      >
                        {ROLES.map((r) => (
                          <option key={r.value} value={r.value}>
                            {tr(r.label)}
                          </option>
                        ))}
                      </select>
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

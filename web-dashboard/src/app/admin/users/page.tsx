"use client";

import { fromNow, getLang, tr } from "@/lib/i18n";
import { useState } from "react";
import toast from "react-hot-toast";
import { adminApi, type AdminUser } from "@/lib/admin";
import { CustomerAvatar, PageHeader } from "@/components/ui";
import { supabase } from "@/lib/supabase";
import { Ban, Check, Copy, KeyRound, Mail, RefreshCw, RotateCcw, Trash2, UserPlus, X } from "lucide-react";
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

const ROLES = [
  { value: "consumer", label: "Customer" },
  { value: "business_owner", label: "Business owner" },
  { value: "admin", label: "Admin" },
];

export default function AdminUsersPage() {
  const list = useAdminList<AdminUser>((s, f, p) => adminApi.users(s, f, p));
  const [busy, setBusy] = useState<string | null>(null);
  const [adding, setAdding] = useState(false);
  const [testing, setTesting] = useState(false);

  async function sendTest() {
    setTesting(true);
    try {
      const {
        data: { session },
      } = await supabase.auth.getSession();
      const res = await fetch("/api/admin/email-test", {
        method: "POST",
        headers: { "Content-Type": "application/json", Authorization: `Bearer ${session?.access_token ?? ""}` },
        body: JSON.stringify({ lang: getLang() }),
      });
      const json = await res.json().catch(() => ({}));
      if (!res.ok) throw new Error(tr(json.error || "Could not send"));
      toast.success(tr("Test email sent to {email}", { email: json.to }));
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setTesting(false);
    }
  }

  async function act(u: AdminUser, run: () => Promise<unknown>, done: string) {
    setBusy(u.id);
    try {
      await run();
      toast.success(tr(done));
      await list.reload();
    } catch (e) {
      toast.error(e instanceof Error ? e.message : String(e));
    } finally {
      setBusy(null);
    }
  }

  function suspend(u: AdminUser) {
    const name = u.full_name || u.email || "";
    if (u.is_active) {
      if (!confirm(tr("Suspend {name}? They won't be able to sign in and their businesses leave the app.", { name }))) return;
      act(u, () => usersApi("PATCH", { id: u.id, action: "suspend" }), "Account suspended");
    } else {
      act(u, () => usersApi("PATCH", { id: u.id, action: "restore" }), "Account restored");
    }
  }

  function resetPassword(u: AdminUser) {
    const pw = prompt(tr("New password for {name}", { name: u.full_name || u.email || "" }), newPassword());
    if (!pw) return;
    act(
      u,
      async () => {
        await usersApi("PATCH", { id: u.id, action: "password", password: pw });
        prompt(tr("Password changed. Copy it and send it privately:"), pw);
      },
      "Password changed"
    );
  }

  function remove(u: AdminUser) {
    const name = u.full_name || u.email || "";
    if (!confirm(tr("Delete {name}'s account for good? Their businesses, promotions and coupons are deleted too.", { name }))) return;
    act(u, () => usersApi("DELETE", { id: u.id }), "Account deleted");
  }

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
      <PageHeader
        title={tr("Users")}
        subtitle={tr("Everyone with a Promofy account: customers, business owners and admins.")}
        actions={
          <div className="flex flex-wrap gap-2">
            <button onClick={sendTest} disabled={testing} className="btn-secondary inline-flex items-center gap-2">
              <Mail className="w-4 h-4" /> {testing ? tr("Sending…") : tr("Send test email")}
            </button>
            <button onClick={() => setAdding(true)} className="btn-primary inline-flex items-center gap-2">
              <UserPlus className="w-4 h-4" /> {tr("Create user")}
            </button>
          </div>
        }
      />
      {adding && <CreateUser onClose={() => setAdding(false)} onCreated={list.reload} />}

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
              <Th>{tr("Actions")}</Th>
            </tr>
          </thead>
          <tbody>
            {list.loading && !list.rows.length ? (
              <LoadingRows cols={8} />
            ) : !list.rows.length ? (
              <NoRows cols={8} text={tr("No users found")} />
            ) : (
              list.rows.map((u) => {
                const seen = u.last_seen_at || u.last_sign_in_at;
                return (
                  <tr key={u.id} className={busy === u.id ? "opacity-50" : ""}>
                    <Td>
                      <div className="flex items-center gap-3 min-w-[220px]">
                        <CustomerAvatar name={u.full_name || u.email} url={u.avatar_url} size={38} />
                        <div className="min-w-0">
                          <div className="font-semibold truncate flex items-center gap-2">
                            {u.full_name || "—"}
                            {!u.is_active && <Badge tone="red">{tr("Suspended")}</Badge>}
                            {u.email?.endsWith("@demo.promofy.com.mx") && <Badge tone="amber">{tr("Demo")}</Badge>}
                          </div>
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
                    <Td>
                      <div className="flex items-center gap-1">
                        <IconBtn label={tr("Reset password")} disabled={busy === u.id} onClick={() => resetPassword(u)}>
                          <KeyRound className="w-4 h-4" />
                        </IconBtn>
                        <IconBtn label={u.is_active ? tr("Suspend") : tr("Restore")} disabled={busy === u.id} onClick={() => suspend(u)}>
                          {u.is_active ? <Ban className="w-4 h-4" /> : <RotateCcw className="w-4 h-4" />}
                        </IconBtn>
                        <IconBtn label={tr("Delete")} danger disabled={busy === u.id} onClick={() => remove(u)}>
                          <Trash2 className="w-4 h-4" />
                        </IconBtn>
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

/** Calls the admin users API (create, suspend, password, delete) with the admin's session. */
async function usersApi(method: "POST" | "PATCH" | "DELETE", body: Record<string, unknown>) {
  const {
    data: { session },
  } = await supabase.auth.getSession();
  const res = await fetch("/api/admin/users", {
    method,
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${session?.access_token ?? ""}` },
    body: JSON.stringify(body),
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(tr(json.error || "Could not save"));
  return json;
}

function IconBtn({ label, onClick, disabled, danger, children }: { label: string; onClick: () => void; disabled?: boolean; danger?: boolean; children: React.ReactNode }) {
  return (
    <button
      type="button"
      title={label}
      aria-label={label}
      disabled={disabled}
      onClick={onClick}
      className={"w-9 h-9 rounded-full flex items-center justify-center transition disabled:opacity-40 " + (danger ? "text-red-600 hover:bg-red-50" : "text-ink-600 hover:bg-ink-100")}
    >
      {children}
    </button>
  );
}

/** A strong random password the admin can hand over (they can also type their own). */
function newPassword(): string {
  const abc = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  return Array.from(bytes, (b) => abc[b % abc.length]).join("");
}

function CreateUser({ onClose, onCreated }: { onClose: () => void; onCreated: () => Promise<void> | void }) {
  const [email, setEmail] = useState("");
  const [fullName, setFullName] = useState("");
  const [password, setPassword] = useState(newPassword);
  const [role, setRole] = useState("business_owner");
  const [saving, setSaving] = useState(false);
  const [done, setDone] = useState<{ email: string; password: string } | null>(null);
  const [copied, setCopied] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    if (role === "admin" && !confirm(tr("Make {name} an admin? Admins can see and change everything.", { name: fullName || email }))) return;
    setSaving(true);
    try {
      await usersApi("POST", { email, password, fullName, role });
      setDone({ email: email.trim().toLowerCase(), password });
      toast.success(tr("Account created"));
      await onCreated();
    } catch (err) {
      toast.error(err instanceof Error ? err.message : String(err));
    } finally {
      setSaving(false);
    }
  }

  async function copy() {
    if (!done) return;
    await navigator.clipboard.writeText(`https://app.promofy.com.mx/auth\n${done.email}\n${done.password}`).catch(() => null);
    setCopied(true);
  }

  return (
    <div className="card p-6 space-y-4">
      <div className="flex items-center justify-between">
        <h2 className="text-lg font-bold">{tr("Create user")}</h2>
        <button onClick={onClose} aria-label={tr("Close")} className="w-9 h-9 rounded-full hover:bg-ink-50 flex items-center justify-center">
          <X className="w-4 h-4" />
        </button>
      </div>
      {done ? (
        <div className="space-y-3">
          <p className="text-sm text-ink-600">{tr("Send these details privately. They can change the password with “Forgot password?”.")}</p>
          <div className="rounded-2xl bg-ink-50 p-4 font-mono text-sm space-y-1 break-all">
            <div>https://app.promofy.com.mx/auth</div>
            <div>{done.email}</div>
            <div>{done.password}</div>
          </div>
          <div className="flex gap-2">
            <button onClick={copy} className="btn-primary inline-flex items-center gap-2">
              {copied ? <Check className="w-4 h-4" /> : <Copy className="w-4 h-4" />} {copied ? tr("Copied") : tr("Copy")}
            </button>
            <button onClick={onClose} className="btn-secondary">{tr("Done")}</button>
          </div>
        </div>
      ) : (
        <form onSubmit={submit} className="grid gap-3 md:grid-cols-2">
          <label className="space-y-1">
            <span className="text-xs font-semibold text-ink-500">{tr("Email")}</span>
            <input required type="email" value={email} onChange={(e) => setEmail(e.target.value)} className="input" autoComplete="off" />
          </label>
          <label className="space-y-1">
            <span className="text-xs font-semibold text-ink-500">{tr("Name")}</span>
            <input value={fullName} onChange={(e) => setFullName(e.target.value)} className="input" autoComplete="off" />
          </label>
          <label className="space-y-1">
            <span className="text-xs font-semibold text-ink-500">{tr("Password")}</span>
            <div className="flex gap-2">
              <input required minLength={8} value={password} onChange={(e) => setPassword(e.target.value)} className="input font-mono" autoComplete="new-password" />
              <button type="button" onClick={() => setPassword(newPassword())} aria-label={tr("New password")} title={tr("New password")} className="btn-secondary !px-3">
                <RefreshCw className="w-4 h-4" />
              </button>
            </div>
          </label>
          <label className="space-y-1">
            <span className="text-xs font-semibold text-ink-500">{tr("Role")}</span>
            <select value={role} onChange={(e) => setRole(e.target.value)} className="input">
              {ROLES.map((r) => (
                <option key={r.value} value={r.value}>{tr(r.label)}</option>
              ))}
            </select>
          </label>
          <div className="md:col-span-2 flex justify-end gap-2 pt-1">
            <button type="button" onClick={onClose} className="btn-secondary">{tr("Cancel")}</button>
            <button disabled={saving} className="btn-primary">{saving ? tr("Creating…") : tr("Create account")}</button>
          </div>
        </form>
      )}
    </div>
  );
}

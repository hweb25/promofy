import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { supabaseAdmin } from "@/lib/server-auth";

/**
 * Admin → Users → "Create user": makes a confirmed account with the email,
 * password and role the admin chose, so they can hand it to a vendor, a
 * customer or another admin. Admins only.
 *
 *   POST   { email, password, fullName?, role }      → { id }
 *   PATCH  { id, action: "suspend" | "restore" }      → { ok }  (suspend blocks sign-in)
 *   PATCH  { id, action: "password", password }       → { ok }
 *   DELETE { id }                                     → { ok }  (account and everything it owns)
 */
const ROLES = ["consumer", "business_owner", "admin"] as const;
type Role = (typeof ROLES)[number];

/** The signed-in admin's user id, or null when the caller isn't an admin. */
async function adminId(req: NextRequest): Promise<string | null> {
  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return null;
  const { data: who } = await supabaseAdmin.auth.getUser(token);
  if (!who.user || !(await isAdmin(token))) return null;
  return who.user.id;
}

async function isAdmin(token: string): Promise<boolean> {
  const client = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
  const { data, error } = await client.rpc("is_admin");
  return !error && data === true;
}

export async function POST(req: NextRequest) {
  if (!process.env.SUPABASE_SERVICE_ROLE_KEY) {
    return NextResponse.json({ error: "The server isn't set up to create accounts." }, { status: 503 });
  }
  if (!(await adminId(req))) return NextResponse.json({ error: "Admins only" }, { status: 403 });

  const body = (await req.json().catch(() => ({}))) as { email?: string; password?: string; fullName?: string; role?: string };
  const email = (body.email ?? "").trim().toLowerCase();
  const password = body.password ?? "";
  const fullName = (body.fullName ?? "").trim().slice(0, 120);
  const role = ROLES.find((r) => r === body.role) as Role | undefined;

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return NextResponse.json({ error: "Enter a valid email" }, { status: 400 });
  if (password.length < 8) return NextResponse.json({ error: "The password needs at least 8 characters" }, { status: 400 });
  if (!role) return NextResponse.json({ error: "Choose a role" }, { status: 400 });

  const { data, error } = await supabaseAdmin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: fullName ? { full_name: fullName } : {},
  });
  if (error || !data.user) {
    const taken = /already|registered|exists/i.test(error?.message ?? "");
    return NextResponse.json(
      { error: taken ? "There is already an account with that email" : error?.message || "Could not create the account" },
      { status: taken ? 409 : 500 }
    );
  }

  const id = data.user.id;
  const { error: profErr } = await supabaseAdmin
    .from("profiles")
    .upsert({ id, role, ...(fullName ? { full_name: fullName } : {}), updated_at: new Date().toISOString() }, { onConflict: "id" });
  if (profErr) {
    await supabaseAdmin.auth.admin.deleteUser(id).catch(() => null);
    return NextResponse.json({ error: profErr.message }, { status: 500 });
  }
  return NextResponse.json({ id });
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Checks shared by PATCH and DELETE: an admin, a valid target, and never the admin themself. */
async function target(req: NextRequest, body: { id?: string }) {
  if (!process.env.SUPABASE_SERVICE_ROLE_KEY) return { res: NextResponse.json({ error: "The server isn't set up to create accounts." }, { status: 503 }) };
  const me = await adminId(req);
  if (!me) return { res: NextResponse.json({ error: "Admins only" }, { status: 403 }) };
  const id = body.id ?? "";
  if (!UUID.test(id)) return { res: NextResponse.json({ error: "User not found" }, { status: 404 }) };
  if (id === me) return { res: NextResponse.json({ error: "You can't do this to your own account" }, { status: 400 }) };
  return { id };
}

export async function PATCH(req: NextRequest) {
  const body = (await req.json().catch(() => ({}))) as { id?: string; action?: string; password?: string };
  const t = await target(req, body);
  if (t.res) return t.res;
  const id = t.id!;

  if (body.action === "suspend" || body.action === "restore") {
    const suspend = body.action === "suspend";
    const { error } = await supabaseAdmin.auth.admin.updateUserById(id, { ban_duration: suspend ? "876000h" : "none" });
    if (error) return NextResponse.json({ error: error.message }, { status: 500 });
    await supabaseAdmin.from("profiles").update({ is_active: !suspend, updated_at: new Date().toISOString() }).eq("id", id);
    // A suspended owner's businesses leave the app too; restoring doesn't
    // re-publish them (an admin does that in Businesses).
    if (suspend) await supabaseAdmin.from("businesses").update({ is_active: false }).eq("owner_id", id);
    return NextResponse.json({ ok: true });
  }

  if (body.action === "password") {
    const password = body.password ?? "";
    if (password.length < 8) return NextResponse.json({ error: "The password needs at least 8 characters" }, { status: 400 });
    const { error } = await supabaseAdmin.auth.admin.updateUserById(id, { password });
    if (error) return NextResponse.json({ error: error.message }, { status: 500 });
    return NextResponse.json({ ok: true });
  }

  return NextResponse.json({ error: "Unknown action" }, { status: 400 });
}

export async function DELETE(req: NextRequest) {
  const body = (await req.json().catch(() => ({}))) as { id?: string };
  const t = await target(req, body);
  if (t.res) return t.res;
  const id = t.id!;
  // Coupons this person validated as staff keep their history without them.
  await supabaseAdmin.from("redemptions").update({ validated_by: null }).eq("validated_by", id);
  const { error } = await supabaseAdmin.auth.admin.deleteUser(id);
  if (error) return NextResponse.json({ error: "Could not delete the account. Suspend it instead." }, { status: 500 });
  return NextResponse.json({ ok: true });
}

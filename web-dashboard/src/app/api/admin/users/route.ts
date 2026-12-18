import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { supabaseAdmin } from "@/lib/server-auth";

/**
 * Admin → Users → "Create user": makes a confirmed account with the email,
 * password and role the admin chose, so they can hand it to a vendor, a
 * customer or another admin. Admins only.
 *
 *   POST { email, password, fullName?, role } → { id }
 */
const ROLES = ["consumer", "business_owner", "admin"] as const;
type Role = (typeof ROLES)[number];

async function isAdmin(req: NextRequest): Promise<boolean> {
  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return false;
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
  if (!(await isAdmin(req))) return NextResponse.json({ error: "Admins only" }, { status: 403 });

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

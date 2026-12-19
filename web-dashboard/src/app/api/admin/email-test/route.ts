import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { supabaseAdmin } from "@/lib/server-auth";
import { emailConfigured, sendMail } from "@/lib/mailer";
import { testEmail } from "@/lib/event-emails";

/** Admin → "Send test email": sends a sample to the signed-in admin. POST { lang? } → { sent, to } */
export async function POST(req: NextRequest) {
  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return NextResponse.json({ error: "Admins only" }, { status: 403 });
  const client = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
  const [{ data: admin }, { data: who }] = await Promise.all([client.rpc("is_admin"), supabaseAdmin.auth.getUser(token)]);
  if (admin !== true || !who.user?.email) return NextResponse.json({ error: "Admins only" }, { status: 403 });
  if (!emailConfigured()) return NextResponse.json({ error: "Email isn't set up on the server yet (SMTP_USER / SMTP_PASS)." }, { status: 503 });
  const body = (await req.json().catch(() => ({}))) as { lang?: string };
  const r = await sendMail(who.user.email, testEmail(body.lang === "fr" ? "fr" : "es"));
  if (!r.sent) return NextResponse.json({ error: r.error || "Could not send" }, { status: 502 });
  return NextResponse.json({ sent: true, to: who.user.email });
}

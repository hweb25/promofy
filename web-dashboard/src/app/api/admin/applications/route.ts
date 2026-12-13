import { NextRequest, NextResponse } from "next/server";
import { createClient } from "@supabase/supabase-js";
import { reviewEmail, sendEmail, type ReviewDecision } from "@/lib/application-email";
import { siteUrl } from "@/lib/server-auth";

/**
 * Admin → Applications: approve, ask for changes or reject a business
 * application, then email the business (Resend, when RESEND_API_KEY is set).
 *
 *   POST { businessId, decision: "approve" | "changes" | "reject", note? }
 *   POST { businessId, decision: "resend" }   → sends the last email again
 *
 * The decision itself is made by admin_review_application() with the
 * caller's own token, so only admins get through (migration 018).
 * When email isn't set up, the answer carries the subject and text so the
 * admin can send it from their own mail app.
 */
export async function POST(req: NextRequest) {
  const token = (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return NextResponse.json({ error: "Sign in first" }, { status: 401 });

  let body: { businessId?: string; decision?: string; note?: string };
  try {
    body = await req.json();
  } catch {
    return NextResponse.json({ error: "Bad request" }, { status: 400 });
  }
  const businessId = String(body.businessId ?? "");
  const decision = String(body.decision ?? "");
  if (!/^[0-9a-f-]{36}$/i.test(businessId) || !["approve", "changes", "reject", "resend"].includes(decision)) {
    return NextResponse.json({ error: "Bad request" }, { status: 400 });
  }

  const db = createClient(process.env.NEXT_PUBLIC_SUPABASE_URL!, process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${token}` } },
  });

  let info: { status: string; business_name: string; owner_name?: string | null; owner_email?: string | null; note?: string | null };
  if (decision === "resend") {
    const { data, error } = await db.rpc("admin_applications", { p_status: null });
    if (error) return NextResponse.json({ error: error.message }, { status: 403 });
    const row = ((data as Record<string, unknown>[] | null) ?? []).find((r) => r.business_id === businessId);
    if (!row) return NextResponse.json({ error: "Application not found" }, { status: 404 });
    info = {
      status: String(row.status),
      business_name: String(row.name ?? ""),
      owner_name: (row.rep_name as string) || (row.owner_name as string) || null,
      owner_email: (row.owner_email as string) ?? null,
      note: (row.review_note as string) ?? null,
    };
  } else {
    const { data, error } = await db.rpc("admin_review_application", {
      p_business_id: businessId,
      p_decision: decision,
      p_note: body.note ?? null,
    });
    if (error) return NextResponse.json({ error: error.message }, { status: 403 });
    const res = data as { success: boolean; error?: string } & typeof info;
    if (!res?.success) return NextResponse.json({ error: res?.error ?? "Could not save" }, { status: 400 });
    info = res;
  }

  if (!["approved", "changes", "rejected"].includes(info.status)) {
    return NextResponse.json({ ok: true, status: info.status, email: { sent: false, reason: "nothing_to_send" } });
  }
  if (!info.owner_email) {
    return NextResponse.json({ ok: true, status: info.status, email: { sent: false, reason: "no_email" } });
  }

  const site = siteUrl(req);
  const mail = reviewEmail({
    status: info.status as ReviewDecision,
    businessName: info.business_name,
    ownerName: info.owner_name,
    ownerEmail: info.owner_email,
    note: info.note,
    site,
  });
  const sent = await sendEmail(info.owner_email, mail);
  return NextResponse.json({
    ok: true,
    status: info.status,
    email: sent.sent
      ? { sent: true, to: info.owner_email }
      : { ...sent, to: info.owner_email, subject: mail.subject, text: mail.text },
  });
}

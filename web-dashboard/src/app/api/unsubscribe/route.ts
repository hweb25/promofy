import { NextRequest, NextResponse } from "next/server";
import { supabaseAdmin } from "@/lib/server-auth";
import { validUnsubscribe } from "@/lib/unsubscribe";
import { BG, FONT, INK, LINE, MUTED } from "@/lib/email-kit";

/**
 * The "stop getting deals by email" link at the bottom of offer emails.
 * GET shows a confirmation page; POST is the one-click unsubscribe mail apps
 * send (List-Unsubscribe-Post). Order and appointment emails keep coming.
 */
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

async function unsubscribe(req: NextRequest): Promise<boolean> {
  const u = req.nextUrl.searchParams.get("u") ?? "";
  const t = req.nextUrl.searchParams.get("t") ?? "";
  if (!UUID.test(u) || !validUnsubscribe(u, t)) return false;
  const { error } = await supabaseAdmin.from("profiles").update({ email_promos: false }).eq("id", u);
  return !error;
}

function page(ok: boolean) {
  const title = ok ? "C'est noté · Listo" : "Lien invalide · Enlace no válido";
  const fr = ok ? "Vous ne recevrez plus les offres par e-mail. Les e-mails sur vos commandes et rendez-vous continuent." : "Ce lien n'est plus valide.";
  const es = ok ? "Ya no recibirás ofertas por correo. Los correos de tus pedidos y citas siguen llegando." : "Este enlace ya no es válido.";
  return `<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>Promofy</title></head>
<body style="margin:0;background:${BG};font-family:${FONT}">
<div style="max-width:480px;margin:64px auto;padding:0 16px">
<div style="background:#fff;border:1px solid ${LINE};border-radius:24px;padding:36px">
<p style="margin:0;font-size:21px;font-weight:700;color:${INK}"><span style="color:#1F55E0">Promo</span>fy</p>
<h1 style="margin:20px 0 0;font-size:24px;color:${INK}">${title}</h1>
<p style="margin:14px 0 0;font-size:15px;line-height:24px;color:${MUTED}">${fr}</p>
<p style="margin:10px 0 0;font-size:15px;line-height:24px;color:${MUTED}">${es}</p>
</div></div></body></html>`;
}

export async function GET(req: NextRequest) {
  const ok = await unsubscribe(req);
  return new NextResponse(page(ok), { status: ok ? 200 : 400, headers: { "Content-Type": "text/html; charset=utf-8" } });
}

export async function POST(req: NextRequest) {
  const ok = await unsubscribe(req);
  return NextResponse.json({ ok }, { status: ok ? 200 : 400 });
}

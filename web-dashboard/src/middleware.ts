import { NextRequest, NextResponse } from "next/server";

/**
 * Old dashboard addresses (OLD_APP_HOSTS, e.g. dashboardpro.youssefelkarmi.tech)
 * send visitors to the current one (SITE_URL, e.g. https://app.promofy.com.mx),
 * same path and query. Both are set in the server's .env by
 * scripts/vps/new-domain.sh once the new address works, so nothing changes
 * before that. API routes are left alone: webhooks and installed apps keep
 * calling the old address.
 */
export function middleware(req: NextRequest) {
  const target = process.env.SITE_URL;
  const old = (process.env.OLD_APP_HOSTS || "")
    .split(",")
    .map((h) => h.trim().toLowerCase())
    .filter(Boolean);
  if (!target || old.length === 0) return NextResponse.next();

  const host = (req.headers.get("x-forwarded-host") || req.headers.get("host") || "").split(",")[0].trim().split(":")[0].toLowerCase();
  if (!old.includes(host)) return NextResponse.next();

  let to: URL;
  try {
    to = new URL(req.nextUrl.pathname + req.nextUrl.search, target);
  } catch {
    return NextResponse.next();
  }
  if (to.host.toLowerCase() === host) return NextResponse.next();
  return NextResponse.redirect(to, 301);
}

export const config = {
  // Pages only: no API routes, build assets or files with an extension.
  matcher: ["/((?!api/|_next/|.*\\.[a-zA-Z0-9]+$).*)"],
};

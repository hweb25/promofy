// Firebase Cloud Messaging (HTTP v1) sender.
// Needs the secret FIREBASE_SERVICE_ACCOUNT = the full JSON of a Firebase
// service-account key (Firebase console → Project settings → Service accounts).

interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

let cached: { token: string; exp: number } | null = null;

function account(): ServiceAccount {
  const raw = Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
  if (!raw) throw new Error("FIREBASE_SERVICE_ACCOUNT not configured");
  return JSON.parse(raw);
}

export function pushConfigured(): boolean {
  return !!Deno.env.get("FIREBASE_SERVICE_ACCOUNT");
}

const b64url = (data: Uint8Array | string) =>
  btoa(typeof data === "string" ? data : String.fromCharCode(...data))
    .replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");

async function accessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && cached.exp - 60 > now) return cached.token;

  const sa = account();
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));

  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"],
  );
  const sig = new Uint8Array(await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claims}`),
  ));

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${header}.${claims}.${b64url(sig)}`,
    }),
  });
  const json = await res.json();
  if (!res.ok) throw new Error(`Google auth failed: ${JSON.stringify(json)}`);
  cached = { token: json.access_token, exp: now + (json.expires_in ?? 3600) };
  return cached.token;
}

export interface DealPush {
  title: string;
  body: string;
  promotion_id?: string;
  image_url?: string | null;
  business_logo?: string | null;
  business_name?: string | null;
  discount_label?: string | null;
}

/**
 * Sends a data-only, high-priority message. The app draws the notification
 * itself (custom chime, photo/logo card), in the foreground and background.
 * iOS gets a visible alert too, because it does not run Dart for data-only
 * messages. Returns "ok", "invalid_token" (token should be cleared) or throws.
 */
export async function sendPush(
  token: string,
  platform: string | null,
  fields: Record<string, unknown>,
  iosCategory?: string,
) {
  const sa = account();
  const data: Record<string, string> = {};
  for (const [k, v] of Object.entries(fields)) if (v != null && v !== "") data[k] = String(v);

  const message: Record<string, unknown> = {
    token,
    data,
    android: { priority: "HIGH", ttl: "3600s" },
  };
  if (platform === "ios") {
    message.notification = { title: data.title, body: data.body, image: data.image_url ?? undefined };
    const aps: Record<string, unknown> = { sound: "default", "mutable-content": 1 };
    if (iosCategory) aps.category = iosCategory;
    message.apns = { payload: { aps } };
  }

  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${await accessToken()}`,
      },
      body: JSON.stringify({ message }),
    },
  );
  if (res.ok) return "ok" as const;
  const err = await res.text();
  if (res.status === 404 || err.includes("UNREGISTERED")) {
    return "invalid_token" as const;
  }
  throw new Error(`FCM ${res.status}: ${err}`);
}

/** A deal alert. PROMOFY_DEAL is registered by the app and adds the «Quiero mi cupón» button on iOS. */
export function sendDealPush(token: string, platform: string | null, deal: DealPush) {
  return sendPush(token, platform, { ...deal }, "PROMOFY_DEAL");
}

export function discountLabel(type?: string | null, value?: number | null, title?: string) {
  if (type === "percentage") return `-${Math.round(value ?? 0)}%`;
  if (type === "bogo") return "2x1";
  if (type === "fixed") return `-$${Math.round(value ?? 0)}`;
  if (type === "free_item") return "GRATIS";
  return title ?? "Oferta";
}

/** Push title: the deal as the store wrote it, e.g. "20% en toda la carta en Tacos Lupita". */
export function dealHeadline(title: string, name: string) {
  return `${title.trim()} en ${name}`;
}

/** One short line under it: where and until when, e.g. "A 350 m de ti · hasta el 20 dic". */
export function dealDetails(where: string | undefined, endsAt?: string | null) {
  const parts: string[] = [];
  if (where) parts.push(where.charAt(0).toUpperCase() + where.slice(1));
  if (endsAt) {
    const d = new Date(endsAt);
    if (!isNaN(d.getTime())) parts.push(`hasta el ${d.toLocaleDateString("es-MX", { day: "numeric", month: "short" })}`);
  }
  return parts.length ? parts.join(" · ") : "Ábrela para ver los detalles";
}

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-promofy-hook",
};

export const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

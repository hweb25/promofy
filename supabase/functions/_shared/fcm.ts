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
 * itself (custom chime + photo/logo card), in the foreground and background.
 * Returns "ok", "invalid_token" (token should be cleared) or throws.
 */
export async function sendDealPush(token: string, platform: string | null, deal: DealPush) {
  const sa = account();
  const data: Record<string, string> = {};
  for (const [k, v] of Object.entries(deal)) if (v != null && v !== "") data[k] = String(v);

  const message: Record<string, unknown> = {
    token,
    data,
    android: { priority: "HIGH", ttl: "3600s" },
  };
  if (platform === "ios") {
    // iOS does not run Dart for data-only messages, so give it a visible alert.
    message.notification = { title: deal.title, body: deal.body, image: deal.image_url ?? undefined };
    // PROMOFY_DEAL is registered by the app and adds the «Quiero mi cupón» button.
    message.apns = { payload: { aps: { sound: "default", "mutable-content": 1, category: "PROMOFY_DEAL" } } };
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

export function discountLabel(type?: string | null, value?: number | null, title?: string) {
  if (type === "percentage") return `-${Math.round(value ?? 0)}%`;
  if (type === "bogo") return "2x1";
  if (type === "fixed") return `-$${Math.round(value ?? 0)}`;
  if (type === "free_item") return "GRATIS";
  return title ?? "Oferta";
}

/** Push headline with an emoji, e.g. "🔥 ¡20% de descuento en Tacos Lupita!". */
export function dealHeadline(type: string | null | undefined, value: number | null | undefined, name: string) {
  const v = Math.round(value ?? 0);
  if (type === "percentage" && v > 0) return `🔥 ¡${v}% de descuento en ${name}!`;
  if (type === "fixed" && v > 0) return `💸 ¡$${v} de descuento en ${name}!`;
  if (type === "bogo") return `🎉 ¡2x1 en ${name}!`;
  if (type === "free_item") return `🎁 ¡Un regalo para ti en ${name}!`;
  return `✨ ¡Nueva oferta en ${name}!`;
}

/** Details line: deal, distance or city, expiry and a bit of the description. */
export function dealDetails(
  promo: { title: string; description?: string | null; ends_at?: string | null },
  where?: string,
) {
  const parts = [`🎟️ ${promo.title}${where ? ` ${where}` : ""}.`];
  if (promo.ends_at) {
    const d = new Date(promo.ends_at);
    if (!isNaN(d.getTime())) {
      parts.push(`Válida hasta el ${d.toLocaleDateString("es-MX", { day: "numeric", month: "short" })}.`);
    }
  }
  const desc = (promo.description ?? "").replace(/\s+/g, " ").trim();
  if (desc && desc.toLowerCase() !== promo.title.toLowerCase()) {
    parts.push(desc.length > 110 ? `${desc.slice(0, 107).trimEnd()}…` : desc);
  }
  return parts.join(" ");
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

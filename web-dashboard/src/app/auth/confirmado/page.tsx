"use client";

import { LangSwitch, tr } from "@/lib/i18n";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import toast from "react-hot-toast";
import { ArrowRight, Check, Link2Off, Loader2, Smartphone } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { BrandLogo } from "@/components/ui";
import { SITE_URL } from "@/lib/site";

/**
 * Where the "Confirmar mi correo" button in the sign-up email lands.
 * Supabase has already confirmed the address before sending people here;
 * this page only says so. Links from app sign-ups carry ?app=1.
 */
type State = "checking" | "app" | "opening" | "done" | "error";

export default function EmailConfirmedPage() {
  const router = useRouter();
  const [state, setState] = useState<State>("checking");
  const [fromApp, setFromApp] = useState(false);
  const [expired, setExpired] = useState(false);
  const [email, setEmail] = useState("");
  const [sending, setSending] = useState(false);

  useEffect(() => {
    const query = new URLSearchParams(window.location.search);
    const hash = new URLSearchParams(window.location.hash.replace(/^#/, ""));
    const app = query.get("app") === "1";
    const error = query.get("error_code") || hash.get("error_code") || query.get("error") || hash.get("error");
    setFromApp(app);
    // Keep tokens and codes out of the address bar and the history.
    const clean = () => window.history.replaceState(null, "", window.location.pathname + (app ? "?app=1" : ""));

    (async () => {
      if (error) {
        clean();
        setExpired(error === "otp_expired");
        setState("error");
        return;
      }
      // Sign-ups from this dashboard come back signed in.
      const { data } = await supabase.auth.getSession();
      clean();
      const session = data.session;
      if (session && !app && session.user.user_metadata?.role === "business_owner") {
        setState("opening");
        setTimeout(() => router.replace("/dashboard"), 1200);
        return;
      }
      if (session) await supabase.auth.signOut({ scope: "local" });
      setState(app ? "app" : "done");
    })();
  }, [router]);

  async function resend(e: React.FormEvent) {
    e.preventDefault();
    setSending(true);
    const { error } = await supabase.auth.resend({
      type: "signup",
      email: email.trim(),
      options: { emailRedirectTo: `${window.location.origin}/auth/confirmado${fromApp ? "?app=1" : ""}` },
    });
    setSending(false);
    if (error) toast.error(/rate|seconds|too many/i.test(error.message) ? tr("Too many tries. Wait a minute and try again.") : error.message);
    else toast.success(tr("Done. If that account still needs confirming, a new email is on its way."));
  }

  return (
    <div className="min-h-screen bg-[#f3f5f9] flex flex-col">
      <header className="w-full max-w-5xl mx-auto px-6 pt-7 flex items-center justify-between">
        <Link href={`${SITE_URL}/`} aria-label="Promofy">
          <BrandLogo />
        </Link>
        <LangSwitch />
      </header>

      <main className="flex-1 flex items-center justify-center px-5 py-10">
        <div className="card w-full max-w-[460px] border border-ink-100 px-8 py-10 sm:px-10 text-center shadow-[0_24px_60px_-30px_rgba(17,18,21,0.25)]">
          {state === "checking" && (
            <>
              <Badge tone="blue">
                <Loader2 className="w-8 h-8 animate-spin" />
              </Badge>
              <h1 className="text-[26px] font-semibold tracking-[-0.022em] text-ink-900 mt-6">{tr("Checking your link…")}</h1>
            </>
          )}

          {state === "app" && (
            <>
              <Badge tone="blue">
                <Check className="w-9 h-9" strokeWidth={2.4} />
              </Badge>
              <p className="eyebrow text-primary-600 mt-6">{tr("Email confirmed")}</p>
              <h1 className="text-[28px] leading-[1.15] font-semibold tracking-[-0.024em] text-ink-900 mt-2 [text-wrap:balance]">
                {tr("Your account is ready")}
              </h1>
              <p className="text-ink-500 text-[15px] leading-relaxed mt-3 [text-wrap:pretty]">
                {tr("Go back to the Promofy app and sign in with your email and password.")}
              </p>
              <div className="mt-7 flex items-center gap-3 rounded-2xl bg-primary-50 px-4 py-3.5 text-left">
                <span className="w-10 h-10 rounded-xl bg-white flex items-center justify-center shrink-0 text-primary-600">
                  <Smartphone className="w-5 h-5" />
                </span>
                <p className="text-[13px] leading-snug text-ink-700">
                  {tr("Already typed the code in the app? Then you are in, nothing else to do.")}
                </p>
              </div>
            </>
          )}

          {state === "opening" && (
            <>
              <Badge tone="blue">
                <Check className="w-9 h-9" strokeWidth={2.4} />
              </Badge>
              <p className="eyebrow text-primary-600 mt-6">{tr("Email confirmed")}</p>
              <h1 className="text-[28px] font-semibold tracking-[-0.024em] text-ink-900 mt-2">{tr("Opening your dashboard…")}</h1>
            </>
          )}

          {state === "done" && (
            <>
              <Badge tone="blue">
                <Check className="w-9 h-9" strokeWidth={2.4} />
              </Badge>
              <p className="eyebrow text-primary-600 mt-6">{tr("Email confirmed")}</p>
              <h1 className="text-[28px] leading-[1.15] font-semibold tracking-[-0.024em] text-ink-900 mt-2 [text-wrap:balance]">
                {tr("Your account is ready")}
              </h1>
              <p className="text-ink-500 text-[15px] leading-relaxed mt-3 [text-wrap:pretty]">
                {tr("You can now sign in to the Promofy app or to your business dashboard.")}
              </p>
              <Link href="/auth" className="btn-primary h-12 px-7 mt-7">
                {tr("Sign in to the dashboard")} <ArrowRight className="w-4 h-4" />
              </Link>
            </>
          )}

          {state === "error" && (
            <>
              <Badge tone="ink">
                <Link2Off className="w-8 h-8" />
              </Badge>
              <h1 className="text-[28px] leading-[1.15] font-semibold tracking-[-0.024em] text-ink-900 mt-6 [text-wrap:balance]">
                {tr("This link no longer works")}
              </h1>
              <p className="text-ink-500 text-[15px] leading-relaxed mt-3 [text-wrap:pretty]">
                {expired
                  ? tr("It has expired or was already used: links last 1 hour and work once.")
                  : tr("We couldn't confirm your email with it.")}{" "}
                {tr("If you already confirmed your email, just sign in.")}
              </p>
              <form onSubmit={resend} className="mt-7 text-left">
                <label className="label" htmlFor="email">{tr("Need a new email?")}</label>
                <div className="flex gap-2">
                  <input
                    id="email"
                    type="email"
                    required
                    autoComplete="email"
                    className="input"
                    placeholder={tr("you@email.com")}
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                  />
                  <button type="submit" disabled={sending} className="btn-primary shrink-0 px-5">
                    {sending ? <Loader2 className="w-4 h-4 animate-spin" /> : tr("Send")}
                  </button>
                </div>
              </form>
              {!fromApp && (
                <Link href="/auth" className="inline-flex items-center gap-1.5 text-sm font-semibold text-ink-900 mt-6 hover:text-primary-600">
                  {tr("Sign in to the dashboard")} <ArrowRight className="w-4 h-4" />
                </Link>
              )}
            </>
          )}
        </div>
      </main>

      <footer className="pb-8 text-center text-xs text-ink-400">
        Promofy · {tr("Deals near you in Valencia and Mexico City")} ·{" "}
        <Link href="/privacidad" className="underline hover:text-ink-700">{tr("Privacy")}</Link>
      </footer>
    </div>
  );
}

function Badge({ tone, children }: { tone: "blue" | "ink"; children: React.ReactNode }) {
  return (
    <span
      className={
        "mx-auto w-[76px] h-[76px] rounded-[26px] flex items-center justify-center " +
        (tone === "blue" ? "bg-primary-50 text-primary-600 ring-8 ring-primary-50/50" : "bg-ink-100 text-ink-700")
      }
    >
      {children}
    </span>
  );
}

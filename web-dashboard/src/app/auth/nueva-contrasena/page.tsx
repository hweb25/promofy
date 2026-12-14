"use client";

import { LangSwitch, tr } from "@/lib/i18n";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import toast from "react-hot-toast";
import { ArrowRight, Check, Eye, EyeOff, KeyRound, Link2Off, Loader2, Smartphone } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { BrandLogo } from "@/components/ui";
import { SITE_URL } from "@/lib/site";

/**
 * Where the "Cambiar mi contraseña" button in the reset email lands.
 * Supabase signs the person in with a one-time recovery session; here they
 * pick the new password. Resets asked for in the app carry ?app=1: those
 * links can only be finished in the app (with the 6-digit code), because the
 * app keeps the secret half of the link.
 */
type State = "checking" | "form" | "saved" | "savedApp" | "useApp" | "error";

const MIN = 8;

export default function NewPasswordPage() {
  const router = useRouter();
  const [state, setState] = useState<State>("checking");
  const [fromApp, setFromApp] = useState(false);
  const [expired, setExpired] = useState(false);
  const [password, setPassword] = useState("");
  const [confirm, setConfirm] = useState("");
  const [show, setShow] = useState(false);
  const [saving, setSaving] = useState(false);
  const [email, setEmail] = useState("");
  const [sending, setSending] = useState(false);

  useEffect(() => {
    const query = new URLSearchParams(window.location.search);
    const hash = new URLSearchParams(window.location.hash.replace(/^#/, ""));
    const app = query.get("app") === "1";
    const hadCode = query.has("code");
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
      // The client reads the link's session while it starts up.
      const { data } = await supabase.auth.getSession();
      clean();
      if (data.session) setState("form");
      else if (hadCode && app) setState("useApp");
      else setState("error");
    })();
  }, []);

  async function save(e: React.FormEvent) {
    e.preventDefault();
    if (password.length < MIN) return toast.error(tr("Use at least {n} characters.", { n: MIN }));
    if (password !== confirm) return toast.error(tr("The passwords don't match."));
    setSaving(true);
    const { error } = await supabase.auth.updateUser({ password });
    setSaving(false);
    if (error) {
      const msg = /different from the old|same_password/i.test(error.message + (error as { code?: string }).code)
        ? tr("Choose a password different from your current one.")
        : /weak|short|characters/i.test(error.message)
          ? tr("That password is too easy to guess. Try a longer one.")
          : tr("Couldn't save it. Check your connection and try again.");
      return toast.error(msg);
    }
    if (fromApp) {
      await supabase.auth.signOut({ scope: "local" });
      setState("savedApp");
    } else {
      setState("saved");
      setTimeout(() => router.replace("/dashboard"), 1400);
    }
  }

  async function sendNew(e: React.FormEvent) {
    e.preventDefault();
    setSending(true);
    const { error } = await supabase.auth.resetPasswordForEmail(email.trim(), {
      redirectTo: `${window.location.origin}/auth/nueva-contrasena`,
    });
    setSending(false);
    if (error) toast.error(/rate|seconds|too many/i.test(error.message) ? tr("Too many tries. Wait a minute and try again.") : error.message);
    else toast.success(tr("If that email has an account, a new link is on its way."));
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

          {state === "form" && (
            <>
              <Badge tone="blue">
                <KeyRound className="w-8 h-8" />
              </Badge>
              <h1 className="text-[28px] leading-[1.15] font-semibold tracking-[-0.024em] text-ink-900 mt-6 [text-wrap:balance]">
                {tr("Choose a new password")}
              </h1>
              <p className="text-ink-500 text-[15px] leading-relaxed mt-3">
                {tr("At least {n} characters. Use one you don't use anywhere else.", { n: MIN })}
              </p>
              <form onSubmit={save} className="mt-7 text-left space-y-4">
                <div>
                  <label className="label" htmlFor="pw">{tr("New password")}</label>
                  <div className="relative">
                    <input
                      id="pw"
                      type={show ? "text" : "password"}
                      required
                      autoFocus
                      autoComplete="new-password"
                      minLength={MIN}
                      className="input pr-12"
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                    />
                    <button
                      type="button"
                      onClick={() => setShow(!show)}
                      className="absolute right-2 top-1/2 -translate-y-1/2 btn-ghost"
                      aria-label={tr(show ? "Hide password" : "Show password")}
                    >
                      {show ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                    </button>
                  </div>
                </div>
                <div>
                  <label className="label" htmlFor="pw2">{tr("Repeat it")}</label>
                  <input
                    id="pw2"
                    type={show ? "text" : "password"}
                    required
                    autoComplete="new-password"
                    className="input"
                    value={confirm}
                    onChange={(e) => setConfirm(e.target.value)}
                  />
                </div>
                <button type="submit" disabled={saving} className="btn-primary w-full h-12">
                  {saving && <Loader2 className="w-4 h-4 animate-spin" />}
                  {tr("Save new password")}
                </button>
              </form>
            </>
          )}

          {(state === "saved" || state === "savedApp") && (
            <>
              <Badge tone="blue">
                <Check className="w-9 h-9" strokeWidth={2.4} />
              </Badge>
              <h1 className="text-[28px] leading-[1.15] font-semibold tracking-[-0.024em] text-ink-900 mt-6 [text-wrap:balance]">
                {tr("Password changed")}
              </h1>
              <p className="text-ink-500 text-[15px] leading-relaxed mt-3 [text-wrap:pretty]">
                {state === "savedApp"
                  ? tr("Go back to the Promofy app and sign in with your new password.")
                  : tr("Opening your dashboard…")}
              </p>
            </>
          )}

          {state === "useApp" && (
            <>
              <Badge tone="blue">
                <Smartphone className="w-8 h-8" />
              </Badge>
              <h1 className="text-[28px] leading-[1.15] font-semibold tracking-[-0.024em] text-ink-900 mt-6 [text-wrap:balance]">
                {tr("Finish it in the app")}
              </h1>
              <p className="text-ink-500 text-[15px] leading-relaxed mt-3 [text-wrap:pretty]">
                {tr("You asked for this from the Promofy app. Open it and type the 6-digit code from the same email on the “Nueva contraseña” screen.")}
              </p>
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
                  : tr("Open it on the same device and browser where you asked for it, or ask for a new one.")}
              </p>
              <form onSubmit={sendNew} className="mt-7 text-left">
                <label className="label" htmlFor="email">{tr("Send me a new link")}</label>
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

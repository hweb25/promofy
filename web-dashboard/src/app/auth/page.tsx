"use client";

import { LangSwitch, tr } from "@/lib/i18n";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import Link from "next/link";
import toast from "react-hot-toast";
import { Bell, Eye, EyeOff, Lock, Mail, MapPin, QrCode, User } from "lucide-react";
import { supabase } from "@/lib/supabase";
import { BrandLogo, LogoMark } from "@/components/ui";

const photo = (id: string, w = 800) => `https://images.unsplash.com/photo-${id}?auto=format&fit=crop&q=80&w=${w}`;

/** Where to go after signing in: ?next=/admin etc. (only paths on this site). */
function nextPath(): string {
  const n = new URLSearchParams(window.location.search).get("next") ?? "";
  return /^\/(dashboard|admin)(\/|$)/.test(n) ? n : "/dashboard";
}

export default function AuthPage() {
  const router = useRouter();
  const [isLogin, setIsLogin] = useState(true);
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [name, setName] = useState("");
  const [showPw, setShowPw] = useState(false);
  const [loading, setLoading] = useState(false);
  const [resetMode, setResetMode] = useState(false);

  useEffect(() => {
    if (new URLSearchParams(window.location.search).get("mode") === "signup") setIsLogin(false);
    supabase.auth.getSession().then(({ data: { session } }) => {
      if (session) router.replace(nextPath());
    });
  }, [router]);

  async function handleSubmit(e: React.FormEvent) {
    e.preventDefault();
    setLoading(true);
    try {
      if (resetMode) {
        const { error } = await supabase.auth.resetPasswordForEmail(email, {
          redirectTo: `${window.location.origin}/auth/nueva-contrasena`,
        });
        if (error) throw error;
        toast.success(tr("Check your inbox for a reset link."));
        setResetMode(false);
      } else if (isLogin) {
        const { error } = await supabase.auth.signInWithPassword({ email, password });
        if (error) throw error;
        toast.success(tr("Welcome back!"));
        router.push(nextPath());
      } else {
        const { error } = await supabase.auth.signUp({
          email,
          password,
          options: {
            data: { full_name: name, role: "business_owner" },
            emailRedirectTo: `${window.location.origin}/auth/confirmado`,
          },
        });
        if (error) throw error;
        toast.success(tr("Account created! Please check your email to verify."));
        setIsLogin(true);
      }
    } catch (err: any) {
      toast.error(err.message || tr("Authentication failed"));
    } finally {
      setLoading(false);
    }
  }

  async function handleGoogleSignIn() {
    const { error } = await supabase.auth.signInWithOAuth({
      provider: "google",
      options: { redirectTo: `${window.location.origin}/dashboard` },
    });
    if (error) toast.error(error.message);
  }

  const heading = tr(resetMode ? "Reset password" : isLogin ? "Welcome back" : "Create your account");
  const sub = tr(
    resetMode
      ? "We'll email you a link to set a new password."
      : isLogin
      ? "Sign in to manage your promotions"
      : "Start attracting nearby customers today"
  );

  return (
    <div className="min-h-[100dvh] flex bg-white">
      {/* Brand panel */}
      <div className="hidden lg:flex lg:w-[52%] relative overflow-hidden bg-ink-900 text-white p-12 flex-col justify-between">
        <div className="absolute -top-32 -left-32 w-[28rem] h-[28rem] rounded-full bg-primary-400/[0.14] blur-3xl" />
        <div className="absolute bottom-0 right-0 w-80 h-80 rounded-full bg-secondary-500/20 blur-3xl" />
        <div
          className="absolute inset-0 opacity-[0.06]"
          style={{
            backgroundImage: "radial-gradient(circle at 1px 1px, white 1px, transparent 0)",
            backgroundSize: "28px 28px",
          }}
        />

        <div className="relative flex items-center gap-3">
          <Link href="/" aria-label="Promofy">
            <BrandLogo dark size="lg" />
          </Link>
          <span className="chip bg-white/10 text-white/80 ml-1">{tr("Business")}</span>
          <LangSwitch dark className="ml-auto" />
        </div>

        <div className="relative">
          <h1 className="text-[44px] xl:text-[52px] font-semibold leading-[1.06] tracking-[-0.028em] [text-wrap:balance]">
            {tr("Turn people walking by")} {tr("into")} <span className="font-serif italic font-normal text-primary-300">{tr("customers.")}</span>
          </h1>
          <p className="text-white/55 text-base xl:text-[17px] leading-relaxed mt-5 max-w-xl [@media(max-height:820px)]:hidden">
            {tr("Send hyper-local offers to phones near your door, redeem them with a QR code and watch the results live.")}
          </p>

          {/* Real scene: someone walking by gets your deal on their phone */}
          <div className="mt-9 [@media(max-height:820px)]:mt-6 grid grid-cols-[1.45fr_1fr] gap-3 h-72 [@media(min-height:1000px)]:h-80 [@media(max-height:820px)]:h-60">
            <div className="relative rounded-[28px] overflow-hidden ring-1 ring-white/10">
              <img
                src={photo("1517365830460-955ce3ccd263", 1000)}
                alt={tr("Customer walking past a shop")}
                className="absolute inset-0 w-full h-full object-cover object-[50%_25%]"
              />
              <div className="absolute inset-0 bg-gradient-to-t from-ink-950/80 via-ink-950/5 to-transparent" />
              <span className="absolute top-3.5 left-3.5 inline-flex items-center gap-1.5 rounded-full bg-white/90 backdrop-blur px-3 py-1 text-xs font-semibold text-ink-900">
                <MapPin className="w-3.5 h-3.5" /> {tr("120 m from your door")}
              </span>
              {/* The notification she just got */}
              <div className="absolute bottom-3 left-3 right-3 flex items-center gap-3 p-3 rounded-2xl bg-white text-ink-900 shadow-lift animate-fade-up">
                <LogoMark className="w-9 h-9 flex-shrink-0" />
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between text-[11px] text-ink-400">
                    <span className="font-semibold tracking-wide">PROMOFY</span>
                    <span>{tr("now")}</span>
                  </div>
                  <div className="font-semibold text-sm leading-snug truncate">{tr("2x1 Tacos — 120 m away")}</div>
                  <div className="text-xs text-ink-500 truncate">{tr("Happy hour at La Esquina until 7 pm. Tap to claim.")}</div>
                </div>
                <img src={photo("1565299585323-38d6b0865b47", 160)} alt="" className="w-11 h-11 rounded-xl object-cover flex-shrink-0" />
              </div>
            </div>

            <div className="flex flex-col gap-3">
              {[
                { icon: MapPin, v: "2 km", l: tr("Free reach"), img: "1559339352-11d035aa65de" },
                { icon: Bell, v: "5 s", l: tr("Delivery"), img: "1510557880182-3d4d3cba35a5" },
                { icon: QrCode, v: tr("1 tap"), l: tr("Redemption"), img: "1556742111-a301076d9d18" },
              ].map((s) => (
                <div key={s.l} className="relative flex-1 rounded-2xl overflow-hidden ring-1 ring-white/10">
                  <img src={photo(s.img, 500)} alt="" className="absolute inset-0 w-full h-full object-cover" />
                  <div className="absolute inset-0 bg-gradient-to-r from-ink-950/90 via-ink-950/60 to-ink-950/15" />
                  <div className="relative h-full flex items-center gap-3 px-4">
                    <span className="w-9 h-9 rounded-full bg-white/15 backdrop-blur flex items-center justify-center flex-shrink-0">
                      <s.icon className="w-4 h-4 text-primary-300" />
                    </span>
                    <div className="min-w-0">
                      <div className="text-xl font-semibold leading-none">{s.v}</div>
                      <div className="text-xs text-white/70 mt-1 truncate">{s.l}</div>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>

        <div className="relative text-white/40 text-sm">&copy; {new Date().getFullYear()} Promofy. {tr("All rights reserved.")}</div>
      </div>

      {/* Form. Phones: plain white, compact enough to show every button
          without scrolling. Tablets: a white card on the brand background. */}
      <div className="relative flex-1 flex flex-col items-center justify-center px-5 py-6 sm:px-12 sm:py-10 [@media(max-height:760px)]:py-4 md:max-lg:bg-ink-900 md:max-lg:overflow-hidden">
        <div className="hidden md:max-lg:block absolute -top-32 -left-32 w-[28rem] h-[28rem] rounded-full bg-primary-400/[0.16] blur-3xl" />
        <div className="hidden md:max-lg:block absolute bottom-0 right-0 w-80 h-80 rounded-full bg-secondary-500/20 blur-3xl" />
        <h1 className="hidden md:max-lg:block [@media(max-height:900px)]:!hidden relative text-white text-[40px] font-semibold leading-[1.08] tracking-[-0.028em] text-center max-w-lg mb-8 [text-wrap:balance]">
          {tr("Turn people walking by")} {tr("into")} <span className="font-serif italic font-normal text-primary-300">{tr("customers.")}</span>
        </h1>
        <div className="relative w-full max-w-md animate-fade-up md:max-lg:bg-white md:max-lg:rounded-[32px] md:max-lg:p-10 md:max-lg:shadow-lift">
          <div className="lg:hidden flex items-center gap-3 mb-6 [@media(max-height:760px)]:mb-4">
            <Link href="/" aria-label="Promofy">
              <BrandLogo size="lg" />
            </Link>
            <LangSwitch className="ml-auto" />
          </div>

          <h2 className="text-[26px] sm:text-[32px] leading-tight font-semibold tracking-[-0.024em]">{heading}</h2>
          <p className="text-ink-500 text-[15px] sm:text-base mt-1.5 mb-6 [@media(max-height:760px)]:mb-4">{sub}</p>

          {!resetMode && (
            <div className="grid grid-cols-2 bg-ink-50 p-1 rounded-xl mb-5 [@media(max-height:760px)]:mb-4">
              {["Sign in", "Sign up"].map((t, i) => (
                <button
                  key={t}
                  type="button"
                  onClick={() => setIsLogin(i === 0)}
                  className={`py-2 rounded-lg text-sm font-semibold transition-all ${
                    isLogin === (i === 0) ? "bg-white shadow-soft text-ink-900" : "text-ink-400"
                  }`}
                >
                  {tr(t)}
                </button>
              ))}
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4 [@media(max-height:760px)]:space-y-3">
            {!isLogin && !resetMode && (
              <Field icon={User}>
                <input
                  type="text"
                  placeholder={tr("Business or full name")}
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  className="input pl-11"
                  required
                />
              </Field>
            )}
            <Field icon={Mail}>
              <input
                type="email"
                placeholder={tr("Email address")}
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="input pl-11"
                autoComplete="email"
                required
              />
            </Field>
            {!resetMode && (
              <Field icon={Lock}>
                <input
                  type={showPw ? "text" : "password"}
                  placeholder={tr("Password")}
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  className="input pl-11 pr-11"
                  autoComplete={isLogin ? "current-password" : "new-password"}
                  required
                  minLength={6}
                />
                <button
                  type="button"
                  onClick={() => setShowPw(!showPw)}
                  className="absolute right-3 top-1/2 -translate-y-1/2 text-ink-300 hover:text-ink-600"
                  aria-label={tr(showPw ? "Hide password" : "Show password")}
                >
                  {showPw ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                </button>
              </Field>
            )}

            {isLogin && !resetMode && (
              <div className="flex justify-end -mt-1">
                <button type="button" onClick={() => setResetMode(true)} className="text-sm text-primary-600 font-medium hover:underline">
                  {tr("Forgot password?")}
                </button>
              </div>
            )}

            <button type="submit" disabled={loading} className="btn-primary w-full py-3">
              {tr(loading ? "Please wait…" : resetMode ? "Send reset link" : isLogin ? "Sign in" : "Create account")}
            </button>
            {!isLogin && !resetMode && (
              <p className="text-xs text-ink-400 text-center leading-relaxed">
                {tr("By creating an account you accept the")}{" "}
                <Link href="/terminos" className="underline hover:text-ink-900">{tr("Terms")}</Link>{" "}
                {tr("and the")}{" "}
                <Link href="/privacidad" className="underline hover:text-ink-900">{tr("Privacy policy")}</Link>.
              </p>
            )}
          </form>

          {resetMode ? (
            <button onClick={() => setResetMode(false)} className="w-full text-center mt-6 [@media(max-height:760px)]:mt-4 text-sm text-ink-500 hover:text-ink-900">
              {tr("← Back to sign in")}
            </button>
          ) : (
            <>
              <div className="relative my-6 [@media(max-height:760px)]:my-4">
                <div className="absolute inset-0 flex items-center">
                  <div className="w-full border-t border-ink-100" />
                </div>
                <div className="relative flex justify-center text-xs uppercase tracking-[0.12em]">
                  <span className="bg-white px-3 text-ink-300">{tr("or")}</span>
                </div>
              </div>

              <button onClick={handleGoogleSignIn} className="btn-secondary w-full py-3">
                <svg className="w-5 h-5" viewBox="0 0 24 24" aria-hidden>
                  <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92a5.06 5.06 0 01-2.2 3.32v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.1z" />
                  <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" />
                  <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z" />
                  <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z" />
                </svg>
                {tr("Continue with Google")}
              </button>
            </>
          )}
        </div>
      </div>
    </div>
  );
}

function Field({ icon: Icon, children }: { icon: typeof Mail; children: React.ReactNode }) {
  return (
    <div className="relative">
      <Icon className="absolute left-4 top-1/2 -translate-y-1/2 w-4 h-4 text-ink-300 pointer-events-none" />
      {children}
    </div>
  );
}

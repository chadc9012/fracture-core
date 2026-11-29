import { useEffect, useRef, useState } from "react";
import { isTestProfile } from "@/game/save-profile";
import type { User } from "@supabase/supabase-js";
import { supabase } from "@/integrations/supabase/client";
import { lovable } from "@/integrations/lovable";
import { isNativeApp, listenForNativeAuthCallback, signInWithGoogleNative } from "@/integrations/supabase/native-google-auth";
import { hasBackup, listRestorePoints, loadRestorePoint, localSavedAt, pullAndMerge, pushSave, restoreBackup, setRemoteMergeHandler, type RestorePoint } from "@/game/cloud-save";
import type { PlayerProgression } from "@/game/progression";
import { friendlyAuthError, hasErrors, profileCard, validateSignIn, validateSignUp, type FormErrors } from "@/game/account-profile";
import { HudRail } from "./HudRail";

type Status = "offline" | "syncing" | "synced" | "merged" | "error";

const LABEL: Record<Status, string> = {
  offline: "Local save only",
  syncing: "Syncing…",
  synced: "Cloud save up to date",
  merged: "Merged progress from another device",
  error: "Cloud save failed — progress kept on this device",
};

export function CloudSavePanel({ progression, onProgression }: { progression: PlayerProgression; onProgression: (p: PlayerProgression) => void }) {
  const [user, setUser] = useState<User | null>(null);
  const [open, setOpen] = useState(false);
  const [status, setStatus] = useState<Status>("offline");
  const [mode, setMode] = useState<"in" | "up" | "reset">("in");
  const [points, setPoints] = useState<RestorePoint[] | null>(null);
  const [confirmId, setConfirmId] = useState<string | null>(null);
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirm, setConfirm] = useState("");
  const [callsign, setCallsign] = useState("");
  const [errors, setErrors] = useState<FormErrors>({});
  const [showPw, setShowPw] = useState(false);
  const [busy, setBusy] = useState(false);
  const [note, setNote] = useState("");
  const ready = useRef(false);
  const latest = useRef(progression);
  latest.current = progression;

  useEffect(() => {
    listenForNativeAuthCallback(); // Android app: Google sign-in returns through a deep link
    setRemoteMergeHandler((p) => { setStatus("merged"); onProgression(p); });
    // test profile (?dev=1 / ?profile=test): never sign the session into cloud sync, so test runs can't touch the real save
    const { data } = supabase.auth.onAuthStateChange((_e, session) => setUser(isTestProfile() ? null : session?.user ?? null));
    supabase.auth.getSession().then(({ data: d }) => setUser(isTestProfile() ? null : d.session?.user ?? null));
    return () => { data.subscription.unsubscribe(); setRemoteMergeHandler(null); };
  }, [onProgression]);

  // on sign-in: pull, migrate, merge
  useEffect(() => {
    ready.current = false;
    if (!user) { setStatus("offline"); return; }
    setStatus("syncing");
    pullAndMerge(user.id, latest.current, localSavedAt())
      .then((r) => { onProgression(r.progression); setStatus(r.status === "merged" ? "merged" : "synced"); ready.current = true; })
      .catch(() => setStatus("error"));
  }, [user, onProgression]);

  // debounced upload whenever progress changes
  useEffect(() => {
    if (!user || !ready.current) return;
    const t = window.setTimeout(() => {
      setStatus((s) => (s === "merged" ? s : "syncing"));
      pushSave(user.id, progression).then(() => setStatus((s) => (s === "merged" ? s : "synced"))).catch(() => setStatus("error"));
    }, 1500);
    return () => window.clearTimeout(t);
  }, [progression, user]);

  const switchMode = (m: "in" | "up" | "reset") => { setMode(m); setNote(""); setErrors({}); setConfirm(""); };
  const submit = async () => {
    setNote("");
    if (busy) return;
    if (mode === "reset") {
      if (!validateSignIn({ email, password: "x" }).email) {
        setBusy(true);
        const { error } = await supabase.auth.resetPasswordForEmail(email.trim(), { redirectTo: `${window.location.origin}/reset-password` });
        setBusy(false);
        setNote(error ? friendlyAuthError(error.message) : "If that email has an account, a reset link is on its way.");
      } else setErrors({ email: "Enter the email you signed up with." });
      return;
    }
    const found = mode === "in" ? validateSignIn({ email, password }) : validateSignUp({ email, password, confirm });
    setErrors(found);
    if (hasErrors(found)) return;
    setBusy(true);
    const res = mode === "in"
      ? await supabase.auth.signInWithPassword({ email: email.trim(), password })
      : await supabase.auth.signUp({ email: email.trim(), password, options: { emailRedirectTo: window.location.origin, data: callsign.trim() ? { callsign: callsign.trim().toUpperCase().slice(0, 16) } : {} } });
    setBusy(false);
    if (res.error) setNote(friendlyAuthError(res.error.message));
    else if (mode === "up" && !res.data.session) setNote("Account created. Check your email to confirm it, then sign in.");
    else { setPassword(""); setConfirm(""); }
  };

  // In the Android app the Lovable broker isn't reachable, so Google goes through the phone's browser and a deep link back.
  const google = async () => {
    setNote("");
    if (!isNativeApp()) { void lovable.auth.signInWithOAuth("google", { redirect_uri: window.location.origin }); return; }
    setNote("Finish signing in with Google in your browser, then come back to the game.");
    const { error } = await signInWithGoogleNative();
    setNote(error ? `Google sign-in failed: ${error.message}` : "");
  };

  const retry = () => {
    if (!user) return;
    setStatus("syncing");
    pullAndMerge(user.id, latest.current, localSavedAt()).then((r) => { onProgression(r.progression); setStatus("synced"); ready.current = true; }).catch(() => setStatus("error"));
  };

  const openPoints = () => { if (!user) return; setPoints([]); listRestorePoints(user.id).then(setPoints).catch(() => { setPoints(null); setNote("Couldn't load restore points."); }); };
  const restore = async (id: string) => {
    try { const p = await loadRestorePoint(id); onProgression(p); setConfirmId(null); setPoints(null); setNote("Restored. This version now syncs to all your devices."); }
    catch { setNote("Restore failed — nothing was changed."); }
  };

  const tone = status === "error" ? "text-destructive" : status === "merged" ? "text-warning" : status === "synced" ? "text-primary" : "text-muted-foreground";

  return (
    <>
      <HudRail side="left" order={9}><button onClick={() => setOpen((o) => !o)} className={`wf-cloud-chip fixed left-4 top-[18.5rem] z-30 border border-border bg-card/80 px-3 py-1.5 text-[9px] uppercase tracking-[0.2em] ${tone}`}>
        ☁ {isTestProfile() ? "Test profile · cloud sync off" : user ? LABEL[status] : "Account · sign in / sign up"}
      </button></HudRail>
      {open && (
        <section className="fixed left-4 top-[21rem] z-40 w-72 border border-border bg-card/95 p-4 text-xs">
          <h2 className="text-[10px] uppercase tracking-[0.25em] text-primary">{user ? "Your profile" : "Account"}</h2>
          {user ? (
            <div className="mt-3 space-y-3">
              {(() => {
                const card = profileCard(user, progression);
                return (
                  <div className="border border-border/70 bg-background/40 p-2.5">
                    <div className="flex items-baseline justify-between gap-2"><span className="font-mono text-sm uppercase tracking-[0.12em] text-foreground">{card.callsign}</span><span className="text-[10px] uppercase text-primary">{card.className} · Lv {card.level}</span></div>
                    <p className="mt-0.5 truncate text-[10px] text-muted-foreground">{card.email}{card.memberSince ? ` · member since ${card.memberSince}` : ""}</p>
                    {card.titles.length > 0
                      ? <ul className="mt-2 flex flex-wrap gap-1">{card.titles.map((t) => <li key={t} className="border border-primary/50 px-1.5 py-0.5 text-[9px] uppercase tracking-[0.12em] text-primary">{t}</li>)}</ul>
                      : <p className="mt-2 text-[10px] text-muted-foreground">No titles yet. Claim a Unique to earn one.</p>}
                    <p className="mt-2 text-[10px] text-muted-foreground">Your callsign is set in the Operator forge.</p>
                  </div>
                );
              })()}
              <p className="text-muted-foreground">Missions, reward vehicles and your garage follow you to any device. Signing in is also what lets you claim a Unique.</p>
              <p className={tone}>{LABEL[status]}</p>
              <div className="flex flex-wrap gap-2">
                <button onClick={retry} className="border border-border px-2 py-1 uppercase">Sync now</button>
                {hasBackup() && <button onClick={() => { const b = restoreBackup(); if (b) { onProgression(b); setNote("Restored this device's copy from before the last merge."); } }} className="border border-border px-2 py-1 uppercase">Undo merge</button>}
                <button onClick={openPoints} className="border border-border px-2 py-1 uppercase">Restore points</button>
                <button onClick={() => supabase.auth.signOut()} className="border border-border px-2 py-1 uppercase">Sign out</button>
              </div>
              {points && <div className="max-h-56 space-y-1 overflow-y-auto border-t border-border pt-2">
                {points.length === 0 && <p className="text-muted-foreground">No earlier versions yet — they're kept automatically as you play (one every 10 minutes, up to 30).</p>}
                {points.map((pt) => <div key={pt.id} className="flex items-center justify-between gap-2 border border-border/60 p-1.5">
                  <span><span className="block">{new Date(pt.created_at).toLocaleString()}</span><span className="text-[10px] text-muted-foreground">{pt.summary}</span></span>
                  {confirmId === pt.id
                    ? <button onClick={() => restore(pt.id)} className="bg-primary px-2 py-1 uppercase text-primary-foreground">Confirm</button>
                    : <button onClick={() => setConfirmId(pt.id)} className="border border-border px-2 py-1 uppercase">Restore</button>}
                </div>)}
              </div>}
            </div>
          ) : (
            <form className="mt-3 space-y-2" noValidate onSubmit={(e) => { e.preventDefault(); void submit(); }}>
              <div className="grid grid-cols-2 border border-border text-[10px] uppercase" role="tablist">
                <button type="button" role="tab" aria-selected={mode === "in"} onClick={() => switchMode("in")} className={`py-1.5 ${mode === "in" ? "bg-primary text-primary-foreground" : "text-muted-foreground"}`}>Sign in</button>
                <button type="button" role="tab" aria-selected={mode === "up"} onClick={() => switchMode("up")} className={`py-1.5 ${mode === "up" ? "bg-primary text-primary-foreground" : "text-muted-foreground"}`}>Create account</button>
              </div>
              <button type="button" onClick={google} className="w-full border border-border py-1.5 uppercase">Continue with Google</button>
              <p className="text-center text-[10px] uppercase text-muted-foreground">or with email</p>
              {mode === "up" && <input value={callsign} onChange={(e) => setCallsign(e.target.value)} maxLength={16} placeholder="Callsign (optional)" autoComplete="nickname" className="w-full border border-border bg-background px-2 py-1.5" />}
              <input value={email} onChange={(e) => setEmail(e.target.value)} placeholder="Email" type="email" autoComplete="email" aria-invalid={!!errors.email} className="w-full border border-border bg-background px-2 py-1.5" />
              {errors.email && <p className="text-[10px] text-destructive">{errors.email}</p>}
              {mode !== "reset" && (
                <div className="flex gap-1">
                  <input value={password} onChange={(e) => setPassword(e.target.value)} placeholder="Password" type={showPw ? "text" : "password"} autoComplete={mode === "up" ? "new-password" : "current-password"} aria-invalid={!!errors.password} className="min-w-0 flex-1 border border-border bg-background px-2 py-1.5" />
                  <button type="button" onClick={() => setShowPw((v) => !v)} aria-pressed={showPw} className="border border-border px-2 text-[10px] uppercase">{showPw ? "Hide" : "Show"}</button>
                </div>
              )}
              {errors.password && <p className="text-[10px] text-destructive">{errors.password}</p>}
              {mode === "up" && <input value={confirm} onChange={(e) => setConfirm(e.target.value)} placeholder="Confirm password" type={showPw ? "text" : "password"} autoComplete="new-password" aria-invalid={!!errors.confirm} className="w-full border border-border bg-background px-2 py-1.5" />}
              {errors.confirm && <p className="text-[10px] text-destructive">{errors.confirm}</p>}
              {mode === "up" && <p className="text-[10px] text-muted-foreground">8+ characters with letters and numbers.</p>}
              <button type="submit" disabled={busy} className="w-full bg-primary py-1.5 uppercase text-primary-foreground disabled:opacity-60">{busy ? "Working…" : mode === "in" ? "Sign in" : mode === "up" ? "Create account" : "Send reset link"}</button>
              {mode === "in" && <button type="button" onClick={() => switchMode("reset")} className="w-full text-[10px] uppercase text-muted-foreground">Forgot password?</button>}
              {mode === "reset" && <button type="button" onClick={() => switchMode("in")} className="w-full text-[10px] uppercase text-muted-foreground">Back to sign in</button>}
            </form>
          )}
          {note && <p className="mt-2 text-warning">{note}</p>}
        </section>
      )}
    </>
  );
}

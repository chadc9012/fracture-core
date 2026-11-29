/** Account sign-up validation and the profile card (pure). The account is the Supabase login; the profile is read from the save, so
 * nothing new is stored server-side: callsign, class, level and titles are the Operator's, the email and join date are the login's. */
import { claimTitle, claimTitleKey, CLAIMABLE_UNIQUES } from "./unique-claims";

export const MIN_PASSWORD = 8;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export type SignUpForm = { email: string; password: string; confirm: string };
export type FormErrors = Partial<Record<keyof SignUpForm, string>>;

export const validEmail = (email: string): boolean => EMAIL.test(email.trim());

/** Sign-in only needs both fields; the server says whether they are right. */
export function validateSignIn(f: Pick<SignUpForm, "email" | "password">): FormErrors {
  const e: FormErrors = {};
  if (!validEmail(f.email)) e.email = "Enter the email you signed up with.";
  if (!f.password) e.password = "Enter your password.";
  return e;
}

/** Sign-up asks for a real email, a password of 8+ characters with a letter and a digit, and the same password twice. */
export function validateSignUp(f: SignUpForm): FormErrors {
  const e: FormErrors = {};
  if (!validEmail(f.email)) e.email = "Enter a valid email address.";
  if (f.password.length < MIN_PASSWORD) e.password = `Use at least ${MIN_PASSWORD} characters.`;
  else if (!/[A-Za-z]/.test(f.password) || !/\d/.test(f.password)) e.password = "Mix letters and numbers.";
  if (!e.password && f.confirm !== f.password) e.confirm = "The passwords don't match.";
  return e;
}
export const hasErrors = (e: FormErrors): boolean => Object.keys(e).length > 0;

/** Turns the server's raw auth error into words a player can act on. */
export function friendlyAuthError(message: string): string {
  const m = message.toLowerCase();
  if (m.includes("invalid login")) return "That email and password don't match. Forgot your password?";
  if (m.includes("already registered") || m.includes("already been registered")) return "That email already has an account. Sign in instead.";
  if (m.includes("email not confirmed")) return "Confirm your email first: check your inbox for the link.";
  if (m.includes("rate limit") || m.includes("too many")) return "Too many tries. Wait a minute and try again.";
  if (m.includes("password") && (m.includes("weak") || m.includes("short") || m.includes("least"))) return "That password is too weak. Use 8+ characters with letters and numbers.";
  if (m.includes("network") || m.includes("fetch")) return "Can't reach the server. Your progress is safe on this device.";
  return message;
}

const NAMED_TITLES: Record<string, string> = {
  "title:sky-sovereigns-equal": "Sky Sovereign's Equal",
  "title:starbreaker": "Starbreaker",
};
const prettify = (slug: string): string => slug.split("-").map((w) => (w ? w[0]!.toUpperCase() + w.slice(1) : w)).join(" ");

/** Every title the save holds, Unique claims first (the rarest), then the rest in the order earned. */
export function titlesOf(earned: readonly string[]): string[] {
  const claims = CLAIMABLE_UNIQUES.filter((id) => earned.includes(claimTitleKey(id))).map(claimTitle);
  const rest = earned
    .filter((k) => k.startsWith("title:") && !k.startsWith("title:unique-claimer:"))
    .map((k) => NAMED_TITLES[k] ?? prettify(k.slice("title:".length)));
  return [...claims, ...rest.filter((t, i, a) => a.indexOf(t) === i)];
}

export type ProfileCard = { callsign: string; email: string; className: string; level: number; titles: string[]; memberSince: string | null };
type UserLike = { email?: string | null; created_at?: string | null; user_metadata?: Record<string, unknown> | null };
type SaveLike = { identityClass: "TITAN" | "HUNTER" | "WARLOCK" | null; level: number; earnedRewards: string[]; character?: unknown };

export function profileCard(user: UserLike, save: SaveLike): ProfileCard {
  const email = user.email ?? "";
  const forged = (save.character as { appearance?: { callsign?: string } } | null | undefined)?.appearance?.callsign?.trim();
  const meta = typeof user.user_metadata?.["callsign"] === "string" ? (user.user_metadata["callsign"] as string).trim() : "";
  const joined = user.created_at ? new Date(user.created_at) : null;
  return {
    callsign: forged || meta || (email.split("@")[0] ?? "").toUpperCase() || "OPERATOR",
    email,
    className: save.identityClass ? save.identityClass[0] + save.identityClass.slice(1).toLowerCase() : "No class yet",
    level: Math.max(1, Math.floor(save.level)),
    titles: titlesOf(save.earnedRewards),
    memberSince: joined && !Number.isNaN(joined.getTime()) ? joined.toISOString().slice(0, 10) : null,
  };
}

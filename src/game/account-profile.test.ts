import { describe, expect, test } from "bun:test";
import { claimTitleKey } from "./unique-claims";
import { friendlyAuthError, hasErrors, profileCard, titlesOf, validateSignIn, validateSignUp, validEmail } from "./account-profile";

const ok = { email: "nyx@example.com", password: "Fracture42", confirm: "Fracture42" };

describe("sign-up validation", () => {
  test("a good form has no errors", () => expect(hasErrors(validateSignUp(ok))).toBe(false));
  test("bad email, short, letters-only, digits-only and mismatched passwords each say why", () => {
    expect(validateSignUp({ ...ok, email: "nyx@" }).email).toBeTruthy();
    expect(validateSignUp({ ...ok, password: "a1", confirm: "a1" }).password).toContain("8");
    expect(validateSignUp({ ...ok, password: "onlyletters", confirm: "onlyletters" }).password).toContain("numbers");
    expect(validateSignUp({ ...ok, password: "12345678", confirm: "12345678" }).password).toContain("letters");
    const mismatch = validateSignUp({ ...ok, confirm: "Fracture43" });
    expect(mismatch.confirm).toBeTruthy();
    expect(mismatch.password).toBeUndefined();
  });
  test("email check trims and needs a real domain", () => {
    expect(validEmail(" a@b.co ")).toBe(true);
    expect(validEmail("a@b")).toBe(false);
    expect(validEmail("a b@c.com")).toBe(false);
  });
  test("sign-in only needs both fields", () => {
    expect(hasErrors(validateSignIn({ email: "nyx@example.com", password: "x" }))).toBe(false);
    expect(validateSignIn({ email: "", password: "" })).toEqual({ email: expect.any(String), password: expect.any(String) });
  });
});

describe("friendly errors", () => {
  test("known failures read as instructions, unknown ones pass through", () => {
    expect(friendlyAuthError("Invalid login credentials")).toContain("don't match");
    expect(friendlyAuthError("User already registered")).toContain("Sign in");
    expect(friendlyAuthError("Email not confirmed")).toContain("Confirm");
    expect(friendlyAuthError("email rate limit exceeded")).toContain("Too many");
    expect(friendlyAuthError("Something odd")).toBe("Something odd");
  });
});

describe("titles and the profile card", () => {
  test("Unique claimer titles come first, then the rest; junk keys are ignored", () => {
    const t = titlesOf(["title:starbreaker", claimTitleKey("dark-knight"), "weapon:x", "title:sky-sovereigns-equal", "title:odd-new-title", "title:starbreaker"]);
    expect(t).toEqual(["Claimer of " + t[0]!.slice("Claimer of ".length), "Starbreaker", "Sky Sovereign's Equal", "Odd New Title"]);
    expect(t[0]).toStartWith("Claimer of ");
  });
  test("callsign prefers the forged Operator, then sign-up metadata, then the email name", () => {
    const save = { identityClass: "HUNTER" as const, level: 12, earnedRewards: [] as string[], character: { appearance: { callsign: "NYX-7" } } };
    const user = { email: "ada@example.com", created_at: "2026-11-01T10:00:00Z", user_metadata: { callsign: "meta" } };
    expect(profileCard(user, save).callsign).toBe("NYX-7");
    expect(profileCard(user, { ...save, character: null }).callsign).toBe("meta");
    expect(profileCard({ ...user, user_metadata: null }, { ...save, character: null }).callsign).toBe("ADA");
  });
  test("class, level and join date", () => {
    const c = profileCard({ email: "a@b.co", created_at: "2026-11-01T10:00:00Z" }, { identityClass: "TITAN", level: 3.9, earnedRewards: [] });
    expect(c).toMatchObject({ className: "Titan", level: 3, memberSince: "2026-11-01", titles: [] });
    expect(profileCard({ email: "a@b.co" }, { identityClass: null, level: 0, earnedRewards: [] })).toMatchObject({ className: "No class yet", level: 1, memberSince: null });
  });
});

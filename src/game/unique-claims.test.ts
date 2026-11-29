import { describe, expect, test } from "bun:test";
import { UNIQUE_SCENARIOS } from "./unique-scenarios";
import {
  awardClaimTitle, canSummon, claimAnnouncement, claimLostBanner, claimTitle, claimWonBanner, CLAIMABLE_UNIQUES, cleanCallsign, cleanParty,
  emptyLairText, hasClaimTitle, isClaimable, markClaimSeen, parseBoard, pendingAnnouncements, STORY_LOCKED_UNIQUES, type UniqueClaim,
} from "./unique-claims";

const claim = (over: Partial<UniqueClaim> = {}): UniqueClaim => ({ uniqueId: "dark-knight", callsign: "NYX-7", party: ["NYX-7"], at: 1_000, ...over });
const boardOf = (...cs: UniqueClaim[]) => parseBoard({ claims: cs });

describe("which Uniques are claimable", () => {
  test("every lair Unique is, except raids and the story-locked one", () => {
    for (const s of UNIQUE_SCENARIOS) {
      const expected = !!(s.lair || s.lairAt) && !s.raid && !STORY_LOCKED_UNIQUES.includes(s.id);
      expect(isClaimable(s.id)).toBe(expected);
    }
    expect(isClaimable("vyrak")).toBe(true);
    expect(isClaimable("astravore")).toBe(false);
    expect(isClaimable("vaelith")).toBe(false);
    expect(isClaimable("unbroken-glass")).toBe(false);
    expect(CLAIMABLE_UNIQUES.length).toBeGreaterThanOrEqual(10);
  });
});

describe("the summon gate", () => {
  test("open until claimed, then shut for everyone", () => {
    expect(canSummon({}, "dark-knight")).toBe(true);
    const b = boardOf(claim());
    expect(canSummon(b, "dark-knight")).toBe(false);
    expect(canSummon(b, "rime-alpha")).toBe(true);
  });
  test("a non-claimable scenario is never blocked", () => {
    expect(canSummon(boardOf(claim({ uniqueId: "astravore" })), "astravore")).toBe(true);
  });
  test("the empty lair names the claimer", () => {
    expect(emptyLairText(boardOf(claim()), "dark-knight")).toContain("NYX-7");
    expect(emptyLairText({}, "dark-knight")).toBe("");
  });
});

describe("reading the board from the wire", () => {
  test("drops unknown ids, bad times, junk rows and duplicates; keeps the first", () => {
    const b = parseBoard({ claims: [
      { uniqueId: "dark-knight", callsign: "first", at: 5 },
      { uniqueId: "dark-knight", callsign: "second", at: 9 },
      { uniqueId: "nonsense", callsign: "x", at: 5 },
      { uniqueId: "rime-alpha", callsign: "x", at: -1 },
      { uniqueId: "hollow-saint", callsign: "x", at: "soon" },
      null, 7,
    ] });
    expect(Object.keys(b)).toEqual(["dark-knight"]);
    expect(b["dark-knight"]!.callsign).toBe("FIRST");
  });
  test("not an object or no claims array gives an empty board", () => {
    expect(parseBoard(null)).toEqual({});
    expect(parseBoard({ claims: "no" })).toEqual({});
  });
  test("callsigns are cleaned and parties capped at four, claimer first, no duplicates", () => {
    expect(cleanCallsign("  <b>rook</b> 9! ")).toBe("BROOKB 9");
    expect(cleanCallsign("")).toBe("OPERATOR");
    expect(cleanParty("A", ["b", "A", "c", "d", "e", "f"])).toEqual(["A", "B", "C", "D"]);
  });
});

describe("what every player sees", () => {
  test("party credit reads naturally", () => {
    expect(claimWonBanner(claim())).toContain("NYX-7 defeated");
    expect(claimWonBanner(claim({ party: ["NYX-7", "ROOK"] }))).toContain("NYX-7 and 1 ally");
    expect(claimWonBanner(claim({ party: ["NYX-7", "A", "B"] }))).toContain("NYX-7 and 2 allies");
    expect(claimLostBanner(claim())).toContain("claimed");
    expect(claimAnnouncement(claim())).toContain("gone for good");
  });
  test("the announcement shows once per save and never to the claimer", () => {
    const c = claim();
    const b = boardOf(c);
    const fresh = { earnedRewards: [] as string[] };
    expect(pendingAnnouncements(fresh, b)).toHaveLength(1);
    expect(pendingAnnouncements(markClaimSeen(fresh, "dark-knight"), b)).toHaveLength(0);
    expect(pendingAnnouncements(awardClaimTitle(fresh, "dark-knight"), b)).toHaveLength(0);
  });
  test("announcements come oldest first", () => {
    const b = boardOf(claim({ uniqueId: "rime-alpha", at: 50 }), claim({ at: 10 }));
    expect(pendingAnnouncements({ earnedRewards: [] }, b).map((c) => c.uniqueId)).toEqual(["dark-knight", "rime-alpha"]);
  });
});

describe("the claim title", () => {
  test("is awarded once and survives as a key", () => {
    const p = { earnedRewards: [] as string[] };
    const a = awardClaimTitle(p, "dark-knight");
    expect(hasClaimTitle(a, "dark-knight")).toBe(true);
    expect(awardClaimTitle(a, "dark-knight")).toBe(a);
    expect(hasClaimTitle(a, "rime-alpha")).toBe(false);
    expect(claimTitle("dark-knight")).toStartWith("Claimer of ");
  });
});

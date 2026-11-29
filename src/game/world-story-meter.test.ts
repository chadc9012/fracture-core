import { describe, expect, test } from "bun:test";
import { cleanGiven, foldFirsts, MAX_GIVEN, stageOf, summarize } from "./world-story-meter";

describe("world story", () => {
  test("stages turn at the Godot build's thresholds", () => {
    expect(stageOf(0)).toBe(0);
    expect(stageOf(999)).toBe(0);
    expect(stageOf(1000)).toBe(1);
    expect(stageOf(25000)).toBe(3);
    expect(stageOf(1e9)).toBe(4);
  });

  test("a save's share is a clean whole number, capped", () => {
    expect(cleanGiven({ points: 12.7 })).toBe(12);
    expect(cleanGiven({ points: -5 })).toBe(0);
    expect(cleanGiven({ points: "lots" })).toBe(0);
    expect(cleanGiven({ points: 1e12 })).toBe(MAX_GIVEN);
    expect(cleanGiven(null)).toBe(0);
  });

  test("the earliest Legendary of a blueprint is the world's first", () => {
    const w = foldFirsts({}, { "bp:ember-staff": { at: 200, callsign: "kestrel", name: "Dawnsplitter" } });
    foldFirsts(w, { "bp:ember-staff": { at: 100, callsign: "ace", name: "First Light" }, "bad key!": { at: 1 } });
    foldFirsts(w, { "bp:ember-staff": { at: 300, callsign: "late" } });
    expect(w["bp:ember-staff"]).toEqual({ at: 100, callsign: "ACE", name: "First Light" });
    expect(Object.keys(w)).toEqual(["bp:ember-staff"]);
  });

  test("the world's total sums every save", () => {
    const s = summarize([{ ws: { points: 600 } }, { ws: { points: 500 } }, { ws: null }, { ff: { "bp:x": { at: 5, callsign: "z" } } }]);
    expect(s.points).toBe(1100);
    expect(s.stage).toBe(1);
    expect(s.contributors).toBe(2);
    expect(s.firsts["bp:x"]?.callsign).toBe("Z");
  });
});

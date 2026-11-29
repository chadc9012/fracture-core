// @ts-ignore bun:test has no types in this project's tsconfig
import { afterEach, describe, expect, it } from "bun:test";
import { createSim, summonScenarioBoss } from "./sim";
import { scenarioById } from "./unique-scenarios";
import { parseBoard, setLiveBoard } from "./unique-claims";

afterEach(() => setLiveBoard({}));

describe("the summon gate in the sim", () => {
  it("summons an unclaimed Unique", () => {
    const sim = createSim();
    expect(summonScenarioBoss(sim, scenarioById("dark-knight")!, 0, 0)).toBe(true);
    expect(sim.machines.some((m) => m.alive && m.boss && m.scenarioId === "dark-knight")).toBe(true);
  });
  it("refuses a claimed Unique, tells the player who claimed it, and spawns nothing", () => {
    setLiveBoard(parseBoard({ claims: [{ uniqueId: "dark-knight", callsign: "nyx-7", at: 1000 }] }));
    const sim = createSim();
    expect(summonScenarioBoss(sim, scenarioById("dark-knight")!, 0, 0)).toBe(false);
    expect(sim.machines.some((m) => m.alive && m.scenarioId === "dark-knight")).toBe(false);
    expect(JSON.stringify(sim.alerts ?? sim)).toContain("NYX-7");
  });
  it("one claim does not close another Unique", () => {
    setLiveBoard(parseBoard({ claims: [{ uniqueId: "dark-knight", callsign: "nyx-7", at: 1000 }] }));
    expect(summonScenarioBoss(createSim(), scenarioById("rime-alpha")!, 0, 0)).toBe(true);
  });
  it("a raid boss and a story Unique are never gated", () => {
    setLiveBoard(parseBoard({ claims: [{ uniqueId: "vaelith", callsign: "x", at: 1 }, { uniqueId: "astravore", callsign: "x", at: 1 }] }));
    expect(summonScenarioBoss(createSim(), scenarioById("vaelith")!, 0, 0)).toBe(true);
    expect(summonScenarioBoss(createSim(), scenarioById("astravore")!, 0, 0)).toBe(true);
  });
});

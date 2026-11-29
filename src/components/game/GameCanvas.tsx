import { EMPTY_FLEET } from "@/game/fleet";
import "./text-font";
import { CANTOR_SCENARIO_ID, applyCantorKill } from "@/game/ashen-choir-raid";
import { ASTRAVORE_SCENARIO_ID, applyAstravoreKill, hasStarbreaker, hollowStarNews } from "@/game/hollow-star-raid";
import { FOUND_KEY as STORM_FOUND, stormPrompt, stormStep } from "@/game/storm-quests";
import { DANCE_VENUES, danceBest, recordDance } from "@/game/dance";
import { DanceFloor } from "./DanceFloor";
import { ARCADE_VENUES, arcadeBest, recordArcade } from "@/game/arcade";
import { ArcadeCabinet } from "./ArcadeCabinet";
import "@/game/venue-doors";
import { recordVenueVisit, venueDialogue, venueStanding } from "@/game/nightlife";
import { renderCounts, canvasWhy, setterCalls, recordSubtree } from "@/game/perf-counters";
import { Profiler, type ProfilerOnRenderCallback } from "react";
const onProf: ProfilerOnRenderCallback = (id, _phase, actualMs) => recordSubtree(id, actualMs);
import { Canvas, useThree } from "@react-three/fiber";
import { PerformanceMonitor } from "@react-three/drei";
import { WorldLoading } from "./WorldLoading";
import { WorldMountedSignal } from "./WorldMountedSignal";
import { Bloom, ChromaticAberration, DepthOfField, EffectComposer, Noise, SMAA, SSAO } from "@react-three/postprocessing";
import { GritGrade } from "./GritGrade";
import { cssGrade, gradeFor, gradeRegionAt } from "@/game/color-grade";
import * as THREE from "three";
import { Suspense, useCallback, useEffect, useMemo, useRef, useState } from "react";

import { appearanceById, classById, subclassById, type AppearanceDefinition, type ClassId, type SubclassId } from "@/game/loadout";
import { NEON_FLAT, NEON_SITE, REGIONS, RIVERDALE } from "@/game/world";
import { walkHeight } from "@/game/terrain";
import type { VehicleId } from "@/game/vehicles";
import { STARTER_VEHICLES, VEHICLES, vehicleAcquisition } from "@/game/vehicles";
import { Button } from "@/components/ui/button";
import type { RenderTier } from "@/game/performance";
import { PHONE_DPR, gameModeProfile, readOsGameMode, phoneTier, defaultFrameRate, dprDown, dprFloor, dprUp, effectiveTier, frameInterval, monitorBounds, onDecline as governDecline, type FrameRate } from "@/game/quality-governor";
import { isTouchDevice, markTouchDocument } from "@/game/client-input";
import { MissionCinematic } from "./MissionCinematic";
import { applyRaceResult, difficultyLocked, isRaceActivity, raceById, worldPoint as raceWorldPoint, type Difficulty } from "@/game/racing";
import { discoveryById, discoveryOfDef, reveal as revealDiscoveries } from "@/game/discoveries";
import { activityById, pointWorld, startActivity, completeActivity, abandonRun, type ActivityDef, type Run as ActivityRun } from "@/game/activities";
import { ActivityTracker, ActivityResultPanel, type ActivityResult } from "./ActivityHud";
import { CAMPAIGN_CHAIN } from "@/game/campaign-cinematics";
import { bossCineFor, BOSS_CINE_CHAIN, type BossCineMoment } from "@/game/campaign-cine-triggers";
import { shouldPlay as shouldPlayCine, markPlayed as markCinePlayed } from "@/game/cinematics";
import { undiscoveredNear, discoverLandmarks, isLandmarkKnown } from "@/game/landmarks";
import { ruinById, discoverNearby, canEvolve, evolveWeapon, isWeapon, ABILITY_RULES, EVOLVE_POWER_BONUS, EVOLVE_MIN_LEVEL, EVOLVE_CATALYSTS, EVOLVE_ELEMENT_AMOUNT } from "@/game/weapon-evolution";
import { HUD } from "./HUD";
import { SPAWN, Scene, type HudState } from "./Scene";
import { loadSpot, resumeSpot, saveSpot } from "@/game/resume-spot";
import { OPENING_FLOOR, OPENING_SKIPPED, WAKE_AT, finishOpening, openingPhase, skipOpening, startsInResidences, streetOutside } from "@/game/story-start";
import { BREACH_OBJECTIVE, advanceBreach, breachHint, breachPowers, startBreach, type BreachEvent, type BreachRun, type BreachState, type Powers } from "@/game/breach";
import { EVAC_DONE } from "@/game/residence-life";
import { keyName } from "@/game/bindings";
import { WorldErrorBoundary } from "./WorldErrorBoundary";
import { GraphicsGuard } from "./GraphicsGuard";
import { CinematicGrade } from "./CinematicGrade";
import { StartMenu, type Deployment } from "./StartMenu";
import { perfFlags } from "@/game/perf-flags";
import { TouchControls } from "./TouchControls";
import { SkateShop } from "./SkateShop";
import { KillPlaylistPlayer } from "./KillPlaylist";
import { ConsumableHud } from "./ConsumableHud";
import { DashHud } from "./DashHud";
import { GrenadeHud } from "./GrenadeHud";
import { NexChip } from "./NexChip";
import { activeBuffs } from "@/game/client-input";
import { useStim, type ConsumableId } from "@/game/stash";
import { SettingsWindow, DEFAULT_SETTINGS, type GameSettings } from "./SettingsWindow";
import { BootSequence } from "./BootSequence";
import { MainMenu } from "./MainMenu";
import { OperatorRoster } from "./OperatorRoster";
import { launchDestination } from "@/game/launch-flow";
import { bootSeen, evaluateSave, markBootSeen } from "@/game/startup";
import { DeploymentBriefing } from "./DeploymentBriefing";
import { RaidStrategyPanel } from "./RaidStrategyPanel";
import { EMPTY_RETICLE } from "@/game/crosshair";
import { EMPTY_STRATAGEM_HUD } from "@/game/stratagems";
import { OperationsHub } from "./OperationsHub";
import { ZoneAnalysisPanel } from "./ZoneAnalysisPanel";
import { CloudSavePanel } from "./CloudSavePanel";
import { StarMap, type DeployTarget } from "./StarMap";
import { TransitOverlay } from "./TransitOverlay";
import { swapAt, totalSeconds, transitPlan, type TransitPlan } from "@/game/transit";
import { ArsenalLoadouts } from "./ArsenalLoadouts";
import { SaveManager } from "./SaveManager";
import { claimBossBounty } from "@/game/activity-payouts";
import { payStunts } from "@/game/stunts";
import { payWorldBoss } from "@/game/world-boss";
import { payFine } from "@/game/civic-security";
import { buyPenthouseNex, ownsPenthouseNex, publishPenthouse } from "@/game/casino-property";
import { nexBalance } from "@/game/nex";
import { attend, happeningAt } from "@/game/city-happenings";
import { getRaidLaunchTier } from "@/game/raid-launch";
import { adjustRep, EMPTY_LIVING } from "@/game/living-world";
import { buyPenthouseUpgrade, ownedUpgrades } from "@/game/penthouse-upgrades";
import { activeLoadout, rewardMission, loadProgression, rewardVehicle, saveProgression, type PlayerProgression } from "@/game/progression";
import { RENDER_PRESETS, defaultTierForGpu, detectGpuRenderer, isFlagshipMobile } from "@/game/performance";
import { classBuild } from "@/game/live-build";
import { persistCharacter } from "@/game/deployment/saveCharacter";
import { withTimeout } from "@/game/with-timeout";
import { bodyTypeOr, type BodyType } from "@/game/operators";
import { nodeById } from "@/game/ability-network";
import { questEventsFromHud, NEW_QUEST_SIGNALS } from "@/game/quest-signals";
import { brokenSignalReady, hasVehicle } from "@/game/mission-gates";
import { firstMissionHud, freshProgression, hudIdentity, reconcileRuns, reconcileTutorial, sameSession, sessionFromProgression, shouldPlayIntro, tutorialForEntry, withIntroSeen, withTutorialRun, type OperatorSession } from "@/game/session-restore";
import { beginNewGame, currentUserId } from "@/game/save-slots";
import { advanceTutorial, FIRST_TUTORIAL, type TutorialEvent, type TutorialState } from "@/game/onboarding";
import { OnboardingSignal } from "./OnboardingSignal";
import { IntroCinematic } from "./IntroCinematic";
import { introTotalSeconds } from "@/game/intro";
import { VictoryReport } from "./VictoryReport";
import { ScenarioRewardCards } from "./ScenarioRewardCards";
import { StoryDialogue } from "./StoryDialogue";
import { applyBossStoryEvent, bossDialogueDue, bossObjective, bossStoryFor, type BossStoryId, type StoryLine } from "@/game/boss-stories";
import { TRUTH_DIALOGUE, ARTIFACT_DIALOGUE, applyVaelithEvent, dialogueDue, grantVaelithRewards, objectiveFor, type StoryWorldEvent } from "@/game/vaelith";
import type { DialogueGraph, StoryState } from "@/game/story";
import { idleAbilityHud } from "@/game/ability-hud";
import { grantScenarioReward, planScenarioRewardCards, type RewardCard } from "@/game/scenario-loot";
import { scenarioById } from "@/game/unique-scenarios";
import { claimDrops } from "@/game/inventory";
import { brandAshenMark, markAnnouncementSeen, slainAt, worldAnnouncement, worldFirstBanner, VYRAK as SOVEREIGN, type WorldFirst } from "@/game/sky-sovereign";
import { awardClaimTitle, claimAnnouncement, claimLostBanner, claimWonBanner, cleanCallsign, isClaimable, markClaimSeen, pendingAnnouncements } from "@/game/unique-claims";
import { claimUnique, refreshClaimBoard } from "@/game/unique-claims-client";
import { ShopWindow } from "./ShopWindow";
import { HousingPanel } from "./HousingPanel";
import { interiorById } from "@/game/interiors";
import { LivingNpcPanel, LivingTracker } from "./LivingNpcPanel";
import { resolveLivingEvent } from "@/game/living-events";
import { PLEDGE_KEY, recordCityKills, recordReach } from "@/game/living-npcs";
import { claimSecret } from "@/game/secrets";
import { claimHeart, recordRelicKills } from "@/game/godforge";
import { ForgePanel } from "./ForgePanel";
import { GaragePanel } from "./GaragePanel";
import { RealEstateStore } from "./RealEstateStore";
import { deedById, garageAt, ownsDeed, parkVehicle, parkedAt, unparkVehicle } from "@/game/residence-deeds";
import { bayPose, residences } from "@/game/residences";
import { onVehicleEnter, onVehicleExit, requestDriveOut } from "@/game/vehicle-request";
import { fleetById as fleetEntry, setActiveFleet as makeActiveFleet } from "@/game/fleet";
import { GARAGES, type GarageId } from "@/game/fleet";
import { ACTIVITY_COLOR, ACTIVITY_LABEL, CHALLENGES, recordPatrolKills } from "@/game/map-activities";
import { applyNemesisKill, applyPlayerDeath } from "@/game/nemesis";
import type { LivingEmit } from "@/game/living-runtime";
import type { WasteEmit } from "@/game/wasteland-runtime";
import type { DescentEmit } from "@/game/descent-runtime";
import { claimDescentClear, claimTierLoot } from "@/game/descent-run";
import { dungeonById } from "@/game/fracture-gates";
import { DescentTracker } from "./DescentTracker";
import { TransitPanel, type TripBooking } from "./TransitPanel";
import { FlightCabinOverlay, type FlightRide } from "./FlightCabin";
import { PhantomHangar } from "./PhantomHangar";
import { JOURNEY_SECONDS } from "@/game/flight-journey";
import { completePhantomFlight, headingBetween, phantomFlightBlock, phantomOf } from "@/game/phantom-jet";
import { hasVisited, recordVisit, START_WORLD } from "@/game/travel";
import { ResidencePanels } from "./ResidencePanels";
import { worldName } from "@/game/planet";
import { resolveDerby, resolveRally, resolveVault } from "@/game/wasteland-activities";
import { InventoryWindow } from "./InventoryWindow";
import { CharacterScreen } from "./CharacterScreen";
import { MissionBannerView } from "./MissionBannerView";
import { bannerFor, type MissionBanner } from "@/game/mission-banner";
import { WorldAtlas } from "./WorldAtlas";
import { BrokenSignalOverlay } from "./BrokenSignalOverlay";
import { AwakeningOverlay } from "./AwakeningOverlay";
import { armorLook } from "@/game/armor-look";
import { applyMissionCompletion, restoreMission, withMissionRun } from "@/game/missions/persistence";
import { advanceAwakening, AWAKENING, type AwakeningEvent, type AwakeningRun } from "@/game/missions/awakening";
import { normalizeBindings } from "@/game/bindings";
import { advanceMission, BROKEN_SIGNAL, type MissionEvent, type MissionRun } from "@/game/missions/broken-signal";
import { advanceMission as advanceBlackout, BLACKOUT_PROTOCOL, type MissionEvent as BlackoutEvent, type MissionRun as BlackoutRun } from "@/game/missions/blackout-protocol";
import { BlackoutProtocolOverlay } from "./BlackoutProtocolOverlay";
import { advanceMission as advanceRelay, DROWNED_RELAY, type MissionEvent as RelayEvent, type MissionRun as RelayRun } from "@/game/missions/drowned-relay";
import { DrownedRelayOverlay } from "./DrownedRelayOverlay";
import { carriedWeapons } from "@/game/weapons";
import { advanceMission as advanceCoreNode, CORE_NODE, coreNodeReady, factionOf, REVEAL_GRAPH, type MissionEvent as CoreNodeEvent, type MissionRun as CoreNodeRun } from "@/game/missions/core-node";
import { CoreNodeOverlay } from "./CoreNodeOverlay";
import { advanceMission as advanceZone, initialRun as zoneInitial, zoneMissionReady, ZONE_MISSION_IDS, type MissionEvent as ZoneEvent, type MissionRun as ZoneRun, type ZoneMissionId } from "@/game/missions/zone-missions";
import { ZoneMissionOverlay } from "./ZoneMissionOverlay";
import { advanceMission as advanceArray, SOLAR_ARRAY, type MissionEvent as ArrayEvent, type MissionRun as ArrayRun } from "@/game/missions/solar-array";
import { SolarArrayOverlay } from "./SolarArrayOverlay";
import { advanceMission as advanceNeonCore, STITCHED_NEON_CORE, type MissionEvent as NeonCoreEvent, type MissionRun as NeonCoreRun } from "@/game/missions/stitched-neon-core";
import { StitchedNeonCoreOverlay } from "./StitchedNeonCoreOverlay";
import { advanceMission as advanceDescent, DESCENT_PROTOCOL, type MissionEvent as DescentEvent, type MissionRun as DescentRun } from "@/game/missions/descent-protocol";
import { DescentProtocolOverlay } from "./DescentProtocolOverlay";
import { AIRLOCK_REACH, REACTOR_REACH } from "@/game/thalassia-sectors";
import { advanceMission as advanceSystemCore, SYSTEM_CORE, type MissionEvent as SystemCoreEvent, type MissionRun as SystemCoreRun } from "@/game/missions/system-core";
import { SystemCoreOverlay } from "./SystemCoreOverlay";
import { finishActiveQuest, gameTick, reconcileQuests, survivalTickIsNoop, QUESTS } from "@/game/quests";
import { QuestTracker } from "./QuestTracker";
import { dialogueFor, revisitDialogueFor, type DialogueLine } from "@/game/dialogue";
import { DialogueOverlay } from "./DialogueOverlay";
import { EndingOverlay, endingTierFor } from "./EndingOverlay";
import { DeathOverlay } from "./DeathOverlay";
import { unlockAudio, playEnding, playLevelUp, playNovaUnlock, setVolume, setMixVolumes } from "@/game/audio";
import { Minimap } from "./Minimap";
import { grantXP } from "@/game/xp";
import { switchOperator } from "@/game/operator-pockets";
import type { WorldSim } from "@/game/sim";
import { LevelUpOverlay } from "./LevelUpOverlay";
import { PerfOverlay, PerfSampler } from "./PerfOverlay";
import { ForestAssetStatus } from "./ForestAssetStatus";
import { VoiceSubtitle } from "./VoiceSubtitle";
import { Director } from "./Director";
import { ARENA_POINT, ARENA_RADIUS, CRUCIBLE_LOCKED } from "@/game/crucible";
import { arenaById, spawnPoint, toWorld } from "@/game/killbox-arenas";
import { installArena } from "@/game/killbox-arena-install";
import { PVP_MODES, rankedDelta, rankedKey } from "@/game/pvp";
import { configureVoice, speakVoice, stopVoice } from "@/game/voice-director";
import { recapDue, recapLine } from "@/game/retention";
import { localSavedAt } from "@/game/cloud-save";
import { lootCaches, openCache, isOpenedToday, RARITY_HEX } from "@/game/loot-caches";
import { HudRail, HudRails } from "./HudRail";
import { SiteBanner } from "./SiteBanner";
import { VenuePanel } from "./VenuePanel";
import { VenueTalk } from "./VenueTalk";
import { FourBeatDance } from "./FourBeatDance";
import { CAST, FOURBEAT_BPM, NEXUS_DINER, claimChallenges, claimDiscovery, orderSpecial, recordFact, recordTalk, rewardText, type Topic } from "@/game/venue-life";

// Keep gameplay optics crisp: chromatic fringing is a barely-visible edge accent, not a constant blur.
const CA_OFFSET = new THREE.Vector2(0.00025, 0.00025);
const START = REGIONS.find((r) => r.id === "nexus")!;

const initial: HudState = {
  region: START.name,
  regionId: START.id,
  sub: START.sub,
  kind: START.kind,
  difficulty: START.difficulty,
  rules: START.rules,
  phase: "Day",
  clock: "06:43",
  dayT: 0.36,
  speed: 0,
  mode: "foot",
  owner: "vanguard",
  challenger: "syndicate",
  progress: 0,
  contested: false,
  instability: 0,
  gravity: 26,
  hp: 100,
  credits: 0,
  cargo: 0,
  kills: 0,
  elevation: 0,
  traction: 1,
  alerts: [],
  threat: 20,
  heat: 0,
  coreHp: 100,
  trend: "reading the world",
  missions: [],
  inspector: null,
  markers: [],
  threats: [],
  px: 0,
  pz: 0,
  yaw: 0,
  structure: { standing: 0, total: 0, lastEvent: "" },
  diving: false,
  oxygen: 100,
  depth: 0,
  underwaterState: "SURFACE",
  sector: "",
  hullStress: 0,
  coolant: "",
  breachAge: 1e9,
  heatLevel: 1,
  heatLabel: "MONITORED",
  heatResponse: "Patrol units aware of your position",
  vehicleStage: "NOMINAL",
  parkourChain: 0,
  nexusDetection: "GREEN",
  nexusLockdownTier: "MONITORING",
  nexusLockdownLabel: "MONITORING",
  nexusLockdownResponse: "Passive surveillance sweep",
  hacking: false,
  hackProgress: 0,
  insideInterior: null,
  homeSpot: null,
  liftCall: false,
  resident: null,
  interiorName: "",
  interiorOpen: true,
  zoneTier: "STABLE",
  justDied: 0,
  deathCause: "",
  deathCargoLost: 0,
  deaths: 0,
  bossHud: null,
  emergencyQuest: null,
  weaponHeat: 0,
  overheated: false,
  loot: [],
  view: "first",
  aimLocked: false,
  aiming: false,
  meleeTime: 0,
  weaponName: "Auto Rifle",
  weaponSlot: 1,
  ammo: [],
  reloading: 0,
  weaponWheel: false,
  weaponSwitched: 0,
  controller: false,
  bloom: 0,
  hitMarker: false,
  reticle: EMPTY_RETICLE,
  playerClass: "TITAN",
  subclassName: "Shield Titan",
  callsign: "BASTION-01",
  abilities: idleAbilityHud("TITAN"),
  firstMissionComplete: false,
  weather: "Rain mist",
  environment: "",
  hazardWarning: "",
  stratagem: EMPTY_STRATAGEM_HUD,
  streamTier: "ACTIVE · neighbors reduced · distant dormant",
  vehicleUnlocked: false,
  vehicleName: "No vehicle unlocked",
  vehicleDomain: "LAND",
  vehicleWeapon: "Ram bar + roof repeater",
  vehicleSeats: 2,
  shield: 100,
  energy: 0,
  stability: 55,
  blocking: false,
  domeTime: 0,
  titanFeedback: "",
  liveEnergy: 100,
  liveEffect: "",
  enemyResponse: "Scanning loadout",
  momentum: 0,
  ownership: REGIONS.map((r) => ({
    id: r.id,
    name: r.name,
    owner: r.id === "nexus" ? "vanguard" : r.kind === "fracture" || r.kind === "core" ? "overseer" : "syndicate",
  })),
};

/** The in-game setting or the OS-level preference, whichever asks for less motion. */
const prefersReduced = (setting?: boolean) => !!setting || (typeof window !== "undefined" && typeof window.matchMedia === "function" && window.matchMedia("(prefers-reduced-motion: reduce)").matches);

/** useState whose setter bumps a per-name call counter (F3 "setters called" line). Same stable setter identity; remove with the F3 line. */
function useCountedState<T>(name: string, initial: T | (() => T)): [T, React.Dispatch<React.SetStateAction<T>>] {
  const [value, set] = useState<T>(initial);
  const counted = useMemo<React.Dispatch<React.SetStateAction<T>>>(() => (v) => { setterCalls[name] = (setterCalls[name] ?? 0) + 1; set(v); }, [name]);
  return [value, counted];
}

/** the save key for a ranked match's result (pvp.ts rankedKey), or nothing for any other activity */
function rankedResultKey(def: { stages: readonly { kind: string; mode?: string }[] }, run: { startedAt: number; progress?: number; theirScore?: number }, won: boolean): string | null {
  const stage = def.stages.find((o) => o.kind === "pvp"), m = stage?.mode ? PVP_MODES[stage.mode as keyof typeof PVP_MODES] : undefined;
  if (!m?.ranked) return null;
  return rankedKey(run.startedAt, rankedDelta(won, run.progress ?? 0, run.theirScore ?? 0, m.target));
}

/** the world's first kill of Vyrak (src/routes/api/world-firsts.ts); null offline or on any failure */
async function fetchWorldFirst(): Promise<WorldFirst> {
  try {
    const r = await fetch("/api/world-firsts?id=vyrak");
    if (!r.ok) return null;
    const j = (await r.json()) as { first?: WorldFirst };
    return j.first ?? null;
  } catch { return null; }
}

export function GameCanvas() {
  renderCounts.canvas++;
  const [hud, setHud] = useCountedState<HudState>("hud", initial);
  const [phase, setPhase] = useCountedState<"boot" | "title" | "roster" | "hub" | "loadout" | "briefing" | "world">("phase", () => (bootSeen() ? "title" : "boot"));
  const [pendingDeployment, setPendingDeployment] = useCountedState<Deployment | null>("pendingDeployment", null);
  const [menuOpen, setMenuOpen] = useCountedState("menuOpen", false);
  const [settings, setSettings] = useCountedState<GameSettings>("settings", DEFAULT_SETTINGS);
  // frame pacing (quality-governor.ts): phones run a steady 30 by default at a fixed, sharper resolution
  const touchScreen = useMemo(() => typeof window !== "undefined" && isTouchDevice(), []);
  useEffect(() => markTouchDocument(), []); // hydration can drop the class set at import
  const [adaptiveDpr, setAdaptiveDpr] = useCountedState("adaptiveDpr", touchScreen ? PHONE_DPR : 1.5);
  // Samsung Game Booster / Android game mode (MainActivity sets window.__wfGameMode and fires "wf-gamemode")
  const [osGameMode, setOsGameMode] = useState(readOsGameMode);
  useEffect(() => { const on = () => setOsGameMode(readOsGameMode()); window.addEventListener("wf-gamemode", on); on(); return () => window.removeEventListener("wf-gamemode", on); }, []);
  const modeProfile = gameModeProfile(osGameMode);
  const frameRate: FrameRate = settings.frameRate ?? (touchScreen ? modeProfile.frameRate : defaultFrameRate(false));
  const [lowPerf, setLowPerf] = useCountedState("lowPerf", false);
  // automatic quality step-down (quality-governor.ts): session-only cap, never changes the saved setting
  const [autoCap, setAutoCap] = useCountedState<RenderTier | null>("autoCap", null);
  const lastStepAt = useRef(0);
  const [qualityNotice, setQualityNotice] = useCountedState<string | null>("qualityNotice", null);
  // dev-only (?dev=1&tier=HIGH): pin the render tier and switch off the automatic step-down, so screenshots from a software renderer
  // show what a real GPU at that tier draws instead of the governor's emergency LOW
  const devTier = useMemo<RenderTier | null>(() => { if (typeof window === "undefined") return null; const q = new URLSearchParams(window.location.search); const t = q.get("tier"); return q.get("dev") === "1" && (t === "LOW" || t === "MEDIUM" || t === "HIGH" || t === "ULTRA") ? t : null; }, []);
  const liveTier = devTier ?? effectiveTier(phoneTier(settings.renderTier, touchScreen), autoCap);
  const liveSettings = useMemo(() => ({ ...settings, renderTier: liveTier }), [settings, liveTier]);
  useEffect(() => {
    try {
      const savedSettings = window.localStorage.getItem("world-fracture-settings");
      if (savedSettings) {
        const parsed = JSON.parse(savedSettings) as Partial<GameSettings>;
        // one-time: flagship phones that were put on LOW by the old first-run rule (Adreno was "weak") move up to MEDIUM
        if (!window.localStorage.getItem("world-fracture-tier-flagship-v1")) {
          window.localStorage.setItem("world-fracture-tier-flagship-v1", "1");
          if (parsed.renderTier === "LOW" && isFlagshipMobile(detectGpuRenderer())) parsed.renderTier = "MEDIUM";
        }
        setSettings((current) => ({ ...current, ...parsed }));
      }
      else { const tier = defaultTierForGpu(detectGpuRenderer()); setSettings((current) => ({ ...current, renderTier: tier })); }
    } catch { /* keep safe defaults */ }
    const saved = window.localStorage.getItem("world-fracture-camera");
    if (saved === "third") setSettings((current) => ({ ...current, firstPersonDefault: false }));
    const vol = Number(window.localStorage.getItem("world-fracture-volume"));
    if (window.localStorage.getItem("world-fracture-volume") !== null && Number.isFinite(vol)) setSettings((current) => ({ ...current, volume: Math.min(1, Math.max(0, vol)) }));
    try { const m = window.localStorage.getItem("world-fracture-mix"); if (m) { const p = JSON.parse(m) as { music?: number; sfx?: number; voice?: number; spoken?: boolean; amb?: number; abil?: number; mute?: GameSettings["mute"] }; const c = (n: unknown, fallback = 1) => (typeof n === "number" && Number.isFinite(n) ? Math.min(1, Math.max(0, n)) : fallback); setSettings((current) => ({ ...current, musicVolume: c(p.music), sfxVolume: c(p.sfx), voiceVolume: c(p.voice, 0.85), spokenDialogue: p.spoken ?? true, ambienceVolume: c(p.amb), abilityVolume: c(p.abil), mute: p.mute ?? {} })); } } catch { /* keep defaults */ }
    try { const b = window.localStorage.getItem("world-fracture-bindings"); if (b) setSettings((current) => ({ ...current, bindings: normalizeBindings(JSON.parse(b)) })); } catch { /* keep defaults */ }
  }, []);
  // menu volume sliders drive the real audio buses (master + music/sfx/ambience/ability mix, honoring mute toggles)
  useEffect(() => { setVolume(settings.volume ?? 0.7); }, [settings.volume]);
  useEffect(() => { const m = settings.mute ?? {}; setMixVolumes(m.music ? 0 : settings.musicVolume ?? 1, m.sfx ? 0 : settings.sfxVolume ?? 1, m.ambience ? 0 : settings.ambienceVolume ?? 1, m.abilities ? 0 : settings.abilityVolume ?? 1); }, [settings.musicVolume, settings.sfxVolume, settings.ambienceVolume, settings.abilityVolume, settings.mute]);
  const updateSettings = (next: GameSettings) => {
    window.localStorage.setItem("world-fracture-settings", JSON.stringify(next));
    if (next.volume !== settings.volume && next.volume !== undefined) window.localStorage.setItem("world-fracture-volume", String(next.volume));
    if (next.ambienceVolume !== settings.ambienceVolume || next.abilityVolume !== settings.abilityVolume || next.mute !== settings.mute || next.musicVolume !== settings.musicVolume || next.sfxVolume !== settings.sfxVolume || next.voiceVolume !== settings.voiceVolume || next.spokenDialogue !== settings.spokenDialogue) window.localStorage.setItem("world-fracture-mix", JSON.stringify({ music: next.musicVolume ?? 1, sfx: next.sfxVolume ?? 1, voice: next.voiceVolume ?? 0.85, spoken: next.spokenDialogue ?? true, amb: next.ambienceVolume ?? 1, abil: next.abilityVolume ?? 1, mute: next.mute ?? {} }));
    if (next.firstPersonDefault !== settings.firstPersonDefault) window.localStorage.setItem("world-fracture-camera", next.firstPersonDefault ? "first" : "third");
    if (next.bindings !== settings.bindings) window.localStorage.setItem("world-fracture-bindings", JSON.stringify(next.bindings));
    setSettings(next);
  };
  useEffect(() => configureVoice({ enabled: settings.spokenDialogue ?? true, volume: (settings.volume ?? 0.7) * (settings.voiceVolume ?? 0.85) }), [settings.spokenDialogue, settings.voiceVolume, settings.volume]);
  useEffect(() => {
    document.documentElement.classList.toggle("reduce-game-motion", settings.reducedMotion ?? false);
    document.documentElement.classList.toggle("high-contrast-hud", settings.highContrastHud ?? false);
    document.documentElement.classList.toggle("wf-clean-hud", settings.cleanHud ?? true);
    return () => {
      document.documentElement.classList.remove("reduce-game-motion", "high-contrast-hud", "wf-clean-hud");
    };
  }, [settings.reducedMotion, settings.highContrastHud, settings.cleanHud]);
  useEffect(() => { if (menuOpen) stopVoice(); }, [menuOpen]);
  const [vehicleId, setVehicleId] = useCountedState<VehicleId>("vehicleId", "scrap-interceptor");
  const [garageOpen, setGarageOpen] = useCountedState("garageOpen", false);
  const [inventoryOpen, setInventoryOpen] = useCountedState("inventoryOpen", false);
  /** Destiny-style character menu (CharacterScreen.tsx): Tab / F1, or the HUD inventory button */
  const [characterOpen, setCharacterOpen] = useState(false);
  const [shopOpen, setShopOpen] = useCountedState<string | null>("shopOpen", null);
  const shopNearRef = useRef<string | null>(null);
  /** Living World talk panel (LivingNpcPanel.tsx): the NPC id being talked to, and the latest Living World message */
  const [npcOpen, setNpcOpen] = useState<string | null>(null);
  const npcNearRef = useRef<string | null>(null);
  /** godforge.ts: Vael's forge panel, and whether she is in reach */
  const [forgeOpen, setForgeOpen] = useState(false);
  const vaelNearRef = useRef(false);
  /** fleet.ts: the garage base panel and the base in reach */
  const [basePanel, setBasePanel] = useState<GarageId | null>(null);
  /** the property agent's store: open on a listing (null = just the store) */
  const [realty, setRealty] = useState<{ start: string | null } | null>(null);
  const residenceNearRef = useRef<string | null>(null);
  const [skateOpen, setSkateOpen] = useState(false);
  const [housingOpen, setHousingOpen] = useState<"HOMES" | "DECORATE" | null>(null);
  const skateNearRef = useRef(false);
  const garageNearRef = useRef<GarageId | null>(null);
  const [livingToast, setLivingToast] = useState<string | null>(null);
  /** nemesis picked on the map: it ambushes right after the drop (living-runtime.ts) */
  const [summonNemesis, setSummonNemesis] = useState<string | null>(null);
  const toastTimer = useRef<number | undefined>(undefined);
  const showLivingToast = useCallback((text: string) => { if (!text) return; setLivingToast(text); window.clearTimeout(toastTimer.current); toastTimer.current = window.setTimeout(() => setLivingToast(null), 6000); }, []);
  const [ruinOpen, setRuinOpen] = useCountedState<string | null>("ruinOpen", null);
  const ruinNearRef = useRef<HudState["ruinNear"]>(null);
  useEffect(() => {
    ruinNearRef.current = hud.ruinNear ?? null;
    if (!hud.ruinNear?.reach) setRuinOpen(null);
    const r = hud.ruinNear && ruinById(hud.ruinNear.id);
    if (r) setProgression((current) => discoverNearby(current, r.x, r.z)); // idempotent: returns the same object once seen
  }, [hud.ruinNear?.id, hud.ruinNear?.reach]);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.code !== "KeyU" || e.repeat || !ruinNearRef.current?.reach) return;
      setRuinOpen((open) => (open ? null : ruinNearRef.current?.id ?? null));
      if (document.pointerLockElement) document.exitPointerLock();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, []);
  const cacheNearRef = useRef<HudState["cacheNear"]>(null);
  const [cacheBanner, setCacheBanner] = useCountedState<{ rarity: string; lines: string[] } | null>("cacheBanner", null);
  const openNearCache = () => {
    const near = cacheNearRef.current;
    if (!near?.ok) return;
    const cache = lootCaches().find((c) => c.id === near.id);
    if (!cache) return;
    setProgression((current) => {
      const r = openCache(current, cache);
      if (!r) return current;
      const lines = Object.entries(r.loot).map(([k, v]) => `+${v} ${k}`);
      if (r.gear) lines.push(`New ${r.gear.slot}: ${r.gear.name} (${r.gear.power})`);
      for (const t of r.contracts) lines.push(`Side contract complete: ${t}`);
      setCacheBanner({ rarity: cache.rarity, lines });
      window.setTimeout(() => setCacheBanner(null), 4000);
      return r.progression;
    });
  };
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.code === "KeyY" && shopNearRef.current) { setShopOpen((open) => (open ? null : shopNearRef.current)); if (document.pointerLockElement) document.exitPointerLock(); }
      else if (e.code === "KeyY" && !e.repeat && skateNearRef.current) { setSkateOpen((o) => !o); if (document.pointerLockElement) document.exitPointerLock(); }
      else if (e.code === "KeyY" && !e.repeat && garageNearRef.current) { setBasePanel((open) => (open ? null : garageNearRef.current)); if (document.pointerLockElement) document.exitPointerLock(); }
      else if (e.code === "KeyY" && !e.repeat && residenceNearRef.current) { const id = residenceNearRef.current; setRealty((open) => (open ? null : { start: id })); if (document.pointerLockElement) document.exitPointerLock(); }
      else if (e.code === "KeyY" && !e.repeat && vaelNearRef.current) { setForgeOpen((open) => !open); if (document.pointerLockElement) document.exitPointerLock(); }
      else if (e.code === "KeyY" && !e.repeat && transitNearRef.current) { setTransitOpen((open) => (open ? null : transitNearRef.current)); if (document.pointerLockElement) document.exitPointerLock(); }
      else if (e.code === "KeyY" && !e.repeat && npcNearRef.current) { setNpcOpen((open) => (open ? null : npcNearRef.current)); if (document.pointerLockElement) document.exitPointerLock(); }
      else if (e.code === "KeyY" && !e.repeat && cacheNearRef.current && !cacheNearRef.current.label.startsWith("Encrypted")) openNearCache();
      else if (e.code === "Escape") setShopOpen(null);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, []);
  useEffect(() => { if (phase === "briefing" && !pendingDeployment) setPhase("loadout"); }, [phase, pendingDeployment]);
  // Destiny-style map: M (rebindable) or the controller Menu button toggles the atlas; opening it closes every other in-world overlay.
  const toggleAtlas = useCallback(() => {
    setAtlasOpen((open) => { if (!open) { setInventoryOpen(false); setOperationsView(null); setMenuOpen(false); if (document.pointerLockElement) document.exitPointerLock(); } return !open; });
  }, []);
  useEffect(() => {
    if (phase !== "world") return;
    const typing = (t: EventTarget | null) => t instanceof HTMLElement && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.isContentEditable);
    const onKey = (e: KeyboardEvent) => {
      if (e.code === settings.bindings?.keyboard.map && !e.repeat && !typing(e.target)) toggleAtlas();
      // Tab inside an open menu (the atlas) moves keyboard focus between its markers and buttons instead of toggling the character screen
      else if ((e.code === "F1" || (e.code === "Tab" && !(e.target instanceof Element && e.target.closest('[aria-modal="true"]')))) && !e.repeat && !typing(e.target)) { e.preventDefault(); setAtlasOpen(false); setInventoryOpen(false); setOperationsView(null); setCharacterOpen((o) => { if (!o && document.pointerLockElement) document.exitPointerLock(); return !o; }); }
      else if (e.code === "Escape") setAtlasOpen(false);
    };
    let was = false;
    const poll = window.setInterval(() => {
      const pads = navigator.getGamepads?.() ?? [];
      const down = pads.some((p) => !!p?.buttons[settings.bindings?.gamepad.map ?? -1]?.pressed);
      if (down && !was) toggleAtlas();
      was = down;
    }, 80);
    window.addEventListener("keydown", onKey);
    return () => { window.removeEventListener("keydown", onKey); window.clearInterval(poll); };
  }, [phase, settings.bindings, toggleAtlas]);
  useEffect(() => { shopNearRef.current = hud.shopNearId ?? null; if (!hud.shopNearId) setShopOpen(null); }, [hud.shopNearId]);
  useEffect(() => { npcNearRef.current = hud.npcNear?.id ?? null; if (!hud.npcNear) setNpcOpen(null); }, [hud.npcNear?.id]);
  /* continental transit (travel.ts): the terminal you stand at, its departures board, and first visits to each continent */
  const [transitOpen, setTransitOpen] = useState<string | null>(null);
  const transitNearRef = useRef<string | null>(null);
  useEffect(() => { transitNearRef.current = hud.transitNear?.id ?? null; if (!hud.transitNear) { setTransitOpen(null); setHangarOpen(null); } }, [hud.transitNear?.id]);
  /* private aviation (phantom-jet.ts): the hangar opened from the board, and the cabin you ride in during a trip (FlightCabin) */
  const [hangarOpen, setHangarOpen] = useState<string | null>(null);
  const [flight, setFlight] = useState<FlightRide | null>(null);
  useEffect(() => {
    const w = hud.world;
    if (!w || phase !== "world") return;
    const cur = progressionRef.current;
    if (recordVisit(recordVisit(cur, START_WORLD), w) === cur) return;
    if (w !== START_WORLD && !hasVisited(cur, w)) showLivingToast(`First landfall · ${worldName(w)}`);
    setProgression((current) => recordVisit(recordVisit(current, START_WORLD), w));
  }, [hud.world, phase, showLivingToast]);
  useEffect(() => { vaelNearRef.current = !!hud.vaelNear; if (!hud.vaelNear) setForgeOpen(false); }, [hud.vaelNear]);
  useEffect(() => { skateNearRef.current = !!hud.skateShopNear; if (!hud.skateShopNear) setSkateOpen(false); }, [hud.skateShopNear]);
  useEffect(() => { garageNearRef.current = (hud.garageNear as GarageId | null | undefined) ?? null; if (!hud.garageNear) setBasePanel(null); }, [hud.garageNear]);
  useEffect(() => { residenceNearRef.current = hud.residenceNear ?? null; }, [hud.residenceNear]);
  // home garages: stepping out of your active fleet car inside one of your garages parks it there; driving off
  // (summoning it, or taking it out) frees the bay again
  const vehicleIdRef = useRef(vehicleId); vehicleIdRef.current = vehicleId;
  useEffect(() => {
    const offExit = onVehicleExit((x, z) => {
      const at = garageAt(x, z);
      if (!at) return;
      setProgression((cur) => {
        const active = cur.fleet?.active ? fleetEntry(cur.fleet.active) : undefined;
        if (!active || active.base !== vehicleIdRef.current || !ownsDeed(cur, at)) return cur;
        const r = parkVehicle(cur, active.id, at);
        setParkNotice("error" in r ? r.error : r.message);
        return "error" in r ? cur : r.progression;
      });
    });
    const offEnter = onVehicleEnter(() => setProgression((cur) => {
      const a = cur.fleet?.active;
      if (!a || !parkedAt(cur)[a]) return cur;
      const r = unparkVehicle(cur, a);
      return "error" in r ? cur : r.progression;
    }));
    return () => { offExit(); offEnter(); };
  }, []);
  const [parkNotice, setParkNotice] = useState("");
  useEffect(() => { if (!parkNotice) return; const t = window.setTimeout(() => setParkNotice(""), 3500); return () => window.clearTimeout(t); }, [parkNotice]);
  /** from a home's garage panel: make the vehicle active and drive it out of its bay */
  const driveOut = (deedId: string, vehicleId: string, bay: number) => {
    const r = residences().find((h) => h.id === deedId), f = fleetEntry(vehicleId);
    if (!r?.garage || !f) return;
    setProgression((cur) => { const a = makeActiveFleet(cur, vehicleId); if ("error" in a) return cur; const u = unparkVehicle(a.progression, vehicleId); return "error" in u ? a.progression : u.progression; });
    setVehicleId(f.base);
    const pose = bayPose(r.garage, bay);
    requestDriveOut({ x: pose.x, z: pose.z, y: pose.y, yaw: pose.rot });
    setRealty(null);
  };
  useEffect(() => {
    cacheNearRef.current = hud.cacheNear ?? null;
    // encrypted caches open themselves the moment the hold-to-decrypt finishes
    if (hud.cacheNear?.ok && hud.cacheNear.label.startsWith("Encrypted")) openNearCache();
  }, [hud.cacheNear?.id, hud.cacheNear?.ok]);
  const [atlasOpen, setAtlasOpen] = useCountedState("atlasOpen", false);
  const [hubView, setHubView] = useCountedState<"starmap" | "arsenal" | "saves" | null>("hubView", null);
  const [travelTo, setTravelTo] = useCountedState<{ x: number; z: number; nonce: number; y?: number; descend?: string; interior?: string; local?: { x: number; z: number } } | null>("travelTo", null);
  /** star-map fast travel: a Destiny-style cover hides the teleport (transit.ts timeline); the player moves only while fully covered */
  const [transit, setTransit] = useCountedState<{ startedAt: number; plan: TransitPlan; reduced: boolean; target: DeployTarget } | null>("transit", null);
  const transitTimers = useRef<number[]>([]);
  useEffect(() => () => { transitTimers.current.forEach((t) => window.clearTimeout(t)); }, []);
  const [savedFlash, setSavedFlash] = useCountedState("savedFlash", 0);
  useEffect(() => { if (!savedFlash) return; const t = window.setTimeout(() => setSavedFlash(0), 1800); return () => window.clearTimeout(t); }, [savedFlash]);
  const [strategyOpen, setStrategyOpen] = useCountedState("strategyOpen", false);
  const [analysisOpen, setAnalysisOpen] = useCountedState("analysisOpen", false);
  const [operationsView, setOperationsView] = useCountedState<"DUNGEONS" | "ARSENAL" | "ABILITIES" | null>("operationsView", null);
  const [last, setLast] = useCountedState<{ credits: number; kills: number } | null>("last", null);
  const [progression, setProgression] = useCountedState<PlayerProgression>("progression", () => loadProgression());
  // landmark discovery (landmarks.ts): ledger-only, idempotent, shows the landmark's history once
  const [worldNews, setWorldNews] = useState<string | null>(null);
  useEffect(() => { if (!worldNews) return; const id = window.setTimeout(() => setWorldNews(null), 10000); return () => window.clearTimeout(id); }, [worldNews]);
  const [landmarkToast, setLandmarkToast] = useCountedState<{ name: string; history: string } | null>("landmarkToast", null);
  useEffect(() => {
    if (!hud.px && !hud.pz) return;
    const found = undiscoveredNear(progression, hud.px, hud.pz);
    if (!found.length) return;
    setProgression((current) => discoverLandmarks(current, hud.px, hud.pz));
    setLandmarkToast({ name: found[0]!.name, history: found[0]!.history });
  }, [Math.round(hud.px / 8), Math.round(hud.pz / 8), progression.earnedRewards.length]);
  useEffect(() => { if (!landmarkToast) return; const id = window.setTimeout(() => setLandmarkToast(null), 8000); return () => window.clearTimeout(id); }, [landmarkToast]);
  const openedToday = useMemo(() => lootCaches().filter((c) => isOpenedToday(progression, c.id)).map((c) => c.id), [progression.earnedRewards]);
  // the starter vehicle is saved progression, so Continue never re-asks for it
  const vehicleUnlocked = hasVehicle(progression);
  useEffect(() => { if (progression.selectedVehicle) setVehicleId(progression.selectedVehicle); }, [progression.selectedVehicle]);
  // repair/forward quest progress against what the save already proves (missions finished before their quest was active)
  useEffect(() => { setProgression((current) => { const next = reconcileQuests(current); return next === current ? current : next; }); }, [progression.completedMissions.length, progression.dungeonClears]);
  // the operator the world renders is derived from the saved profile (never a hard-coded Goliath default)
  const [session0] = useState(() => sessionFromProgression(progression));
  const [cls, setCls] = useCountedState<ClassId>("cls", session0.cls);
  const [subclass, setSubclass] = useCountedState<SubclassId>("subclass", session0.subclass);
  const [appearance, setAppearance] = useCountedState<AppearanceDefinition>("appearance", session0.appearance);
  const [bodyType, setBodyType] = useCountedState<BodyType>("bodyType", session0.bodyType);
  // operator-pockets.ts: level, XP, Nex, shards and materials belong to the operator in the world
  useEffect(() => { setProgression((current) => switchOperator(current, cls)); }, [cls, progression.pocketClass]);
  const progressionRef = useRef(progression);
  progressionRef.current = progression;
  // the Skyline Casino penthouse (3D scene) buys through the live Nex ledger and the same save as every other property
  useEffect(() => {
    publishPenthouse({
      owned: ownsPenthouseNex(progression.nexLedger), balance: nexBalance(progression.nexLedger),
      buy: () => { const r = buyPenthouseNex(progressionRef.current); if ("error" in r) return { ok: false, reason: r.error }; progressionRef.current = r.progression; setProgression(r.progression); return { ok: true, reason: r.message }; },
      upgrades: ownedUpgrades(progression.nexLedger, "skyline-penthouse").map((u) => u.id),
      buyUpgrade: (id) => { const r = buyPenthouseUpgrade(progressionRef.current, "skyline-penthouse", id); if ("error" in r) return { ok: false, reason: r.error }; progressionRef.current = r.progression; setProgression(r.progression); return { ok: true, reason: r.message }; },
    });
  }, [progression.nexLedger]);
  useEffect(() => () => publishPenthouse(null), []);
  const useConsumable = useCallback((id: ConsumableId) => {
    const result = useStim(progressionRef.current, activeBuffs.current, id, Date.now());
    if (!result) return;
    activeBuffs.current = result.buffs;
    progressionRef.current = result.progression;
    setProgression(result.progression);
  }, []);
  const [tutorial, setTutorial] = useCountedState<TutorialState | null>("tutorial", null);
  const [showIntro, setShowIntro] = useCountedState("showIntro", false);
  // Act I screenplay cinematic (cinematics.ts) that replaces the old text intro for a save's first deploy
  // true once the world has really mounted and settled (not while the "Loading world" fallback is up): the opening cinematics wait for it
  const [worldMounted, setWorldMounted] = useState(false);
  const [cineId, setCineId] = useCountedState<string | null>("cineId", null);
  const [cineProgress, setCineProgress] = useCountedState("cineProgress", 0);
  // tutorial checkpoint: saved at every step so a reload resumes instead of restarting (VICTORY clears it)
  useEffect(() => { if (tutorial) setProgression((p) => withTutorialRun(p, tutorial)); }, [tutorial]);
  const lastPlayed = useRef<string | null>(null);
  const recapped = useRef(false);
  useEffect(() => { lastPlayed.current = localSavedAt(); }, []);
  useEffect(() => {
    if (phase !== "world" || recapped.current) return;
    recapped.current = true;
    const line = recapDue(lastPlayed.current, Date.now()) ? recapLine(progression) : null;
    if (line) speakVoice({ id: "return-recap", scope: "recap", speaker: "NOVA", text: line, priority: "story" });
    // a Unique slain somewhere in the world (sky-sovereign.ts): the announcement shows once, on entering the world
    void refreshClaimBoard().then((board) => {
      // one-claim Uniques (unique-claims.ts): every claim this save has not been told about, once each, oldest first
      const [next] = board ? pendingAnnouncements(progressionRef.current, board) : [];
      if (next) { setWorldNews(claimAnnouncement(next)); setProgression((cur) => markClaimSeen(cur, next.uniqueId)); }
      // a Vyrak kill from before the claim board existed lives only in the saves (world-firsts route)
      if (board?.["vyrak"]) return;
      void fetchWorldFirst().then((first) => {
        const news = worldAnnouncement(progressionRef.current, first);
        if (news) { setWorldNews(news); setProgression((cur) => markAnnouncementSeen(cur)); }
      });
    });
  }, [phase, progression]);
  // keep the lair gate fresh while playing: a claim made elsewhere empties the lair within a minute
  useEffect(() => {
    if (phase !== "world") return;
    const id = window.setInterval(() => { void refreshClaimBoard(); }, 60000);
    return () => window.clearInterval(id);
  }, [phase]);
  const [introElapsed, setIntroElapsed] = useCountedState("introElapsed", 0);

  useEffect(() => saveProgression(progression), [progression]);
  useEffect(() => { if (phase !== "world") return; const t = window.setTimeout(() => setSavedFlash(Date.now()), 1200); return () => window.clearTimeout(t); }, [progression, phase]);
  useEffect(() => {
    if (tutorial?.step === "VICTORY" && !progression.completedMissions.includes("mission-01")) setProgression((current) => ({ ...rewardMission(current, "mission-01", { dataShards: 1 }), tutorialComplete: true, unlockedAbilities: Array.from(new Set([...current.unlockedAbilities, classBuild(cls).slots.TACTICAL])), calibrationTokens: current.calibrationTokens + 1 }));
  }, [tutorial?.step, progression.completedMissions, cls]);

  /* Mission 01 · Broken Signal starts as a world event once the player is free-roaming. */
  const [mission, setMission] = useCountedState<MissionRun | null>("mission", () => restoreMission<MissionRun>("broken-signal", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "broken-signal", mission)), [mission]);
  /** story-start.ts: a new character's opening in Nexus City Residences is running (the tutorial and Awakening wait for it) */
  const [opening, setOpening] = useState(false);
  /** the Breach (breach.ts): the street fight after the evacuation, where the Operator's powers wake */
  const [breach, setBreach] = useState<BreachRun | null>(null);
  /** which Operator powers are awake: none in the apartment, a layer at a time in the Breach, everything after */
  const powers: Powers = opening ? 0 : breach ? breachPowers(breach.state) : 3;
  const prologue = opening || !!breach;
  const [awakening, setAwakening] = useCountedState<AwakeningRun | null>("awakening", () => restoreMission<AwakeningRun>("awakening", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "awakening", awakening)), [awakening]);
  const awakeningDone = progression.completedMissions.includes("awakening");
  useEffect(() => {
    // after the prologue the Garage assistant asks for a first vehicle; the Awakening waits for that choice, so the player gets
    // a breath between the street fight and the next mission instead of a second fight 2.5 s later (play-test)
    if (phase !== "world" || tutorial || opening || breach || awakening || awakeningDone || (progression.tutorialComplete && !vehicleUnlocked)) return;
    const timer = window.setTimeout(() => setAwakening(advanceAwakening(AWAKENING, { type: "START" })), 2500);
    return () => window.clearTimeout(timer);
  }, [phase, tutorial, opening, breach, awakening, awakeningDone, progression.tutorialComplete, vehicleUnlocked]);
  useEffect(() => {
    if (awakening?.state === "LOOT") return; // loot granted on ACK
    if (awakening?.state !== "COMPLETE" || awakeningDone) return;
    setProgression((current) => { return applyMissionCompletion(current, "awakening"); });
    const timer = window.setTimeout(() => setAwakening(null), 7000);
    return () => window.clearTimeout(timer);
  }, [awakening?.state, awakeningDone]);
  const recordAwakening = (event: AwakeningEvent) => setAwakening((current) => {
    if (!current) return current;
    const next = advanceAwakening(current, event);
    if (current.state === "LOOT" && next.state === "CAPTURE") setProgression((p) => ({ ...p, materials: { ...p.materials, scrapMetal: (p.materials.scrapMetal ?? 0) + 4 } }));
    return next;
  });
  const missionReady = brokenSignalReady({ phase, tutorialActive: Boolean(tutorial), progression, missionRunning: false });
  useEffect(() => {
    if (!missionReady || mission) return;
    const timer = window.setTimeout(() => setMission(advanceMission(BROKEN_SIGNAL, { type: "START" })), 6000);
    return () => window.clearTimeout(timer);
  }, [missionReady, mission]);
  useEffect(() => {
    if (mission?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("broken-signal")) return;
    setProgression((current) => { return applyMissionCompletion(current, "broken-signal"); });
    const timer = window.setTimeout(() => setMission(null), 9000);
    return () => window.clearTimeout(timer);
  }, [mission?.state, progression.completedMissions]);

  /* Swamp story mission · The Drowned Relay — upgrades fd-05 (was a bare survive timer). Starts once
   * Broken Signal is done and the swamp chapter (fd-05) is still open; Blackout Protocol now waits for it
   * (or for fd-05 already being complete, so older saves past the swamp are unaffected). */
  const [relay, setRelay] = useCountedState<RelayRun | null>("relay", () => restoreMission<RelayRun>("drowned-relay", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "drowned-relay", relay)), [relay]);
  const swampChapterDone = progression.completedMissions.includes("drowned-relay") || progression.completedMissions.includes("fd-05");
  const relayReady = phase === "world" && !tutorial && progression.completedMissions.includes("broken-signal") && !swampChapterDone;
  useEffect(() => {
    if (!relayReady || relay) return;
    const timer = window.setTimeout(() => setRelay(advanceRelay(DROWNED_RELAY, { type: "START" })), 6000);
    return () => window.clearTimeout(timer);
  }, [relayReady, relay]);
  const recordRelay = (event: RelayEvent) => setRelay((current) => current ? advanceRelay(current, event) : current);
  useEffect(() => {
    if (relay?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("drowned-relay")) return;
    setProgression((current) => applyMissionCompletion(current, "drowned-relay"));
    const timer = window.setTimeout(() => setRelay(null), 9000);
    return () => window.clearTimeout(timer);
  }, [relay?.state, progression.completedMissions]);

  /* Mission 02 · Blackout Protocol — picks up once Broken Signal is behind you; NOVA's line
   * sends you into the real Neon City street, same ANCHOR/ARRIVED/CLEAR/HACK/ACK shape as
   * Mission 01 so Scene.tsx wires it the identical way. */
  const [blackout, setBlackout] = useCountedState<BlackoutRun | null>("blackout", () => restoreMission<BlackoutRun>("blackout-protocol", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "blackout-protocol", blackout)), [blackout]);
  const blackoutReady = phase === "world" && !tutorial && progression.completedMissions.includes("broken-signal") && swampChapterDone && !progression.completedMissions.includes("blackout-protocol");
  useEffect(() => {
    if (!blackoutReady || blackout) return;
    const timer = window.setTimeout(() => { setBlackout(advanceBlackout(BLACKOUT_PROTOCOL, { type: "START" })); if (shouldPlayCine(progressionRef.current.story, "c-blackout-2")) { setCineProgress(0); setCineId("c-blackout-2"); } }, 8000);
    return () => window.clearTimeout(timer);
  }, [blackoutReady, blackout]);
  const recordBlackout = (event: BlackoutEvent) => setBlackout((current) => current ? advanceBlackout(current, event) : current);
  useEffect(() => {
    if (blackout?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("blackout-protocol")) return;
    setProgression((current) => { return applyMissionCompletion(current, "blackout-protocol"); });
    const timer = window.setTimeout(() => setBlackout(null), 9000);
    return () => window.clearTimeout(timer);
  }, [blackout?.state, progression.completedMissions]);

  /* Mission 03 · Stitched Neon Core — the dungeon Blackout Protocol's ending hooked but never
   * built a physical layer for; same ANCHOR/ARRIVED/CLEAR/HACK/ACK shape, ending in the game's
   * first scripted boss fight (Aegis-Prime, summoned through the normal summonBoss() path). */
  const [neonCore, setNeonCore] = useCountedState<NeonCoreRun | null>("neonCore", () => restoreMission<NeonCoreRun>("stitched-neon-core", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "stitched-neon-core", neonCore)), [neonCore]);
  const neonCoreReady = phase === "world" && !tutorial && progression.completedMissions.includes("blackout-protocol") && !progression.completedMissions.includes("stitched-neon-core");
  useEffect(() => {
    if (!neonCoreReady || neonCore) return;
    const timer = window.setTimeout(() => setNeonCore(advanceNeonCore(STITCHED_NEON_CORE, { type: "START" })), 8000);
    return () => window.clearTimeout(timer);
  }, [neonCoreReady, neonCore]);
  const recordNeonCore = (event: NeonCoreEvent) => setNeonCore((current) => current ? advanceNeonCore(current, event) : current);
  useEffect(() => {
    if (neonCore?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("stitched-neon-core")) return;
    setProgression((current) => { return applyMissionCompletion(current, "stitched-neon-core"); });
    const timer = window.setTimeout(() => setNeonCore(null), 9000);
    return () => window.clearTimeout(timer);
  }, [neonCore?.state, progression.completedMissions]);

  /* Solara story mission · Solar Array Alpha — upgrades fd-08 (was a bare survive timer). Starts once
   * Stitched Neon Core is done and the desert chapter (fd-08) is still open; Descent Protocol now waits for
   * it (or for fd-08 already being complete, so older saves past the desert are unaffected). */
  const [solarArray, setSolarArray] = useCountedState<ArrayRun | null>("solarArray", () => restoreMission<ArrayRun>("solar-array", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "solar-array", solarArray)), [solarArray]);
  const desertChapterDone = progression.completedMissions.includes("solar-array") || progression.completedMissions.includes("fd-08");
  const solarArrayReady = phase === "world" && !tutorial && progression.completedMissions.includes("stitched-neon-core") && !desertChapterDone;
  useEffect(() => {
    if (!solarArrayReady || solarArray) return;
    const timer = window.setTimeout(() => setSolarArray(advanceArray(SOLAR_ARRAY, { type: "START" })), 8000);
    return () => window.clearTimeout(timer);
  }, [solarArrayReady, solarArray]);
  const recordSolarArray = (event: ArrayEvent) => setSolarArray((current) => current ? advanceArray(current, event) : current);
  useEffect(() => {
    if (solarArray?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("solar-array")) return;
    setProgression((current) => applyMissionCompletion(current, "solar-array"));
    const timer = window.setTimeout(() => setSolarArray(null), 9000);
    return () => window.clearTimeout(timer);
  }, [solarArray?.state, progression.completedMissions]);

  /* Reveal mission · The Core Node (fd-09) — NOVA's secret and the faction choice. The REVEAL phase is a
   * story.ts conversation (REVEAL_GRAPH); finishing it with an allegiance sends DECIDED (see finishStoryGraph). */
  const [coreNode, setCoreNode] = useCountedState<CoreNodeRun | null>("coreNode", () => restoreMission<CoreNodeRun>("core-node", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "core-node", coreNode)), [coreNode]);
  const coreNodeIsReady = phase === "world" && !tutorial && coreNodeReady(progression.completedMissions, progression.story);
  useEffect(() => {
    if (!coreNodeIsReady || coreNode) return;
    const timer = window.setTimeout(() => setCoreNode(advanceCoreNode(CORE_NODE, { type: "START" })), 8000);
    return () => window.clearTimeout(timer);
  }, [coreNodeIsReady, coreNode]);
  const recordCoreNode = (event: CoreNodeEvent) => setCoreNode((current) => current ? advanceCoreNode(current, event, factionOf(progressionRef.current.story)) : current);
  useEffect(() => {
    if (coreNode?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("core-node")) return;
    setProgression((current) => applyMissionCompletion(current, "core-node"));
    const timer = window.setTimeout(() => setCoreNode(null), 9000);
    return () => window.clearTimeout(timer);
  }, [coreNode?.state, progression.completedMissions]);

  /* Zone story missions · Frozen Beacon (fd-11), Failure Core (fd-13), Convoy Breaker (fd-14) — one
   * shared machine (zone-missions.ts). Each starts when the previous chapter's quest is done and its own
   * isn't; chapters are sequential, so at most one is ever ready. */
  const [zoneRuns, setZoneRuns] = useCountedState<Partial<Record<ZoneMissionId, ZoneRun>>>("zoneRuns", () => {
    const out: Partial<Record<ZoneMissionId, ZoneRun>> = {};
    for (const id of ZONE_MISSION_IDS) { const r = restoreMission<ZoneRun>(id, progression); if (r) out[id] = r; }
    return out;
  });
  useEffect(() => setProgression((p) => ZONE_MISSION_IDS.reduce((acc, id) => withMissionRun(acc, id, zoneRuns[id] ?? null), p)), [zoneRuns]);
  const zoneReady = phase === "world" && !tutorial ? ZONE_MISSION_IDS.find((id) => zoneMissionReady(id, progression.completedMissions) && !zoneRuns[id]) ?? null : null;
  useEffect(() => {
    if (!zoneReady) return;
    const timer = window.setTimeout(() => setZoneRuns((runs) => (runs[zoneReady] ? runs : { ...runs, [zoneReady]: advanceZone(zoneInitial(zoneReady), { type: "START" }) })), 8000);
    return () => window.clearTimeout(timer);
  }, [zoneReady]);
  const recordZone = (id: ZoneMissionId, event: ZoneEvent) => setZoneRuns((runs) => { const cur = runs[id]; return cur ? { ...runs, [id]: advanceZone(cur, event) } : runs; });
  const zoneFinished = ZONE_MISSION_IDS.filter((id) => zoneRuns[id]?.state === "WORLD_UPDATE").join(",");
  useEffect(() => {
    if (!zoneFinished) return;
    const ids = zoneFinished.split(",") as ZoneMissionId[];
    if (ids.some((id) => !progression.completedMissions.includes(id))) setProgression((current) => ids.reduce((acc, id) => applyMissionCompletion(acc, id), current));
    const timer = window.setTimeout(() => setZoneRuns((runs) => { const next = { ...runs }; for (const id of ids) delete next[id]; return next; }), 9000);
    return () => window.clearTimeout(timer);
  }, [zoneFinished, progression.completedMissions]);

  /* Mission 04 · Descent Protocol — continues straight from Stitched Neon Core's ending; gives
   * fd-16's dive-to-Thalassia (previously just a bare survive-underwater timer) an actual
   * destination and story beat in the already-built sunken city. Same shape as Missions 01-03. */
  const [descent, setDescent] = useCountedState<DescentRun | null>("descent", () => restoreMission<DescentRun>("descent-protocol", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "descent-protocol", descent)), [descent]);
  const descentReady = phase === "world" && !tutorial && progression.completedMissions.includes("stitched-neon-core") && desertChapterDone && !progression.completedMissions.includes("descent-protocol");
  useEffect(() => {
    if (!descentReady || descent) return;
    const timer = window.setTimeout(() => setDescent(advanceDescent(DESCENT_PROTOCOL, { type: "START" })), 8000);
    return () => window.clearTimeout(timer);
  }, [descentReady, descent]);
  const recordDescent = (event: DescentEvent) => setDescent((current) => current ? advanceDescent(current, event) : current);
  const descentNow = useRef(descent); descentNow.current = descent;
  useEffect(() => {
    // dev-only (?dev=1): start/inspect Descent Protocol without replaying the campaign that unlocks it
    if (typeof window === "undefined" || new URLSearchParams(window.location.search).get("dev") !== "1") return;
    const w = window as unknown as { __descent?: (cmd?: string) => unknown };
    w.__descent = (cmd = "state") => { if (cmd === "start") setDescent(advanceDescent(DESCENT_PROTOCOL, { type: "START" })); return descentNow.current; };
    return () => { delete w.__descent; };
  }, []);
  useEffect(() => {
    if (descent?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("descent-protocol")) return;
    setProgression((current) => { return applyMissionCompletion(current, "descent-protocol"); });
    const timer = window.setTimeout(() => setDescent(null), 9000);
    return () => window.clearTimeout(timer);
  }, [descent?.state, progression.completedMissions]);

  /* Mission 05 · The System Core — fd-18's final mission, picking up from Descent Protocol's
   * cliffhanger. Gated on fd-18 actually being the active quest (not just descent-protocol being
   * done) so it doesn't fire while fd-17's own deep-pressure dive timer is still running. Its
   * WORLD_UPDATE dispatches the BOSS_DEFEATED event fd-18 is listening for (key "system-core"),
   * which completes fd-18 and — via the ending effect below — triggers EndingOverlay. */
  const [systemCore, setSystemCore] = useCountedState<SystemCoreRun | null>("systemCore", () => restoreMission<SystemCoreRun>("system-core", progression));
  useEffect(() => setProgression((p) => withMissionRun(p, "system-core", systemCore)), [systemCore]);
  const systemCoreReady = phase === "world" && !tutorial && progression.completedMissions.includes("descent-protocol") && progression.activeQuestId === "fd-18" && !progression.completedMissions.includes("system-core");
  useEffect(() => {
    if (!systemCoreReady || systemCore) return;
    const timer = window.setTimeout(() => setSystemCore(advanceSystemCore(SYSTEM_CORE, { type: "START" })), 8000);
    return () => window.clearTimeout(timer);
  }, [systemCoreReady, systemCore]);
  const recordSystemCore = (event: SystemCoreEvent) => setSystemCore((current) => current ? advanceSystemCore(current, event) : current);
  useEffect(() => {
    if (systemCore?.state !== "WORLD_UPDATE" || progression.completedMissions.includes("system-core")) return;
    setProgression((current) => {
      return applyMissionCompletion(current, "system-core");
    });
    const timer = window.setTimeout(() => setSystemCore(null), 9000);
    return () => window.clearTimeout(timer);
  }, [systemCore?.state, progression.completedMissions]);

  // dev-only (?dev=1): every scripted mission's live phase and target, plus completed missions and progression
  // totals, so a browser run can fast-track the campaign (warp to target, clear the wave) and check the payouts.
  const missionsNow = useRef<Record<string, unknown>>({});
  const devRecorders = useRef<Record<string, (event: never) => void>>({});
  missionsNow.current = { awakening, "broken-signal": mission, "drowned-relay": relay, "blackout-protocol": blackout, "stitched-neon-core": neonCore, "solar-array": solarArray, "core-node": coreNode, ...zoneRuns, "descent-protocol": descent, "system-core": systemCore };
  useEffect(() => {
    if (typeof window === "undefined" || new URLSearchParams(window.location.search).get("dev") !== "1") return;
    const w = window as unknown as { __missions?: () => unknown };
    w.__missions = () => {
      const p = progressionRef.current;
      const live = Object.entries(missionsNow.current).filter(([, r]) => r).map(([id, r]) => { const run = r as { state: string; target?: { x: number; z: number } | null; hack?: number; hold?: number }; return { id, state: run.state, target: run.target ?? null, hack: run.hack ?? null, hold: run.hold ?? null }; });
      return { live, completed: p.completedMissions, quest: p.activeQuestId, level: p.level, xp: p.xp, nex: p.nexLedger, shards: p.fractureShards, gear: p.inventory.length, materials: p.materials };
    };
    // drive any chassis, optionally as a fleet build (fleet-models.ts BUILD_MODEL): __vehicle("goliath-tank"), __vehicle("scrap-interceptor", "neon-drift")
    const wv = window as unknown as { __vehicle?: (id: string, build?: string | null) => string };
    wv.__vehicle = (id, build = null) => {
      setVehicleId(id as VehicleId);
      setProgression((c) => {
        const fleet = c.fleet ?? EMPTY_FLEET;
        return { ...c, selectedVehicle: id as VehicleId, fleet: { ...fleet, active: build, owned: build && !fleet.owned.includes(build) ? [...fleet.owned, build] : fleet.owned }, ownedVehicles: c.ownedVehicles.includes(id as VehicleId) ? c.ownedVehicles : [...c.ownedVehicles, id as VehicleId] };
      });
      return id;
    };
    const we = window as unknown as { __missionEvent?: (id: string, event: unknown) => string };
    we.__missionEvent = (id, event) => { const r = devRecorders.current[id]; if (!r) return "unknown mission"; r(event as never); return "ok"; };
    // start any activity by id, skipping the menu (Killbox modes included: __activity("killbox-clash"))
    const wa = window as unknown as { __activity?: (id: string) => string };
    wa.__activity = (id) => { const def = activityById(id); if (!def) return "unknown activity"; setTutorial(null); /* dev: the field calibration would hold activities back */ const res = startActivity(progressionRef.current, id, Date.now()); if ("error" in res) return res.error; progressionRef.current = res.progression; setProgression(res.progression); setActivity({ def, run: res.run }); return "ok"; };
    const wq = window as unknown as { __questFinish?: () => string };
    wq.__questFinish = () => { const q = progressionRef.current.activeQuestId; setProgression((p) => finishActiveQuest(p)); return q ?? "none"; };
    return () => { delete w.__missions; delete we.__missionEvent; delete (window as unknown as { __activity?: unknown }).__activity; delete (window as unknown as { __questFinish?: unknown }).__questFinish; };
  }, []);

  /* Cross-world quest engine: HUD already reports region/heat/lockdown/hack/dive state every ~0.18s
   * (see Scene.tsx's onHud), so that cadence — not Scene's 60fps loop — is what drives gameTick here. */
  const questSignals = useRef({ signals: NEW_QUEST_SIGNALS, at: 0 });
  useEffect(() => {
    if (phase !== "world") { questSignals.current.at = 0; return; }
    const now = performance.now();
    const dt = questSignals.current.at ? (now - questSignals.current.at) / 1000 : 0;
    questSignals.current.at = now;
    const { events, next } = questEventsFromHud(questSignals.current.signals, hud, dt);
    questSignals.current.signals = next;
    if (!events.length) return;
    if (survivalTickIsNoop(progressionRef.current, events)) return; // a no-op setState would still re-render GameCanvas + Scene on every HUD snapshot
    // functional update: this fires several times a second and must never overwrite newer progression
    setProgression((current) => events.reduce((p, event) => gameTick(p, event), current));
  }, [hud, phase]);

  /* Interior NPC dialogue: a canned greeting the first time, then real revisit content after that —
   * reacting to the zone's live instability tier and territory-control owner (sim.ts, the same data
   * RegionLabels/Minimap already surface) and whichever Fracture Descent quest is active, so an NPC
   * you've already met has something new to say rather than going silent forever. */
  /* Storm Islands (storm-quests.ts): sighting the chain reveals it; standing on an island advances its quests; the guardian
   * pack at the Thunder Nest counts kills made while on the nest; objectives that need a hand get a prompt (E or the button) */
  useEffect(() => {
    if (!hud.stormSighted) return;
    setProgression((p) => (p.earnedRewards.includes(STORM_FOUND) ? p : { ...p, earnedRewards: [...p.earnedRewards, STORM_FOUND] }));
  }, [hud.stormSighted]);
  const nestBase = useRef<number | null>(null);
  const stormAct = useCallback((ctx: Parameters<typeof stormStep>[1]) => {
    const r = stormStep(progressionRef.current, ctx);
    if (r.progression === progressionRef.current) return;
    setProgression(r.progression);
    r.messages.forEach((m) => showLivingToast(m));
  }, [showLivingToast]);
  useEffect(() => {
    nestBase.current = hud.stormSite === "thunder-nest" ? hud.kills : null;
    if (hud.stormSite) stormAct({ site: hud.stormSite, action: "arrive" });
  }, [hud.stormSite]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => {
    if (hud.stormSite === "thunder-nest" && nestBase.current !== null) stormAct({ site: "thunder-nest", action: "kills", nestKills: hud.kills - nestBase.current });
  }, [hud.kills]); // eslint-disable-line react-hooks/exhaustive-deps
  const stormHere = stormPrompt(progression, hud.stormSite ?? null);
  useEffect(() => {
    if (!stormHere) return;
    const onKey = (e: KeyboardEvent) => { if (e.code === "KeyE") stormAct({ site: hud.stormSite ?? null, action: "interact" }); };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [stormHere?.text, hud.stormSite, stormAct]); // eslint-disable-line react-hooks/exhaustive-deps
  const [dancing, setDancing] = useState<string | null>(null);
  useEffect(() => { if (!hud.insideInterior) setDancing(null); }, [hud.insideInterior]);
  const [arcadeAt, setArcadeAt] = useState<string | null>(null);
  useEffect(() => { if (!hud.insideInterior) setArcadeAt(null); }, [hud.insideInterior]);
  // venue life (venue-life.ts): conversations, house specials, the Four-Beat Dance and venue challenges
  const [talkWith, setTalkWith] = useState<string | null>(null);
  const [fourBeatAt, setFourBeatAt] = useState<string | null>(null);
  useEffect(() => { if (!hud.insideInterior) { setTalkWith(null); setFourBeatAt(null); } }, [hud.insideInterior]);
  /** apply a venue change to the save, then pay any challenge it finished (claims are idempotent ledger keys) */
  const venueSave = (change: (p: PlayerProgression) => PlayerProgression) => {
    const claimed = claimChallenges(change(progressionRef.current));
    progressionRef.current = claimed.progression;
    setProgression(claimed.progression);
    if (claimed.paid.length) setCaptionQueue((q) => [...q, ...claimed.paid.map((c) => ({ speaker: "Challenge complete", text: `${c.title} · ${rewardText(c.reward)}` }))]);
  };
  // a conversation counts however it ends (Goodbye, Escape, walking out of the venue, a teleport): it used to be recorded only on
  // Goodbye, so leaving mid-talk left the regular greeting you as a new face every night. Recorded on the way out, not on the
  // way in, so the opening greeting still reads the save as it was before this talk.
  const talkOpen = useRef<string | null>(null);
  useEffect(() => {
    const was = talkOpen.current; talkOpen.current = talkWith;
    if (was && was !== talkWith) venueSave((p) => recordTalk(p, was));
  }, [talkWith]); // eslint-disable-line react-hooks/exhaustive-deps
  // city happenings (city-happenings.ts): walking into a district while its market / busker set / car meet is on announces it and
  // counts a once-per-real-day visit with the district's faction
  const happeningSeen = useRef("");
  useEffect(() => {
    const live = happeningAt(hud.px, hud.pz, hud.dayT);
    const key = live ? `${live.district.id}@${live.day}` : "";
    if (key === happeningSeen.current) return;
    happeningSeen.current = key;
    if (!live) return;
    const today = new Date().toISOString().slice(0, 10);
    const res = attend(progressionRef.current, live, today);
    showLivingToast(`${live.happening.title} · ${live.district.name} — ${live.happening.blurb}`);
    if (!res.rep || !res.faction) return;
    const faction = res.faction;
    progressionRef.current = res.progression;
    setProgression((current) => { const r = attend(current, live, today); return r.rep ? { ...r.progression, living: adjustRep(r.progression.living ?? EMPTY_LIVING, faction, r.rep) } : current; });
  }, [hud.px, hud.pz, hud.dayT, showLivingToast]);
  const visitCounts = useRef(new Map<string, number>());
  const [activeDialogue, setActiveDialogue] = useCountedState<DialogueLine[] | null>("activeDialogue", null);
  // a greeting from inside a building closes when you walk out (play-test: Mara's lobby line followed the player into the street)
  useEffect(() => { if (!hud.insideInterior) setActiveDialogue(null); /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [hud.insideInterior]);
  useEffect(() => {
    // the prologue's residents talk through ResidencePanels; the lobby's generic greeting ("Still chasing Awakening?") doesn't fit yet
    if (!hud.insideInterior || opening) return;
    // nightlife venues (nightlife.ts): greet by standing and tonight's event, and count tonight's visit
    const venue = interiorById(hud.insideInterior)?.venueId;
    if (venue) {
      const hour = Number.parseInt(hud.clock, 10) || 0;
      setActiveDialogue(venueDialogue(venue, venueStanding(progressionRef.current, venue), hour));
      setProgression((current) => recordVenueVisit(current, venue));
      return;
    }
    const visits = visitCounts.current.get(hud.insideInterior) ?? 0;
    const lines =
      visits === 0
        ? dialogueFor(hud.insideInterior)
        : revisitDialogueFor(hud.insideInterior, {
            questTitle: progression.activeQuestId ? QUESTS[progression.activeQuestId]?.title ?? null : null,
            zoneTier: hud.zoneTier,
            owner: hud.owner,
            regionId: hud.regionId,
            visitCount: visits,
            starbreaker: hasStarbreaker(progression),
          });
    if (!lines) return;
    visitCounts.current.set(hud.insideInterior, visits + 1);
    setActiveDialogue(lines);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [hud.insideInterior]);

  /* Hull-destroyed feedback: hud.justDied mirrors sim.lastDeath (Scene.tsx already teleports the
   * player back to Nexus the instant it changes), so this only has to notice a new timestamp and
   * show the flash — unlike the ending above, this fires every time, not once ever. */
  const [deathInfo, setDeathInfo] = useCountedState<{ cause: string; cargoLost: number; deaths: number } | null>("deathInfo", null);
  const seenDeathAt = useRef(0);
  useEffect(() => {
    if (!hud.justDied || hud.justDied === seenDeathAt.current) return;
    seenDeathAt.current = hud.justDied;
    setDeathInfo({ cause: hud.deathCause, cargoLost: hud.deathCargoLost, deaths: hud.deaths });
  }, [hud.justDied, hud.deathCause, hud.deathCargoLost, hud.deaths]);

  /* The Fracture Descent's ending: fires once ever, the moment fd-18 lands in completedMissions —
   * gated on the persisted progression.endingSeen flag (not just a session ref) so a returning
   * player who already finished the campaign doesn't get the screen replayed on next launch. */
  const [showEnding, setShowEnding] = useCountedState("showEnding", false);
  const triggeringEnding = useRef(false);
  useEffect(() => {
    if (triggeringEnding.current || progression.endingSeen || !progression.completedMissions.includes("fd-18")) return;
    triggeringEnding.current = true;
    playEnding(endingTierFor(progression));
    setShowEnding(true);
    setProgression((current) => ({ ...current, endingSeen: true }));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [progression]);

  const prepareDeployment = (deployment: Deployment) => {
    setPendingDeployment(deployment);
    setPhase("briefing");
  };

  /** Single entry into the world for deploy, Continue and the hub: applies the operator, the tutorial checkpoint and the
   * HUD identity from one place. First-time onboarding (intro) only runs when `intro` is true. */
  const enterWorld = (session: OperatorSession, how: { newCharacter: boolean; intro: boolean }) => {
    const current = progressionRef.current;
    setCls(session.cls);
    setSubclass(session.subclass);
    setAppearance(session.appearance);
    setBodyType(session.bodyType);
    setTutorial(tutorialForEntry(current));
    setProgression((p) => {
      let next = p;
      if (how.newCharacter) next = { ...next, identityClass: session.cls, activeBuild: classBuild(session.cls) };
      return how.intro ? withIntroSeen(next) : next;
    });
    if (current.selectedVehicle) setVehicleId(current.selectedVehicle);
    setHud((hudNow) => ({
      ...hudNow,
      ...(how.newCharacter ? { region: "Verdant Forest", regionId: "veridan", sub: "Starter Zone / Resources", kind: "starter" as const, difficulty: 1, weather: "Rain mist" } : {}),
      ...hudIdentity(session),
      missions: firstMissionHud(current),
    }));
    setMenuOpen(false);
    setPhase("world");
    if (how.intro) {
      if (shouldPlayCine(progressionRef.current.story, "m1-opening")) { setCineProgress(0); setCineId("m1-opening"); }
      else { setIntroElapsed(0); setShowIntro(true); }
    }
  };
  // a confirmed character; the cinematic plays only for a save that has not seen it (not on re-deploys or Continue)
  const deploy = (deployment: Deployment) => {
    const session = { cls: deployment.classId, subclass: deployment.subclassId, appearance: deployment.appearance, bodyType: deployment.bodyType };
    // story-start.ts: a new character wakes in Apartment 1204; the cinematic and the Breach follow the evacuation
    if (startsInResidences(progressionRef.current)) { enterWorld(session, { newCharacter: true, intro: false }); beginOpening(); return; }
    enterWorld(session, { newCharacter: true, intro: shouldPlayIntro(progressionRef.current) });
  };
  /** into Apartment 1204 beside the bed, the tutorial held back; the residences' first morning and evacuation take it from here */
  const beginOpening = () => {
    setTutorial(null);
    setOpening(true);
    setTravelTo({ x: 0, z: 0, nonce: Date.now(), interior: OPENING_FLOOR, local: { x: WAKE_AT.x, z: WAKE_AT.z } });
    setHud((h) => ({ ...h, region: "Nexus City", regionId: "nexus", sub: "Nexus City Residences", kind: "safe" as const, difficulty: 0 }));
    setCaptionQueue([{ speaker: "Apartment 1204", text: "Morning light through the glass. The city hums below. Time to get ready." }]);
  };
  /** out through the Residences' doors (breach.ts): the opening cinematic, then the street fight where the powers wake. On a
   * resume (`street`) you are put back outside the doors and the fight starts again from the top, without the cinematic. */
  const beginBreach = (street: boolean) => {
    setOpening(false);
    setTutorial(null);
    setActiveDialogue(null); // a neighbour's last line must not hang over the cinematic
    setProgression((p) => withIntroSeen(p));
    if (street) { const st = streetOutside(); setTravelTo({ x: st.x, z: st.z, nonce: Date.now() }); }
    setHud((h) => ({ ...h, region: "Nexus City", regionId: "nexus", sub: "The Fracture", kind: "safe" as const, difficulty: 1 }));
    const cine = !street && shouldPlayCine(progressionRef.current.story, "m1-opening");
    if (cine) { setCineProgress(0); setCineId("m1-opening"); }
    setBreach(startBreach(Date.now(), cine));
  };
  /** the opening is finished (the Breach won, or skipped): it counts as Mission 01 and the onboarding, so the forest
   * calibration never starts; you stay in Nexus City with every power awake and the open world ahead */
  const endOpening = (how: "breach" | "skipped") => {
    const tactical = classBuild(cls).slots.TACTICAL;
    setProgression((p) => withIntroSeen(finishOpening(p, (q) => ({ ...rewardMission(q, "mission-01", { dataShards: 1 }), unlockedAbilities: Array.from(new Set([...q.unlockedAbilities, tactical])), calibrationTokens: q.calibrationTokens + 1 }), how)));
    setTutorial(null);
    setHud((h) => ({ ...h, missions: (h.missions ?? []).filter((m) => m.id !== "mission-01") }));
    if (how === "skipped") {
      const wasOpening = opening;
      setOpening(false); setBreach(null); setActiveDialogue(null);
      if (wasOpening) {
        const st = streetOutside(); setTravelTo({ x: st.x, z: st.z, nonce: Date.now() });
        setHud((h) => ({ ...h, region: "Nexus City", regionId: "nexus", sub: "The Fracture", kind: "safe" as const, difficulty: 1 }));
        if (shouldPlayCine(progressionRef.current.story, "m1-opening")) { setCineProgress(0); setCineId("m1-opening"); }
      }
    } else setBreach(null);
  };
  /** the Breach's quiet input hints, in the words of the device in hand */
  const breachHints = (st: BreachState) => breachHint(st, touchScreen ? { fire: "Fire button", primary: "Q button", dash: "Dash button" } : { fire: "Space / left click", primary: "Q", dash: keyName(settings.bindings?.keyboard.dash ?? "AltLeft") });
  const onBreachEvent = (e: BreachEvent) => setBreach((r) => (r ? advanceBreach(r, e, breachHints) : r));
  // Continue / hub: restore exactly what the save describes, no onboarding replay
  const continueIntoWorld = () => enterWorld(sessionFromProgression(progressionRef.current), { newCharacter: false, intro: false });
  /** the title screen's Continue: a save that never got out of the residences starts again in the apartment; any other save
   * comes back where you last stood outdoors, else outside the Residences in Nexus City (resume-spot.ts: the world remounts at
   * the Verdant Forest spawn otherwise) */
  const resumeFromTitle = () => {
    const p = progressionRef.current;
    travelHome(p);
    continueIntoWorld(); resumeOpening(p);
  };
  /** where a save comes back into the world (resume-spot.ts): its last outdoor spot, else outside the Residences; a save in the
   * opening (the residences / the Breach place you themselves) or the old forest calibration keeps its own start */
  const travelHome = (p: PlayerProgression) => {
    if (openingPhase(p)) return;
    const at = resumeSpot(p, loadSpot(p), streetOutside());
    if (at) setTravelTo({ x: at.x, z: at.z, nonce: Date.now() });
  };
  // remember where you stand outdoors on foot (not in a room, under the sea, a dungeon or the opening), every ~8 m
  useEffect(() => {
    if (phase !== "world" || opening || breach || hud.insideInterior || hud.diving || hud.world === "thalassia" || (!hud.px && !hud.pz)) return;
    saveSpot(progressionRef.current, { x: hud.px, z: hud.pz });
  }, [phase, opening, breach, hud.insideInterior, hud.diving, hud.world, Math.round(hud.px / 8), Math.round(hud.pz / 8)]); // eslint-disable-line react-hooks/exhaustive-deps
  /** a save still in the opening picks it up again: the residences from the apartment, the Breach on the street */
  const resumeOpening = (p: PlayerProgression) => { const ph = openingPhase(p); if (ph === "residences") beginOpening(); else if (ph === "breach") beginBreach(true); };
  const continueRef = useRef(continueIntoWorld);
  continueRef.current = continueIntoWorld; // the delayed swap must use the latest closure, not the one from the click
  const startTransit = (target: DeployTarget) => {
    if (transit) return; // single-flight: a second click never queues a second teleport
    setSummonNemesis(target.id.startsWith("nemesis:") ? target.id.slice("nemesis:".length) : null);
    const reduced = prefersReduced(settings.reducedMotion), plan = transitPlan(reduced);
    setTransit({ startedAt: performance.now(), plan, reduced, target });
    transitTimers.current.push(
      window.setTimeout(() => { setHubView(null); setTravelTo({ x: target.x, z: target.z, nonce: Date.now(), ...(target.y !== undefined ? { y: target.y } : {}), ...(target.id.startsWith("dungeon:") ? { descend: target.id.slice("dungeon:".length) } : {}) }); continueRef.current(); }, swapAt(plan) * 1000),
      window.setTimeout(() => setTransit(null), totalSeconds(plan) * 1000),
    );
  };
  /** a trip from a departures board: ride in the cabin first (FlightCabin), then the ordinary transit to the destination */
  const flightRef = useRef(flight); flightRef.current = flight;
  const boardTrip = (target: DeployTarget, trip: TripBooking) => {
    if (transit || flightRef.current) return;
    const p = progressionRef.current;
    if (trip.kind === "phantom" && phantomFlightBlock(p, trip.fromId, trip.toId)) return;
    const jet = phantomOf(p), ph = hud.phase;
    setTransitOpen(null); setHangarOpen(null);
    setFlight({
      kind: trip.kind, target, fromId: trip.fromId, toId: trip.toId, fromName: trip.fromName, toName: trip.toName, seatStyle: trip.seatStyle,
      durationS: JOURNEY_SECONDS[trip.kind], startedAt: performance.now(), cabinLight: jet.cabin, cleanliness: jet.cleanliness,
      dayPhase: ph === "Night" || ph === "Moonlight" ? "night" : ph === "Sunset" || ph === "Dawn" ? "dusk" : "day", headingDeg: headingBetween(trip.from, trip.to),
    });
  };
  /** the trip is over (or skipped): the Phantom parks at the destination, and the transit cover takes over from the cabin */
  const arriveTrip = () => {
    const ride = flightRef.current;
    if (!ride) return;
    if (transit) { setFlight(null); return; }
    if (ride.kind === "phantom") setProgression((p) => completePhantomFlight(p, ride.fromId, ride.toId));
    startTransit(ride.target);
    // keep the cabin up under the cover until the swap, so the world never shows in between
    transitTimers.current.push(window.setTimeout(() => setFlight(null), swapAt(transitPlan(prefersReduced(settings.reducedMotion))) * 1000 + 60));
  };

  /** Adopts a progression that arrived from outside the normal flow (cloud pull/merge, restore point, New Game).
   * Re-derives operator, tutorial and mission machines from the final merged save. Live runs are kept unless `force`. */
  const adoptProgression = useCallback((incoming: PlayerProgression, force = false) => {
    progressionRef.current = incoming;
    setProgression(incoming);
    const next = sessionFromProgression(incoming);
    setCls(next.cls); setSubclass(next.subclass); setAppearance(next.appearance); setBodyType(next.bodyType);
    setHud((h) => ({ ...h, ...hudIdentity(next) }));
    setMission((m) => (force ? null : (reconcileRuns({ "broken-signal": m }, incoming)["broken-signal"] as MissionRun | null)));
    setAwakening((m) => (force ? null : (reconcileRuns({ awakening: m }, incoming)["awakening"] as AwakeningRun | null)));
    setRelay((m) => (force ? null : (reconcileRuns({ "drowned-relay": m }, incoming)["drowned-relay"] as RelayRun | null)));
    setBlackout((m) => (force ? null : (reconcileRuns({ "blackout-protocol": m }, incoming)["blackout-protocol"] as BlackoutRun | null)));
    setNeonCore((m) => (force ? null : (reconcileRuns({ "stitched-neon-core": m }, incoming)["stitched-neon-core"] as NeonCoreRun | null)));
    setCoreNode((m) => (force ? null : (reconcileRuns({ "core-node": m }, incoming)["core-node"] as CoreNodeRun | null)));
    setZoneRuns((runs) => {
      if (force) return {};
      const live = reconcileRuns(runs, incoming);
      const out: Partial<Record<ZoneMissionId, ZoneRun>> = {};
      for (const id of ZONE_MISSION_IDS) { const r = live[id] as ZoneRun | null; if (r) out[id] = r; }
      return out;
    });
    setSolarArray((m) => (force ? null : (reconcileRuns({ "solar-array": m }, incoming)["solar-array"] as ArrayRun | null)));
    setDescent((m) => (force ? null : (reconcileRuns({ "descent-protocol": m }, incoming)["descent-protocol"] as DescentRun | null)));
    setSystemCore((m) => (force ? null : (reconcileRuns({ "system-core": m }, incoming)["system-core"] as SystemCoreRun | null)));
    setTutorial((t) => (force ? null : reconcileTutorial(t, incoming)));
  }, []);
  const [menuNotice, setMenuNotice] = useCountedState("menuNotice", "");
  const newGameBusy = useRef(false);
  /** New Game: with a save, park it in a free slot (never erase) and start from a fresh profile; refuse when no slot is free. */
  const startNewGame = async () => {
    if (newGameBusy.current) return;
    setMenuNotice("");
    if (!evaluateSave(progressionRef.current, last !== null).hasSave) { setPhase("loadout"); return; }
    newGameBusy.current = true;
    try {
      const result = await withTimeout((async () => beginNewGame(await currentUserId(), progressionRef.current))(), 15000, "new game");
      if (result.status === "no-free-slot") { setMenuNotice("All 3 save slots are in use. Free one in Saves, then start a new game. Your save is untouched."); return; }
      adoptProgression(result.progression, true);
      setLast(null);
      setPhase("loadout");
    } catch {
      setMenuNotice("Couldn't start a new game safely (save slots unreachable). Your save is untouched.");
    } finally {
      newGameBusy.current = false;
    }
  };
  const recordTutorial = (event: TutorialEvent) => setTutorial((current) => current ? advanceTutorial(current, event) : current);
  const recordMission = (event: MissionEvent) => setMission((current) => current ? advanceMission(current, event) : current);
  // dev-only fast-track (?dev=1, window.__missionEvent): the same recorders the overlays call, so a browser run can finish a
  // mission's puzzle step (HACK 100, ACK) without solving the minigame; payouts still go through applyMissionCompletion.
  devRecorders.current = { awakening: recordAwakening, "broken-signal": recordMission, "drowned-relay": recordRelay, "blackout-protocol": recordBlackout, "stitched-neon-core": recordNeonCore, "solar-array": recordSolarArray, "core-node": recordCoreNode, "descent-protocol": recordDescent, "system-core": recordSystemCore, ...Object.fromEntries(ZONE_MISSION_IDS.map((id) => [id, (e: ZoneEvent) => recordZone(id, e)])) } as Record<string, (event: never) => void>;
  // Unique Scenario clears: show what the (idempotent) grant actually did. The grant itself runs inside claimDrops; this only describes it.
  const [rewardCards, setRewardCards] = useCountedState<{ title: string; cards: RewardCard[] } | null>("rewardCards", null);
  const shownRewardRuns = useRef(new Set<string>());
  // Regional activities (activities.ts): the run object is mutated by Scene each frame; changes re-render through `activityTick`
  const [activity, setActivity] = useState<{ def: ActivityDef; run: ActivityRun } | null>(null);
  const [activityResult, setActivityResult] = useState<ActivityResult | null>(null);
  const [, setActivityTick] = useState(0);
  const startActivityById = (id: string, difficulty: Difficulty = "standard") => {
    if (activity) return;
    const lockedWhy = isRaceActivity(activityById(id)!) ? difficultyLocked(progressionRef.current, id, difficulty) : null;
    if (lockedWhy) { setMenuNotice(lockedWhy); return; }
    const res = startActivity(progressionRef.current, id, Date.now(), difficulty);
    if ("error" in res) { setMenuNotice(res.error); return; }
    setProgression(res.progression); setActivity({ def: activityById(id)!, run: res.run }); setOperationsView(null);
  };
  /** a race from the Director: sign up (spends the attempt), then travel to its start line through the normal transit */
  const startRace = (id: string, difficulty: Difficulty) => {
    if (activity) return;
    const race = raceById(id), def = activityById(id);
    if (!race || !def) return;
    const lockedWhy = difficultyLocked(progressionRef.current, id, difficulty);
    if (lockedWhy) { setMenuNotice(lockedWhy); return; }
    const res = startActivity(progressionRef.current, id, Date.now(), difficulty);
    if ("error" in res) { setMenuNotice(res.error); return; }
    setProgression(res.progression); setActivity({ def, run: res.run });
    const start = raceWorldPoint(race, 0);
    setAtlasOpen(false);
    startTransit({ id: `race:${id}`, name: race.name, sub: "Start line", color: "#ffd166", x: start.x, z: start.z, ...(start.depth !== undefined ? { y: start.depth } : {}) });
  };
  /** Crucible from the director: start the match activity, then drop into the Wastelands arena through the normal transit */
  const launchCrucible = (id: string) => {
    const def = activityById(id);
    if (!def || activity) return;
    if (!progressionRef.current.tutorialComplete) { setMenuNotice(CRUCIBLE_LOCKED); return; }
    const res = startActivity(progressionRef.current, id, Date.now());
    if ("error" in res) { setMenuNotice(res.error); return; }
    progressionRef.current = res.progression;
    setProgression(res.progression); setActivity({ def, run: res.run });
    // a built arena map (killbox-arenas.ts): install it so the drop lands on its roofs, then drop in at your side's spawn
    const arena = arenaById(res.run.arena);
    if (arena) {
      installArena(arena);
      const stage = def.stages.find((o) => o.kind === "pvp"), ffa = stage?.kind === "pvp" && PVP_MODES[stage.mode].kind === "ffa";
      const p = spawnPoint(arena, ffa ? "any" : "us", [], 1), w = toWorld(arena, p.x, p.z);
      startTransit({ id: `crucible:${id}`, name: def.name, sub: `${arena.region} · ${arena.name}`, color: "#ff4a2a", x: w.x, z: w.z });
      return;
    }
    const at = pointWorld(def.area, ARENA_POINT);
    startTransit({ id: `crucible:${id}`, name: def.name, sub: "Wastelands · Grid-Iron arena", color: "#ff4a2a", x: at.x + ARENA_RADIUS * 0.7, z: at.z });
  };
  const onDiscovery = (id: string) => {
    const d = discoveryById(id); if (!d || activity) return;
    const res = startActivity(progressionRef.current, d.def.id, Date.now());
    if ("error" in res) return;
    progressionRef.current = res.progression; // block a second trigger before React re-renders
    setProgression(res.progression); setActivity({ def: d.def, run: res.run });
  };
  const raceResultOf = (run: ActivityRun) => (run.race as { result?: import("@/game/racing").RaceResult } | undefined)?.result;
  const onActivityChange = () => {
    setActivityTick((n) => n + 1);
    const cur = activity; if (!cur) return;
    if (cur.run.status === "complete") {
      const done = completeActivity(progressionRef.current, cur.def, cur.run, Date.now());
      setActivity(null);
      if (!("error" in done)) {
        const found = discoveryOfDef(cur.def.id)?.reveals;
        let next = found ? revealDiscoveries(done.progression, found) : done.progression;
        let race: { result: NonNullable<ReturnType<typeof raceResultOf>>; reward: Extract<ReturnType<typeof applyRaceResult>, { reward: unknown }>["reward"]; name: string } | undefined;
        // Crucible wins count toward the PvP rank; one unique key per match so the cloud merge's union keeps every win
        if (cur.def.kind === "crucible") next = { ...next, earnedRewards: [...next.earnedRewards, `crucible-win:${cur.def.id}:${cur.run.startedAt}`] };
        // Ranked: the result moves your rating (pvp.ts rankedDelta), one key per match
        { const rk = rankedResultKey(cur.def, cur.run, true); if (rk) next = { ...next, earnedRewards: [...next.earnedRewards, rk] }; }
        if (isRaceActivity(cur.def)) { const rec = applyRaceResult(next, cur.def, cur.run); if (!("error" in rec)) { next = rec.progression; race = { result: raceResultOf(cur.run)!, reward: rec.reward, name: cur.def.name }; } }
        setProgression(next);
        setActivityResult({ def: cur.def, ok: true, payout: done.payout, ...(race ? { race } : {}), ...(found?.length ? { revealed: found.length } : {}) });
      }
    } else if (cur.run.status === "failed") {
      // a ranked loss (or leaving a ranked match early) costs rating too
      const rk = rankedResultKey(cur.def, cur.run, false);
      if (rk) { const next = { ...progressionRef.current, earnedRewards: [...progressionRef.current.earnedRewards, rk] }; progressionRef.current = next; setProgression(next); }
      setActivity(null); setActivityResult({ def: cur.def, ok: false, reason: cur.run.failReason ?? "Failed" });
    }
  };
  const abandonActivity = () => { if (!activity) return; abandonRun(activity.run); onActivityChange(); };
  const showScenarioRewards = (drops: { scenarioClaim?: Parameters<typeof grantScenarioReward>[1] }[]) => {
    const plan = planScenarioRewardCards(progressionRef.current, drops, shownRewardRuns.current);
    const last = plan[plan.length - 1];
    // Raid 02's boss (ashen-choir-raid.ts): the kill is a clear of the Ashen Choir on the launched tier, on top of the Vestment card
    if (plan.some((p) => p.scenarioId === CANTOR_SCENARIO_ID)) { const tierNow = getRaidLaunchTier(); const r = applyCantorKill(progressionRef.current, Date.now(), tierNow); const raidNex = nexBalance(r.progress.nexLedger) - nexBalance(progressionRef.current.nexLedger); const had = new Set(progressionRef.current.inventory.map((g) => `${g.id}@${g.power}`)); const dropped = r.progress.inventory.filter((g) => !had.has(`${g.id}@${g.power}`)).map((g) => g.name); if (raidNex > 0 || dropped.length) showLivingToast(`Raid cleared${raidNex > 0 ? ` · NΞ ${raidNex.toLocaleString("en-US")}` : ""}${dropped.length ? ` · dropped ${dropped.join(", ")}` : ""}`); setProgression((current) => applyCantorKill(current, Date.now(), tierNow).progress); }
    // Raid 01's boss: the raid's own rewards (Starbreaker on the first kill) ride on the same confirmed claim
    let first = false;
    if (plan.some((p) => p.scenarioId === ASTRAVORE_SCENARIO_ID)) { const tierNow = getRaidLaunchTier(); const r = applyAstravoreKill(progressionRef.current, Date.now(), tierNow); first = r.firstKill; const raidNex = nexBalance(r.progress.nexLedger) - nexBalance(progressionRef.current.nexLedger); const had = new Set(progressionRef.current.inventory.map((g) => `${g.id}@${g.power}`)); const dropped = r.progress.inventory.filter((g) => !had.has(`${g.id}@${g.power}`)).map((g) => g.name); if (raidNex > 0 || dropped.length) showLivingToast(`Raid cleared${raidNex > 0 ? ` · NΞ ${raidNex.toLocaleString("en-US")}` : ""}${dropped.length ? ` · dropped ${dropped.join(", ")}` : ""}`); setProgression((current) => applyAstravoreKill(current, Date.now(), tierNow).progress); }
    if (first) setWorldNews(hollowStarNews(classById(progressionRef.current.identityClass ?? cls).name));
    // Vyrak (sky-sovereign.ts): the kill lands in claimDrops; once the save holds its stamp, ask the world who fell him first
    if (plan.some((p) => p.scenarioId === SOVEREIGN.id)) window.setTimeout(() => {
      const mine = slainAt(progressionRef.current);
      if (mine) void fetchWorldFirst().then((firstKill) => { setWorldNews(worldFirstBanner(firstKill, mine)); setProgression((cur) => markAnnouncementSeen(cur)); });
    }, 1500);
    if (last) setRewardCards({ title: `${scenarioById(last.scenarioId)?.name ?? "Scenario"}${first ? " · Title earned: Starbreaker" : ""}`, cards: plan.flatMap((p) => p.cards) });
  };
  /** One-claim Uniques (unique-claims.ts): a claimable Unique's kill pays nothing until the server accepts it as the one claim.
   * Won: the rewards and the claim title are paid and every player is told. Lost (someone claimed it first, even a second ago): the
   * claim rewards are not paid. Unreachable (offline, signed out): the kill pays like any scenario, but nothing is claimed. */
  const onDropsGated = (drops: Parameters<typeof claimDrops>[1]) => {
    const isHeld = (d: Parameters<typeof claimDrops>[1][number]) => !!d.scenarioClaim && isClaimable(d.scenarioClaim.scenarioId) && d.scenarioClaim.participated;
    const held = drops.filter(isHeld);
    const open: typeof drops = held.length ? drops.map((d) => { if (!isHeld(d)) return d; const { scenarioClaim: _held, ...rest } = d; return rest as typeof d; }) : drops;
    showScenarioRewards(open);
    setProgression((current) => claimDrops(current, open));
    for (const d of held) {
      const id = d.scenarioClaim!.scenarioId;
      const callsign = cleanCallsign((progressionRef.current.character as { appearance?: { callsign?: string } } | null)?.appearance?.callsign);
      void claimUnique(id, callsign).then((r) => {
        if (r.status === "lost") { setWorldNews(claimLostBanner(r.claim)); setProgression((cur) => markClaimSeen(cur, id)); return; }
        showScenarioRewards([d]);
        setProgression((current) => claimDrops(current, [d]));
        if (r.status === "won") { setWorldNews(claimWonBanner(r.claim)); setProgression((cur) => awardClaimTitle(cur, id)); }
      });
    }
  };
  // Story scenarios (vaelith.ts): branching conversations never block play (Esc / B skips); every effect goes through the pure story reducers
  const [storyGraph, setStoryGraph] = useCountedState<DialogueGraph | null>("storyGraph", null);
  const applyStory = useCallback((story: StoryState) => setProgression((current) => (current.story === story ? current : { ...current, story })), []);
  const storyGraphRef = useRef<DialogueGraph | null>(null); storyGraphRef.current = storyGraph;
  const finishStoryGraph = useCallback((completed: boolean, story: StoryState) => {
    const finished = storyGraphRef.current;
    setStoryGraph(null);
    // the Core Node reveal: an allegiance closes the mission's REVEAL phase; a skip leaves it open (the overlay can reopen it)
    if (finished?.id === REVEAL_GRAPH.id) {
      const faction = factionOf(story);
      if (faction) setCoreNode((current) => (current ? advanceCoreNode(current, { type: "DECIDED" }, faction) : current));
      return;
    }
    // boss stories (boss-stories.ts): hearing the lair intro, even skipped, lets the fight start; nothing else is paid here
    const bossId = finished?.id.split(".")[0] ?? "";
    if (finished && bossStoryFor(bossId)) {
      if (!completed && finished.id.endsWith(".intro")) setProgression((current) => ({ ...current, story: applyBossStoryEvent(current.story, { type: "BOSS_INTRO_SEEN", scenarioId: bossId }) }));
      return;
    }
    if (!completed) return;
    // the next beat is due right away (artifact -> alliance); once the alliance is sealed, pay the earned rewards through the validated claim path
    const due = dialogueDue(story);
    if (due) { setStoryGraph(due.graph); return; }
    const granted = grantVaelithRewards({ ...progressionRef.current, story });
    if (granted.cards.length) { setProgression((current) => grantVaelithRewards({ ...current, story }).progress); setRewardCards({ title: "Vaelith", cards: granted.cards }); }
  }, []);
  // Core Node reveal: the conversation opens by itself once per session when the hack lands; after a skip, the overlay's button reopens it
  const revealOpened = useRef(false);
  useEffect(() => {
    if (coreNode?.state !== "REVEAL" || revealOpened.current) return;
    revealOpened.current = true;
    const timer = window.setTimeout(() => setStoryGraph((current) => current ?? REVEAL_GRAPH), 1500);
    return () => window.clearTimeout(timer);
  }, [coreNode?.state]);
  // phase captions for the boss stories: presentation only, one line at a time
  const [captionQueue, setCaptionQueue] = useCountedState<StoryLine[]>("captionQueue", []);
  useEffect(() => {
    if (!captionQueue.length) return;
    const t = setTimeout(() => setCaptionQueue((q) => q.slice(1)), 4500);
    return () => clearTimeout(t);
  }, [captionQueue]);
  // out through the lobby doors in the evacuation (evac:done): the Breach; Skip prologue (opening:skipped): straight to the end
  const skipped = progression.earnedRewards.includes(OPENING_SKIPPED), evacuated = progression.earnedRewards.includes(EVAC_DONE);
  useEffect(() => {
    if (prologue && skipped) { endOpening("skipped"); return; }
    if (!opening || !evacuated) return;
    const t = window.setTimeout(() => beginBreach(false), 2500); // let "You got out" be read before the cinematic
    return () => window.clearTimeout(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [opening, prologue, skipped, evacuated]);
  // the Breach: the cinematic hands over to the street; time moves it on (the first strike, NOVA's nudge, the closing beat)
  useEffect(() => { if (breach?.state === "CINE" && !cineId) onBreachEvent({ type: "CINE_DONE", now: Date.now() }); /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [breach?.state, cineId]);
  useEffect(() => {
    if (!breach || breach.state === "CINE") return;
    if (breach.state === "DONE") { endOpening("breach"); return; }
    const t = window.setInterval(() => onBreachEvent({ type: "TICK", now: Date.now() }), 500);
    return () => window.clearInterval(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [breach?.state]);
  // what is said as each beat lands (and NOVA's one nudge)
  useEffect(() => { if (breach?.lines.length) setCaptionQueue([...breach.lines]); /* eslint-disable-next-line react-hooks/exhaustive-deps */ }, [breach?.state, breach?.nudged]);
  /** Living World outcomes from Scene (living-runtime.ts): all three reducers are idempotent, so a repeat changes nothing */
  /** Wastelands activities (wasteland-runtime.ts): each reducer is once-keyed, so a repeated emit changes nothing */
  const recordWaste = useCallback((event: WasteEmit) => {
    const apply = (f: (p: PlayerProgression) => { progression: PlayerProgression; message: string }) => {
      const msg = f(progressionRef.current).message;
      if (msg) showLivingToast(msg);
      setProgression((current) => f(current).progression);
    };
    if (event.type === "VAULT") apply((p) => resolveVault(p, event.run, event.outcome));
    else if (event.type === "RALLY") apply((p) => resolveRally(p, event.id, event.time));
    else apply((p) => resolveDerby(p, event.run, event.wrecks));
  }, [showLivingToast]);
  /** Fracture Gate descents (descent-runtime.ts): tier chests pay once per tier per week, a clear once per dungeon per day */
  const recordFractureDescent = useCallback((event: DescentEmit) => {
    const now = Date.now();
    const name = dungeonById(event.run.dungeonId)?.name ?? "Descent";
    if (event.type === "TIER_LOOT") {
      const paid = claimTierLoot(progressionRef.current, event.run, event.tier, now).paid;
      if (Object.keys(paid).length) showLivingToast(`${name} · tier chest: ${Object.entries(paid).map(([k, v]) => `${k.replace(/([A-Z])/g, " $1").toLowerCase()} +${v}`).join(", ")}`);
      setProgression((current) => claimTierLoot(current, event.run, event.tier, now).progression);
      return;
    }
    if (event.run.status !== "CLEARED") { showLivingToast(`${name} · ${event.run.reason ?? "descent ended"}`); return; }
    const { seals, nex, drop } = claimDescentClear(progressionRef.current, event.run, now);
    const spoils = `${nex ? ` · ${nex.toLocaleString()}Ξ` : ""}${drop ? ` · dropped ${drop.name}` : ""}`;
    showLivingToast(seals.length ? `Legendary Recognition · ${name}: ${seals.map((x) => x.replace("_", " ").toLowerCase()).join(", ")} seal${seals.length > 1 ? "s" : ""} earned${spoils}` : `${name} cleared${spoils}`);
    setProgression((current) => claimDescentClear(current, event.run, now).progression);
  }, [showLivingToast]);
  const recordLiving = useCallback((event: LivingEmit) => {
    if (event.type === "KILLS") { setProgression((current) => recordCityKills(current, event.city, event.count)); return; }
    if (event.type === "FORGE_HEART") {
      const preview = claimHeart(progressionRef.current);
      if ("message" in preview) showLivingToast(preview.message);
      setProgression((current) => { const r = claimHeart(current); return "progression" in r ? r.progression : current; });
      return;
    }
    if (event.type === "RELIC_KILLS") {
      const preview = recordRelicKills(progressionRef.current, event.itemId, event.count);
      if (preview.message) showLivingToast(preview.message);
      setProgression((current) => recordRelicKills(current, event.itemId, event.count).progression);
      return;
    }
    if (event.type === "SECRET") {
      const ctx = (q: PlayerProgression) => ({ night: event.night, storm: event.storm, nemesisSlain: (q.nemeses ?? []).some((n) => n.status === "SLAIN"), pledged: !!q.story.choices[PLEDGE_KEY] });
      const preview = claimSecret(progressionRef.current, event.id, ctx(progressionRef.current));
      if ("message" in preview) showLivingToast(preview.message);
      setProgression((current) => { const r = claimSecret(current, event.id, ctx(current)); return "progression" in r ? r.progression : current; });
      return;
    }
    if (event.type === "PLAYER_KILLED") {
      const now = Date.now();
      const preview = applyPlayerDeath(progressionRef.current, event.killer, event.regionName, now);
      if (preview.line) showLivingToast(preview.line);
      setProgression((current) => applyPlayerDeath(current, event.killer, event.regionName, now).progression);
      return;
    }
    if (event.type === "NEMESIS_DOWN") {
      if (!event.killed) { showLivingToast("Your nemesis got away."); return; }
      const now = Date.now();
      const preview = applyNemesisKill(progressionRef.current, event.id, now);
      if (preview.line) showLivingToast(preview.line);
      setProgression((current) => applyNemesisKill(current, event.id, now).progression);
      setSummonNemesis(null);
      return;
    }
    if (event.type === "REGION_KILLS") {
      const preview = recordPatrolKills(progressionRef.current, event.region, event.count);
      if (preview.message) showLivingToast(preview.message);
      setProgression((current) => recordPatrolKills(current, event.region, event.count).progression);
      return;
    }
    if (event.type === "EVENT") {
      showLivingToast(resolveLivingEvent(progressionRef.current, event.event, event.outcome).message);
      setProgression((current) => resolveLivingEvent(current, event.event, event.outcome).progression);
      return;
    }
    const preview = recordReach(progressionRef.current, event.x, event.z);
    if (preview.messages.length) showLivingToast(preview.messages.join(" · "));
    setProgression((current) => recordReach(current, event.x, event.z).progression);
  }, [showLivingToast]);
  // boss cinematics (campaign-cine-triggers.ts): the once-only scene plays first, the boss's own dialogue graph waits and opens when it ends
  const pendingBossGraph = useRef<ReturnType<typeof bossDialogueDue>>(null);
  const playBossCine = useCallback((scenarioId: string, moment: BossCineMoment, graph: ReturnType<typeof bossDialogueDue>): boolean => {
    const id = bossCineFor(scenarioId, moment);
    if (!id || !shouldPlayCine(progressionRef.current.story, id)) return false;
    pendingBossGraph.current = graph;
    setCineProgress(0); setCineId((cur) => cur ?? id);
    return true;
  }, []);
  const recordStory = useCallback((event: StoryWorldEvent) => {
    if (event.type === "BOSS_BOUNTY") {
      const paid = claimBossBounty(progressionRef.current, event.scenarioId);
      if (paid.paid > 0) { progressionRef.current = paid.progression; setProgression((current) => claimBossBounty(current, event.scenarioId).progression); showLivingToast(`${paid.first ? "Boss bounty" : "Daily boss bounty"} paid: NΞ ${paid.paid.toLocaleString("en-US")}`); }
      return;
    }
    if (event.type === "LAIR_ENTER") { setStoryGraph((current) => current ?? dialogueDue(progressionRef.current.story)?.graph ?? null); return; }
    if (event.type === "BOSS_LAIR_ENTER" || event.type === "VAULT_ENTER") {
      const id = event.scenarioId as BossStoryId;
      const graph = bossStoryFor(id) ? bossDialogueDue(progressionRef.current.story, id, event.type === "VAULT_ENTER" ? "vault" : "lair") : null;
      if (event.type === "BOSS_LAIR_ENTER" && playBossCine(event.scenarioId, "intro", graph)) return;
      setStoryGraph((current) => current ?? graph);
      return;
    }
    if (event.type === "BOSS_PHASE") { const lines = bossStoryFor(event.scenarioId)?.phaseLines[event.phase]; if (lines?.length) setCaptionQueue([...lines]); return; }
    if (event.type === "BOSS_DEFEATED" || event.type === "BOSS_INTRO_SEEN") {
      const before = progressionRef.current.story;
      const after = applyBossStoryEvent(before, event);
      if (after !== before) { setProgression((current) => ({ ...current, story: applyBossStoryEvent(current.story, event) })); progressionRef.current = { ...progressionRef.current, story: after }; }
      // the kill opens the boss's last-words conversation straight away (if it has one); the vault conversation waits for the player to walk there
      if (event.type === "BOSS_DEFEATED") { const graph = bossDialogueDue(after, event.scenarioId as BossStoryId, "defeat"); if (!playBossCine(event.scenarioId, "defeat", graph)) setStoryGraph((current) => current ?? graph); }
      return;
    }
    const before = progressionRef.current.story;
    const after = applyVaelithEvent(before, event);
    if (after === before) return;
    setProgression((current) => ({ ...current, story: applyVaelithEvent(current.story, event) }));
    progressionRef.current = { ...progressionRef.current, story: after };
    if (event.type === "TRIAL_SURVIVED") setStoryGraph(TRUTH_DIALOGUE);
    if (event.type === "DEFENSE_CLEARED") setStoryGraph(ARTIFACT_DIALOGUE);
  }, []);
  const [levelUpFlash, setLevelUpFlash] = useCountedState<{ level: number; novaUnlocked: string[] } | null>("levelUpFlash", null);
  // mission banners (mission-banner.ts): compare every scripted run's state with the last render; the first render is the baseline, so a run
  // restored from the save never shows a "New mission" banner
  const missionStates: Record<string, string | undefined> = { "awakening": awakening?.state, "broken-signal": mission?.state, "blackout-protocol": blackout?.state, "drowned-relay": relay?.state, "stitched-neon-core": neonCore?.state, "solar-array": solarArray?.state, "core-node": coreNode?.state, "descent-protocol": descent?.state, "system-core": systemCore?.state };
  const missionKey = JSON.stringify(missionStates);
  const prevMissionStates = useRef<Record<string, string | undefined> | null>(null);
  const [missionBanner, setMissionBanner] = useState<MissionBanner | null>(null);
  useEffect(() => {
    const next = JSON.parse(missionKey) as Record<string, string | undefined>;
    if (prevMissionStates.current) { const b = bannerFor(prevMissionStates.current, next); if (b) setMissionBanner(b); }
    prevMissionStates.current = next;
  }, [missionKey]);
  const clearBanner = useCallback(() => setMissionBanner(null), []);
  // diagnostic (F3 "why" line): which tracked state changed identity this render; remove with the F3 line
  canvasWhy.render({ hud, phase, pendingDeployment, menuOpen, settings, adaptiveDpr, lowPerf, autoCap, qualityNotice, vehicleId, garageOpen, inventoryOpen, shopOpen, ruinOpen, cacheBanner, atlasOpen, hubView, travelTo, transit, savedFlash, strategyOpen, analysisOpen, operationsView, last, progression, landmarkToast, cls, subclass, appearance, bodyType, tutorial, showIntro, cineId, cineProgress, introElapsed, mission, awakening, relay, blackout, neonCore, solarArray, coreNode, zoneRuns, descent, systemCore, activeDialogue, deathInfo, showEnding, menuNotice, rewardCards, storyGraph, captionQueue, levelUpFlash });
  const recordXP = (event: WorldSim["xpEvents"][number]) => {
    setProgression((current) => {
      const result = grantXP(current, event.type, { enemyLevel: event.enemyLevel, combatHeat: event.combatHeat, scale: CHALLENGES[current.challenge ?? "STANDARD"].reward });
      if (result.leveledUp) {
        playLevelUp();
        if (result.novaUnlocked.length) playNovaUnlock();
        setLevelUpFlash({ level: result.newLevel, novaUnlocked: result.novaUnlocked });
      }
      return result.progression;
    });
  };

  const toOrbit = () => {
    stopVoice();
    setLast({ credits: hud.credits, kills: hud.kills });
    setMenuOpen(false);
    setPhase("title");
  };

  if (phase === "boot") {
    return <BootSequence reducedMotion={prefersReduced(settings.reducedMotion)} onDone={() => { markBootSeen(); setPhase("title"); }} />;
  }

  if (phase === "title") {
    return (
      <>
        {!menuOpen && (
          <MainMenu
            save={evaluateSave(progression, last !== null)}
            classId={progression.identityClass ?? cls}
            reducedMotion={prefersReduced(settings.reducedMotion)}
            startNotice={menuNotice}
            onContinue={() => setPhase("roster")}
            onNewGame={() => void startNewGame()}
            onCharacter={() => setPhase("roster")}
            onSettings={() => setMenuOpen(true)}
          />
        )}
        {menuOpen && <SettingsWindow completedMissions={progression.completedMissions} settings={settings} onChange={updateSettings} onClose={() => setMenuOpen(false)} onOrbit={() => setMenuOpen(false)} />}
      </>
    );
  }

  if (phase === "roster") {
    return <OperatorRoster progression={progression} onBack={() => setPhase("title")} onProgression={(next) => setProgression(next)}
      onSelect={(save, route) => {
        adoptProgression(save, true);
        setLast(null);
        if (route === "creation") setPhase("loadout");
        else if (route === "director") setPhase("hub");
        else {
          // Resume the chosen operator's first mission, never another slot's tutorial.
          const session = sessionFromProgression(save);
          setCls(session.cls); setSubclass(session.subclass); setAppearance(session.appearance); setBodyType(session.bodyType);
          setTutorial(tutorialForEntry(save));
          setHud((h) => ({ ...h, ...hudIdentity(session), missions: firstMissionHud(save) }));
          setPhase("world");
          travelHome(save);
          // a save that never got out of the Residences picks the prologue up again in Apartment 1204 (story-start.ts)
          resumeOpening(save);
        }
      }} />;
  }

  if (phase === "hub") {
    return (
      <>
        {transit && <TransitOverlay startedAt={transit.startedAt} plan={transit.plan} reduced={transit.reduced} name={transit.target.name} sub={transit.target.sub} color={transit.target.color} />}
        {/* Destiny-style director (Director.tsx): the world map is home; Crucible, Raid, Arsenal and Saves are tabs */}
        {!menuOpen && (
          <Director
            progression={progression}
            onProgression={setProgression}
            onDeploy={startTransit}
            onCrucible={launchCrucible}
            onResume={resumeFromTitle}
            onSystem={() => setMenuOpen(true)}
            operatorName={classById(progression.identityClass ?? cls).name}
            playerClass={progression.identityClass ?? cls}
            notice={menuNotice}
            currentWorld={hud.world ?? null}
            playerPos={{ x: hud.px, z: hud.pz }}
            currentRegion={hud.world === "thalassia" ? "thalassia" : Math.hypot(hud.px - NEON_SITE.x, hud.pz - NEON_SITE.z) < NEON_FLAT * 1.4 ? "neon" : Math.hypot(hud.px - RIVERDALE.x, hud.pz - RIVERDALE.z) < RIVERDALE.r + RIVERDALE.fade ? "riverdale" : hud.regionId || null}
          />
        )}
        {menuOpen && <SettingsWindow completedMissions={progression.completedMissions} settings={settings} onChange={updateSettings} onClose={() => setMenuOpen(false)} onOrbit={() => { setMenuOpen(false); setPhase("title"); }} />}
      </>
    );
  }

  if (phase === "loadout") {
    return (
      <>
        <StartMenu paused={menuOpen} saved={progression.character} gear={progression} onDeploy={prepareDeployment} weaponOrder={activeLoadout(progression, progression.identityClass ?? cls).slots} onSaveCharacter={async (character, equippedGear) => { const base = equippedGear ? { ...progressionRef.current, equippedGear } : progressionRef.current; const result = await persistCharacter(base, character); progressionRef.current = result.progression; setProgression(result.progression); }} onSettings={() => setMenuOpen(true)} onExit={() => setPhase("title")} best={last} />
        {menuOpen && (
          <SettingsWindow
            completedMissions={progression.completedMissions}
            settings={settings}
            onChange={updateSettings}
            onClose={() => setMenuOpen(false)}
            onOrbit={() => setMenuOpen(false)}
          />
        )}
      </>
    );
  }

  if (phase === "briefing" && !pendingDeployment) return null; // recovered by the effect above: a briefing with nothing to brief returns to character setup
  if (phase === "briefing" && pendingDeployment) {
    return (
      <DeploymentBriefing
        deployment={pendingDeployment}
        progression={progression}
        onBack={() => setPhase("loadout")}
        onLaunch={() => deploy(pendingDeployment)}
      />
    );
  }

  return (
    <Profiler id="all" onRender={onProf}><div className="fixed inset-0 bg-background">
      <Profiler id="world" onRender={onProf}><WorldErrorBoundary>
      <GraphicsGuard>{(caps, onCreated) => {
        const preset = RENDER_PRESETS[liveTier];
        // Safari: cap pixel ratio, use hard-edged shadows and skip the post-processing pass, which
        // are the usual causes of a blank or lost context there.
        const maxDpr = caps.safari ? Math.min(preset.dpr, 1.5) : preset.dpr;
        const flags = perfFlags();
        // MEDIUM now gets the grade + bloom too (owner's target frames: every lamp and sign glows); the adaptive governor still drops the
        // stack (lowPerf) if the frame rate cannot hold it, and SMAA replaces the MSAA the composer pass loses
        // phones never mount the composer (bloom mip chain + SMAA + grade, a full-screen pass each at device resolution): they get the
        // CSS grade below instead, so the frame budget goes to resolution and a steady frame rate
        const post = (preset.distortion || liveTier === "MEDIUM") && !touchScreen && !caps.safari && caps.webgl2 && !lowPerf && flags.post;
        // SSAO and depth-of-field are the two costliest passes in the stack — reserve them for
        // the top render tier so MEDIUM/HIGH still get the cheap color-grade + bloom + vignette
        // look without paying for contact-shadow and bokeh sampling every frame.
        const premium = post && liveTier === "ULTRA";
        // LOW / MEDIUM have no post stack (a composer pass would also drop MSAA), so they get the same cool, contrasty grade
        // as a GPU-composited CSS filter on the canvas plus a vignette overlay: no extra WebGL pass, no frame-time cost.
        const liteGrade = !post && flags.post && !flags.fxOff.has("grade");
        return (
      <>
      {transit && <TransitOverlay startedAt={transit.startedAt} plan={transit.plan} reduced={transit.reduced} name={transit.target.name} sub={transit.target.sub} color={transit.target.color} />}
      {flight && <FlightCabinOverlay ride={flight} onArrive={arriveTrip} />}
      {liteGrade && <div aria-hidden className="pointer-events-none fixed inset-0 z-[1]" style={{ background: "radial-gradient(ellipse at center, transparent 50%, rgba(4,6,10,0.55) 100%)" }} />}
      <Canvas
        style={liteGrade ? { filter: cssGrade(gradeFor(gradeRegionAt(hud.px, hud.pz), hud.phase === "Night" || hud.phase === "Moonlight" ? 1 : hud.phase === "Sunset" || hud.phase === "Dawn" ? 0.5 : 0)), transition: "filter 2.5s ease" } : undefined}
        onCreated={onCreated}
        onPointerDown={(event) => {
          if (event.button === 0 || event.button === 2) event.currentTarget.requestPointerLock?.();
        }}
        onContextMenu={(event) => event.preventDefault()}
        shadows={preset.shadows && flags.shadows ? { type: caps.safari ? THREE.PCFShadowMap : THREE.PCFSoftShadowMap } : false}
        dpr={flags.dpr ?? Math.min(touchScreen ? modeProfile.dpr : maxDpr, adaptiveDpr)}
        frameloop={frameInterval(frameRate) ? "never" : "always"}
        gl={{ antialias: !caps.safari, toneMapping: THREE.ACESFilmicToneMapping, powerPreference: "high-performance", failIfMajorPerformanceCaveat: false }}
        camera={{
          position: [START.x, walkHeight(START.x, START.z) + 30, START.z + 46],
          fov: 55,
          // near 0.04 (three's default is 0.1): the first-person gun and arms sit 5-15 cm from the eye and were clipped open
          near: 0.04,
          far: 1800,
        }}
      >
        <color attach="background" args={["#bfe4f2"]} />
        <Suspense fallback={<WorldLoading />}>
            <Profiler id="scene" onRender={onProf}><Scene powers={powers} breach={breach} onBreachEvent={onBreachEvent} onDiscovery={prologue ? undefined : onDiscovery} onStuntPoints={(points) => setProgression((cur) => payStunts(cur, new Date().toISOString().slice(0, 10), points))} onWorldBoss={(id) => setProgression((cur) => payWorldBoss(cur, id))} onArrest={(fine) => setProgression((cur) => ({ ...cur, nexLedger: payFine(cur.nexLedger ?? {}, fine, nexBalance(cur.nexLedger ?? {}), Date.now()) }))} onAshenMark={() => setProgression((cur) => brandAshenMark(cur).progression)} activity={activity} onActivityChange={onActivityChange} openedCaches={openedToday} onStoryEvent={recordStory} onLiving={recordLiving} onWaste={recordWaste} onDescent={recordFractureDescent} summonNemesis={summonNemesis} onHud={setHud} onDrops={onDropsGated} gear={progression} settings={liveSettings} onCameraPreference={(firstPerson) => { window.localStorage.setItem("world-fracture-camera", firstPerson ? "first" : "third"); setSettings((current) => ({ ...current, firstPersonDefault: firstPerson })); }} playerClass={cls} subclassId={subclass} appearance={appearance} bodyType={bodyType} vehicleId={vehicleId} vehicleUnlocked={vehicleUnlocked} activeBuild={progression.activeBuild} abilityBranches={progression.abilityBranches} tutorial={tutorial} onTutorialEvent={recordTutorial} mission={mission} onMissionEvent={recordMission} relay={relay} onRelayEvent={recordRelay} blackout={blackout} onBlackoutEvent={recordBlackout} neonCore={neonCore} onNeonCoreEvent={recordNeonCore} solarArray={solarArray} onSolarArrayEvent={recordSolarArray} coreNode={coreNode} onCoreNodeEvent={recordCoreNode} zoneRuns={zoneRuns} onZoneEvent={recordZone} descent={descent} onDescentEvent={recordDescent} systemCore={systemCore} onSystemCoreEvent={recordSystemCore} awakening={awakening} onAwakeningEvent={recordAwakening} onXP={recordXP} weaponOrder={carriedWeapons(activeLoadout(progression, progression.identityClass ?? cls).slots)} travelTo={travelTo} introPlayback={showIntro ? { elapsed: introElapsed, totalSeconds: introTotalSeconds() } : cineId ? { elapsed: cineProgress * introTotalSeconds(), totalSeconds: introTotalSeconds() } : null} armorState={hud.hp < 35 ? "FRACTURE" : hud.heat > 65 ? "ASCENDANT" : hud.heat > 15 ? "ACTIVE" : "STABLE"} /></Profiler>
          <WorldMountedSignal onChange={setWorldMounted} />
        </Suspense>
        {post && (
          // cinematic grade: cool-leaning teal shadows, a touch more punch, so the HUD's cyan
          // reads against the world the way it does in the reference concept art. SSAO and
          // depth-of-field (the costly passes) only mount on `premium` so this stays a flat
          // cost increase, not a new tier of budget risk, on MEDIUM/HIGH.
          <Profiler id="post" onRender={onProf}><EffectComposer multisampling={0}>
            {!flags.fxOff.has("grade") && <GritGrade grain={!flags.fxOff.has("noise")} vignette={!flags.fxOff.has("vignette")} />}
            {!flags.fxOff.has("bloom") && <Bloom intensity={0.38} luminanceThreshold={1.2} luminanceSmoothing={0.22} mipmapBlur />}
            {!premium && <SMAA />}
            {premium && <SSAO intensity={2.0} radius={0.16} luminanceInfluence={0.42} bias={0.035} />}
            {/* depth of field only during cinematics: gameplay stays sharp */}
            {premium && (showIntro || Boolean(cineId)) && <DepthOfField focusDistance={0.018} focalLength={0.035} bokehScale={1.1} />}
            {/* colour fringing and film grain only in cinematics; live gameplay stays crisp */}
            {!flags.fxOff.has("ca") && (showIntro || Boolean(cineId)) && <ChromaticAberration offset={CA_OFFSET} />}
            {!flags.fxOff.has("noise") && (showIntro || Boolean(cineId)) && <Noise opacity={0.012} premultiply />}
          </EffectComposer></Profiler>
        )}
        <PerfSampler />
        {/* Adaptive quality: when frames drop, lower resolution first, then turn off the
            post-processing stack; recovers when the frame rate is healthy again. */}
        <FrameLimiter interval={frameInterval(frameRate)} />
        <PerformanceMonitor
          bounds={() => monitorBounds(frameRate)}
          flipflops={6}
          onDecline={() => {
            if (devTier) return;
            const cap = governDecline({ dpr: adaptiveDpr, chosen: phoneTier(settings.renderTier, touchScreen), cap: autoCap, secondsSinceLastStep: (performance.now() - lastStepAt.current) / 1000, floor: dprFloor(touchScreen) });
            if (cap) { lastStepAt.current = performance.now(); setAutoCap(cap); setQualityNotice(`Frame rate was low, so graphics quality was lowered to ${cap}. You can change it in Settings.`); window.setTimeout(() => setQualityNotice(null), 6000); }
            setAdaptiveDpr((d) => { const next = dprDown(d, touchScreen); if (next <= 1 && d <= 1) setLowPerf(true); return next; });
          }}
          onIncline={() => setAdaptiveDpr((d) => { const next = dprUp(d, touchScreen); if (next > 1.25) setLowPerf(false); return next; })}
        />
      </Canvas>
      {!post && <CinematicGrade reduce={!!settings.reducedMotion} />}
      </>
        );
      }}</GraphicsGuard>
      </WorldErrorBoundary></Profiler>
       <PerfOverlay pinned={settings.showFps ?? false} />
      {!opening && <ForestAssetStatus />}
       {savedFlash > 0 && <p className="pointer-events-none fixed right-4 top-4 z-30 font-mono text-[10px] uppercase tracking-[0.25em] text-primary" role="status">◌ Auto-saved</p>}
       <HudRails />
       <VoiceSubtitle hidden={atlasOpen} />
       {!cineId && <Profiler id="hud" onRender={onProf}><HUD clean={settings.cleanHud ?? true} civilian={powers === 0} hud={prologue ? { ...hud, markers: [], alerts: [], environment: "" } : hud} level={{ level: progression.level, xp: progression.xp }} tutorialActive={Boolean(tutorial && tutorial.step !== "VICTORY")} onMenu={() => { setInventoryOpen(false); setAtlasOpen(false); setOperationsView(null); setMenuOpen(true); }} onStrategy={() => setStrategyOpen(true)} onGarage={() => setGarageOpen(true)} onAnalyze={() => setAnalysisOpen(true)} onOperations={(view) => { setInventoryOpen(false); setAtlasOpen(false); setOperationsView(view); }} onInventory={() => { setAtlasOpen(false); setOperationsView(null); setCharacterOpen(true); }} onAtlas={() => { setInventoryOpen(false); setOperationsView(null); setAtlasOpen(true); }} /></Profiler>}
       {!tutorial && !hud.insideInterior && <Profiler id="minimap" onRender={onProf}><Minimap hud={hud} known={(id) => isLandmarkKnown(progression, id)} /></Profiler>}
       {!tutorial && !prologue && <Profiler id="quest" onRender={onProf}><QuestTracker progression={progression} /></Profiler>}
       {storyGraph && <StoryDialogue key={storyGraph.id} graph={storyGraph} story={progression.story} onStory={applyStory} onDone={finishStoryGraph} />}
       {!storyGraph && !activeDialogue && objectiveFor(progression.story) && progression.story.stages["vaelith"] !== undefined && <p className="pointer-events-none fixed left-4 top-24 z-20 max-w-[280px] font-mono text-[10px] uppercase tracking-[0.18em] text-primary/80">Vaelith · {objectiveFor(progression.story)!.text}</p>}
       {!storyGraph && !activeDialogue && captionQueue[0] && <p className="pointer-events-none fixed inset-x-0 bottom-36 z-20 mx-auto w-[min(92vw,560px)] border border-border/60 bg-background/80 p-3 text-sm text-foreground" role="status"><span className="mr-2 font-mono text-[10px] uppercase tracking-[0.25em] text-primary">{captionQueue[0].speaker}</span>{captionQueue[0].text}</p>}
       {!storyGraph && !activeDialogue && bossObjective(progression.story) && <p className="pointer-events-none fixed left-4 top-36 z-20 max-w-[280px] font-mono text-[10px] uppercase tracking-[0.18em] text-primary/80">{bossObjective(progression.story)!.text}</p>}
       {activeDialogue && <DialogueOverlay lines={activeDialogue} onDone={() => setActiveDialogue(null)} />}
       {deathInfo && <DeathOverlay cause={deathInfo.cause} cargoLost={deathInfo.cargoLost} deaths={deathInfo.deaths} onDone={() => setDeathInfo(null)} />}
       {activity && <ActivityTracker def={activity.def} run={activity.run} onAbandon={abandonActivity} px={hud.px} pz={hud.pz} />}
      {activityResult && <ActivityResultPanel result={activityResult} onDone={() => setActivityResult(null)} />}
      {rewardCards && <ScenarioRewardCards title={rewardCards.title} cards={rewardCards.cards} onDone={() => setRewardCards(null)} />}
      {missionBanner && <MissionBannerView banner={missionBanner} onDone={clearBanner} />}
      {levelUpFlash && <LevelUpOverlay level={levelUpFlash.level} novaUnlocked={levelUpFlash.novaUnlocked} onDone={() => setLevelUpFlash(null)} />}
       {showEnding && <EndingOverlay progression={progression} onClose={() => setShowEnding(false)} />}
       {/* Nexus City Residences (ResidencePanels): spots on every floor, the elevator directory, residents, the first morning, the evacuation */}
       <ResidencePanels inside={hud.insideInterior} spotId={hud.homeSpot} liftCall={hud.liftCall} residentId={hud.resident} progression={progression}
         setProgression={(f) => setProgression(f)} toast={showLivingToast} say={(line) => setCaptionQueue((q) => [...q, line])}
         blocked={menuOpen || inventoryOpen || characterOpen || housingOpen !== null || garageOpen}
         open={{ menu: () => { setAtlasOpen(false); setOperationsView(null); setMenuOpen(true); }, stash: () => setInventoryOpen(true), wardrobe: () => setCharacterOpen(true), garage: () => setGarageOpen(true) }} />
       {hud.insideInterior && !housingOpen && !realty && (hud.insideInterior === "neon-property-office" || (interiorById(hud.insideInterior)?.kind === "APARTMENT" && (!interiorById(hud.insideInterior)?.layout || hud.insideInterior === "nexus-res-1204")) || interiorById(hud.insideInterior)?.kind === "HOME") && (
         <div className="pointer-events-none absolute bottom-36 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => { if (hud.insideInterior === "neon-property-office") setRealty({ start: null }); else setHousingOpen("DECORATE"); }}>{hud.insideInterior === "neon-property-office" ? "Talk to the agent · Buy homes" : interiorById(hud.insideInterior)?.homeId ? "Decorate this home" : "Decorate my homes"}</Button>
         </div>
       )}
       {stormHere && !hud.insideInterior && (
         <div className="pointer-events-none absolute bottom-64 left-1/2 z-[61] -translate-x-1/2 text-center">
           <p className="mb-1 font-mono text-[10px] uppercase tracking-[0.25em] text-[#8ab5ff]">{stormHere.quest}</p>
           <Button className="pointer-events-auto" variant="outline" onClick={() => stormAct({ site: hud.stormSite ?? null, action: "interact" })}>E · {stormHere.text}</Button>
         </div>
       )}
       {/* nightclub dance floor (dance.ts): Pulse Array and Afterglow */}
       {hud.insideInterior && !dancing && DANCE_VENUES[interiorById(hud.insideInterior)?.venueId ?? ""] && (
         <div className="pointer-events-none absolute bottom-64 left-1/2 z-[61] -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => setDancing(interiorById(hud.insideInterior)!.venueId!)}>Hit the dance floor{danceBest(progression, interiorById(hud.insideInterior)!.venueId!) ? ` · best ${danceBest(progression, interiorById(hud.insideInterior)!.venueId!).toLocaleString()}` : ""}</Button>
         </div>
       )}
       {dancing && hud.insideInterior && <DanceFloor venueId={dancing} progression={progression} onProgression={(next) => setProgression((cur) => recordDance(cur, dancing, danceBest(next, dancing)))} onFinish={(r) => { const v = dancing; venueSave((p) => recordFact(recordDance(p, v, r.score), v, "danced")); }} onClose={() => setDancing(null)} />}
       {/* Pixel Pit reflex cabinet (arcade.ts): Crown Casino */}
       {hud.insideInterior && !arcadeAt && !dancing && ARCADE_VENUES[interiorById(hud.insideInterior)?.venueId ?? ""] && (() => {
         const id = interiorById(hud.insideInterior)!.venueId!, best = arcadeBest(progression, id);
         return (
           <div className="pointer-events-none absolute bottom-64 left-1/2 z-[61] -translate-x-1/2">
             <Button className="pointer-events-auto" variant="outline" onClick={() => setArcadeAt(id)}>Play {ARCADE_VENUES[id]!.cabinet}{best ? ` · best ${best.toLocaleString()}` : ""}</Button>
           </div>
         );
       })()}
       {arcadeAt && hud.insideInterior && <ArcadeCabinet venueId={arcadeAt} progression={progression} onProgression={(next) => setProgression((cur) => recordArcade(cur, arcadeAt, arcadeBest(next, arcadeAt)))} onFinish={(r) => { if (r.won) { const v = arcadeAt; venueSave((p) => recordFact(p, v, "jackpot")); } }} onClose={() => setArcadeAt(null)} />}
       {/* venue life: talk to the people inside, order tonight's special, the Four-Beat Dance, the venue's challenges */}
       {hud.insideInterior && !dancing && !arcadeAt && !fourBeatAt && (() => {
         const inside = interiorById(hud.insideInterior); const venue = inside?.kind === "VENUE" ? inside.venueId : undefined;
         if (!inside || !venue) return null;
         const hour = Number.parseInt(hud.clock, 10) || 0;
         const near = CAST.filter((c) => c.venue === venue && Math.hypot(hud.px - (inside.origin.x + c.spot.x), hud.pz - (inside.origin.z + c.spot.z)) < 2.6 && c.name !== inside.npcName?.split(",")[0]);
         return <VenuePanel venueId={venue} name={inside.name} progression={progression} hour={hour} near={talkWith ? [] : near}
           onTalk={(id) => { setTalkWith(id); }}
           onSpecial={() => {
             const r = orderSpecial(progressionRef.current, activeBuffs.current, venue, hour);
             if ("error" in r) { setCaptionQueue((q) => [...q, { speaker: inside.name, text: r.error }]); return; }
             activeBuffs.current = r.buffs;
             venueSave(() => r.progression);
             setCaptionQueue((q) => [...q, { speaker: inside.npcName?.split(",")[0] ?? inside.name, text: `One ${r.special.name}. ${r.special.blurb}` }]);
           }}
           onFourBeat={FOURBEAT_BPM[venue] ? () => setFourBeatAt(venue) : null} />;
       })()}
       {talkWith && hud.insideInterior && <VenueTalk key={talkWith} npc={talkWith} progression={progression}
         onTopic={(t: Topic) => { const d = claimDiscovery(progressionRef.current, t); if (d.paid) { venueSave(() => d.progression); setCaptionQueue((q) => [...q, { speaker: "Discovery", text: `${d.paid!.title} · ${rewardText(d.paid!.reward)}` }]); } }}
         onClose={() => setTalkWith(null)} />}
       {fourBeatAt && hud.insideInterior && <FourBeatDance venueId={fourBeatAt} color={fourBeatAt === NEXUS_DINER.id ? NEXUS_DINER.color : "#35efff"}
         onFinish={(won) => { if (won) { const v = fourBeatAt; venueSave((p) => recordFact(p, v, "fourbeat")); } }} onClose={() => setFourBeatAt(null)} />}
       {housingOpen && <HousingPanel progression={progression} startTab={housingOpen} startHome={interiorById(hud.insideInterior ?? null)?.homeId} onProgression={setProgression} onClose={() => setHousingOpen(null)} />}
       {hud.insideInterior && hud.interiorName && hud.sub.startsWith("Shop") && !interiorById(hud.insideInterior)?.shopId && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2 text-center">
           {hud.interiorOpen ? (
             <Button className="pointer-events-auto" variant="outline" onClick={() => setOperationsView("ARSENAL")}>Browse {hud.interiorName}</Button>
           ) : (
             <p className="border border-border/60 bg-background/60 px-3 py-1 font-mono text-[10px] uppercase tracking-[0.2em] text-muted-foreground">{hud.interiorName} is closed for the night</p>
           )}
         </div>
       )}
       {hud.skateShopNear && !skateOpen && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => setSkateOpen(true)}>[Y] Kickz Skate Shop · Jet boots</Button>
         </div>
       )}
       {skateOpen && <SkateShop progression={progression} onProgression={setProgression} onClose={() => setSkateOpen(false)} />}
       <TouchControls civilian={powers === 0} awake={breach?.state === "ANCHOR"} bindings={settings.bindings} simple={settings.simplePhoneHud ?? true} disabled={Boolean(housingOpen || menuOpen || characterOpen || inventoryOpen || atlasOpen || operationsView || shopOpen || skateOpen || npcOpen || forgeOpen || basePanel || ruinOpen || showIntro || cineId || deathInfo || storyGraph || activeDialogue || transit || flight)} />
       {powers >= 2 && !cineId && <DashHud bindings={settings.bindings} />}
      {powers >= 2 && !cineId && <GrenadeHud bindings={settings.bindings} />}
      <NexChip ledger={progression.nexLedger} />
      {powers >= 3 && !cineId && <ConsumableHud progression={progression} bindings={settings.bindings} disabled={Boolean(housingOpen || menuOpen || characterOpen || inventoryOpen || atlasOpen || operationsView || shopOpen || skateOpen || npcOpen || forgeOpen || basePanel || ruinOpen || showIntro || cineId || deathInfo || storyGraph || activeDialogue || transit || flight || hud.hp <= 0)} onUse={useConsumable} />}
       <KillPlaylistPlayer volume={(settings.volume ?? 0.7) * (settings.musicVolume ?? 1)} muted={!!settings.mute?.music} />
       {hud.garageNear && !basePanel && !hud.shopNearId && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => setBasePanel(hud.garageNear as GarageId)}>[Y] Garage · {GARAGES[hud.garageNear as GarageId]?.name}</Button>
         </div>
       )}
       {hud.residenceNear && !realty && !basePanel && !hud.garageNear && !hud.shopNearId && (() => { const d = deedById(hud.residenceNear!); if (!d) return null; const mine = ownsDeed(progression, d.id); return (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => setRealty({ start: d.id })}>[Y] {d.address} · {mine ? "Your home · garage" : `For sale · NΞ ${d.price.toLocaleString()}`}</Button>
         </div>
       ); })()}
       {parkNotice && <p className="pointer-events-none absolute bottom-36 left-1/2 -translate-x-1/2 border border-emerald-400/50 bg-background/80 px-3 py-1 font-mono text-xs text-emerald-300" role="status">{parkNotice}</p>}
       {realty && <RealEstateStore progression={progression} onProgression={setProgression} onClose={() => setRealty(null)} startId={realty.start} nearId={hud.residenceNear ?? null}
         onDecorate={(id) => { setRealty(null); setHousingOpen("DECORATE"); void id; }}
         onTravel={(name, x, z) => { setRealty(null); startTransit({ id: `home-${name}`, name, sub: "Home", color: "#e8c39e", x, z }); }}
         onDriveOut={driveOut} />}
       {basePanel && <GaragePanel garageId={basePanel} progression={progression} onProgression={setProgression} onSelectVehicle={(v) => { if (v) setVehicleId(v); }} onClose={() => setBasePanel(null)} />}
       {hud.vaelNear && !forgeOpen && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto border-[#ffb23e] text-[#ffd79a]" variant="outline" onClick={() => setForgeOpen(true)}>[Y] Speak with Vael · The Godforge</Button>
         </div>
       )}
       {forgeOpen && <ForgePanel progression={progression} onProgression={setProgression} onClose={() => setForgeOpen(false)} />}
       {hud.npcNear && !hud.shopNearId && !npcOpen && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => setNpcOpen(hud.npcNear?.id ?? null)}>[Y] Talk · {hud.npcNear.name} <span className="ml-2 text-muted-foreground">{hud.npcNear.title}</span></Button>
         </div>
       )}
       {hud.transitNear && !transitOpen && (
         <div className="pointer-events-none absolute bottom-36 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => setTransitOpen(hud.transitNear?.id ?? null)}>[Y] Departures · {hud.transitNear.name}</Button>
         </div>
       )}
       {transitOpen && !hangarOpen && <TransitPanel terminalId={transitOpen} progression={progression} onClose={() => setTransitOpen(null)} onFly={boardTrip} onOpenHangar={(id) => setHangarOpen(id)} onProgression={setProgression} />}
       {hangarOpen && <PhantomHangar terminalId={hangarOpen} progression={progression} onProgression={setProgression} onClose={() => setHangarOpen(null)} />}
       {hud.elevatorRide && (
         <div className="pointer-events-none absolute left-1/2 top-[30%] -translate-x-1/2 border border-cyan-300/50 bg-background/80 px-5 py-3 text-center font-mono backdrop-blur-sm">
           <p className="text-[9px] uppercase tracking-[0.3em] text-cyan-300">Thalassia elevator</p>
           <p className="mt-1 text-sm uppercase tracking-wider">{hud.elevatorRide.down ? "Descending to the Sentry Dock" : "Rising to the surface"} · {hud.elevatorRide.left} s</p>
         </div>
       )}
       <DescentTracker descent={hud.descent ?? undefined} />
       {!prologue && <LivingTracker living={hud.living} px={hud.px} pz={hud.pz} toast={livingToast} patrol={progression.patrol} waste={hud.waste ?? null} />}
       {npcOpen && <LivingNpcPanel npcId={npcOpen} progression={progression} eventTitle={hud.living?.event && hud.living.event.phase !== "WON" && hud.living.event.phase !== "FAILED" ? hud.living.event.title : null} onProgression={setProgression} onClose={() => setNpcOpen(null)} />}
       {hud.shopNearId && !shopOpen && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2">
           <Button className="pointer-events-auto" variant="outline" onClick={() => setShopOpen(hud.shopNearId ?? null)}>[Y] Trade · {hud.shopNearName}</Button>
         </div>
       )}
       {hud.cacheNear && !hud.shopNearId && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2 border border-border/60 bg-background/70 px-4 py-2 text-center font-mono text-[11px] uppercase tracking-[0.18em]">
           <p style={{ color: RARITY_HEX[hud.cacheNear.rarity] }}>{hud.cacheNear.rarity} · {hud.cacheNear.label}</p>
           <p className="mt-1 text-muted-foreground">{hud.cacheNear.ok ? "[Y] Open" : hud.cacheNear.reason}</p>
           {hud.cacheNear.label.startsWith("Encrypted") && <div className="mt-1 h-1 w-48 bg-muted"><div className="h-1 bg-primary" style={{ width: `${Math.round(hud.cacheNear.hold * 100)}%` }} /></div>}
         </div>
       )}
       {hud.ruinNear && !ruinOpen && !hud.shopNearId && !hud.cacheNear && (
         <div className="pointer-events-none absolute bottom-24 left-1/2 -translate-x-1/2 border border-border/60 bg-background/70 px-4 py-2 text-center font-mono text-[11px] uppercase tracking-[0.18em]">
           <p style={{ color: "#ffb23e" }}>Ancient ruin · {hud.ruinNear.name}</p>
           <p className="mt-1 text-muted-foreground">{hud.ruinNear.done ? "Its power is spent" : hud.ruinNear.reach ? "[U] Attune a weapon" : `${Math.round(hud.ruinNear.dist)} m`}</p>
         </div>
       )}
       {ruinOpen && (() => {
         const ruin = ruinById(ruinOpen);
         if (!ruin) return null;
         const rule = ABILITY_RULES[ruin.ability];
         return (
           <div className="absolute left-1/2 top-1/2 w-[min(92vw,30rem)] -translate-x-1/2 -translate-y-1/2 border border-border/70 bg-background/90 p-4 font-mono text-xs">
             <p className="text-sm uppercase tracking-[0.2em]" style={{ color: "#ffb23e" }}>{ruin.name}</p>
             <p className="mt-1 text-muted-foreground">{ruin.blurb}</p>
             <p className="mt-2">Grants: +{EVOLVE_POWER_BONUS} power, {ruin.element} element, <b>{rule.name}</b> — {rule.blurb}</p>
             <p className="mt-1 text-muted-foreground">Needs weapon level {EVOLVE_MIN_LEVEL}+, {EVOLVE_CATALYSTS} forge catalysts, {EVOLVE_ELEMENT_AMOUNT} {ruin.material}. One weapon per ruin; a weapon evolves once.</p>
             <div className="mt-3 space-y-1">
               {progression.inventory.filter(isWeapon).map((w) => {
                 const c = canEvolve(progression, ruin, w.id);
                 return (
                   <div key={w.id} className="flex items-center justify-between gap-2">
                     <span>{w.name} · L{w.level} · {w.power}{w.evolution ? " · EVOLVED" : ""}</span>
                     <Button size="sm" variant="outline" disabled={!c.ok} title={c.reason} onClick={() => { setProgression((cur) => evolveWeapon(cur, ruin.id, w.id)); setRuinOpen(null); }}>{c.ok ? "Evolve" : c.reason}</Button>
                   </div>
                 );
               })}
             </div>
             <Button className="mt-3" size="sm" variant="ghost" onClick={() => setRuinOpen(null)}>Close [U]</Button>
           </div>
         );
       })()}
       {cacheBanner && (
         <div className="pointer-events-none absolute left-1/2 top-28 -translate-x-1/2 border border-border/60 bg-background/80 px-5 py-3 text-center font-mono text-xs uppercase tracking-[0.18em]">
           <p style={{ color: RARITY_HEX[cacheBanner.rarity as keyof typeof RARITY_HEX] }}>{cacheBanner.rarity} cache recovered</p>
           {cacheBanner.lines.map((l) => <p key={l} className="mt-1 text-foreground">{l}</p>)}
         </div>
       )}
       {shopOpen && <ShopWindow shopId={shopOpen} progression={progression} onProgression={setProgression} onClose={() => setShopOpen(null)} />}
       {characterOpen && <CharacterScreen progression={progression} onProgression={setProgression} classId={cls} subclassId={subclass} appearance={appearance} onAppearance={setAppearance} onClose={() => setCharacterOpen(false)} onInventory={() => { setCharacterOpen(false); setInventoryOpen(true); }} onSettings={() => { setCharacterOpen(false); setMenuOpen(true); }} />}
       {inventoryOpen && <InventoryWindow progression={progression} onProgression={setProgression} onClose={() => setInventoryOpen(false)} classId={cls} appearance={appearance} />}
       {phase === "world" && <SiteBanner x={hud.px} z={hud.pz} hidden={atlasOpen || !!landmarkToast || menuOpen} />}
       {worldNews && <div className="pointer-events-none absolute left-1/2 top-16 z-30 w-[min(30rem,90vw)] -translate-x-1/2 border-l-2 border-primary bg-background/85 px-3 py-2" role="status"><p className="font-mono text-[9px] uppercase tracking-[0.3em] text-primary">World news</p><p className="text-xs">{worldNews}</p></div>}
      {landmarkToast && !atlasOpen && !cineId && <HudRail side="left" order={0}><div className="pointer-events-none absolute left-1/2 top-28 z-30 w-[min(26rem,86vw)] -translate-x-1/2 border-l-2 border-primary bg-background/80 px-3 py-2" role="status"><p className="font-mono text-[9px] uppercase tracking-[0.3em] text-primary">Landmark discovered</p><p className="text-sm font-semibold">{landmarkToast.name}</p><p className="mt-0.5 text-[11px] text-muted-foreground">{landmarkToast.history}</p></div></HudRail>}
       {atlasOpen && <WorldAtlas onStartRace={startRace} activeActivityId={activity?.def.id ?? null} progression={progression} markers={hud.markers} px={hud.px} pz={hud.pz} currentRegion={hud.region} phase={hud.phase} onClose={() => setAtlasOpen(false)} onProgression={setProgression} onTravel={(a) => { setAtlasOpen(false); startTransit({ id: a.id, name: a.name, sub: ACTIVITY_LABEL[a.kind], color: ACTIVITY_COLOR[a.kind], x: a.drop.x, z: a.drop.z, ...(a.drop.y !== undefined ? { y: a.drop.y } : {}) }); }} />}
      {awakening && <AwakeningOverlay run={awakening} onEvent={recordAwakening} />}
      {/* the Breach: what to do, in a line, and at most one quiet input hint (breach.ts); no checklist */}
      {breach && BREACH_OBJECTIVE[breach.state] && !cineId && phase === "world" && !menuOpen && <div className="pointer-events-none fixed left-1/2 top-14 z-20 w-[min(90vw,26rem)] -translate-x-1/2 text-center" role="status">
        <p className="font-mono text-[10px] uppercase tracking-[0.3em] text-violet-200/80">The Fracture</p>
        <p className="mt-0.5 text-sm font-semibold uppercase tracking-wider text-white drop-shadow">{BREACH_OBJECTIVE[breach.state]}</p>
        {breach.hint && <p className="mt-1 font-mono text-[10px] uppercase tracking-[0.2em] text-white/60">{breach.hint}</p>}
      </div>}
      {prologue && !cineId && phase === "world" && !menuOpen && <div className="pointer-events-none fixed left-4 top-44 z-20">
        <p className="font-mono text-[10px] uppercase tracking-[0.3em] text-violet-200/80">{breach ? "Prologue · The Fracture" : "Prologue · Before the Fracture"}</p>
        <button type="button" onClick={() => setProgression((p) => skipOpening(p))} className="pointer-events-auto mt-1 border border-white/25 bg-black/40 px-3 py-1 font-mono text-[10px] uppercase tracking-[0.2em] text-white/70 hover:border-white/60 hover:text-white">Skip prologue</button>
      </div>}
      {mission && <BrokenSignalOverlay mission={mission} onEvent={recordMission} />}
      {blackout && <BlackoutProtocolOverlay mission={blackout} onEvent={recordBlackout} />}
      {relay && <DrownedRelayOverlay mission={relay} onEvent={recordRelay} />}
      {neonCore && <StitchedNeonCoreOverlay mission={neonCore} onEvent={recordNeonCore} />}
      {solarArray && <SolarArrayOverlay mission={solarArray} onEvent={recordSolarArray} />}
      {coreNode && <CoreNodeOverlay mission={coreNode} onEvent={recordCoreNode} talking={storyGraph?.id === REVEAL_GRAPH.id} onTalk={() => setStoryGraph((current) => current ?? REVEAL_GRAPH)} />}
      {ZONE_MISSION_IDS.map((id) => { const run = zoneRuns[id]; return run ? <ZoneMissionOverlay key={id} mission={run} onEvent={(e) => recordZone(id, e)} /> : null; })}
      {descent && <DescentProtocolOverlay mission={descent} onEvent={recordDescent} near={!descent.target || Math.hypot(descent.target.x - (hud.px ?? 0), descent.target.z - (hud.pz ?? 0)) < (descent.state === "TRACING" ? REACTOR_REACH : AIRLOCK_REACH)} />}
      {systemCore && <SystemCoreOverlay mission={systemCore} onEvent={recordSystemCore} />}
      {tutorial && !cineId && <HudRail side="left" order={0}><OnboardingSignal tutorial={tutorial} classId={cls} onOpenHub={() => { setTutorial(null); setOperationsView("ABILITIES"); }} /></HudRail>}
      {tutorial?.step === "VICTORY" && (
        <VictoryReport
          classId={cls}
          abilityName={nodeById(classBuild(cls).slots.TACTICAL)?.name ?? ""}
          onContinue={() => { setTutorial(null); setOperationsView("ABILITIES"); }}
        />
      )}
      {qualityNotice && !touchScreen && <div className="pointer-events-none absolute left-1/2 top-16 z-50 -translate-x-1/2 border border-border/60 bg-background/80 px-4 py-2 font-mono text-[11px] uppercase tracking-[0.15em]">{qualityNotice}</div>}
      {cineId && worldMounted && <MissionCinematic id={cineId} onProgress={setCineProgress} onDone={(_handoff, _skipped) => { const id = cineId; const played = markCinePlayed(progressionRef.current.story, id); const next = CAMPAIGN_CHAIN[id] ?? BOSS_CINE_CHAIN[id]; setCineProgress(0); setCineId(next && shouldPlayCine(played, next) ? next : null); if (!(next && shouldPlayCine(played, next)) && pendingBossGraph.current) { const g = pendingBossGraph.current; pendingBossGraph.current = null; setStoryGraph((cur) => cur ?? g); } setProgression((cur) => ({ ...cur, story: markCinePlayed(cur.story, id) })); }} />}
      {showIntro && worldMounted && <IntroCinematic onComplete={() => setShowIntro(false)} onTick={setIntroElapsed} />}
      {strategyOpen && <RaidStrategyPanel onClose={() => setStrategyOpen(false)} />}
      {analysisOpen && <ZoneAnalysisPanel zoneName={hud.region} onClose={() => setAnalysisOpen(false)} />}
      {operationsView && <OperationsHub onStartActivity={startActivityById} activeActivityId={activity?.def.id ?? null} initialView={operationsView} progression={progression} onProgression={setProgression} onClose={() => setOperationsView(null)} />}
      {progression.tutorialComplete && !tutorial && !vehicleUnlocked && <div className="fixed inset-0 z-40 grid place-items-center bg-background/80 p-4"><section className="w-full max-w-3xl border border-primary bg-card p-6"><p className="font-mono text-[10px] uppercase tracking-[0.3em] text-primary">Mission 01 complete · Garage assistant online</p><h2 className="mt-2 text-2xl font-semibold">Choose your first vehicle</h2><p className="mt-2 text-sm text-muted-foreground">This frame becomes your permanent world-travel unlock.</p><div className="mt-5 grid gap-3 sm:grid-cols-2">{STARTER_VEHICLES.map((vehicle) => <Button key={vehicle.id} variant="outline" onClick={() => { setVehicleId(vehicle.id); setProgression((current) => rewardVehicle(current, vehicle.id)); }} className="h-auto min-h-36 items-start justify-start rounded-none p-4 text-left whitespace-normal"><span><span className="font-mono text-base">{vehicle.name}</span><span className="mt-2 block text-xs text-muted-foreground">{vehicle.role}</span></span></Button>)}</div></section></div>}
      <Profiler id="cloud" onRender={onProf}><CloudSavePanel progression={progression} onProgression={adoptProgression} /></Profiler>
      {garageOpen && <div className="fixed inset-0 z-40 grid place-items-center bg-background/80 p-4"><section className="max-h-[85vh] w-full max-w-4xl overflow-y-auto border border-border bg-card p-6"><div className="flex items-start justify-between"><div><p className="font-mono text-[10px] uppercase tracking-[0.3em] text-primary">Garage assistant</p><h2 className="mt-2 text-2xl">Vehicle registry</h2><p className="mt-1 text-xs text-muted-foreground">Garage loadout {progression.garageLoadout.length}/3</p></div><Button variant="outline" onClick={() => setGarageOpen(false)}>Back</Button></div><div className="mt-5 grid gap-2 sm:grid-cols-2 lg:grid-cols-3">{VEHICLES.map((vehicle) => { const owned = progression.ownedVehicles.includes(vehicle.id); const selected = progression.selectedVehicle === vehicle.id; return <div key={vehicle.id} className={`border p-3 ${selected ? "border-primary" : "border-border"}`}><p className="font-mono text-sm">{vehicle.name}</p><p className="mt-1 text-[10px] uppercase text-muted-foreground">{selected ? "Active · summon with V" : owned ? "Owned" : vehicleAcquisition(vehicle).replace("_", " ")}</p>{owned && !selected && <Button size="sm" variant="outline" className="mt-3" onClick={() => { setVehicleId(vehicle.id); setProgression((current) => ({ ...current, selectedVehicle: vehicle.id })); }}>Equip</Button>}</div>; })}</div></section></div>}
      {menuOpen && (
        <SettingsWindow
            completedMissions={progression.completedMissions}
          settings={settings}
          onChange={updateSettings}
          onClose={() => setMenuOpen(false)}
          onOrbit={toOrbit}
        />
      )}
    </div></Profiler>
  );
}

/** Renders the world on an even cadence when a frame cap is set (Canvas frameloop "never"): one frame every `interval` ms,
 * scheduled against the display's refresh so a 120 Hz phone shows every fourth refresh, not a jittery mix. */
function FrameLimiter({ interval }: { interval: number | null }) {
  const advance = useThree((s) => s.advance);
  useEffect(() => {
    if (!interval) return;
    let raf = 0, next = 0;
    const loop = (t: number) => {
      raf = requestAnimationFrame(loop);
      if (!next) next = t;
      if (t + 1.5 < next) return;
      // keep the cadence (catch up at most one frame after a stall instead of bursting)
      next = Math.max(next + interval, t);
      advance(t / 1000); // frameloop "never": R3F's clock runs on the timestamp given, in seconds
    };
    raf = requestAnimationFrame(loop);
    return () => cancelAnimationFrame(raf);
  }, [interval, advance]);
  return null;
}

import { useEffect, useMemo, useRef } from "react";
import { useFrame } from "@react-three/fiber";
import * as THREE from "three";
import { DistrictLight } from "./DistrictLight";
import { scenarioById } from "@/game/unique-scenarios";
import { walkHeight } from "@/game/terrain";
import { RAID_INSTANCES, raidExitPad } from "@/game/raid-instances";
import type { WorldSim } from "@/game/sim";

/** Raid 02: the burned cathedral and its Cantor, built procedurally (no authored model yet). The arena is a ring of broken gothic
 * columns round an ash floor, four tolling bells hung over the same ring the bell-toll hazard lands on (scenario-encounters.ts: radius
 * 30), a dais with a wall of organ pipes at the back, and braziers that gutter and flare with the fight. The Cantor is a tall hollow
 * robe with a lit cowl and a mouth that opens with each tell, four long sleeves that rise to conduct and a halo of small bells; the
 * voice in its chest burns white while the finale window is open. About 24 m tall so the fight fits a 66 m arena. */
const PHASE_COLOR = ["#ff8a3c", "#ffb347", "#ff5a3c", "#fff1a8"] as const;
const ARENA = scenarioById("cantor")?.lairAt ?? { x: 0, z: 0 };
const EXIT = (() => { const r = RAID_INSTANCES.find((x) => x.scenarioId === "cantor"); if (!r) return { x: 0, z: 0 }; const p = raidExitPad(r); return { x: p.x - ARENA.x, z: p.z - ARENA.z }; })();

const stone = new THREE.MeshStandardMaterial({ color: "#241c1a", metalness: 0.2, roughness: 0.85, emissive: "#2a0e06", emissiveIntensity: 0.5 });
const char = new THREE.MeshStandardMaterial({ color: "#14100f", metalness: 0.3, roughness: 0.7, emissive: "#3a1306", emissiveIntensity: 0.6 });
const brass = new THREE.MeshStandardMaterial({ color: "#6b4a22", metalness: 0.8, roughness: 0.35, emissive: "#6a2a08", emissiveIntensity: 0.7 });
const ember = new THREE.MeshBasicMaterial({ color: "#ffb36b", toneMapped: false });

/** the four tolling bells: the same four angles the bell-toll hazard ring uses are free, so they hang between the columns */
const BELL_ANGLES = [0.25, 0.25 + Math.PI / 2, 0.25 + Math.PI, 0.25 + (3 * Math.PI) / 2];
const BELL_RADIUS = 30;

function Column({ x, z, h, lean, a }: { x: number; z: number; h: number; lean: number; a: number }) {
  return (
    <group position={[x, 0, z]} rotation={[lean, -a, lean * 0.6]}>
      <mesh material={stone} position={[0, h / 2, 0]}><cylinderGeometry args={[1.5, 2.1, h, 8]} /></mesh>
      <mesh material={stone} position={[0, 0.6, 0]}><boxGeometry args={[5, 1.2, 5]} /></mesh>
      <mesh material={brass} position={[0, h - 0.2, 0]} rotation-x={Math.PI / 2}><torusGeometry args={[1.7, 0.22, 6, 14]} /></mesh>
    </group>
  );
}

export function AshenChoirArena() {
  const group = useRef<THREE.Group>(null!);
  const flames = useRef<THREE.Group>(null);
  const embers = useRef<THREE.Group>(null);
  const bells = useRef<THREE.Group>(null);
  const y = useMemo(() => walkHeight(ARENA.x, ARENA.z), []);
  const columns = useMemo(() => Array.from({ length: 12 }, (_, i) => { const a = (i / 12) * Math.PI * 2 + 0.1; return { x: Math.cos(a) * 68, z: Math.sin(a) * 68, h: 12 + ((i * 5) % 9), lean: ((i % 3) - 1) * 0.05, a }; }), []);
  const emberSpots = useMemo(() => Array.from({ length: 36 }, (_, i) => { const a = i * 2.399, r = 8 + ((i * 11) % 52); return { x: Math.cos(a) * r, z: Math.sin(a) * r, s: 0.25 + (i % 4) * 0.15, p: i * 1.7 }; }), []);
  const pipes = useMemo(() => Array.from({ length: 13 }, (_, i) => ({ x: (i - 6) * 2.3, h: 14 - Math.abs(i - 6) * 1.1 })), []);
  useFrame(({ clock, camera }) => {
    const g = group.current; if (!g) return;
    const near = Math.hypot(camera.position.x - ARENA.x, camera.position.z - ARENA.z) < 450;
    g.visible = near; if (!near) return;
    const t = clock.elapsedTime;
    if (flames.current) flames.current.children.forEach((c, i) => { c.scale.set(1, 0.85 + Math.sin(t * 7 + i * 2) * 0.2 + Math.sin(t * 13 + i) * 0.1, 1); });
    if (embers.current) embers.current.children.forEach((c, i) => { const s = emberSpots[i]!; c.position.y = ((t * (0.8 + (i % 5) * 0.25) + s.p) % 22); c.position.x = s.x + Math.sin(t * 0.6 + s.p) * 1.5; });
    if (bells.current) bells.current.children.forEach((c, i) => { c.rotation.z = Math.sin(t * 0.9 + i * 1.3) * 0.06; });
  });
  return (
    <group ref={group} position={[ARENA.x, y, ARENA.z]}>
      {/* the ash floor with its concentric choir rings */}
      <mesh rotation-x={-Math.PI / 2} position={[0, 0.06, 0]}><circleGeometry args={[62, 64]} /><meshStandardMaterial color="#1a1412" metalness={0.15} roughness={0.8} emissive="#200a04" emissiveIntensity={0.5} /></mesh>
      {[20, 38, 58].map((r, i) => <mesh key={r} rotation-x={-Math.PI / 2} position={[0, 0.09 + i * 0.01, 0]}><ringGeometry args={[r - 0.35, r, 72]} /><meshBasicMaterial color={i === 1 ? "#ffb36b" : "#c8501c"} transparent opacity={0.65} toneMapped={false} /></mesh>)}
      {columns.map((c, i) => <Column key={i} {...c} />)}
      {/* the nave's far wall: a dais, the altar and a wall of organ pipes behind it */}
      <group position={[0, 0, -52]}>
        <mesh material={stone} position={[0, 1.2, 0]}><cylinderGeometry args={[11, 13, 2.4, 10]} /></mesh>
        <mesh material={char} position={[0, 3.4, 0]}><boxGeometry args={[9, 2.4, 3.2]} /></mesh>
        <mesh material={ember} position={[0, 4.8, 1.8]}><boxGeometry args={[7.5, 0.18, 0.18]} /></mesh>
        {pipes.map((p, i) => <mesh key={i} material={i % 2 ? brass : char} position={[p.x, 2.4 + p.h / 2, -6]}><cylinderGeometry args={[0.75, 0.95, p.h, 10]} /></mesh>)}
      </group>
      {/* the four bells, hung over the ring the bell-toll hazard lands on */}
      <group ref={bells}>{BELL_ANGLES.map((a, i) => <group key={i} position={[Math.cos(a) * BELL_RADIUS, 13, Math.sin(a) * BELL_RADIUS]}>
        <mesh material={char} position={[0, 2.6, 0]}><boxGeometry args={[0.5, 5.2, 0.5]} /></mesh>
        <mesh material={brass}><coneGeometry args={[2.4, 3.4, 14, 1, true]} /></mesh>
        <mesh material={ember} position={[0, -1.9, 0]}><sphereGeometry args={[0.45, 8, 6]} /></mesh>
        <mesh rotation-x={-Math.PI / 2} position={[0, -12.9, 0]}><ringGeometry args={[7.2, 7.6, 40]} /><meshBasicMaterial color="#ff8a3c" transparent opacity={0.35} toneMapped={false} /></mesh>
      </group>)}</group>
      {/* braziers: four censer pylons whose flames gutter */}
      <group ref={flames}>{[0, 1, 2, 3].map((i) => { const a = (i / 4) * Math.PI * 2 + Math.PI / 4; return <group key={i} position={[Math.cos(a) * 46, 0, Math.sin(a) * 46]}>
        <mesh material={char} position={[0, 2, 0]}><cylinderGeometry args={[0.9, 1.5, 4, 8]} /></mesh>
        <mesh material={brass} position={[0, 4.3, 0]}><cylinderGeometry args={[1.8, 1, 1, 10]} /></mesh>
        <mesh position={[0, 6, 0]}><coneGeometry args={[1.3, 3.4, 8]} /><meshBasicMaterial color="#ff9a3c" toneMapped={false} /></mesh>
        <DistrictLight range={140} position={[0, 6, 0]} color="#ff7a2c" intensity={26} distance={34} />
      </group>; })}</group>
      <group ref={embers}>{emberSpots.map((s, i) => <mesh key={i} position={[s.x, 4, s.z]} scale={s.s}><octahedronGeometry args={[0.8]} /><meshBasicMaterial color={i % 3 === 0 ? "#ffd29a" : "#ff6a2a"} toneMapped={false} /></mesh>)}</group>
      <DistrictLight range={500} position={[0, 8, 0]} color="#ff7a2c" intensity={36} distance={110} />
      {/* the raid is an instance far out to sea (raid-instances.ts): a charred floor past the columns and a smoke dome hide the ocean */}
      <mesh rotation-x={-Math.PI / 2} position={[0, -0.25, 0]}><ringGeometry args={[60, 230, 96]} /><meshStandardMaterial color="#0e0a09" roughness={0.95} /></mesh>
      <mesh position={[0, -1, 0]}><sphereGeometry args={[230, 48, 24, 0, Math.PI * 2, 0, Math.PI / 2]} /><meshBasicMaterial color="#0c0605" side={THREE.BackSide} fog={false} /></mesh>
      {/* the exit pad beside the arrival point: dim until the boss is down (Scene checks the pad) */}
      <group position={[EXIT.x, 0.08, EXIT.z]} rotation-x={-Math.PI / 2}>
        <mesh><ringGeometry args={[2.6, 3, 48]} /><meshBasicMaterial color="#ffb36b" toneMapped={false} /></mesh>
        <mesh><circleGeometry args={[2.6, 48]} /><meshBasicMaterial color="#4a1c0a" transparent opacity={0.7} /></mesh>
      </group>
    </group>
  );
}

function Sleeve({ side, refGroup }: { side: 1 | -1; refGroup: React.RefObject<THREE.Group | null> }) {
  return (
    <group ref={refGroup} position={[side * 4.6, 15, 0]}>
      <mesh material={char} position={[side * 0.6, -4.6, 0.6]} rotation={[0, 0, side * 0.12]}><cylinderGeometry args={[1.3, 2.6, 10, 8]} /></mesh>
      <mesh material={char} position={[side * 1.5, -10.4, 1.4]}><sphereGeometry args={[1.5, 10, 8]} /></mesh>
      {[-0.5, 0, 0.5].map((k) => <mesh key={k} material={ember} position={[side * 1.7 + k * 0.5, -12, 1.6 + k]} rotation={[0.2, 0, 0]}><coneGeometry args={[0.28, 2.6, 5]} /></mesh>)}
    </group>
  );
}

export function CantorBody({ sim, ready }: { sim: WorldSim; ready: Set<string> }) {
  const group = useRef<THREE.Group>(null!);
  const sleeveL = useRef<THREE.Group>(null), sleeveR = useRef<THREE.Group>(null), sleeveL2 = useRef<THREE.Group>(null), sleeveR2 = useRef<THREE.Group>(null), head = useRef<THREE.Group>(null);
  const mouth = useRef<THREE.MeshBasicMaterial>(null), voice = useRef<THREE.MeshStandardMaterial>(null), weak = useRef<THREE.Mesh>(null), halo = useRef<THREE.Group>(null);
  const colorRef = useRef(new THREE.Color(PHASE_COLOR[0]));
  const flash = useRef(0), lastPhase = useRef(0);
  useEffect(() => { ready.add("cantor"); return () => { ready.delete("cantor"); }; }, [ready]);
  useFrame(({ clock }, dt) => {
    const g = group.current; if (!g) return;
    const m = sim.machines.find((e) => e.alive && e.scenarioId === "cantor");
    g.visible = Boolean(m); if (!m) return;
    const t = clock.elapsedTime, now = performance.now() / 1000, enc = m.encounter;
    const telling = enc?.state === "TELL", tellK = telling ? 1 - enc!.timer / Math.max(0.01, enc!.tellTotal) : 0;
    const finale = (enc?.finaleUntil ?? 0) > now;
    const open = finale || (m.poiseState?.weakPointUntil ?? 0) > now;
    if (enc && enc.phase !== lastPhase.current) { lastPhase.current = enc.phase; flash.current = 1; }
    flash.current = Math.max(0, flash.current - dt * 0.7);
    colorRef.current.lerp(new THREE.Color(PHASE_COLOR[Math.min(3, enc?.phase ?? 0)]), Math.min(1, dt * 2));
    g.position.set(m.x, walkHeight(m.x, m.z) + 0.4 + Math.sin(t * 1.1) * 0.25, m.z);
    g.rotation.y = m.rot;
    // the sleeves rise to conduct as the tell winds up; idle they sway
    const lift = telling ? tellK : 0;
    if (sleeveR.current) sleeveR.current.rotation.x = -lift * 2.4 + Math.sin(t * 0.8) * 0.06;
    if (sleeveL.current) sleeveL.current.rotation.x = -lift * 2.4 + Math.sin(t * 0.8 + 1) * 0.06;
    if (sleeveR2.current) sleeveR2.current.rotation.x = -lift * 1.5 + Math.sin(t * 0.7 + 2) * 0.06;
    if (sleeveL2.current) sleeveL2.current.rotation.x = -lift * 1.5 + Math.sin(t * 0.7 + 3) * 0.06;
    if (head.current) head.current.rotation.x = -lift * 0.3;
    if (mouth.current) { mouth.current.opacity = 0.35 + tellK * 0.65; mouth.current.color.set(open ? "#e8ffff" : colorRef.current); }
    const c = voice.current;
    if (c) { c.emissive.copy(open ? new THREE.Color("#9ffcff") : colorRef.current); c.emissiveIntensity = open ? 7 + Math.sin(t * 14) * 2 : 2 + flash.current * 6 + tellK * 4 + Math.sin(t * 2) * 0.4; }
    if (weak.current) { weak.current.visible = open; weak.current.scale.setScalar(1 + Math.sin(t * 8) * 0.12); }
    if (halo.current) halo.current.rotation.y = t * 0.25;
  });
  return (
    <group ref={group} visible={false}>
      {/* the robe: a hollow cone of charred cloth and a shoulder yoke, with glowing hems so it reads against a dark nave */}
      <mesh material={char} position={[0, 7, 0]}><cylinderGeometry args={[3.4, 8, 14, 14]} /></mesh>
      <mesh material={char} position={[0, 15.4, 0]}><boxGeometry args={[11, 3.2, 5.2]} /></mesh>
      <mesh material={ember} position={[0, 0.25, 0]} rotation-x={Math.PI / 2}><torusGeometry args={[7.9, 0.16, 6, 40]} /></mesh>
      {[-1, 1].map((s) => <mesh key={s} material={ember} position={[s * 2.6, 7.5, 3.9]} rotation={[0, s * 0.3, 0]}><boxGeometry args={[0.2, 13, 0.15]} /></mesh>)}
      {/* the voice in its chest, and the weak-point shell that shows when it is exposed */}
      <group position={[0, 11.4, 3.6]}>
        <mesh><sphereGeometry args={[2.1, 22, 16]} /><meshStandardMaterial ref={voice} color="#150a06" emissive="#ff8a3c" emissiveIntensity={2} /></mesh>
        <mesh ref={weak} visible={false}><sphereGeometry args={[3.4, 18, 12]} /><meshBasicMaterial color="#9ffcff" transparent opacity={0.28} depthWrite={false} toneMapped={false} /></mesh>
        <DistrictLight range={140} position={[0, 0, 2]} color="#ff8a3c" intensity={90} distance={70} />
      </group>
      <Sleeve side={1} refGroup={sleeveR} /><Sleeve side={-1} refGroup={sleeveL} />
      <group position={[0, 0, -1.2]} scale={0.85}><Sleeve side={1} refGroup={sleeveR2} /><Sleeve side={-1} refGroup={sleeveL2} /></group>
      {/* the cowl: a tall hood with a black face and a mouth that opens with each tell */}
      <group ref={head} position={[0, 19.2, 0.5]}>
        <mesh material={char} position={[0, 0.4, 0]}><coneGeometry args={[3, 7.4, 12]} /></mesh>
        <mesh position={[0, -0.3, 1.9]}><sphereGeometry args={[1.9, 16, 12]} /><meshStandardMaterial color="#050303" roughness={1} /></mesh>
        <mesh position={[0, -1.2, 3.55]}><capsuleGeometry args={[0.45, 1.5, 4, 8]} /><meshBasicMaterial ref={mouth} color="#ff8a3c" transparent opacity={0.5} toneMapped={false} /></mesh>
        {[-0.8, 0.8].map((x) => <mesh key={x} material={ember} position={[x, 0.4, 3.35]}><sphereGeometry args={[0.18, 8, 6]} /></mesh>)}
        <DistrictLight range={140} position={[0, 0, 4]} color="#ffb36b" intensity={22} distance={36} />
      </group>
      {/* a halo of small bells orbiting behind the shoulders */}
      <group ref={halo} position={[0, 17, -2]}>
        {Array.from({ length: 9 }, (_, i) => { const a = (i / 9) * Math.PI * 2; return <mesh key={i} material={brass} position={[Math.cos(a) * 11, Math.sin(a * 3) * 1.6, Math.sin(a) * 11]} rotation={[Math.PI, 0, 0]}><coneGeometry args={[0.9 + (i % 3) * 0.2, 1.8, 10, 1, true]} /></mesh>; })}
      </group>
    </group>
  );
}

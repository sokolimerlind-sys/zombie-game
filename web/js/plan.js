// Plan: Konfiguration, Preise, Wellen und gemeinsame Körperhaltung (aus Plan.luau übernommen)
const P = {};
P.rooms = [
  { x: 0, z: 0, name: "NOTAUFNAHME", color: "4DEBDA" },
  { x: 60, z: 0, name: "STATION B", color: "FFB656" },
  { x: 60, z: -60, name: "OP 03", color: "C893FF" },
  { x: 0, z: -60, name: "DIAGNOSTIK", color: "65BCFF" },
];
P.doors = [
  { a: 1, b: 2, x: 30, z: 0, yaw: -90, price: 600 },
  { a: 1, b: 4, x: 0, z: -30, yaw: 0, price: 850 },
  { a: 2, b: 3, x: 60, z: -30, yaw: 0, price: 1200 },
  { a: 4, b: 3, x: 30, z: -60, yaw: -90, price: 1200 },
];
P.machines = [
  { id: "vital", name: "Vitalplus", desc: "180 maximale LP", color: "FA677A", price: 900, room: 1, x: -26, z: -16, yaw: 90 },
  { id: "storm", name: "Sturmzelle", desc: "Schnellere Impulse", color: "FFD764", price: 1100, room: 2, x: 86, z: 1, yaw: -90 },
  { id: "sprint", name: "Adrenalin", desc: "Schneller laufen", color: "4DEBDA", price: 800, room: 2, x: 44, z: 26, yaw: 180 },
  { id: "frost", name: "Schnellhand", desc: "Doppelt so schnell nachladen", color: "67CAFF", price: 950, room: 4, x: -26, z: -76, yaw: 90 },
  { id: "heal", name: "Transfusion", desc: "+12 LP pro Abschuss", color: "FF89CC", price: 1650, room: 3, x: 86, z: -60, yaw: -90 },
  { id: "arc", name: "Stromkarabiner", desc: "Springt auf zwei Ziele über", color: "78E6FF", price: 1250, room: 4, x: 0, z: -86, yaw: 0, gun: 2 },
  { id: "nova", name: "Nova-Flinte", desc: "Flächenimpuls", color: "FFB75C", price: 1450, room: 2, x: 76, z: 26, yaw: 180, gun: 3 },
  { id: "forge", name: "Resonator", desc: "Alle Waffen verstärken", color: "D6A0FF", price: 1600, room: 3, x: 60, z: -85, yaw: 0 },
];
P.guns = [
  { name: "Pistole 13", damage: 40, interval: 0.2, heat: 8, color: "F8BC74", mag: 12, reserve: 96, reload: 1.35 },
  { name: "Stromkarabiner", damage: 47, interval: 0.26, heat: 10, color: "62CEFF", mag: 30, reserve: 180, reload: 2.0 },
  { name: "Nova-Flinte", damage: 88, interval: 0.52, heat: 18, color: "FFAE54", mag: 6, reserve: 48, reload: 2.5 },
  { name: "MP Nebel", damage: 31, interval: 0.087, heat: 4.2, color: "63DBC6", mag: 32, reserve: 224, reload: 1.8 },
  { name: "Gewehr Rabe", damage: 73, interval: 0.18, heat: 7, color: "FFC091", mag: 20, reserve: 160, reload: 2.1 },
  { name: "Wächter", damage: 114, interval: 0.29, heat: 10, color: "DEABED", mag: 25, reserve: 150, reload: 2.4 },
  { name: "Nachtruf", damage: 98, interval: 0.215, heat: 7.8, color: "F16B69", mag: 10, reserve: 90, reload: 2.4 },
];
P.boxCost = 750;
P.boxes = [
  { x: 14, z: -9, yaw: 0, room: 1 },
  { x: -26, z: 12, yaw: 90, room: 1 },
  { x: 34, z: -12, yaw: 90, room: 2 },
  { x: 73, z: -78, yaw: 0, room: 3 },
  { x: 13, z: -34, yaw: 180, room: 4 },
];
// 0 ist der Stoffbär. Gewichte in Prozent.
P.draws = [[2, 18], [3, 18], [4, 20], [5, 15], [6, 11], [7, 6], [0, 12]];
P.draw = function (roll) {
  for (const v of P.draws) { roll -= v[1]; if (roll <= 0) return v[0]; }
  return 0;
};
P.relocate = function (old, available) {
  const choices = [];
  P.boxes.forEach((spot, i) => { if (i + 1 !== old && available[spot.room]) choices.push(i + 1); });
  return choices[Math.floor(Math.random() * choices.length)];
};
P.medals = [[5, "Nachtdienst", "64E8FF"], [10, "Oberarzt", "D7A2FF"], [15, "Chefarzt", "FFC35E"], [25, "Legende", "FF7185"]];
P.rank = (wave) => { let n = 0; P.medals.forEach((v, i) => { if (wave >= v[0]) n = i + 1; }); return n; };
P.wave = (n, players) => [5 + 3 * n + Math.max(0, players - 1) * (3 + n), 44 + 14 * n + Math.floor(n * n * 0.75), Math.min(14, 6 + n * 0.34)];
P.price = (level) => 1600 + level * 850;
P.power = (level) => 1 + level * 0.65 + level * level * 0.045;
P.room = (x, z) => (z < -30 ? (x > 30 ? 3 : 4) : (x > 30 ? 2 : 1));
P.startCredits = 100;
P.rewards = [35, 45, 180];
P.headMultiplier = 2.25;
P.planks = 4;
P.stock = 2;
P.limit = 4;
P.bonus = (n) => (n % 5 === 0 ? 250 : 60);

// Matrix-Hilfen im Stil von Roblox-CFrames. A(x,y,z) entspricht CFrame.Angles (Rx*Ry*Rz).
const _e = new THREE.Euler();
function C(x, y, z) { return new THREE.Matrix4().makeTranslation(x, y, z); }
function A(x, y, z) { _e.set(x, y, z, "XYZ"); return new THREE.Matrix4().makeRotationFromEuler(_e); }
function M(...ms) { const r = ms[0].clone(); for (let i = 1; i < ms.length; i++) r.multiply(ms[i]); return r; }
function pos(m) { return new THREE.Vector3().setFromMatrixPosition(m); }
function up(m) { return new THREE.Vector3(m.elements[4], m.elements[5], m.elements[6]); }
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

// Gemeinsame Skeletthaltung für Grafik und Treffer.
P.pose = function (id, kind, p, yaw, tm, stage, attack) {
  const fast = kind === 2, boss = kind === 3;
  const k = boss ? 1.32 : 1;
  const v = id % 4;
  const t = (tm % 4096) * (fast ? 11.6 : boss ? 5.2 : 6.4 + v * 0.19) + id * 0.768;
  const wave = Math.sin(t + 0.26 * Math.sin(t * 0.51));
  const jerk = Math.pow(Math.max(0, Math.sin(t * 0.54)), 14);
  let swing = wave;
  const tilt = v % 2 === 0 ? 1 : -1;
  const bash = stage > 0 && stage <= 100;
  const u = clamp((stage - 101) / 154, 0, 1);
  const climb = Math.pow(Math.sin(Math.PI * u), 2);
  const vault = Math.sin(Math.PI * u);
  const slam = bash ? Math.pow(Math.sin(Math.PI * stage / 100), 2) : 0;
  const lunge = attack || 0;
  const base = fast ? -0.49 : boss ? -0.3 : -0.28;
  const bend = base - lunge * 0.31 - vault * 0.59 + slam * 0.29 + 0.046 * Math.sin(2 * t);
  if (stage > 0) swing *= 0.16;
  let height = k * (2.88 + 0.102 * Math.abs(swing) - lunge * 0.09) + 2.39 * climb - 0.27 * Math.max(0, Math.sin((u - 0.75) * Math.PI * 4));
  if (u < 0.75) height = k * (2.88 + 0.102 * Math.abs(swing) - lunge * 0.09) + 2.39 * climb;
  const body = M(C(p.x, height, p.z), A(0, yaw, 0));
  const torso = M(body, A(bend, 0.128 * swing + 0.31 * climb * tilt, 0.107 * swing + (0.074 - 0.2 * climb) * tilt));
  const head = M(torso, C(0, 1.86 * k, -0.08 * k), A(-bend * 0.69 + 0.079 * Math.cos(t) + jerk * 0.24, 0.09 * swing - 0.19 * jerk, tilt * (0.174 + 0.105 * swing - 0.27 * jerk)));
  return { torso, head, body, t, swing, vault, slam, u };
};

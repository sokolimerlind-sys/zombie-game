// Infizierte mit menschlichem Körperbau und Ragdoll-Physik.
// Jede Figur ist ein Skinned Mesh mit 12 Knochen. Beim Tod übernimmt eine Verlet-Simulation
// aus Gelenkpunkten den Körper: er sackt zusammen, prallt am Boden ab und bleibt an Möbeln hängen.
const LIMBS = ["Kopf", "Arm-1", "Hand-1", "Bein-1", "Fuss-1", "Arm1", "Hand1", "Bein1", "Fuss1"];
const BONES = ["Becken", "Rumpf", "Kopf", "Kiefer", "Arm-1", "Hand-1", "Bein-1", "Fuss-1", "Arm1", "Hand1", "Bein1", "Fuss1", ...LIMBS.map((n) => "x" + n)];
// Was mit einem Körperteil abfällt
const CHILD = { Kopf: ["Kiefer"], "Arm-1": ["Hand-1"], Arm1: ["Hand1"], "Bein-1": ["Fuss-1"], Bein1: ["Fuss1"] };
const I = {};
const _variants = {};
I.world = { solids: [], open: () => false };

// Eigene Texturen: Stoff mit Dreck, Blutspritzern und Rissen; fleckige, verfaulende Haut.
function zTex(kind) {
  const n = 512, c = document.createElement("canvas"); c.width = c.height = n;
  const g = c.getContext("2d");
  const r = KIT.rand;
  const blot = (x, y, rad, col, a) => {
    for (const dx of [-n, 0, n]) for (const dy of [-n, 0, n]) {
      const gr = g.createRadialGradient(x + dx, y + dy, 0, x + dx, y + dy, rad);
      gr.addColorStop(0, col.replace("A", a)); gr.addColorStop(1, col.replace("A", 0));
      g.fillStyle = gr; g.fillRect(x + dx - rad, y + dy - rad, rad * 2, rad * 2);
    }
  };
  if (kind === "cloth") {
    g.fillStyle = "#cfcfcf"; g.fillRect(0, 0, n, n);
    // Webstruktur
    g.globalAlpha = 0.08; g.fillStyle = "#000";
    for (let i = 0; i < n; i += 3) { g.fillRect(i, 0, 1, n); g.fillRect(0, i, n, 1); }
    g.globalAlpha = 1;
    for (let i = 0; i < 40; i++) blot(r() * n, r() * n, 30 + r() * 80, "rgba(50,40,30,A)", 0.1 + r() * 0.14);
    for (let i = 0; i < 9; i++) blot(r() * n, r() * n, 15 + r() * 40, "rgba(70,6,6,A)", 0.35 + r() * 0.3);
    // Spritzer
    for (let i = 0; i < 26; i++) {
      const x = r() * n, y = r() * n, cnt = 10 + r() * 40, spread = 10 + r() * 45;
      for (let j = 0; j < cnt; j++) { g.fillStyle = `rgba(${50 + r() * 40},${r() * 6},${r() * 6},${0.6 + r() * 0.4})`; g.beginPath(); g.arc(x + (r() - 0.5) * spread * 2, y + (r() - 0.5) * spread * 2, 0.6 + r() * r() * 5, 0, 7); g.fill(); }
    }
    // Herablaufendes Blut
    for (let i = 0; i < 10; i++) { const x = r() * n, y = r() * n, len = 30 + r() * 120; g.fillStyle = "rgba(55,3,3,0.75)"; g.fillRect(x, y, 2 + r() * 4, len); g.beginPath(); g.arc(x + 2, y + len, 3 + r() * 2, 0, 7); g.fill(); }
    // Risse
    g.strokeStyle = "rgba(10,6,5,0.85)"; g.lineWidth = 2;
    for (let i = 0; i < 8; i++) { let x = r() * n, y = r() * n; g.beginPath(); g.moveTo(x, y); for (let j = 0; j < 5; j++) { x += (r() - 0.5) * 30; y += 6 + r() * 12; g.lineTo(x, y); } g.stroke(); }
  } else {
    g.fillStyle = "#c8c8c8"; g.fillRect(0, 0, n, n);
    for (let i = 0; i < 70; i++) blot(r() * n, r() * n, 20 + r() * 60, ["rgba(90,70,95,A)", "rgba(80,100,60,A)", "rgba(120,40,30,A)", "rgba(40,30,25,A)"][i % 4], 0.1 + r() * 0.18);
    for (let i = 0; i < 25; i++) blot(r() * n, r() * n, 6 + r() * 26, "rgba(70,6,6,A)", 0.6 + r() * 0.35);
    // Poren und feine Flecken
    for (let i = 0; i < 4000; i++) { g.fillStyle = `rgba(${40 + r() * 40},${20 + r() * 20},${20 + r() * 20},${r() * 0.18})`; g.fillRect(r() * n, r() * n, 1 + r() * 2, 1 + r() * 2); }
    // offene Stellen
    for (let i = 0; i < 7; i++) { const x = r() * n, y = r() * n, rr = 3 + r() * 8; blot(x, y, rr * 2.2, "rgba(30,4,4,A)", 0.8); g.fillStyle = "rgba(150,30,25,0.8)"; g.beginPath(); g.ellipse(x, y, rr, rr * 0.6, r() * 3, 0, 7); g.fill(); }
  }
  const t = new THREE.CanvasTexture(c);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.encoding = THREE.sRGBEncoding; t.anisotropy = 4;
  return t;
}
I.materials = (() => {
  const sk = KIT.maps.skin, fa = KIT.maps.fabric, me = KIT.maps.metal;
  return {
    Skin: new THREE.MeshStandardMaterial({ vertexColors: true, map: zTex("skin"), bumpMap: sk.data, bumpScale: 0.012, roughness: 0.72, metalness: 0, envMapIntensity: 0.45 }),
    Fabric: new THREE.MeshStandardMaterial({ vertexColors: true, map: zTex("cloth"), bumpMap: fa.data, bumpScale: 0.045, roughness: 0.92, envMapIntensity: 0.4 }),
    Metal: new THREE.MeshStandardMaterial({ vertexColors: true, map: me.color, roughnessMap: me.data, roughness: 0.55, metalness: 0.55, envMapIntensity: 0.9 }),
    Glow: new THREE.MeshBasicMaterial({ vertexColors: true }),
  };
})();

// Modellierter Schädel: Kugel mit Augenhöhlen, Nase, Wangenknochen, eingefallenen Wangen und schmalerem Kinn
KIT.shapes.Limb = new THREE.CapsuleGeometry(0.5, 1, 8, 18).scale(1, 0.5, 1);
KIT.shapes.Head = (() => {
  const g = new THREE.SphereGeometry(1, 48, 36);
  const p = g.attributes.position;
  const gs = (x, y, z, cx, cy, cz, sx, sy, sz) => Math.exp(-(((x - cx) / sx) ** 2 + ((y - cy) / sy) ** 2 + ((z - cz) / sz) ** 2));
  for (let i = 0; i < p.count; i++) {
    let x = p.getX(i), y = p.getY(i), z = p.getZ(i);
    const ox = x, oy = y, oz = z;
    if (oy < 0) { x *= 1 - 0.34 * Math.pow(-oy, 1.6); if (oz > 0) z *= 1 - 0.45 * oy * oy; }
    if (oz > 0 && oy > -0.2) z *= 1.08;
    let X = x * 0.31, Y = oy * 0.39, Z = z * 0.37;
    for (const s of [-1, 1]) {
      Z += 0.075 * gs(ox, oy, oz, s * 0.38, 0.1, -0.92, 0.26, 0.2, 0.4);
      Z -= 0.03 * gs(ox, oy, oz, s * 0.36, 0.33, -0.9, 0.3, 0.1, 0.4);
      X += s * 0.02 * gs(ox, oy, oz, s * 0.6, -0.1, -0.75, 0.22, 0.18, 0.4); Z -= 0.02 * gs(ox, oy, oz, s * 0.6, -0.1, -0.75, 0.22, 0.18, 0.4);
      X -= s * 0.025 * gs(ox, oy, oz, s * 0.5, -0.42, -0.72, 0.2, 0.2, 0.4);
      X -= s * 0.02 * gs(ox, oy, oz, s * 0.85, 0.3, -0.4, 0.25, 0.25, 0.4);
    }
    Z -= 0.095 * gs(ox, oy, oz, 0, -0.08, -1, 0.11, 0.28, 0.4);
    Z -= 0.03 * gs(ox, oy, oz, 0, 0.12, -1, 0.1, 0.15, 0.4);
    Z += 0.035 * gs(ox, oy, oz, 0, -0.55, -0.85, 0.32, 0.1, 0.4);
    Z -= 0.02 * gs(ox, oy, oz, 0, -0.85, -0.55, 0.3, 0.15, 0.4);
    p.setXYZ(i, X, Y, Z);
  }
  g.computeVertexNormals();
  return g;
})();

// Proportionen (vor Skalierung k). Gelenke relativ zu ihrem Elternknochen.
const J = { shoulderX: 0.6, shoulderY: 1.16, upper: 1.0, fore: 1.3, hipX: 0.24, hipY: -0.45, thigh: 1.15, shin: 1.12, neck: 1.45 };
I.J = J;

function variant(id, kind) {
  const v = id % 5, key = kind * 10 + v;
  if (_variants[key]) return _variants[key];
  const boss = kind === 3, fast = kind === 2;
  const k = boss ? 1.32 : 1;
  const col = KIT.col;
  // Fahle, kranke Hauttöne
  const skin = boss ? "5A534D" : fast ? "6C6A60" : ["6E6A5E", "646A60", "72685C", "5E6258", "6A6258"][v];
  const dark = "0A0707", blood = "4A0707", old = "2C0605", bone = "A99A80";
  // Kleidung je Typ: Patient, Arzt, Pfleger, Hausmeister / Hetzer / Pförtner
  const outfit = boss ? { top: "1B1C20", pants: "141518", shoes: "0C0C0E", coat: false }
    : fast ? { top: null, pants: "3A2A22", shoes: null, coat: false }
    : [{ top: "76848A", pants: null, shoes: null, gown: true, short: true }, { top: "948F84", pants: "2A2D32", shoes: "121212", coat: true, sleeves: true }, { top: "2F4A47", pants: "2F4A47", shoes: "1A1C1C", short: true }, { top: "30353C", pants: "30353C", shoes: "151311", sleeves: true, belt: true }, { top: "9C978C", pants: null, shoes: "6A665E", dress: true, legs: "5E544A" }][v];
  const items = { Skin: [], Fabric: [], Metal: [], Glow: [] };
  function add(bone, bucket, x, y, z, w, h, d, c, rx, ry, rz, shape) {
    const cf = M(C(x * k, y * k, z * k), A(rx || 0, ry || 0, rz || 0));
    items[bucket].push({ shape: shape || "Egg", m: M(cf, new THREE.Matrix4().makeScale(w * k, h * k, d * k)), color: col(c || skin), glow: bucket === "Glow" ? 3.2 : 1, bone: BONES.indexOf(bone), uvx: 2, uvy: 2 });
  }
  const S = (b, ...a) => add(b, "Skin", ...a);
  const F = (b, ...a) => add(b, "Fabric", ...a);
  const R = (b, ...a) => add(b, "Metal", ...a);
  const cloth = (b, c, ...a) => (c ? F(b, ...a.slice(0, 6), c, ...a.slice(6)) : S(b, ...a.slice(0, 6), skin, ...a.slice(6)));
  const thin = fast ? 0.82 : boss ? 1.18 : 1;

  // Becken
  cloth("Becken", outfit.pants || (outfit.gown ? outfit.top : null), 0, -0.3, 0.02, 0.96 * thin, 0.62, 0.64);
  cloth("Becken", outfit.pants, 0, -0.5, 0.06, 0.8 * thin, 0.42, 0.56);
  for (const s of [-1, 1]) cloth("Becken", outfit.pants, s * 0.19, -0.42, 0.15, 0.46, 0.48, 0.42);
  if (outfit.gown) { F("Becken", 0, -0.72, 0.04, 1.06, 0.62, 0.72, outfit.top); F("Becken", 0.2, -1.0, -0.15, 0.5, 0.5, 0.12, outfit.top, 0.2, 0, 0.3); }
  if (outfit.coat) { F("Becken", 0, -0.75, 0.12, 1.08, 1.0, 0.7, outfit.top); }
  if (outfit.dress) { F("Becken", 0, -0.62, 0.02, 1.12, 0.9, 0.78, outfit.top); F("Becken", -0.15, -0.95, -0.2, 0.55, 0.45, 0.14, "5A0A08", 0.1, 0, -0.2); }
  if (outfit.belt) { F("Becken", 0, -0.12, 0, 1.0 * thin, 0.12, 0.68, "1E1A16"); R("Becken", 0, -0.12, -0.33, 0.14, 0.1, 0.05, "6A6458", 0, 0, 0, "Block"); for (const s of [-1, 1]) F("Becken", s * 0.42, -0.3, 0.05, 0.18, 0.3, 0.22, "2A2620"); }

  // Rumpf
  const top = outfit.top;
  cloth("Rumpf", top, 0, 0.32, 0.02, 0.84 * thin, 0.82, 0.54);
  cloth("Rumpf", top, 0, 0.86, 0.01, 1.16 * thin, 0.92, 0.64);
  cloth("Rumpf", top, 0, 1.24, 0.05, 0.86 * thin, 0.34, 0.46);
  for (const s of [-1, 1]) cloth("Rumpf", top, s * J.shoulderX * thin, J.shoulderY, 0.01, 0.42, 0.42, 0.42);
  S("Rumpf", 0, J.neck, -0.03, 0.27 * thin, 0.6, 0.27, skin, 0.15, 0, 0, "Limb");
  if (!top) {
    // Ausgemergelt: Rippen, Schlüsselbein, Wirbelsäule
    for (const s of [-1, 1]) {
      for (let i = 0; i < 5; i++) S("Rumpf", s * 0.33, 0.62 + i * 0.13, -0.24, 0.34, 0.045, 0.2, "4E4C44", 0, s * 0.4, s * (0.35 - i * 0.04));
      S("Rumpf", s * 0.27, 1.3, -0.22, 0.42, 0.07, 0.08, "8A867A", 0, 0, s * 0.25);
    }
    for (let i = 0; i < 7; i++) S("Rumpf", 0, 0.15 + i * 0.17, 0.27, 0.07, 0.08, 0.06, "57554C");
    S("Rumpf", 0, 0.32, -0.25, 0.5, 0.5, 0.06, "54514A");
  } else if (outfit.coat) {
    for (const s of [-1, 1]) F("Rumpf", s * 0.27, 0.85, -0.3, 0.18, 1.0, 0.08, "8D897E", 0, 0, s * 0.08);
    S("Rumpf", 0, 1.05, -0.3, 0.26, 0.32, 0.06, skin);
  } else if (outfit.gown) {
    S("Rumpf", 0, 1.2, -0.25, 0.46, 0.2, 0.1, skin);
    F("Rumpf", 0.1, 0.4, 0.3, 0.6, 0.9, 0.06, "6C7C82");
  }
  // Wunden und Blut am Oberkörper
  S("Rumpf", -0.18 + v * 0.1, 0.72, -0.31, 0.42, 0.5, 0.07, old, 0, 0, 0.3);
  S("Rumpf", 0.2, 0.3, -0.28, 0.32, 0.62, 0.06, blood, 0, 0, -0.2);
  if (v === 2 && !boss) { S("Rumpf", 0.05, 0.82, -0.31, 0.36, 0.34, 0.08, "1A0202"); for (let i = 0; i < 3; i++) S("Rumpf", 0.05, 0.72 + i * 0.1, -0.34, 0.3, 0.035, 0.04, bone); }
  if (boss) {
    for (const s of [-1, 1]) {
      R("Rumpf", s * 0.66, 1.3, 0, 0.62, 0.3, 0.7, "3A3129", 0, 0, -s * 0.3, "Block");
      R("Rumpf", s * 0.3, 0.75, -0.36, 0.1, 1.2, 0.08, "1E2222", 0, 0, s * 0.35, "Block");
    }
    R("Rumpf", 0, 0.95, -0.36, 0.95, 0.12, 0.08, "2A2E2E", 0, 0, 0, "Block");
  }

  // Kopf: Schädel, eingefallene Augen, zerfressene Nase, Ohren, Haarreste
  add("Kopf", "Skin", 0, 0.06, 0.02, 1, 1, 1, skin, 0, 0, 0, "Head");
  for (const s of [-1, 1]) {
    S("Kopf", s * 0.118, 0.1, -0.27, 0.12, 0.09, 0.07, dark);
    add("Kopf", "Glow", s * 0.118, 0.1, -0.305, s === 1 && v === 1 ? 0.018 : 0.03, s === 1 && v === 1 ? 0.018 : 0.026, 0.015, boss ? "FF2A10" : fast ? "FF7A24" : "FFD890");
    S("Kopf", s * 0.305, 0.04, 0.04, 0.07, 0.19, 0.14, skin);
    S("Kopf", s * 0.11, 0.0, -0.31, 0.12, 0.05, 0.04, "4A3E36");
  }
  S("Kopf", 0, 0.02, -0.43, 0.05, 0.05, 0.04, dark);
  S("Kopf", 0.12, 0.2, -0.3, 0.12, 0.08, 0.04, old);
  // obere Zahnreihe
  for (let j = -2; j <= 2; j++) if ((id + j) % 4 !== 1) S("Kopf", j * 0.045, -0.17, -0.285 + Math.abs(j) * 0.02, 0.035, 0.06, 0.03, bone);
  S("Kopf", 0.03, -0.12, -0.3, 0.14, 0.05, 0.04, old);
  // Haare oder Mütze
  if (boss) {
    for (let j = -2; j <= 2; j++) R("Kopf", j * 0.11, -0.05, -0.38, 0.03, 0.55, 0.03, "2A2D2B", 0, 0, 0, "Block");
    R("Kopf", 0, 0.2, -0.38, 0.6, 0.04, 0.04, "2A2D2B", 0, 0, 0, "Block");
    R("Kopf", 0, 0.38, 0.04, 0.7, 0.18, 0.78, "1A1C1E");
  } else if (v === 0 || fast) {
    S("Kopf", 0.04, 0.36, 0.1, 0.58, 0.26, 0.62, "1A1714");
    S("Kopf", 0.2, 0.38, -0.14, 0.16, 0.12, 0.16, old);
  } else if (v === 4) {
    S("Kopf", 0, 0.31, 0.06, 0.66, 0.34, 0.76, "2A1E16");
    S("Kopf", 0, 0.24, 0.38, 0.3, 0.3, 0.26, "2A1E16");
    F("Kopf", 0, 0.48, 0.0, 0.5, 0.14, 0.46, "C8C4B8", -0.2);
    add("Kopf", "Fabric", 0, 0.49, -0.235, 0.12, 0.035, 0.02, "7A0E0C", -0.2); add("Kopf", "Fabric", 0, 0.49, -0.236, 0.035, 0.11, 0.02, "7A0E0C", -0.2);
  } else if (v === 1) {
    S("Kopf", 0, 0.34, 0.06, 0.66, 0.3, 0.76, "3A3630");
  } else if (v === 2) {
    F("Kopf", 0, 0.37, 0.05, 0.68, 0.3, 0.78, "2D5856");
  } else {
    S("Kopf", -0.08, 0.36, 0.1, 0.6, 0.28, 0.66, "12100E");
  }
  // Kiefer mit unterer Zahnreihe
  S("Kiefer", 0, 0.0, -0.1, 0.4, 0.17, 0.38, skin);
  S("Kiefer", 0, 0.05, -0.18, 0.3, 0.06, 0.22, "1A0303");
  for (let j = -2; j <= 2; j++) if ((id + j) % 3 !== 0) S("Kiefer", j * 0.04, 0.07, -0.26 + Math.abs(j) * 0.02, 0.035, 0.06, 0.03, bone);
  S("Kiefer", 0.04, -0.06, -0.25, 0.16, 0.12, 0.04, old);

  for (const s of [-1, 1]) {
    const arm = "Arm" + s, fore = "Hand" + s, leg = "Bein" + s, foot = "Fuss" + s;
    const sleeve = boss || outfit.sleeves ? outfit.top : null;
    // Oberarm
    cloth(arm, sleeve || (outfit.short || outfit.dress ? outfit.top : null), 0, -0.1, 0, 0.44, 0.48, 0.46);
    if (!sleeve && (outfit.short || outfit.dress)) F(arm, 0, -0.34, 0, 0.38 * thin, 0.4, 0.4 * thin, outfit.top);
    cloth(arm, sleeve, 0, -0.5, 0, 0.3 * thin, 1.12, 0.32 * thin, 0, 0, 0, "Limb");
    S(arm, 0, -J.upper, 0, 0.22, 0.24, 0.22);
    if (v === 3 && s === 1 && !boss) S(arm, 0, -0.55, -0.15, 0.2, 0.5, 0.06, blood);
    // Unterarm, Hand, Finger
    cloth(fore, sleeve, 0, -0.42, 0, 0.25 * thin, 1.0, 0.27 * thin, 0, 0, 0, "Limb");
    if (sleeve) F(fore, 0, -0.75, 0, 0.27, 0.16, 0.29, sleeve);
    S(fore, 0, -0.86, 0, 0.15, 0.14, 0.17);
    S(fore, 0, -1.0, -0.02, 0.2, 0.26, 0.1, skin, 0.15);
    for (let f = 0; f < 4; f++) {
      const x = (f - 1.5) * 0.048;
      S(fore, x, -1.22 + Math.abs(f - 1.5) * 0.02, -0.07, 0.042, 0.28 - Math.abs(f - 1.5) * 0.03, 0.045, skin, 0.45, 0, 0);
      S(fore, x, -1.34 + Math.abs(f - 1.5) * 0.02, -0.14, 0.03, 0.08, 0.03, "2A2620", 0.9);
    }
    S(fore, -s * 0.1, -1.06, -0.08, 0.05, 0.22, 0.05, skin, 0.5, 0, -s * 0.5);
    if ((id + s) % 3 === 0) { S(fore, 0, -0.5, -0.13, 0.12, 0.5, 0.04, "1E0202"); S(fore, 0.02, -0.5, -0.14, 0.04, 0.42, 0.03, bone); }
    S(fore, 0, -0.65, 0.12, 0.14, 0.35, 0.05, blood);
    // Oberschenkel und Knie
    const legC = outfit.pants || outfit.legs;
    cloth(leg, legC, 0, -0.08, 0, 0.44 * thin, 0.4, 0.46);
    cloth(leg, legC, 0, -0.56, 0.01, 0.42 * thin, 1.3, 0.45 * thin, 0, 0, 0, "Limb");
    cloth(leg, legC, 0, -J.thigh, -0.02, 0.27, 0.3, 0.3);
    // Unterschenkel und Fuß
    cloth(foot, legC, 0, -0.52, 0.03, 0.29 * thin, 1.18, 0.31 * thin, 0, 0, 0, "Limb");
    cloth(foot, legC, 0, -0.35, 0.09, 0.26 * thin, 0.56, 0.28);
    S(foot, 0, -J.shin, 0, 0.17, 0.15, 0.17);
    if (outfit.shoes) F(foot, 0, -J.shin - 0.06, -0.14, 0.26, 0.2, 0.52, outfit.shoes);
    else { S(foot, 0, -J.shin - 0.07, -0.14, 0.22, 0.14, 0.46, skin); S(foot, 0, -J.shin - 0.08, -0.36, 0.2, 0.08, 0.08, "3A332A"); }
    if (fast) F(leg, 0, -0.9, -0.1, 0.3, 0.4, 0.1, "2A1C16", 0, 0, 0.4 * s);
  }
  // Stümpfe: rohes Fleisch und Knochen, nur sichtbar, wenn das Teil abgerissen wurde
  for (const n of LIMBS) {
    const b = "x" + n, neck = n === "Kopf";
    const w = neck ? 0.3 : n.startsWith("Arm") ? 0.34 : n.startsWith("Hand") ? 0.24 : n.startsWith("Bein") ? 0.42 : 0.29;
    S(b, 0, neck ? 0.04 : -0.06, 0, w * 1.05, w * 0.55, w * 1.05, "3A0404");
    S(b, 0, neck ? 0.1 : -0.12, 0, w * 0.9, w * 0.4, w * 0.9, "8A1A14");
    S(b, 0.02, neck ? 0.2 : -0.24, 0, w * 0.28, w * 0.7, w * 0.28, bone);
    for (let i = 0; i < 4; i++) S(b, Math.cos(i * 1.7) * w * 0.35, neck ? 0.1 : -0.15 - i * 0.03, Math.sin(i * 1.7) * w * 0.35, w * 0.16, w * 0.5, w * 0.14, i % 2 ? "5A0808" : "2A0202", 0.3 * Math.cos(i), 0, 0.3 * Math.sin(i));
  }
  const geos = {};
  for (const b in items) if (items[b].length) geos[b] = KIT.merge(items[b], { skin: true });
  return (_variants[key] = { geos, k, key, gibs: {} });
}

// --- Abgetrennte Teile ----------------------------------------------------
I.gibs = [];
const MEAT = new THREE.MeshStandardMaterial({ color: 0x4a0707, roughness: 0.28, metalness: 0, envMapIntensity: 1.2 });
function gibGeometry(vt, part) {
  if (vt.gibs[part]) return vt.gibs[part];
  const k = vt.k;
  const rel = { [part]: new THREE.Matrix4(), ["x" + part]: part === "Kopf" ? null : new THREE.Matrix4() };
  if (part === "Kopf") rel.Kiefer = M(C(0, -0.2 * k, -0.04 * k), A(-0.3, 0, 0.04));
  if (part.startsWith("Arm")) rel[part.replace("Arm", "Hand")] = M(C(0, -J.upper * k, 0), A(0.45, 0, 0));
  if (part.startsWith("Bein")) rel[part.replace("Bein", "Fuss")] = M(C(0, -J.thigh * k, 0), A(-0.35, 0, 0));
  // Der Stumpf des Teils selbst zeigt die Wunde am oberen Ende des abgerissenen Stücks
  const out = {};
  const v = new THREE.Vector3(), nn = new THREE.Vector3(), nm = new THREE.Matrix3();
  for (const key in vt.geos) {
    const g = vt.geos[key], pa = g.attributes.position, na = g.attributes.normal, ca = g.attributes.color, ua = g.attributes.uv, si = g.attributes.skinIndex, idx = g.index;
    const P = [], N = [], Cc = [], U = [];
    for (let t = 0; t < idx.count; t += 3) {
      const b = BONES[si.getX(idx.getX(t))];
      const m = rel[b]; if (!m) continue;
      nm.getNormalMatrix(m);
      for (let j = 0; j < 3; j++) {
        const i = idx.getX(t + j);
        v.fromBufferAttribute(pa, i).applyMatrix4(m); nn.fromBufferAttribute(na, i).applyMatrix3(nm).normalize();
        if (b === "x" + part) { v.y = -v.y; nn.y = -nn.y; }
        P.push(v.x, v.y, v.z); N.push(nn.x, nn.y, nn.z); Cc.push(ca.getX(i), ca.getY(i), ca.getZ(i)); U.push(ua.getX(i), ua.getY(i));
      }
    }
    if (!P.length) continue;
    const geo = new THREE.BufferGeometry();
    geo.setAttribute("position", new THREE.Float32BufferAttribute(P, 3));
    geo.setAttribute("normal", new THREE.Float32BufferAttribute(N, 3));
    geo.setAttribute("color", new THREE.Float32BufferAttribute(Cc, 3));
    geo.setAttribute("uv", new THREE.Float32BufferAttribute(U, 2));
    geo.computeBoundingSphere();
    out[key] = geo;
  }
  return (vt.gibs[part] = out);
}
function launch(scene, obj, vel, size) {
  obj.matrixAutoUpdate = true;
  scene.add(obj);
  const g = { obj, vel, spin: new THREE.Vector3((Math.random() - 0.5) * 14, (Math.random() - 0.5) * 10, (Math.random() - 0.5) * 14), t: 0, size, rest: false, bleed: 0 };
  I.gibs.push(g);
  while (I.gibs.length > 28) { const o = I.gibs.shift(); scene.remove(o.obj); }
  return g;
}
I.gib = function (scene, a, part, vel) {
  const vt = variant(a.id, a.kind);
  const geos = gibGeometry(vt, part);
  const grp = new THREE.Group();
  for (const key in geos) { const m = new THREE.Mesh(geos[key], I.materials[key]); m.castShadow = true; m.receiveShadow = true; grp.add(m); }
  const src = a.last && a.last[part] ? a.last[part] : new THREE.Matrix4().setPosition(a.pos.x, 3, a.pos.z);
  src.decompose(grp.position, grp.quaternion, grp.scale);
  launch(scene, grp, vel, part === "Kopf" ? 0.35 * a.k : 0.22 * a.k);
};
const CHUNK = new THREE.IcosahedronGeometry(0.5, 1);
I.chunks = function (scene, p, dir, n) {
  for (let i = 0; i < n; i++) {
    const m = new THREE.Mesh(CHUNK, MEAT);
    const s = 0.08 + Math.random() * 0.16;
    m.scale.set(s * (0.6 + Math.random()), s * (0.5 + Math.random()), s * (0.6 + Math.random()));
    m.position.copy(p).add(new THREE.Vector3((Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.5));
    m.castShadow = true;
    launch(scene, m, dir.clone().multiplyScalar(6 + Math.random() * 10).add(new THREE.Vector3((Math.random() - 0.5) * 12, 4 + Math.random() * 10, (Math.random() - 0.5) * 12)), s);
  }
};
I.updateGibs = function (scene, dt) {
  for (let i = I.gibs.length - 1; i >= 0; i--) {
    const g = I.gibs[i], o = g.obj;
    g.t += dt;
    if (!g.rest) {
      g.vel.y -= GRAV * dt;
      o.position.addScaledVector(g.vel, dt);
      const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(g.spin.x * dt, g.spin.y * dt, g.spin.z * dt));
      o.quaternion.premultiply(q);
      if (o.position.y < g.size) {
        o.position.y = g.size;
        if (g.vel.y < -3 && I.fx) I.fx.splat(o.position.clone(), g.size);
        g.vel.y *= -0.25; g.vel.x *= 0.55; g.vel.z *= 0.55; g.spin.multiplyScalar(0.5);
        if (g.vel.length() < 0.8) g.rest = true;
      }
      for (const s of I.world.solids) {
        const p = o.position;
        if (I.world.open(s) || p.x < s.min.x || p.x > s.max.x || p.y < s.min.y || p.y > s.max.y || p.z < s.min.z || p.z > s.max.z) continue;
        const pen = [p.x - s.min.x, s.max.x - p.x, p.y - s.min.y, s.max.y - p.y, p.z - s.min.z, s.max.z - p.z];
        let m = 0; for (let j = 1; j < 6; j++) if (pen[j] < pen[m]) m = j;
        const ax = ["x", "x", "y", "y", "z", "z"][m], sign = m % 2 ? 1 : -1;
        p[ax] += sign * (pen[m] + 0.01); g.vel[ax] *= -0.3; g.spin.multiplyScalar(0.6);
        if (ax === "y" && sign > 0 && Math.abs(g.vel.y) < 1) { g.vel.set(0, 0, 0); g.rest = true; }
      }
      g.bleed -= dt;
      if (g.t < 1.6 && g.bleed <= 0 && I.fx) { g.bleed = 0.04; I.fx.drip(o.position.clone()); }
    }
    if (g.t > 12) o.position.y -= dt * 0.25;
    if (g.t > 14) { scene.remove(o); I.gibs.splice(i, 1); }
  }
};

// --- Ragdoll -----------------------------------------------------------------
// Gelenkpunkte und Verbindungen. "min" verhindert, dass Arme und Beine ganz zusammenklappen.
const RAG = ["head", "neck", "waist", "hipL", "hipR", "shL", "shR", "elL", "elR", "haL", "haR", "knL", "knR", "anL", "anR", "chest"];
const RI = Object.fromEntries(RAG.map((n, i) => [n, i]));
const LINKS = [
  ["head", "neck", 1], ["neck", "chest", 1], ["chest", "waist", 1], ["neck", "shL", 1], ["neck", "shR", 1], ["shL", "shR", 1],
  ["shL", "chest", 1], ["shR", "chest", 1], ["shL", "waist", 1], ["shR", "waist", 1], ["waist", "hipL", 1], ["waist", "hipR", 1], ["hipL", "hipR", 1],
  ["shL", "hipL", 0.6], ["shR", "hipR", 0.6], ["chest", "hipL", 0.6], ["chest", "hipR", 0.6], ["head", "shL", 0.25], ["head", "shR", 0.25], ["head", "chest", 0.2],
  ["shL", "elL", 1], ["elL", "haL", 1], ["shR", "elR", 1], ["elR", "haR", 1],
  ["hipL", "knL", 1], ["knL", "anL", 1], ["hipR", "knR", 1], ["knR", "anR", 1],
  ["shL", "haL", 0.6, "min"], ["shR", "haR", 0.6, "min"], ["hipL", "anL", 0.7, "min"], ["hipR", "anR", 0.7, "min"], ["waist", "knL", 0.75, "min"], ["waist", "knR", 0.75, "min"],
];
const GRAV = 34;

function basis(origin, yAxis, xHint) {
  const y = yAxis.clone().normalize();
  const x = xHint.clone().addScaledVector(y, -xHint.dot(y));
  if (x.lengthSq() < 1e-6) x.set(1, 0, 0).addScaledVector(y, -y.x);
  x.normalize();
  const z = new THREE.Vector3().crossVectors(x, y);
  return new THREE.Matrix4().makeBasis(x, y, z).setPosition(origin);
}

I.new = function (scene, id, kind, p) {
  const vt = variant(id, kind);
  const v = id % 5, boss = kind === 3, fast = kind === 2, k = vt.k;
  const root = new THREE.Group();
  const bones = BONES.map((n) => { const b = new THREE.Bone(); b.name = n; b.matrixAutoUpdate = false; root.add(b); return b; });
  const skeleton = new THREE.Skeleton(bones, bones.map(() => new THREE.Matrix4()));
  const meshes = [];
  for (const key in vt.geos) {
    const mesh = new THREE.SkinnedMesh(vt.geos[key], I.materials[key]);
    mesh.bind(skeleton, new THREE.Matrix4());
    mesh.frustumCulled = false;
    mesh.castShadow = key !== "Glow";
    mesh.receiveShadow = key !== "Glow";
    root.add(mesh); meshes.push(mesh);
  }
  scene.add(root);
  const a = { id, kind, root, bones, meshes, k, pos: p.clone(), goal: p.clone(), rot: 0, yaw: 0, phase: id * 0.768, stage: 0, blend: 0, timer: 0, health: 1, vel: new THREE.Vector3() };
  const ZERO = new THREE.Matrix4().makeScale(1e-4, 1e-4, 1e-4);
  a.cut = new Set();
  a.setPose = function (pose) {
    this.last = pose;
    const out = Object.assign({}, pose);
    for (const n of LIMBS) {
      if (this.cut.has(n)) {
        out["x" + n] = n === "Kopf" ? M(pose.Rumpf, C(0, J.neck * k, 0)) : pose[n];
        for (const c of [n, ...(CHILD[n] || [])]) out[c] = M(pose[c], ZERO);
      } else out["x" + n] = M(pose.Rumpf || pose.Becken, ZERO);
    }
    BONES.forEach((n, i) => { if (out[n]) { bones[i].matrix.copy(out[n]); bones[i].matrixWorldNeedsUpdate = true; } });
  };
  a.animate = function (dt, here, time) {
    const before = this.pos.clone();
    this.pos.lerp(this.goal, 1 - Math.exp(-dt * 21));
    if (dt > 0) this.vel.lerp(this.pos.clone().sub(before).divideScalar(dt), 0.3);
    this.rot += Math.atan2(Math.sin(this.yaw - this.rot), Math.cos(this.yaw - this.rot)) * (1 - Math.exp(-dt * 14));
    this.timer += dt;
    const tm = time ?? this.timer;
    const range = this.pos.distanceTo(here);
    const target = this.stage || 0;
    let stage = this.blend ?? target;
    if ((stage >= 101 && target >= 101) || (stage > 0 && stage <= target && target <= 100)) stage += (target - stage) * (1 - Math.exp(-dt * 21));
    else stage = target;
    this.blend = stage;
    const lunge = stage > 0 ? 0 : clamp((6.3 - range) / 2.3, 0, 1) * Math.pow(Math.max(0, Math.sin(tm * 5.7 + id)), 2);
    const q = P.pose(id, kind, this.pos, this.rot, tm, stage, lunge);
    const torso = q.torso, head = q.head, body = q.body, t = q.t, swing = q.swing, vault = q.vault, slam = q.slam, u = q.u;
    this.phase = t;
    const pose = { Becken: M(body, A(0, -0.12 * swing, 0.04 * swing)), Rumpf: torso, Kopf: head };
    const gape = 0.05 * Math.sin(t * 0.82) + lunge * 0.2 + slam * 0.12 + (this.scream || 0) * 0.35;
    pose.Kiefer = M(head, C(0, -0.2 * k, -0.04 * k), A(-0.08 - gape * 1.5, 0, 0.04));
    const gait = fast ? 0.62 : boss ? 0.398 : 0.442;
    const contact = stage > 0 && stage <= 100 ? 1 : 0;
    const thin = fast ? 0.82 : boss ? 1.18 : 1;
    for (const s of [-1, 1]) {
      const r = swing * s;
      const limp = v === 1 && s === 1 ? 0.58 : 1;
      const flail = Math.sin(t * 0.65 + s);
      let reach = fast ? 1.03 - 0.6 * r : s === 1 && v % 2 === 0 ? 0.53 - 0.23 * r : 1.18 - 0.27 * r;
      reach = reach + 0.097 * flail + lunge * 0.8;
      if (contact === 1) reach = s === 1 ? 1.14 + slam * 1.1 : 1.46 - 0.18 * flail;
      else reach += (1.63 - 0.48 * Math.sin(u * Math.PI) + 0.22 * s - reach) * vault;
      const arm = M(torso, C(J.shoulderX * thin * s * k, (J.shoulderY + 0.04 * flail) * k, 0), A(reach, 0.096 * flail, 0.1 * s + 0.17 * s * vault));
      pose["Arm" + s] = arm;
      pose["Hand" + s] = M(arm, C(0, -J.upper * k, 0), A(0.3 + 0.18 * Math.cos(t + s) + lunge * 0.24 + slam * 0.49 + 0.22 * vault, 0, s * (0.08 + 0.06 * flail)));
      const raise = Math.max(0, Math.sin(Math.PI * u + s * 0.4)) * vault;
      const thigh = M(body, C(J.hipX * thin * s * k, J.hipY * k, 0), A(gait * r * limp + 0.12 + raise * 1.64, 0.15 * s * vault, 0.04 * s + 0.29 * s * vault));
      pose["Bein" + s] = thigh;
      pose["Fuss" + s] = M(thigh, C(0, -J.thigh * k, 0), A(-0.12 - Math.max(0, Math.cos(t) * s) * (fast ? 0.83 : 0.5) * (1 - vault) - raise * 1.16, 0, 0.017 * s));
    }
    this.bones_ = pose;
    this.setPose(pose);
  };

  // Tod: Gelenkpunkte aus der letzten Pose übernehmen und frei fallen lassen.
  a.collapse = function (dir, opts = {}) {
    if (!this.bones_) this.animate(0.016, this.pos);
    const b = this.bones_;
    const at = (m, x, y, z) => new THREE.Vector3(x * k, y * k, z * k).applyMatrix4(m);
    const pts = {
      head: pos(b.Kopf), neck: at(b.Rumpf, 0, J.neck, 0), chest: at(b.Rumpf, 0, 0.85, 0), waist: pos(b.Rumpf),
      hipL: pos(b["Bein-1"]), hipR: pos(b.Bein1), shL: pos(b["Arm-1"]), shR: pos(b.Arm1),
      elL: pos(b["Hand-1"]), elR: pos(b.Hand1), haL: at(b["Hand-1"], 0, -J.fore, 0), haR: at(b.Hand1, 0, -J.fore, 0),
      knL: pos(b["Fuss-1"]), knR: pos(b.Fuss1), anL: at(b["Fuss-1"], 0, -J.shin, 0), anR: at(b.Fuss1, 0, -J.shin, 0),
    };
    const P_ = RAG.map((n) => pts[n].clone());
    const h = 1 / 120;
    const d = new THREE.Vector3(dir.x, dir.y || 0, dir.z);
    if (d.lengthSq() < 1e-4) d.set(0, 0, 1);
    d.normalize();
    const power = opts.power || 1;
    const base = this.vel.clone().multiplyScalar(0.6).add(d.clone().multiplyScalar(5 * power));
    const prev = P_.map((p, i) => {
      const n = RAG[i];
      const v = base.clone();
      // Der getroffene Bereich wird stärker weggestoßen
      if (opts.head && (n === "head" || n === "neck")) v.addScaledVector(d, n === "head" ? 16 : 8).y += 2;
      else if (!opts.head && (n === "chest" || n === "shL" || n === "shR")) v.addScaledVector(d, 7);
      if (opts.blast) v.y += 9 + Math.random() * 4;
      v.x += (Math.random() - 0.5) * 1.5; v.z += (Math.random() - 0.5) * 1.5;
      return p.clone().addScaledVector(v, -h);
    });
    const rest = LINKS.map(([x, y]) => P_[RI[x]].distanceTo(P_[RI[y]]));
    const near = I.world.solids.filter((s) => s.max.x > this.pos.x - 9 && s.min.x < this.pos.x + 9 && s.max.z > this.pos.z - 9 && s.min.z < this.pos.z + 9 && s.max.y > -0.2);
    this.dead = { t: 0, P: P_, prev, rest, near, h, acc: 0, still: 0 };
    // Gliedmaßen abtrennen
    const r = Math.random, cuts = [];
    if (opts.blast) {
      for (const n of ["Arm-1", "Arm1", "Bein-1", "Bein1"]) if (r() < 0.42) cuts.push(n);
      for (const n of ["Hand-1", "Hand1", "Fuss-1", "Fuss1"]) if (r() < 0.25 && !cuts.includes(n.replace("Hand", "Arm").replace("Fuss", "Bein"))) cuts.push(n);
      if (r() < 0.22) cuts.push("Kopf");
      if (!cuts.length) cuts.push(["Arm-1", "Arm1", "Bein-1", "Bein1"][Math.floor(r() * 4)]);
    } else if (opts.head && (power >= 1.8 || r() < 0.4)) {
      cuts.push("Kopf");
      if (power >= 1.8 || r() < 0.5) this.burst = true;
    } else if (power >= 2 && r() < 0.35) cuts.push(r() < 0.5 ? "Arm-1" : "Arm1");
    for (const n of cuts) {
      this.cut.add(n);
      const from = n === "Kopf" ? P_[RI.neck] : P_[RI[{ "Arm-1": "shL", Arm1: "shR", "Hand-1": "elL", Hand1: "elR", "Bein-1": "hipL", Bein1: "hipR", "Fuss-1": "knL", Fuss1: "knR" }[n]]];
      const fly = d.clone().multiplyScalar(6 + 6 * power * r()).add(new THREE.Vector3((r() - 0.5) * 8, 6 + r() * 9 * (opts.blast ? 1.5 : 0.6), (r() - 0.5) * 8));
      if (I.fx) I.fx.blood(from.clone(), d, opts.blast ? 26 : 18);
      if (n === "Kopf" && this.burst) { if (I.fx) I.fx.blood(from.clone().add(new THREE.Vector3(0, 0.6 * k, 0)), d, 60); I.chunks(scene, from.clone().add(new THREE.Vector3(0, 0.6 * k, 0)), d, 9); }
      else I.gib(scene, this, n, fly);
      // Fontäne aus dem Stumpf
      (this.spurts = this.spurts || []).push({ n, t: 0 });
    }
    for (const m of this.meshes) if (m.material === I.materials.Glow) m.visible = false;
  };
  function simulate(D) {
    const P_ = D.P, prev = D.prev, h = D.h;
    for (let i = 0; i < P_.length; i++) {
      const p = P_[i], q = prev[i];
      const vx = (p.x - q.x) * 0.995, vy = (p.y - q.y) * 0.995, vz = (p.z - q.z) * 0.995;
      q.copy(p);
      p.x += vx; p.y += vy - GRAV * h * h; p.z += vz;
    }
    for (let it = 0; it < 7; it++) {
      LINKS.forEach(([x, y, stiff, kind], j) => {
        const a_ = P_[RI[x]], b_ = P_[RI[y]];
        const dx = b_.x - a_.x, dy = b_.y - a_.y, dz = b_.z - a_.z;
        const dist = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1e-6;
        const r = kind === "min" ? D.rest[j] * stiff : D.rest[j];
        if (kind === "min" && dist >= r) return;
        const f = (dist - r) / dist * 0.5 * (kind === "min" ? 1 : stiff);
        a_.x += dx * f; a_.y += dy * f; a_.z += dz * f;
        b_.x -= dx * f; b_.y -= dy * f; b_.z -= dz * f;
      });
      // Boden und Möbel
      for (let i = 0; i < P_.length; i++) {
        const p = P_[i], r = (i === 0 ? 0.36 : i === 2 || i === 15 ? 0.3 : 0.16) * k;
        if (p.y < r) {
          p.y = r;
          const q = prev[i]; q.x += (p.x - q.x) * 0.25; q.z += (p.z - q.z) * 0.25;
        }
        for (const s of D.near) {
          if (I.world.open(s)) continue;
          if (p.x < s.min.x - r || p.x > s.max.x + r || p.y < s.min.y - r || p.y > s.max.y + r || p.z < s.min.z - r || p.z > s.max.z + r) continue;
          const pen = [p.x - (s.min.x - r), s.max.x + r - p.x, p.y - (s.min.y - r), s.max.y + r - p.y, p.z - (s.min.z - r), s.max.z + r - p.z];
          let m = 0; for (let j = 1; j < 6; j++) if (pen[j] < pen[m]) m = j;
          const ax = ["x", "x", "y", "y", "z", "z"][m], sign = m % 2 ? 1 : -1;
          p[ax] += sign * pen[m];
          if (ax === "y" && sign > 0) { const q = prev[i]; q.x += (p.x - q.x) * 0.25; q.z += (p.z - q.z) * 0.25; }
        }
      }
    }
  }
  a.fall = function (dt) {
    const D = this.dead;
    D.t += dt;
    if (D.still < 1.2) {
      D.acc += dt;
      let n = 0;
      while (D.acc >= D.h && n < 12) { simulate(D); D.acc -= D.h; n++; }
      let speed = 0; D.P.forEach((p, i) => { speed = Math.max(speed, p.distanceTo(D.prev[i]) / D.h); });
      D.still = speed < 0.4 && D.t > 1 ? D.still + dt : 0;
    }
    // Knochen aus den Gelenkpunkten ableiten
    const g = (n) => D.P[RI[n]];
    const sink = Math.max(0, D.t - 6) * 0.7;
    const off = new THREE.Vector3(0, -sink, 0);
    const right = g("shR").clone().sub(g("shL"));
    const hipRight = g("hipR").clone().sub(g("hipL"));
    const midHip = g("hipL").clone().add(g("hipR")).multiplyScalar(0.5);
    const pose = {};
    pose.Becken = basis(g("waist").clone().add(off), g("waist").clone().sub(midHip), hipRight);
    pose.Rumpf = basis(g("waist").clone().add(off), g("neck").clone().sub(g("waist")), right);
    pose.Kopf = basis(g("head").clone().add(off), g("head").clone().sub(g("neck")), right);
    pose.Kiefer = M(pose.Kopf, C(0, -0.2 * k, -0.04 * k), A(-0.45, 0, 0.05));
    for (const [s, L] of [[-1, "L"], [1, "R"]]) {
      pose["Arm" + s] = basis(g("sh" + L).clone().add(off), g("sh" + L).clone().sub(g("el" + L)), right);
      pose["Hand" + s] = basis(g("el" + L).clone().add(off), g("el" + L).clone().sub(g("ha" + L)), right);
      pose["Bein" + s] = basis(g("hip" + L).clone().add(off), g("hip" + L).clone().sub(g("kn" + L)), hipRight);
      pose["Fuss" + s] = basis(g("kn" + L).clone().add(off), g("kn" + L).clone().sub(g("an" + L)), hipRight);
    }
    this.setPose(pose);
    this.restAt = g("waist");
    if (this.spurts && I.fx) for (const sp of this.spurts) {
      sp.t += dt;
      if (sp.t < 2.2 && Math.random() < 0.5) {
        const m = this.bones[BONES.indexOf("x" + sp.n)].matrix;
        const o = new THREE.Vector3().setFromMatrixPosition(m), dirn = new THREE.Vector3(0, sp.n === "Kopf" ? 1 : -1, 0).transformDirection(m);
        I.fx.spurt(o, dirn, 1 - sp.t / 2.2);
      }
    }
    return D.t > 7.5;
  };
  a.dispose = function () { scene.remove(root); };
  return a;
};

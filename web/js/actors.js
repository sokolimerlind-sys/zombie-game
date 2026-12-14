// Ausrüstung für die Ego-Perspektive und die Kiste.
// Waffen bestehen aus gefasten Profilen (ExtrudeGeometry), runden Läufen und echten Visieren.
// Alles wird pro Material zu einer Geometrie zusammengeführt, damit nur wenige Draw Calls entstehen.

const GUNTEX = (() => {
  const rep = (t, r) => { const c = t.clone(); c.needsUpdate = true; c.repeat.set(r, r); return c; };
  return {
    metal: rep(KIT.maps.metal.data, 2), metalC: rep(KIT.maps.metal.color, 2),
    grip: rep(KIT.maps.concrete.data, 5), wood: rep(KIT.maps.wood.color, 1.2), woodD: rep(KIT.maps.wood.data, 1.2),
    cloth: rep(KIT.maps.fabric.data, 4), clothC: rep(KIT.maps.fabric.color, 4),
  };
})();
// Waffenskins: färben Gehäuse, Polymer und Stahl um, teils mit Muster
function camo(kind) {
  const n = 256, c = document.createElement("canvas"); c.width = c.height = n;
  const g = c.getContext("2d"), r = KIT.rand;
  const cols = kind === "wood" ? ["#3c4a2c", "#59603c", "#2a2a1e", "#6e6648"] : ["#1e2632", "#2e3a4c", "#141a22", "#46546a"];
  g.fillStyle = cols[0]; g.fillRect(0, 0, n, n);
  for (let i = 0; i < (kind === "wood" ? 34 : 260); i++) {
    g.fillStyle = cols[1 + (i % 3)];
    if (kind === "wood") { g.beginPath(); const x = r() * n, y = r() * n; g.moveTo(x, y); for (let j = 0; j < 7; j++) g.lineTo(x + (r() - 0.5) * 90, y + (r() - 0.5) * 70); g.fill(); }
    else { const x = Math.floor(r() * 32) * 8, y = Math.floor(r() * 32) * 8; g.fillRect(x, y, 8 * (1 + Math.floor(r() * 3)), 8 * (1 + Math.floor(r() * 2))); }
  }
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(2, 2); t.encoding = THREE.sRGBEncoding; return t;
}
I.SKINS = [
  { id: "std", name: "Werkszustand", need: null },
  { id: "coal", name: "Kohle", need: null, c: { alu: 0x0e0f10, poly: 0x0b0b0c, steel: 0x161718 }, rough: 0.7 },
  { id: "rust", name: "Rost", need: { waves: 5 }, c: { alu: 0x5a3220, poly: 0x3a2418, steel: 0x6a3a22 }, rough: 0.85, metal: 0.4 },
  { id: "bone", name: "Knochen", need: { kills: 100 }, c: { alu: 0xb8ad94, poly: 0x9c9078, steel: 0x8a8070 }, rough: 0.55, metal: 0.1 },
  { id: "blood", name: "Blutlack", need: { waves: 10 }, c: { alu: 0x5a0808, poly: 0x2a0404, steel: 0x3a0606 }, rough: 0.25, metal: 0.35 },
  { id: "wood", name: "Waldtarn", need: { heads: 50 }, pattern: "wood", rough: 0.75, metal: 0.05 },
  { id: "digi", name: "Nachtraster", need: { waves: 15 }, pattern: "digi", rough: 0.6, metal: 0.15 },
  { id: "gold", name: "Gold", need: { waves: 25 }, c: { alu: 0xc89a3a, poly: 0x1a1612, steel: 0xd8aa48 }, rough: 0.22, metal: 1 },
];
I.skin = "std";
const _gm = {};
function gunMat(key, color) {
  const sk = I.SKINS.find((x) => x.id === I.skin) || I.SKINS[0];
  const skinned = sk.id !== "std" && (key === "alu" || key === "poly" || key === "steel");
  const id = key + (color || "") + (skinned ? sk.id : "");
  if (_gm[id]) return _gm[id];
  if (skinned) {
    const base = gunMat(key, color).clone();
    if (sk.c && sk.c[key] !== undefined) base.color.set(sk.c[key]);
    if (sk.pattern && key !== "steel") { sk.tex = sk.tex || camo(sk.pattern); base.map = sk.tex; base.color.set(0xffffff); }
    if (sk.rough !== undefined) base.roughness = sk.rough;
    if (sk.metal !== undefined) base.metalness = sk.metal;
    return (_gm[id] = base);
  }
  const T = GUNTEX;
  const std = (o) => new THREE.MeshStandardMaterial(Object.assign({ fog: false, envMapIntensity: 1.5 }, o));
  const m = {
    steel: () => std({ color: 0x2c2e30, metalness: 0.75, roughness: 0.36, roughnessMap: T.metal, bumpMap: T.metal, bumpScale: 0.002 }),
    bare: () => std({ color: 0x6d6c68, metalness: 0.9, roughness: 0.28, roughnessMap: T.metal }),
    alu: () => std({ color: 0x232527, metalness: 0.55, roughness: 0.48, roughnessMap: T.metal, bumpMap: T.metal, bumpScale: 0.0015 }),
    poly: () => std({ color: new THREE.Color("#" + (color || "17181A")), metalness: 0, roughness: 0.62, bumpMap: T.grip, bumpScale: 0.0025, envMapIntensity: 1.1 }),
    wood: () => std({ color: 0x8a5a36, map: T.wood, roughness: 0.48, bumpMap: T.woodD, bumpScale: 0.002, envMapIntensity: 1.2 }),
    rubber: () => std({ color: 0x0c0c0d, roughness: 0.9, bumpMap: T.grip, bumpScale: 0.003 }),
    dark: () => std({ color: 0x040405, roughness: 0.8 }),
    brass: () => std({ color: 0xa07a3a, metalness: 0.9, roughness: 0.3 }),
    glass: () => new THREE.MeshPhysicalMaterial({ color: 0x0a1418, metalness: 0.1, roughness: 0.04, transparent: true, opacity: 0.55, envMapIntensity: 2.5, fog: false, clearcoat: 1 }),
    glove: () => std({ color: 0x1c1d1e, map: T.clothC, roughness: 0.82, bumpMap: T.cloth, bumpScale: 0.004, envMapIntensity: 0.8 }),
    leather: () => std({ color: 0x2a2420, roughness: 0.55, bumpMap: T.grip, bumpScale: 0.002, envMapIntensity: 1 }),
    sleeve: () => std({ color: 0x272a26, map: T.clothC, roughness: 0.95, bumpMap: T.cloth, bumpScale: 0.006, envMapIntensity: 0.6 }),
    paint: () => std({ color: new THREE.Color("#" + color), roughness: 0.6, metalness: 0.1 }),
    glow: () => new THREE.MeshBasicMaterial({ color: new THREE.Color("#" + color).multiplyScalar(2.6), fog: false, toneMapped: false }),
  }[key]();
  return (_gm[id] = m);
}

function mergeGeos(list) {
  const geos = list.map((g) => (g.index ? g.toNonIndexed() : g));
  let n = 0; for (const g of geos) n += g.attributes.position.count;
  const P = new Float32Array(n * 3), N = new Float32Array(n * 3), U = new Float32Array(n * 2);
  let o = 0;
  for (const g of geos) {
    P.set(g.attributes.position.array, o * 3);
    N.set(g.attributes.normal.array, o * 3);
    if (g.attributes.uv) U.set(g.attributes.uv.array, o * 2);
    o += g.attributes.position.count;
  }
  const out = new THREE.BufferGeometry();
  out.setAttribute("position", new THREE.BufferAttribute(P, 3));
  out.setAttribute("normal", new THREE.BufferAttribute(N, 3));
  out.setAttribute("uv", new THREE.BufferAttribute(U, 2));
  return out;
}

// Baukasten in Waffenkoordinaten: u = nach vorn (−Z), v = nach oben (Y), x = seitlich.
function Smith() {
  const parts = {};
  const add = (mat, g) => { (parts[mat] = parts[mat] || []).push(g); return g; };
  const B = {
    parts,
    // Seitenprofil, in x-Richtung extrudiert und mit gefasten Kanten
    prism(mat, pts, width, x = 0, o = {}) {
      const sh = new THREE.Shape(pts.map(([u, v]) => new THREE.Vector2(u, v)));
      if (o.holes) sh.holes = o.holes.map((h) => new THREE.Path(h.map(([u, v]) => new THREE.Vector2(u, v))));
      const bev = o.bevel ?? Math.min(0.022, width * 0.18);
      const g = new THREE.ExtrudeGeometry(sh, { depth: Math.max(0.002, width - 2 * bev), bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev * 0.8, bevelSegments: 3, curveSegments: 8 });
      g.translate(0, 0, -(width - 2 * bev) / 2);
      g.rotateY(Math.PI / 2);
      g.translate(x, 0, 0);
      return add(mat, g);
    },
    // Rohr entlang der Laufachse
    tube(mat, r1, r2, u0, u1, v, x = 0, seg = 24, sx = 1, sy = 1, open = false) {
      const g = new THREE.CylinderGeometry(r2, r1, u1 - u0, seg, 1, open);
      g.rotateX(-Math.PI / 2);
      g.scale(sx, sy, 1);
      g.translate(x, v, -(u0 + u1) / 2);
      return add(mat, g);
    },
    // Querschnitt (abgerundetes Rechteck) entlang der Laufachse
    rail(mat, w, h, r, u0, u1, v, x = 0) {
      const s = new THREE.Shape();
      const a = w / 2, b = h / 2;
      s.moveTo(-a + r, -b); s.lineTo(a - r, -b); s.quadraticCurveTo(a, -b, a, -b + r); s.lineTo(a, b - r); s.quadraticCurveTo(a, b, a - r, b);
      s.lineTo(-a + r, b); s.quadraticCurveTo(-a, b, -a, b - r); s.lineTo(-a, -b + r); s.quadraticCurveTo(-a, -b, -a + r, -b);
      const g = new THREE.ExtrudeGeometry(s, { depth: u1 - u0, bevelEnabled: false, curveSegments: 5 });
      g.translate(x, v, -u1);
      return add(mat, g);
    },
    box(mat, u0, u1, v0, v1, w, x = 0, rot = 0) {
      const g = new THREE.BoxGeometry(w, v1 - v0, u1 - u0);
      if (rot) g.rotateX(rot);
      g.translate(x, (v0 + v1) / 2, -(u0 + u1) / 2);
      return add(mat, g);
    },
    ball(mat, c, sx, sy, sz, q) {
      const g = new THREE.SphereGeometry(1, 18, 14);
      g.scale(sx, sy, sz);
      if (q) g.applyQuaternion(q);
      g.translate(c.x, c.y, c.z);
      return add(mat, g);
    },
    // Kapsel zwischen zwei Punkten (Finger, Unterarme)
    limb(mat, a, b, r1, r2) {
      const d = b.clone().sub(a), len = d.length();
      const g = new THREE.CylinderGeometry(r2, r1, len, 14, 1, true);
      const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
      g.applyQuaternion(q); g.translate((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2);
      add(mat, g);
      B.ball(mat, a, r1, r1, r1); B.ball(mat, b, r2, r2, r2);
    },
    ring(mat, r, tube, u, v, x = 0) {
      const g = new THREE.TorusGeometry(r, tube, 8, 28);
      g.translate(x, v, -u);
      return add(mat, g);
    },
  };
  return B;
}
const P3 = (u, v, x = 0) => new THREE.Vector3(x, v, -u);

// Gekrümmte Finger um eine Achse: Punkte auf einem Kreisbogen
function curl(B, center, axisA, axisB, R, from, to, r, steps = 3) {
  let last = null;
  for (let i = 0; i <= steps; i++) {
    const a = from + (to - from) * i / steps;
    const p = center.clone().addScaledVector(axisA, Math.cos(a) * R).addScaledVector(axisB, Math.sin(a) * R);
    if (last) B.limb("glove", last, p, r * (1 - (i - 1) * 0.06), r * (1 - i * 0.06));
    last = p;
  }
  return last;
}

// Rechte Hand am Pistolengriff. top/bottom = Griffachse im (u, v)-System
function gripHand(B, top, bottom, gw) {
  const t = P3(top[0], top[1]), b = P3(bottom[0], bottom[1]);
  const down = b.clone().sub(t).normalize();
  const fwd = new THREE.Vector3(0, 0, -1).addScaledVector(down, down.z).normalize();
  const right = new THREE.Vector3(1, 0, 0);
  const R = gw + 0.045;
  // Mittel-, Ring- und kleiner Finger umschließen die Vorderseite
  for (let i = 0; i < 3; i++) {
    const c = t.clone().addScaledVector(down, 0.2 + i * 0.095);
    curl(B, c, right, fwd, R * (1 - i * 0.04), -0.25, 2.6, 0.043 - i * 0.004);
  }
  // Zeigefinger am Abzug
  const k0 = t.clone().addScaledVector(down, 0.06).addScaledVector(right, R * 0.9);
  const k1 = P3(top[0] + 0.24, -0.17, 0.085), k2 = P3(top[0] + 0.33, -0.24, 0.035);
  B.limb("glove", k0, k1, 0.044, 0.04); B.limb("glove", k1, k2, 0.04, 0.035);
  // Handfläche, Handrücken mit Knöchelschutz, Daumen links
  const palm = t.clone().addScaledVector(down, 0.27).addScaledVector(right, R * 0.75).addScaledVector(fwd, -0.06);
  const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), down);
  B.ball("glove", palm, 0.075, 0.2, 0.16, q);
  B.ball("leather", palm.clone().addScaledVector(right, 0.05).addScaledVector(fwd, 0.04), 0.04, 0.15, 0.1, q);
  const web = t.clone().addScaledVector(fwd, -R * 0.8).addScaledVector(down, 0.02);
  B.ball("glove", web, 0.09, 0.08, 0.1);
  const th1 = t.clone().addScaledVector(right, -R).addScaledVector(down, 0.04).addScaledVector(fwd, 0.04);
  B.limb("glove", web, th1, 0.05, 0.045);
  B.limb("glove", th1, th1.clone().addScaledVector(fwd, 0.16).addScaledVector(down, 0.05), 0.045, 0.038);
  // Handgelenk und Ärmel
  const wrist = palm.clone().addScaledVector(down, 0.2).add(new THREE.Vector3(0.05, -0.05, 0.18));
  B.limb("glove", palm, wrist, 0.11, 0.1);
  const elbow = wrist.clone().add(new THREE.Vector3(0.35, -0.55, 1.5));
  B.limb("glove", wrist, wrist.clone().lerp(elbow, 0.12), 0.115, 0.13);
  B.limb("sleeve", wrist.clone().lerp(elbow, 0.1), elbow, 0.15, 0.22);
  B.ring("dark", 0.135, 0.02, -wrist.z, wrist.y, wrist.x);
}

// Linke Hand unter dem Handschutz
function supportHand(B, u, v, R) {
  const c = P3(u, v);
  const down = new THREE.Vector3(0, -1, 0), right = new THREE.Vector3(1, 0, 0);
  for (let i = 0; i < 4; i++) {
    const cc = c.clone().add(new THREE.Vector3(0, 0, 0.12 - i * 0.085));
    curl(B, cc, down, right, R + 0.045, -0.35, 1.9 - i * 0.12, 0.042 - i * 0.003);
  }
  const palm = c.clone().addScaledVector(down, R * 0.75).addScaledVector(right, -R * 0.75);
  B.ball("glove", palm, 0.15, 0.08, 0.22, new THREE.Quaternion().setFromEuler(new THREE.Euler(0, 0, -0.75)));
  const th0 = palm.clone().add(new THREE.Vector3(-0.02, 0.06, 0.06));
  const th1 = c.clone().add(new THREE.Vector3(-R * 0.85, R * 0.55, -0.12));
  B.limb("glove", th0, th1, 0.05, 0.04);
  B.limb("glove", th1, th1.clone().add(new THREE.Vector3(0.02, 0.03, -0.12)), 0.04, 0.034);
  const wrist = palm.clone().add(new THREE.Vector3(-0.1, -0.12, 0.22));
  B.limb("glove", palm, wrist, 0.11, 0.1);
  const elbow = wrist.clone().add(new THREE.Vector3(-1.25, -0.95, 1.1));
  B.limb("sleeve", wrist.clone().lerp(elbow, 0.08), elbow, 0.15, 0.22);
  B.ring("dark", 0.13, 0.02, -wrist.z, wrist.y, wrist.x);
}

// Bauarten: Laufende, Handschutz, Magazin, Schaft, Visier, Mündung, Griffstück
const KINDS = {
  2: { barrel: 2.45, hg: 1.7, mag: "curve", stock: "tube", sight: "dot", muzzle: "hider", poly: "17181A", energy: true },
  4: { barrel: 1.5, hg: 1.12, mag: "straight", stock: "wire", sight: "dot", muzzle: "can", poly: "141516", fore: true },
  5: { barrel: 2.75, hg: 1.85, mag: "curve", stock: "fixed", sight: "scope", muzzle: "brake", wood: true },
  6: { barrel: 2.5, hg: 1.9, mag: "box", stock: "tube", sight: "holo", muzzle: "brake", poly: "6B5A42", heavy: true },
  7: { barrel: 2.9, hg: 1.95, mag: "box", stock: "precision", sight: "scope", muzzle: "can", poly: "2B2E30", energy: true },
};

function lower(B, poly) {
  // Griff, Abzugsbügel, Abzug
  B.prism(poly, [[0.0, -0.1], [-0.27, -0.1], [-0.31, -0.16], [-0.44, -0.78], [-0.4, -0.84], [-0.17, -0.84], [-0.12, -0.78], [-0.135, -0.6], [-0.1, -0.5], [-0.11, -0.42], [-0.07, -0.33], [-0.06, -0.24], [0.0, -0.2]], 0.2, 0, { bevel: 0.035 });
  B.prism(poly, [[0.0, -0.1], [0.44, -0.1], [0.46, -0.17], [0.4, -0.35], [0.02, -0.36], [-0.02, -0.28]], 0.08, 0, {
    holes: [[[0.05, -0.15], [0.36, -0.15], [0.39, -0.2], [0.34, -0.31], [0.06, -0.31], [0.04, -0.25]]], bevel: 0.012,
  });
  B.prism("steel", [[0.17, -0.1], [0.21, -0.1], [0.2, -0.2], [0.15, -0.28], [0.13, -0.27], [0.165, -0.19]], 0.045, 0, { bevel: 0.008 });
}

function rifle(B, gun, K, h, trim) {
  const poly = "poly";
  const r0 = -0.5, r1 = 0.72;
  // Oberes und unteres Gehäuse
  B.prism("alu", [[r0, -0.04], [r1, -0.04], [r1, 0.15], [r0 + 0.06, 0.15], [r0, 0.1]], 0.23, 0, { bevel: 0.02 });
  B.prism("alu", [[r0 + 0.04, -0.15], [0.72, -0.15], [0.7, -0.04], [r0 + 0.02, -0.04]], 0.235, 0, { bevel: 0.018 });
  B.prism("alu", [[0.24, -0.12], [0.68, -0.12], [0.66, -0.32], [0.28, -0.32]], 0.24, 0, { bevel: 0.02 });
  B.box("dark", 0.06, 0.4, 0.0, 0.1, 0.01, 0.12);
  B.box("brass", 0.1, 0.3, 0.02, 0.08, 0.01, 0.112);
  B.tube("alu", 0.035, 0.035, r0 + 0.12, r0 + 0.2, 0.07, 0.13, 12);
  B.box("alu", r0 - 0.08, r0 + 0.1, 0.12, 0.17, 0.08);
  B.box("alu", r0 - 0.08, r0 - 0.02, 0.12, 0.17, 0.3);
  lower(B, poly);
  // Schiene mit Zähnen
  B.box("alu", r0 + 0.05, K.hg, 0.15, 0.19, 0.16);
  for (let u = r0 + 0.08; u < K.hg - 0.04; u += 0.075) B.box("alu", u, u + 0.038, 0.19, 0.22, 0.17);
  // Handschutz mit Schlitzen
  if (!K.wood) {
    B.rail(poly === "poly" ? "alu" : poly, 0.25, 0.27, 0.07, r1, K.hg, 0.02);
    for (let u = r1 + 0.15; u < K.hg - 0.15; u += 0.2) for (const s of [-1, 1]) B.rail("dark", 0.012, 0.05, 0.006, u, u + 0.12, -0.02, s * 0.126);
    for (let u = r1 + 0.1; u < K.hg - 0.1; u += 0.2) B.rail("dark", 0.12, 0.012, 0.005, u, u + 0.11, -0.115);
  } else {
    B.prism("wood", [[r1, -0.12], [K.hg, -0.1], [K.hg + 0.04, -0.02], [K.hg, 0.12], [r1, 0.13]], 0.27, 0, { bevel: 0.05 });
  }
  if (K.energy) for (const s of [-1, 1]) { B.rail("glow", 0.006, 0.02, 0.003, r1 + 0.12, K.hg - 0.12, 0.08, s * 0.128); B.box("dark", r1 + 0.1, K.hg - 0.1, 0.065, 0.095, 0.252); }
  if (K.fore) { B.prism("poly", [[0.95, -0.12], [1.05, -0.12], [1.06, -0.62], [0.99, -0.66], [0.93, -0.6]], 0.13, 0, { bevel: 0.03 }); }
  // Lauf, Gasblock, Mündung
  B.tube("steel", 0.045, 0.042, K.hg - 0.05, K.barrel - 0.22, 0.02, 0, 20);
  B.box("steel", K.hg + 0.02, K.hg + 0.14, -0.03, 0.08, 0.1);
  const m0 = K.barrel - 0.22;
  if (K.muzzle === "hider") {
    B.tube("steel", 0.06, 0.06, m0, K.barrel, 0.02, 0, 20);
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + 0.4; B.box("dark", m0 + 0.08, K.barrel + 0.002, 0.02 + Math.sin(a) * 0.058 - 0.008, 0.02 + Math.sin(a) * 0.058 + 0.008, 0.018, Math.cos(a) * 0.058); }
  } else if (K.muzzle === "brake") {
    B.prism("steel", [[m0, -0.05], [K.barrel, -0.05], [K.barrel, 0.09], [m0, 0.09]], 0.15, 0, { bevel: 0.02 });
    for (let i = 0; i < 3; i++) for (const s of [-1, 1]) B.box("dark", m0 + 0.05 + i * 0.055, m0 + 0.085 + i * 0.055, -0.02, 0.06, 0.01, s * 0.075);
  } else {
    B.tube("steel", 0.085, 0.085, m0 - 0.45, K.barrel + 0.05, 0.02, 0, 28);
    B.tube("dark", 0.07, 0.07, K.barrel + 0.05, K.barrel + 0.06, 0.02, 0, 20);
    for (let i = 0; i < 3; i++) B.ring("steel", 0.086, 0.006, m0 - 0.35 + i * 0.25, 0.02);
  }
  // Magazin
  if (K.mag === "curve") B.prism("alu", [[0.31, -0.3], [0.62, -0.3], [0.7, -0.65], [0.82, -0.98], [0.52, -1.05], [0.43, -0.68]], 0.17, 0, { bevel: 0.02 });
  else if (K.mag === "straight") B.prism("steel", [[0.33, -0.3], [0.5, -0.3], [0.52, -1.0], [0.35, -1.02]], 0.12, 0, { bevel: 0.015 });
  else B.prism("poly", [[0.3, -0.3], [0.66, -0.3], [0.68, -0.72], [0.3, -0.74]], 0.21, 0, { bevel: 0.03 });
  // Schaft
  if (K.stock === "tube") {
    B.tube("alu", 0.065, 0.065, -1.35, r0, 0.03, 0, 20);
    B.prism("poly", [[-0.95, 0.11], [-1.05, 0.14], [-1.5, 0.14], [-1.56, 0.1], [-1.56, -0.36], [-1.46, -0.42], [-1.32, -0.22], [-1.0, -0.06]], 0.2, 0, { bevel: 0.035 });
    B.prism("rubber", [[-1.56, 0.12], [-1.62, 0.12], [-1.62, -0.38], [-1.56, -0.38]], 0.21, 0, { bevel: 0.02 });
  } else if (K.stock === "wire") {
    for (const s of [-1, 1]) { B.tube("steel", 0.02, 0.02, -1.15, r0, 0.08, s * 0.07, 10); B.tube("steel", 0.02, 0.02, -1.15, r0 + 0.1, -0.12, s * 0.07, 10); }
    B.prism("rubber", [[-1.15, 0.12], [-1.22, 0.12], [-1.22, -0.2], [-1.15, -0.2]], 0.18, 0, { bevel: 0.02 });
  } else {
    const mat = K.wood ? "wood" : "poly";
    B.prism(mat, [[r0, 0.12], [-0.9, 0.1], [-1.55, 0.1], [-1.6, 0.06], [-1.6, -0.46], [-1.48, -0.5], [-0.85, -0.22], [r0, -0.15]], 0.22, 0, { bevel: 0.05 });
    if (K.stock === "precision") B.prism(mat, [[-0.8, 0.1], [-1.4, 0.1], [-1.4, 0.2], [-0.85, 0.2]], 0.16, 0, { bevel: 0.03 });
    B.prism("rubber", [[-1.6, 0.08], [-1.66, 0.08], [-1.66, -0.48], [-1.6, -0.48]], 0.22, 0, { bevel: 0.02 });
  }
  if (trim) B.prism("paint", [[-1.0, -0.02], [-1.4, -0.02], [-1.42, -0.08], [-1.02, -0.08]], 0.205, 0, { bevel: 0.01 });
  // Visier
  if (K.sight === "dot") {
    B.box("alu", -0.05, 0.25, 0.21, 0.27, 0.14);
    B.tube("alu", 0.1, 0.1, -0.08, 0.26, 0.37, 0, 28, 1, 1, true);
    B.tube("alu", 0.105, 0.105, -0.08, -0.04, 0.37, 0, 28);
    B.ring("alu", 0.1, 0.014, 0.26, 0.37);
    B.tube("glass", 0.094, 0.094, 0.2, 0.205, 0.37, 0, 24);
    B.ball("glow", P3(0.21, 0.37), 0.008, 0.008, 0.004);
    B.tube("alu", 0.03, 0.03, 0.04, 0.12, 0.37, 0.11, 12);
  } else if (K.sight === "holo") {
    B.prism("alu", [[-0.1, 0.2], [0.35, 0.2], [0.35, 0.29], [-0.1, 0.29]], 0.22, 0, { bevel: 0.015 });
    for (const s of [-1, 1]) B.prism("alu", [[0.12, 0.28], [0.34, 0.28], [0.34, 0.5], [0.14, 0.5]], 0.025, s * 0.1, { bevel: 0.006 });
    B.box("alu", 0.12, 0.34, 0.5, 0.53, 0.23);
    B.box("glass", 0.24, 0.245, 0.29, 0.5, 0.18);
    B.ring("glow", 0.035, 0.0035, 0.245, 0.39); B.ball("glow", P3(0.245, 0.39), 0.006, 0.006, 0.003);
  } else if (K.sight === "scope") {
    for (const u of [-0.15, 0.42]) B.prism("alu", [[u, 0.2], [u + 0.1, 0.2], [u + 0.1, 0.38], [u, 0.38]], 0.12, 0, { bevel: 0.015 });
    B.tube("alu", 0.06, 0.06, -0.38, 0.68, 0.38, 0, 28);
    B.tube("alu", 0.06, 0.1, 0.68, 0.86, 0.38, 0, 28);
    B.tube("alu", 0.1, 0.1, 0.86, 1.02, 0.38, 0, 28);
    B.tube("alu", 0.078, 0.06, -0.58, -0.38, 0.38, 0, 28);
    B.tube("rubber", 0.082, 0.082, -0.64, -0.56, 0.38, 0, 28);
    B.tube("glass", 0.094, 0.094, 1.0, 1.021, 0.38, 0, 24);
    B.tube("glass", 0.072, 0.072, -0.64, -0.639, 0.38, 0, 24);
    B.box("alu", 0.12, 0.22, 0.42, 0.5, 0.09); B.tube("alu", 0.045, 0.045, 0.13, 0.21, 0.52, 0, 16);
    B.box("alu", 0.12, 0.22, 0.34, 0.42, 0.18, 0.04);
  }
  // Kimme und Korn, zusammengeklappt
  B.box("alu", K.hg - 0.12, K.hg - 0.02, 0.19, 0.26, 0.06);
  return { muzzle: K.barrel + 0.1, hg: (r1 + K.hg) / 2 + 0.05, grip: [[-0.12, -0.12], [-0.31, -0.8]] };
}

function shotgun(B) {
  B.prism("steel", [[-0.5, -0.14], [0.78, -0.14], [0.78, 0.13], [0.65, 0.17], [-0.32, 0.17], [-0.5, 0.11]], 0.24, 0, { bevel: 0.03 });
  B.box("dark", 0.05, 0.42, 0.02, 0.12, 0.01, 0.122);
  B.box("brass", 0.12, 0.32, 0.04, 0.1, 0.01, 0.116);
  B.prism("steel", [[-0.05, -0.14], [0.4, -0.14], [0.42, -0.2], [0.36, -0.36], [0.02, -0.37], [-0.04, -0.28]], 0.08, 0, {
    holes: [[[0.03, -0.17], [0.34, -0.17], [0.37, -0.21], [0.32, -0.32], [0.05, -0.32], [0.02, -0.26]]], bevel: 0.012,
  });
  B.prism("steel", [[0.15, -0.14], [0.19, -0.14], [0.18, -0.23], [0.13, -0.3], [0.11, -0.29], [0.15, -0.22]], 0.045, 0, { bevel: 0.008 });
  // Lauf, Röhrenmagazin, Pumpe aus Holz mit Rillen
  B.tube("steel", 0.065, 0.06, 0.7, 3.0, 0.05, 0, 24);
  B.tube("dark", 0.045, 0.045, 3.0, 3.005, 0.05, 0, 16);
  B.box("steel", 0.8, 2.95, 0.105, 0.13, 0.05);
  B.ball("brass", P3(2.93, 0.15), 0.018, 0.018, 0.018);
  B.tube("steel", 0.052, 0.052, 0.7, 2.62, -0.1, 0, 20);
  B.tube("steel", 0.056, 0.056, 2.62, 2.7, -0.1, 0, 20);
  B.box("steel", 2.52, 2.62, -0.1, 0.05, 0.06);
  B.tube("wood", 0.095, 0.095, 1.0, 1.8, -0.06, 0, 26, 1.05, 1);
  for (let u = 1.06; u < 1.76; u += 0.07) B.tube("dark", 0.098, 0.098, u, u + 0.018, -0.06, 0, 26, 1.05, 1);
  // Holzschaft mit Pistolengriffhals
  B.prism("wood", [[-0.48, 0.12], [-0.62, 0.09], [-1.0, 0.06], [-1.68, 0.12], [-1.72, 0.08], [-1.72, -0.5], [-1.6, -0.53], [-1.0, -0.3], [-0.64, -0.36], [-0.5, -0.62], [-0.34, -0.62], [-0.3, -0.36], [-0.1, -0.14], [-0.48, -0.14]], 0.22, 0, { bevel: 0.05 });
  B.prism("rubber", [[-1.72, 0.1], [-1.8, 0.1], [-1.8, -0.5], [-1.72, -0.5]], 0.23, 0, { bevel: 0.025 });
  // Ersatzpatronen am Schaft
  for (let i = 0; i < 4; i++) B.tube("paint", 0.035, 0.035, -1.32 + i * 0.09, -1.08 + i * 0.09, -0.17 + (i % 2) * 0.075, 0.13, 12);
  return { muzzle: 3.1, hg: 1.4, grip: [[-0.22, -0.18], [-0.42, -0.6]], pump: true };
}

function pistol(B) {
  // Schlitten
  B.prism("steel", [[-0.32, 0.02], [0.95, 0.02], [0.95, 0.19], [0.89, 0.255], [-0.27, 0.255], [-0.32, 0.21]], 0.19, 0, { bevel: 0.022 });
  for (let i = 0; i < 7; i++) for (const s of [-1, 1]) B.box("dark", -0.27 + i * 0.03, -0.258 + i * 0.03, 0.06, 0.23, 0.006, s * 0.097);
  B.box("dark", 0.05, 0.33, 0.21, 0.262, 0.1, 0.02);
  B.box("bare", 0.08, 0.3, 0.215, 0.26, 0.085, 0.02);
  B.tube("dark", 0.04, 0.04, 0.95, 0.956, 0.12, 0, 16);
  B.tube("bare", 0.052, 0.052, 0.92, 0.95, 0.12, 0, 16, 1, 1, true);
  // Kimme, Korn, Leuchtpunkte
  for (const s of [-1, 1]) B.box("steel", -0.26, -0.18, 0.25, 0.31, 0.05, s * 0.045);
  B.box("steel", 0.8, 0.87, 0.25, 0.3, 0.035);
  B.ball("glow", P3(0.835, 0.29, 0), 0.01, 0.01, 0.006);
  for (const s of [-1, 1]) B.ball("glow", P3(-0.18, 0.29, s * 0.045), 0.009, 0.009, 0.005);
  // Griffstück aus Polymer
  B.prism("poly", [[-0.3, -0.1], [0.93, -0.1], [0.93, 0.02], [-0.3, 0.02]], 0.18, 0, { bevel: 0.02 });
  B.prism("poly", [[0.55, -0.16], [0.93, -0.16], [0.93, -0.1], [0.55, -0.1]], 0.17, 0, { bevel: 0.015 });
  B.prism("poly", [[0.0, -0.1], [0.42, -0.1], [0.45, -0.17], [0.39, -0.33], [0.04, -0.34], [-0.02, -0.27]], 0.075, 0, {
    holes: [[[0.05, -0.14], [0.36, -0.14], [0.39, -0.19], [0.34, -0.29], [0.07, -0.29], [0.05, -0.23]]], bevel: 0.012,
  });
  B.prism("poly", [[0.0, -0.1], [-0.32, -0.05], [-0.36, -0.1], [-0.33, -0.16], [-0.48, -0.74], [-0.24, -0.78], [-0.07, -0.33], [0.01, -0.27]], 0.19, 0, { bevel: 0.035 });
  B.prism("poly", [[-0.47, -0.74], [-0.22, -0.78], [-0.21, -0.82], [-0.48, -0.79]], 0.17, 0, { bevel: 0.012 });
  B.prism("steel", [[0.16, -0.1], [0.2, -0.1], [0.19, -0.2], [0.14, -0.26], [0.12, -0.25], [0.155, -0.19]], 0.045, 0, { bevel: 0.008 });
  B.tube("steel", 0.02, 0.02, 0.4, 0.43, -0.03, 0.1, 10);
  return { muzzle: 1.05, grip: [[-0.13, -0.08], [-0.33, -0.72]] };
}

I.device = function (gun, h, level, trim, rank, display) {
  const B = Smith();
  let info;
  if (gun === 1) info = pistol(B);
  else if (gun === 3) info = shotgun(B);
  else info = rifle(B, gun, KINDS[gun], h, rank > 0 ? trim : null);
  // Ausbaustufe: kleine Kontrolllampen links am Gehäuse
  for (let i = 1; i <= Math.min(5, level); i++) B.ball("glow", P3(-0.05 - i * 0.06, gun === 1 ? 0.06 : 0.04, -(gun === 1 ? 0.095 : 0.125)), 0.012, 0.012, 0.006);
  if (!display) {
    gripHand(B, info.grip[0], info.grip[1], gun === 1 ? 0.1 : 0.1);
    if (gun !== 1) supportHand(B, info.hg, info.pump ? -0.06 : 0.02, info.pump ? 0.1 : 0.135);
  }
  const obj = new THREE.Group(), inner = new THREE.Group();
  obj.add(inner);
  for (const key in B.parts) {
    const geo = mergeGeos(B.parts[key]);
    const mat = gunMat(key, key === "glow" ? h : key === "poly" ? (gun === 1 ? "1A1B1D" : (KINDS[gun] && KINDS[gun].poly) || "17181A") : key === "paint" ? (gun === 3 ? "8A1612" : trim || "6A1A14") : null);
    const mesh = new THREE.Mesh(geo, mat);
    mesh.castShadow = false; mesh.receiveShadow = false;
    if (key === "glass") mesh.renderOrder = 2;
    inner.add(mesh);
  }
  // Etwas vom Auge weg nach vorn schieben, damit Schaft und Hände nicht die Sicht verdecken
  const sc = gun === 1 ? 0.86 : 0.84, shift = gun === 1 ? 0.3 : 0.95;
  inner.scale.setScalar(sc); inner.position.z = -shift;
  obj.userData.muzzle = new THREE.Vector3(0, 0.05 * sc, -info.muzzle * sc - shift);
  obj.userData.pistol = gun === 1;
  return obj;
};


// Kampfmesser mit Handschuh für den Nahkampf
I.knife = function () {
  const B = Smith();
  B.prism("bare", [[0.0, -0.035], [0.62, -0.03], [0.82, 0.02], [0.7, 0.045], [0.0, 0.045]], 0.022, 0, { bevel: 0.004 });
  B.prism("steel", [[0.05, 0.02], [0.55, 0.02], [0.68, 0.045], [0.05, 0.045]], 0.026, 0, { bevel: 0.003 });
  B.prism("steel", [[-0.04, -0.09], [0.02, -0.09], [0.02, 0.1], [-0.04, 0.1]], 0.07, 0, { bevel: 0.01 });
  B.prism("rubber", [[-0.46, -0.06], [-0.04, -0.05], [-0.04, 0.06], [-0.46, 0.06], [-0.5, 0.0]], 0.08, 0, { bevel: 0.025 });
  for (let i = 0; i < 4; i++) B.ring("glove", 0.072, 0.036, -0.12 - i * 0.085, 0, 0);
  B.ball("glove", P3(-0.25, -0.02, -0.07), 0.12, 0.1, 0.24);
  B.limb("sleeve", P3(-0.3, -0.05, 0), P3(-1.6, -0.35, 0.2), 0.13, 0.2);
  const obj = new THREE.Group();
  for (const key in B.parts) obj.add(new THREE.Mesh(mergeGeos(B.parts[key]), gunMat(key)));
  return obj;
};

I.bear = function () {
  const b = new KIT.Batch("Flick");
  const g = { batch: b };
  const plush = (x, y, z, w, h, d, c, roll, cube) => g.batch.parts.push({ name: "Plüsch", cf: M(C(x, y, z), A(0, 0, roll || 0)), size: new THREE.Vector3(w, h, d), color: KIT.col(c), material: "Fabric", shape: cube ? "Block" : "Egg", transparency: 0 });
  const brown = "5E3B22";
  plush(0, 0, 0, 1.57, 1.66, 1.12, brown);
  plush(0, -0.08, 0.385, 1.04, 1.12, 0.46, "8A6C4A");
  plush(0, 1.12, 0, 1.97, 1.54, 1.42, "6E4428");
  for (const s of [-1, 1]) {
    plush(s * 0.77, 1.68, 0, 0.68, 0.69, 0.45, brown);
    plush(s * 0.77, 1.69, 0.176, 0.4, 0.4, 0.19, "8A6A50");
    plush(s * 0.89, 0.024, 0.016, 0.67, 1.26, 0.55, brown, s * 0.45);
    plush(s * 0.492, -0.67, 0.346, 0.78, 0.85, 1.12, brown);
    plush(s * 0.492, -0.68, 0.846, 0.49, 0.51, 0.148, "7A6244");
    plush(s * 0.37, 1.208, 0.615, 0.31, 0.31, 0.142, "0A0A0C");
    plush(-0.37, 1.208, 0.704, 0.28, 0.044, 0.052, "B08A50", s * 0.76, true);
  }
  plush(0.4, 1.239, 0.698, 0.086, 0.083, 0.061, "CFC2A0");
  plush(0, 0.9, 0.637, 0.738, 0.47, 0.388, "9A764C");
  plush(0, 0.989, 0.825, 0.28, 0.156, 0.148, "140C0E");
  plush(0, 0.5, 0.208, 1.36, 0.25, 1.056, "5A1416");
  plush(0.61, 0.182, 0.45, 0.251, 0.79, 0.146, "5E0E14", 0.27, true);
  // Aufgerissene Naht mit Füllung
  plush(-0.3, 0.2, 0.52, 0.3, 0.5, 0.12, "B8AE98");
  const obj = b.build({ shadows: false });
  obj.matrixAutoUpdate = true;
  return obj;
};

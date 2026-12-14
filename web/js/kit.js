// Kit: prozedurale Texturen, Materialien und das Zusammenfassen vieler Teile zu wenigen Meshes.
THREE.ColorManagement.legacyMode = false;

const KIT = {};
let _seed = 1303;
KIT.rand = () => { _seed = (_seed + 0x6d2b79f5) | 0; let t = Math.imul(_seed ^ (_seed >>> 15), 1 | _seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
KIT.rng = (a, b) => a + Math.floor(KIT.rand() * (b - a + 1));
KIT.col = (h) => new THREE.Color("#" + h);

// --- Kachelbares Rauschen -------------------------------------------------
function hash(x, y, s) { let h = (x * 374761393 + y * 668265263 + s * 1442695041) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; }
function vnoise(x, y, per, s) {
  const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi;
  const u = xf * xf * (3 - 2 * xf), v = yf * yf * (3 - 2 * yf);
  const m = (a) => ((a % per) + per) % per;
  const a = hash(m(xi), m(yi), s), b = hash(m(xi + 1), m(yi), s), c = hash(m(xi), m(yi + 1), s), d = hash(m(xi + 1), m(yi + 1), s);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
}
function fbm(x, y, base, oct, s) { let f = 0, amp = 0.5, per = base; for (let i = 0; i < oct; i++) { f += amp * vnoise(x * per, y * per, per, s + i); per *= 2; amp *= 0.5; } return f; }

// Zeichnet ein Graustufenbild per Funktion (u,v) -> 0..1 in einen Canvas.
function paint(size, fn) {
  const c = document.createElement("canvas"); c.width = c.height = size;
  const g = c.getContext("2d"), img = g.createImageData(size, size);
  for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
    const r = fn(x / size, y / size); const i = (y * size + x) * 4;
    const out = Array.isArray(r) ? r : [r, r, r];
    img.data[i] = clamp(out[0], 0, 1) * 255; img.data[i + 1] = clamp(out[1], 0, 1) * 255; img.data[i + 2] = clamp(out[2], 0, 1) * 255; img.data[i + 3] = 255;
  }
  g.putImageData(img, 0, 0); return c;
}
function tex(canvas, srgb) {
  const t = new THREE.CanvasTexture(canvas);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8;
  if (srgb) t.encoding = THREE.sRGBEncoding;
  return t;
}

const S = 256;
KIT.surfaces = {
  // Beton: Flecken, Poren und dunkle Wasserläufe
  concrete: paint(S, (u, v) => {
    const n = fbm(u, v, 4, 5, 1), p = fbm(u, v, 32, 2, 9), run = fbm(u * 0.5, v * 0.05, 8, 3, 4);
    return 0.62 + 0.3 * n - 0.18 * Math.max(0, p - 0.62) * 4 - 0.22 * Math.max(0, run - 0.55) * 3;
  }),
  // Metall: Schleifspuren, Kratzer und Rost an den Kanten
  metal: paint(S, (u, v) => {
    const brush = fbm(u * 0.08, v, 32, 3, 3), grime = fbm(u, v, 4, 4, 7), scratch = hash(Math.floor(u * 90), Math.floor(v * 7), 5) > 0.97 ? 0.15 : 0;
    return 0.55 + 0.2 * brush + 0.25 * grime + scratch;
  }),
  // Holz: Maserung und Kerben
  wood: paint(S, (u, v) => {
    const ring = Math.sin((v * 40 + fbm(u, v, 4, 4, 2) * 9) * Math.PI) * 0.5 + 0.5;
    return 0.55 + 0.25 * ring + 0.2 * fbm(u, v, 16, 3, 8);
  }),
  // Stoff: feines Gewebe mit Flecken
  fabric: paint(S, (u, v) => {
    const weave = ((Math.floor(u * 128) + Math.floor(v * 128)) % 2) * 0.06;
    return 0.6 + weave + 0.3 * fbm(u, v, 8, 4, 11) - 0.25 * Math.max(0, fbm(u, v, 3, 3, 12) - 0.6) * 3;
  }),
  // Fliesen und glatte Böden: Schmutz in Schlieren
  grime: paint(S, (u, v) => 0.5 + 0.45 * fbm(u, v, 4, 5, 21)),
  // Haut der Infizierten: Flecken, Adern und Wunden (farbig)
  skin: paint(S, (u, v) => {
    const blot = fbm(u, v, 6, 5, 31), vein = Math.abs(fbm(u, v, 8, 4, 33) - 0.5) < 0.018 ? 1 : 0, wound = Math.max(0, fbm(u, v, 5, 3, 35) - 0.64) * 3.5;
    const g = 0.7 + 0.3 * blot - vein * 0.25;
    return [g + wound * 0.25, g - wound * 0.45 - vein * 0.05, g - wound * 0.4 + vein * 0.05];
  }),
};
KIT.maps = {};
for (const k in KIT.surfaces) KIT.maps[k] = { color: tex(KIT.surfaces[k], true), data: tex(KIT.surfaces[k], false) };

// --- Materialien ---------------------------------------------------------
// Jede Roblox-Oberfläche wird auf ein PBR-Material abgebildet.
const SURF = {
  SmoothPlastic: { s: "grime", r: 0.62, m: 0.0, b: 0.25 },
  Plastic: { s: "grime", r: 0.7, m: 0.0, b: 0.25 },
  Concrete: { s: "concrete", r: 0.95, m: 0.0, b: 1.2 },
  Slate: { s: "concrete", r: 0.85, m: 0.0, b: 0.9 },
  Metal: { s: "metal", r: 0.42, m: 0.55, b: 0.35 },
  DiamondPlate: { s: "metal", r: 0.38, m: 0.65, b: 0.9 },
  CorrodedMetal: { s: "metal", r: 0.75, m: 0.35, b: 1.2 },
  Marble: { s: "grime", r: 0.22, m: 0.0, b: 0.2 },
  Fabric: { s: "fabric", r: 1.0, m: 0.0, b: 0.6 },
  Wood: { s: "wood", r: 0.8, m: 0.0, b: 0.8 },
  WoodPlanks: { s: "wood", r: 0.82, m: 0.0, b: 0.8 },
  Rubber: { s: "grime", r: 0.9, m: 0.0, b: 0.2 },
  Wet: { s: "grime", r: 0.04, m: 0.0, b: 0.0 },
  Skin: { s: "skin", r: 0.58, m: 0.0, b: 1.0 },
};
const _mats = {};
KIT.material = function (key, opts = {}) {
  const id = key + JSON.stringify(opts);
  if (_mats[id]) return _mats[id];
  let m;
  if (key === "Neon") {
    m = new THREE.MeshBasicMaterial({ vertexColors: true, fog: opts.fog !== false });
  } else if (key === "Glass") {
    m = new THREE.MeshStandardMaterial({ color: 0x0b1620, roughness: 0.05, metalness: 0.2, transparent: true, opacity: 0.32, depthWrite: false, envMapIntensity: 1.4 });
  } else if (key === "Stain") {
    m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.9, transparent: true, opacity: 0.55, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 });
  } else if (key === "Sign") {
    m = new THREE.MeshBasicMaterial({ map: opts.map, fog: true });
  } else {
    const d = SURF[key] || SURF.SmoothPlastic;
    const t = KIT.maps[d.s];
    m = new THREE.MeshStandardMaterial({
      vertexColors: true, map: t.color, roughnessMap: t.data, bumpMap: d.b ? t.data : null, bumpScale: d.b * 0.03,
      roughness: d.r, metalness: d.m, envMapIntensity: opts.env ?? 0.55, fog: opts.fog !== false,
    });
  }
  _mats[id] = m;
  return m;
};

// --- Grundformen ---------------------------------------------------------
KIT.shapes = {
  Block: new THREE.BoxGeometry(1, 1, 1),
  Cylinder: new THREE.CylinderGeometry(0.5, 0.5, 1, 18).rotateZ(Math.PI / 2), // Roblox: Achse entlang X
  Ball: new THREE.SphereGeometry(0.5, 14, 10),
  Egg: new THREE.SphereGeometry(0.5, 16, 12),
};

// Fasst Teile {shape, m (Welt inkl. Größe), color, alpha} zu einer Geometrie zusammen.
// worldUV projiziert Texturen in Weltkoordinaten, damit große Flächen nicht verzerren.
KIT.merge = function (items, o = {}) {
  let nv = 0, ni = 0;
  for (const it of items) { const g = KIT.shapes[it.shape]; nv += g.attributes.position.count; ni += g.index.count; }
  const P = new Float32Array(nv * 3), N = new Float32Array(nv * 3), Cc = new Float32Array(nv * 3), U = new Float32Array(nv * 2);
  const I = nv > 65535 ? new Uint32Array(ni) : new Uint16Array(ni);
  const SI = o.skin ? new Uint16Array(nv * 4) : null, SW = o.skin ? new Float32Array(nv * 4) : null;
  const v = new THREE.Vector3(), n = new THREE.Vector3(), nm = new THREE.Matrix3();
  let vo = 0, io = 0;
  const scale = o.uvScale || 8;
  for (const it of items) {
    const g = KIT.shapes[it.shape], gp = g.attributes.position, gn = g.attributes.normal, gu = g.attributes.uv;
    nm.getNormalMatrix(it.m);
    const c = it.color, mul = it.glow || 1;
    for (let i = 0; i < gp.count; i++) {
      v.fromBufferAttribute(gp, i).applyMatrix4(it.m);
      n.fromBufferAttribute(gn, i).applyMatrix3(nm).normalize();
      const k = vo + i;
      P[k * 3] = v.x; P[k * 3 + 1] = v.y; P[k * 3 + 2] = v.z;
      N[k * 3] = n.x; N[k * 3 + 1] = n.y; N[k * 3 + 2] = n.z;
      Cc[k * 3] = c.r * mul; Cc[k * 3 + 1] = c.g * mul; Cc[k * 3 + 2] = c.b * mul;
      if (o.worldUV) {
        const ax = Math.abs(n.x), ay = Math.abs(n.y), az = Math.abs(n.z);
        const w = it.world ? v.clone().applyMatrix4(it.world) : v;
        if (ay >= ax && ay >= az) { U[k * 2] = w.x / scale; U[k * 2 + 1] = w.z / scale; }
        else if (ax >= az) { U[k * 2] = w.z / scale; U[k * 2 + 1] = w.y / scale; }
        else { U[k * 2] = w.x / scale; U[k * 2 + 1] = w.y / scale; }
      } else { U[k * 2] = gu.getX(i) * (it.uvx || 1); U[k * 2 + 1] = gu.getY(i) * (it.uvy || 1); }
      if (SI) { SI[k * 4] = it.bone; SW[k * 4] = 1; }
    }
    for (let i = 0; i < g.index.count; i++) I[io + i] = g.index.getX(i) + vo;
    vo += gp.count; io += g.index.count;
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute("position", new THREE.BufferAttribute(P, 3));
  geo.setAttribute("normal", new THREE.BufferAttribute(N, 3));
  geo.setAttribute("color", new THREE.BufferAttribute(Cc, 3));
  geo.setAttribute("uv", new THREE.BufferAttribute(U, 2));
  if (SI) { geo.setAttribute("skinIndex", new THREE.BufferAttribute(SI, 4)); geo.setAttribute("skinWeight", new THREE.BufferAttribute(SW, 4)); }
  geo.setIndex(new THREE.BufferAttribute(I, 1));
  geo.computeBoundingSphere();
  return geo;
};

// Ein Batch sammelt Teile und baut daraus je Material ein Mesh.
// origin legt einen Drehpunkt fest (z. B. Truhendeckel oder Brett).
class Batch {
  constructor(name, origin) {
    this.name = name; this.parts = []; this.signs = [];
    this.origin = origin || new THREE.Matrix4();
    this.inv = this.origin.clone().invert();
    this.object = new THREE.Group(); this.object.name = name;
    this.object.matrixAutoUpdate = false; this.object.matrix.copy(this.origin);
  }
  build(opts = {}) {
    const groups = {};
    for (const p of this.parts) {
      if (p.hidden || p.transparency >= 0.98) continue;
      let key = p.material;
      if (key !== "Neon" && key !== "Glass" && p.transparency > 0.05) key = "Stain";
      if (p.name === "Pfütze") key = "Wet";
      (groups[key] = groups[key] || []).push(p);
    }
    for (const key in groups) {
      const items = groups[key].map((p) => {
        const sz = p.shape === "Ball" ? new THREE.Vector3().setScalar(Math.min(p.size.x, p.size.y, p.size.z)) : p.size;
        return { shape: p.shape, m: M(this.inv, p.cf, new THREE.Matrix4().makeScale(sz.x, sz.y, sz.z)), world: this.origin, color: p.color, glow: key === "Neon" ? (p.glow ?? opts.glow ?? 2.4) * (1 - (p.transparency || 0) * 0.6) : 1 };
      });
      const geo = KIT.merge(items, { worldUV: key !== "Neon", uvScale: key === "Marble" || key === "Wet" ? 6 : key === "Fabric" ? 3 : key === "Wood" || key === "WoodPlanks" ? 4 : 8 });
      const mat = opts.materials ? opts.materials(key) : KIT.material(key, { fog: opts.fog });
      const mesh = new THREE.Mesh(geo, mat);
      mesh.castShadow = key !== "Neon" && key !== "Glass" && key !== "Stain" && key !== "Wet" && opts.shadows !== false;
      mesh.receiveShadow = key !== "Neon";
      mesh.name = key;
      if (key === "Stain") mesh.renderOrder = 1;
      this.object.add(mesh);
    }
    for (const s of this.signs) this.object.add(KIT.signMesh(s, this.inv));
    return this.object;
  }
}
KIT.Batch = Batch;

// Schilder mit Text (entspricht den SurfaceGuis aus map.luau, Seite "Back" = +Z).
KIT.signMesh = function (s, inv) {
  const px = 64, cw = Math.max(64, Math.round(s.w * px)), ch = Math.max(32, Math.round(s.h * px));
  const c = document.createElement("canvas"); c.width = cw; c.height = ch;
  const g = c.getContext("2d");
  g.fillStyle = "#" + s.bg; g.fillRect(0, 0, cw, ch);
  // Schmutz über dem Schild
  for (let i = 0; i < 40; i++) { g.fillStyle = `rgba(0,0,0,${0.04 + Math.random() * 0.08})`; g.beginPath(); g.arc(Math.random() * cw, Math.random() * ch, 3 + Math.random() * ch * 0.4, 0, 7); g.fill(); }
  let size = ch * 0.62;
  g.font = `700 ${size}px "Barlow Condensed", "Arial Narrow", sans-serif`;
  while (g.measureText(s.text).width > cw * 0.9 && size > 8) { size *= 0.92; g.font = `700 ${size}px "Barlow Condensed", "Arial Narrow", sans-serif`; }
  g.textAlign = "center"; g.textBaseline = "middle";
  g.shadowColor = "#" + s.color; g.shadowBlur = size * 0.35;
  g.fillStyle = "#" + s.color; g.fillText(s.text, cw / 2, ch / 2 + size * 0.04);
  const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding; t.anisotropy = 8;
  const mat = new THREE.MeshBasicMaterial({ map: t, color: new THREE.Color(1.35, 1.35, 1.35) });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(s.w, s.h), mat);
  mesh.matrixAutoUpdate = false;
  mesh.matrix.copy(M(inv, s.cf, C(0, 0, s.d / 2 + 0.012)));
  return mesh;
};

// Weiche Lichtmaske für die Taschenlampe (heller Kern, Ring, ausfransender Rand).
KIT.cookie = (() => {
  const c = paint(128, (u, v) => {
    const r = Math.hypot(u - 0.5, v - 0.5) * 2;
    const core = Math.exp(-r * r * 9), ring = Math.exp(-Math.pow((r - 0.55) / 0.08, 2)) * 0.35, edge = clamp(1 - r, 0, 1);
    const dirt = 0.85 + 0.15 * fbm(u, v, 4, 3, 77);
    return (core * 0.9 + ring + 0.35 * edge) * dirt;
  });
  const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding; return t;
})();

// Weicher runder Punkt für Staub, Funken und Blut.
KIT.dot = (() => {
  const c = paint(64, (u, v) => { const r = Math.hypot(u - 0.5, v - 0.5) * 2; return Math.pow(clamp(1 - r, 0, 1), 2); });
  return new THREE.CanvasTexture(c);
})();

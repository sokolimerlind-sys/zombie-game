// Infizierte, Ausrüstung und der Stoffbär. Nachbau von Infizierte.luau mit Skinned Meshes:
// jede Figur besteht aus wenigen Meshes, deren Knochen pro Bild gesetzt werden.
const BONES = ["Rumpf", "Kopf", "Kiefer", "Arm-1", "Hand-1", "Bein-1", "Fuss-1", "Arm1", "Hand1", "Bein1", "Fuss1"];
const I = {};
const _variants = {};

I.materials = (() => {
  const sk = KIT.maps.skin, fa = KIT.maps.fabric, me = KIT.maps.metal;
  return {
    Skin: new THREE.MeshStandardMaterial({ vertexColors: true, map: sk.color, bumpMap: sk.data, bumpScale: 0.05, roughness: 0.48, metalness: 0, envMapIntensity: 0.9 }),
    Fabric: new THREE.MeshStandardMaterial({ vertexColors: true, map: fa.color, bumpMap: fa.data, bumpScale: 0.04, roughness: 0.95, envMapIntensity: 0.4 }),
    Metal: new THREE.MeshStandardMaterial({ vertexColors: true, map: me.color, roughnessMap: me.data, roughness: 0.6, metalness: 0.5, envMapIntensity: 0.8 }),
    Glow: new THREE.MeshBasicMaterial({ vertexColors: true }),
  };
})();
for (const k in I.materials) I.materials[k].skinning = true;

function variant(id, kind) {
  const v = id % 4, key = kind * 10 + v;
  if (_variants[key]) return _variants[key];
  const boss = kind === 3, fast = kind === 2;
  const k = boss ? 1.32 : 1;
  const col = KIT.col;
  // Fahle, kranke Haut statt der hellen Roblox-Töne
  const skin = boss ? "4A4440" : fast ? "6E5A4C" : ["5C6352", "525E58", "68665A", "5E5A4E"][v];
  const cloth = boss ? "221E20" : fast ? "4A2420" : ["39413D", "2A3A3C", "4A4944", "2C3E46"][v];
  const eyes = boss ? "FF2A10" : fast ? "FF7A24" : "FFE2A0";
  const black = "070506", rust = "3E1A16", bone = "9C8C70", blood = "3A0606";
  const items = { Skin: [], Fabric: [], Metal: [], Glow: [] };
  const width = boss ? 2.26 : fast ? 1.31 : 1.53;
  function bit(b, x, y, z, w, h, d, c, lit, angle, angleX, mat) {
    const cf = M(C(x * k, y * k, z * k), A(angleX || 0, 0, angle || 0));
    const block = mat === "Metal" || mat === "CorrodedMetal" || (b === "Rumpf" && d < 0.1);
    const bucket = lit ? "Glow" : mat === "Fabric" ? "Fabric" : mat === "Metal" || mat === "CorrodedMetal" || mat === "Rubber" ? "Metal" : "Skin";
    items[bucket].push({ shape: block ? "Block" : "Egg", m: M(cf, new THREE.Matrix4().makeScale(w * k, h * k, d * k)), color: col(c), glow: lit ? 6 : 1, bone: BONES.indexOf(b), uvx: 2, uvy: 2 });
  }
  const rag = (b, x, y, z, w, h, d, c, ang) => bit(b, x, y, z, w, h, d, c, false, ang, 0, "Fabric");
  rag("Rumpf", 0, 0.25, 0, width, 1.78, 1.07, cloth);
  rag("Rumpf", 0, -0.61, 0.045, width * 0.83, 1.08, 0.94, "1C2122");
  bit("Rumpf", 0, 1.01, 0, 0.57, 1.03, 0.58, skin);
  for (const s of [-1, 1]) {
    rag("Rumpf", s * 0.484, 0.631, 0.014, 0.99, 0.67, 0.91, cloth, -s * 0.251);
    rag("Rumpf", s * 0.317, 0.327, 0.282, 0.674, 1.52, 0.694, cloth, -s * 0.18);
    rag("Rumpf", s * 0.26, 0.59, -0.429, 0.19, 0.82, 0.16, "6E6B60", s * -0.53);
    rag("Rumpf", s * width * 0.275, -0.52, 0, 0.56, 1.28 + v * 0.061, 0.89, cloth, s * 0.09);
    rag("Rumpf", s * 0.21, -0.51, -0.381, 0.52, 0.83 + v * 0.095, 0.17, cloth, s * -0.07);
  }
  bit("Rumpf", -0.37, 0.4, -0.494, 0.42, 0.3, 0.06, bone, false, -0.17);
  bit("Rumpf", -0.37, 0.41, -0.54, 0.31, 0.05, 0.045, rust, false, -0.17);
  for (let j = 0; j <= 3; j++) rag("Rumpf", 0.1 + 0.081 * j, 0.43 - j * 0.145, -0.515 + j * 0.023, 0.165, 0.42, 0.058, j % 2 === 0 ? blood : "1A0F10", 0.31);
  // Blut auf Brust und Kinn
  bit("Rumpf", -0.15, 0.75, -0.52, 0.55, 0.7, 0.09, blood, false, 0.2);
  bit("Rumpf", 0.25, 0.1, -0.53, 0.35, 0.9, 0.08, "2A0404", false, -0.1);
  // Tiefe, asymmetrische Augenhöhlen und separater Kiefer
  bit("Kopf", 0, 0.18, 0, 1.14, 1.28, 1.16, skin);
  bit("Kopf", 0, 0.38, 0.06, 1.13, 0.97, 1.16, skin);
  bit("Kopf", 0, -0.28, 0.13, 0.91, 0.74, 0.87, "3C4036");
  bit("Kopf", 0, -0.301, -0.47, 0.72, 0.68, 0.31, black, false, -0.08);
  bit("Kiefer", 0, -0.125, -0.09, 0.77, 0.32, 0.82, "4A473C", false, -0.086);
  bit("Kiefer", 0, -0.2, -0.38, 0.6, 0.16, 0.3, blood, false, -0.08);
  for (let j = 1; j <= 5; j++) {
    if ((id + j) % 4 !== 1) bit("Kopf", j * 0.14 - 0.42, -0.128, -0.616, 0.109, 0.13 + (j % 3) * 0.039, 0.08, bone, false, 0.07 * j - 0.21);
    if ((id + j) % 3 !== 0) bit("Kiefer", j * 0.14 - 0.42, -0.012, -0.453, 0.098, 0.126, 0.089, bone, false, -0.045 * j);
  }
  for (const s of [-1, 1]) {
    bit("Kopf", s * 0.311, -0.214, -0.256, 0.247, 0.628, 0.491, "4A4A40", false, -s * 0.38);
    bit("Kopf", s * 0.261, 0.148, -0.48, 0.56, 0.446, 0.223, "1E1A19", false, s * 0.2);
    bit("Kopf", s * 0.263, 0.135, -0.539, 0.452, 0.287, 0.17, black, false, s * 0.19);
    const tiny = s === 1 && v === 1;
    bit("Kopf", s * 0.256, 0.13, -0.625, tiny ? 0.044 : 0.08, tiny ? 0.05 : 0.07, 0.055, eyes, true, s * 0.16);
    bit("Kopf", s * 0.284, 0.316, -0.493, 0.535, 0.146, 0.245, "3A3B30", false, s * 0.245);
    bit("Kopf", s * 0.401, -0.122, -0.391, 0.26, 0.4, 0.32, skin, false, -s * 0.33);
    bit("Kopf", s * 0.416, -0.146, -0.526, 0.054, 0.23, 0.041, blood, false, -s * 0.17);
    bit("Kopf", s * 0.563, 0.013, -0.009, 0.136, 0.3, 0.21, "403828");
  }
  bit("Kopf", 0, 0.015, -0.575, 0.163, 0.244, 0.152, "1E201A", false, 0.12);
  bit("Kopf", -0.23, 0.48, -0.508, 0.066, 0.36, 0.055, blood, false, 0.51);
  if (boss) {
    bit("Kopf", 0, 0.643, 0.04, 1.56, 0.35, 1.36, "1A1C1E", false, -0.04, 0, "CorrodedMetal");
    bit("Kopf", 0, 0.463, -0.68, 1.61, 0.14, 0.35, "2A2F31", false, -0.04, 0, "Metal");
    for (let j = -2; j <= 2; j++) bit("Kopf", j * 0.206, -0.29, -0.74, 0.083, 0.69, 0.083, "2A2D2B", false, -0.07, 0, "Metal");
  } else if (v === 0 || fast) {
    rag("Kopf", 0, 0.506, 0.031, 1.15, 0.42, 1.21, "6A6452", -0.098);
    rag("Kopf", 0.29, 0.529, -0.458, 0.29, 0.19, 0.121, blood, -0.091);
  } else if (v === 2) {
    rag("Kopf", 0, 0.666, 0.06, 1.16, 0.54, 1.23, "23302F", -0.103);
    rag("Kopf", -0.496, 0.368, 0.06, 0.2, 0.77, 0.84, "243030", -0.192);
  } else {
    bit("Kopf", 0, 0.618, 0.13, 1.16, 0.614, 1.139, "171513", false, -0.099);
    bit("Kopf", -0.415, 0.451, -0.262, 0.232, 0.493, 0.33, "1C1A18", false, 0.18);
    bit("Kopf", 0.483, 0.29, 0.219, 0.2, 0.84, 0.64, "171513", false, -0.1);
  }
  for (const s of [-1, 1]) {
    const arm = "Arm" + s, fore = "Hand" + s;
    rag(arm, 0, -0.45, 0, 0.512, 1.52, 0.62, cloth);
    rag(arm, 0, -0.938, 0, 0.448, 0.345, 0.479, "262823", s * 0.071);
    bit(fore, 0, -0.5, 0, 0.398, 1.39, 0.462, skin);
    bit(fore, 0, -1.06, -0.068, 0.423, 0.594, 0.412, skin);
    bit(fore, -s * 0.208, -1.178, -0.214, 0.123, 0.36, 0.158, skin, false, -s * 0.59, 0.37);
    for (let j = -1; j <= 1; j++) bit(fore, j * 0.135, -1.392, -0.139, 0.101, 0.55, 0.147, "3E3A30", false, 0.093 * j, 0.23);
    rag(fore, 0, -0.31, 0, 0.422, 0.208, 0.469, s === 1 ? bone : rust, 0.125 * s);
    bit(fore, 0, -0.75, -0.2, 0.3, 0.5, 0.1, blood, false, 0.1 * s);
    const leg = "Bein" + s, foot = "Fuss" + s;
    rag(leg, 0, -0.48, 0, 0.692, 1.467, 0.773, "1A262C");
    rag(foot, 0, -0.385, 0, 0.54, 1.294, 0.631, "1C282D");
    bit(foot, 0, -0.878, -0.14, 0.63, 0.469, 1.149, "0E1114", false, 0, 0, "Rubber");
    if (boss) {
      bit("Rumpf", s * 1.14, 0.91, 0, 0.96, 0.8, 1.4, "3E3229", false, -s * 0.27, 0.1, "CorrodedMetal");
      bit("Rumpf", s * 0.46, 0.05, -0.578, 0.92, 0.17, 0.154, "1A1F1E", false, s * 0.4, 0, "Metal");
      bit("Rumpf", s * 1.17, 1.29, 0, 0.57, 0.122, 1.1, "6A3A1A", false, -s * 0.23, 0, "Metal");
    }
  }
  const geos = {};
  for (const b in items) if (items[b].length) geos[b] = KIT.merge(items[b], { skin: true });
  return (_variants[key] = { geos, k, width });
}

I.new = function (scene, id, kind, p) {
  const vt = variant(id, kind);
  const v = id % 4, boss = kind === 3, fast = kind === 2, k = vt.k, width = vt.width;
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
  const a = { id, kind, root, bones, meshes, k, pos: p.clone(), goal: p.clone(), rot: 0, yaw: 0, phase: id * 0.768, stage: 0, blend: 0, timer: 0, health: 1 };
  a.setPose = function (pose) {
    BONES.forEach((n, i) => { if (pose[n]) { bones[i].matrix.copy(pose[n]); bones[i].matrixWorldNeedsUpdate = true; } });
  };
  a.animate = function (dt, here, time) {
    this.pos.lerp(this.goal, 1 - Math.exp(-dt * 21));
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
    const pose = { Rumpf: torso, Kopf: head };
    const gape = 0.057 * Math.sin(t * 0.82) + lunge * 0.13 + slam * 0.104 + (this.scream || 0) * 0.25;
    pose.Kiefer = M(head, C(0, -k * (0.398 + gape), -0.19 * k), A(-0.134 - gape * 1.14, 0, 0.041));
    const gait = fast ? 0.62 : boss ? 0.398 : 0.442;
    const contact = stage > 0 && stage <= 100 ? 1 : 0;
    for (const s of [-1, 1]) {
      const r = swing * s;
      const limp = v === 1 && s === 1 ? 0.58 : 1;
      const flail = Math.sin(t * 0.65 + s);
      let reach = fast ? 1.03 - 0.6 * r : s === 1 && v % 2 === 0 ? 0.53 - 0.23 * r : 1.18 - 0.27 * r;
      reach = reach + 0.097 * flail + lunge * 0.8;
      if (contact === 1) reach = s === 1 ? 1.14 + slam * 1.1 : 1.46 - 0.18 * flail;
      else reach += (1.63 - 0.48 * Math.sin(u * Math.PI) + 0.22 * s - reach) * vault;
      const arm = M(torso, C((width * 0.5 + 0.116) * s * k, (0.615 + 0.086 * flail) * k, 0), A(reach, 0.096 * flail, 0.126 * s + 0.17 * s * vault));
      pose["Arm" + s] = arm;
      pose["Hand" + s] = M(arm, C(0, -1.04 * k, 0), A(0.224 + 0.18 * Math.cos(t + s) + lunge * 0.24 + slam * 0.49 + 0.22 * vault, 0, s * (0.16 + 0.1 * flail)));
      const raise = Math.max(0, Math.sin(Math.PI * u + s * 0.4)) * vault;
      const thigh = M(body, C(0.356 * s * k, -0.814 * k, 0), A(gait * r * limp + 0.103 + raise * 1.64, 0.15 * s * vault, 0.057 * s + 0.29 * s * vault));
      pose["Bein" + s] = thigh;
      pose["Fuss" + s] = M(thigh, C(0, -0.99 * k, 0), A(-0.087 - Math.max(0, Math.cos(t) * s) * (fast ? 0.83 : 0.42) * (1 - vault) - raise * 1.16, 0, 0.017 * s));
    }
    this.bones_ = pose;
    this.setPose(pose);
  };
  // Tod: Die letzte Pose kippt in Schussrichtung um einen Punkt am Boden, die Glieder erschlaffen.
  a.collapse = function (dir) {
    if (!this.bones_) this.animate(0.016, this.pos);
    this.dead = { t: 0, start: {}, dir: new THREE.Vector3(dir.x, 0, dir.z).normalize(), spin: (Math.sin(id * 3.1) * 0.6), limp: {} };
    if (this.dead.dir.lengthSq() < 0.01) this.dead.dir.set(0, 0, 1);
    for (const n of BONES) { this.dead.start[n] = this.bones_[n].clone(); this.dead.limp[n] = [Math.sin(id * 1.7 + n.length) * 0.9, Math.cos(id * 2.3 + n.length * 1.3) * 0.7]; }
    for (const m of this.meshes) if (m.material === I.materials.Glow) m.visible = false;
  };
  a.fall = function (dt) {
    const d = this.dead;
    d.t += dt;
    const g = clamp(d.t / 0.62, 0, 1);
    const ang = (Math.PI / 2 - 0.08) * g * g + Math.sin(clamp((d.t - 0.62) / 0.3, 0, 1) * Math.PI) * 0.06;
    const axis = new THREE.Vector3(d.dir.z, 0, -d.dir.x);
    const pivot = new THREE.Vector3(this.pos.x, 0.0, this.pos.z);
    const tilt = new THREE.Matrix4().makeRotationAxis(axis, ang);
    const spin = new THREE.Matrix4().makeRotationY(d.spin * g);
    const sink = Math.max(0, d.t - 3.2) * 0.9;
    const W = M(C(pivot.x, -sink + 0.55 * g * (1 - k * 0.2), pivot.z), spin, tilt, C(-pivot.x, 0, -pivot.z));
    const pose = {};
    for (const n of BONES) {
      let m = M(W, d.start[n]);
      if (n !== "Rumpf") {
        const l = d.limp[n], e = Math.min(1, d.t / 0.5);
        m = M(m, A(l[0] * e, 0, l[1] * e));
      }
      pose[n] = m;
    }
    this.setPose(pose);
    return d.t > 4.4;
  };
  a.dispose = function () { scene.remove(root); };
  return a;
};

// --- Ausrüstung für die Ego-Perspektive und die Kiste ---------------------
I.device = function (gun, h, level, trim, rank, display) {
  const pistol = gun === 1, short = gun === 4, long = gun === 3 || gun === 6;
  const ink = "0B0E11", graphite = "23292E";
  const shade = ["2E3338", "3C4846", "4A2E24", "2B3740", "463D30", "363931", "321A1E"][gun - 1];
  const length = pistol ? 1.27 : short ? 1.87 : long ? 3.04 : 2.56;
  const w = pistol ? 0.31 : short ? 0.44 : 0.52;
  const b = new KIT.Batch("Waffe");
  const g = { batch: b };
  function part(x, y, z, dx, dy, dz, c, glow, pitch, roll, material) {
    const p = { name: "Teil", cf: M(C(x, y, z), A(pitch || 0, 0, roll || 0)), size: new THREE.Vector3(dx, dy, dz), color: KIT.col(c), material: glow ? "Neon" : material || "Metal", shape: "Block", transparency: 0 };
    if (glow) p.glow = 3;
    g.batch.parts.push(p);
  }
  part(0, 0, -length * 0.45, w, 0.32, length, shade);
  part(0, 0.176, -length * 0.46, w * 0.88, 0.06, length * 0.96, graphite);
  part(0, -0.181, -length * 0.37, w * 0.91, 0.165, length * 0.77, ink);
  part(0, -0.446, -0.14, w * 0.87, 0.77, 0.43, "15181C", false, -0.17, 0, "Rubber");
  part(0, -0.86, -0.076, w, 0.062, 0.41, graphite);
  part(0, 0.015, 0.066, w * 0.86, 0.235, 0.034, ink);
  for (const s of [-1, 1]) {
    for (let i = 1; i <= 5; i++) part(s * w * 0.504, 0.024, -0.045 * i, 0.02, 0.22, 0.022, ink, false, 0.21);
    part(s * w * 0.35, 0.239, -0.03, 0.062, 0.081, 0.11, ink);
    part(s * w * 0.35, 0.245, 0.031, 0.034, 0.027, 0.014, h, true);
    part(s * w * 0.51, -0.034, -length * 0.435, 0.018, 0.036, 0.16, h, true);
  }
  if (!pistol) {
    part(0, -0.032, -length + 0.012, w * 0.83, 0.445, 0.34, ink);
    part(0, -0.03, -length - 0.25, w * 0.43, 0.21, 0.39, graphite);
    part(0, -0.12, 0.41, w * 0.87, 0.307, 0.69, ink);
    part(0, -0.195, 0.73, w, 0.58, 0.164, shade);
    part(0, -0.496, -0.755, w * 0.68, short ? 0.54 : 0.84, 0.428, graphite, false, 0.13);
    for (let j = 1; j <= 6; j++) part(0, 0.202, -0.545 - j * 0.115, w * 0.9, 0.078, 0.078, ink);
    for (let j = 1; j <= 6; j++) part(0, -0.123, -length + 0.22 + 0.102 * j, w * 1.1, 0.327, 0.072, gun === 3 ? "2A1C18" : ink);
    if (gun === 6 || gun === 5 || gun === 2) {
      part(0, 0.261, -0.34, 0.354, 0.17, 0.55, graphite);
      for (const s of [-1, 1]) part(s * 0.204, 0.482, -0.36, 0.063, 0.428, 0.24, ink);
      part(0, 0.692, -0.36, 0.47, 0.063, 0.24, graphite);
      part(0, 0.495, -0.35, 0.032, 0.032, 0.026, h, true);
    } else if (gun === 7) for (const s of [-1, 1]) part(s * 0.269, 0.063, -1.34, 0.03, 0.107, 1.3, h, true);
  }
  for (let i = 1; i <= Math.min(5, level); i++) part(-w * 0.505, 0.05, -0.35 - i * 0.045, 0.026, 0.097, 0.022, h, true);
  if (rank && rank > 0) for (let i = 1; i <= rank; i++) part(0, 0.213, -0.19 - 0.069 * i, w * 0.72, 0.025, 0.033, trim, true);
  if (!display) {
    const glove = (x, y, z, s) => {
      part(x, y, z, 0.475, 0.443, 0.49, "111417", false, 0.13, s * 0.08, "Fabric");
      for (let i = 0; i <= 2; i++) part(x - 0.205 * s, y + 0.11 - i * 0.102, z - 0.183, 0.19, 0.085, 0.29, "25282B", false, 0.1);
      part(x + s * 0.11, y - 0.164, z + 0.52, 0.51, 0.49, 0.79, "1E2826", false, 0.26, s * 0.2, "Fabric");
      part(x + s * 0.12, y - 0.117, z + 0.382, 0.529, 0.495, 0.118, trim || "101315", false, 0.26);
    };
    glove(0.03, -0.437, -0.067, 1);
    if (!pistol) glove(-0.093, -0.375, -length * 0.67, -1);
  }
  const obj = b.build({ shadows: false });
  obj.matrixAutoUpdate = true;
  obj.traverse((o) => { if (o.isMesh) { o.castShadow = false; o.receiveShadow = false; } });
  obj.userData.muzzle = new THREE.Vector3(0, 0, -length - 0.45);
  obj.userData.pistol = pistol;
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

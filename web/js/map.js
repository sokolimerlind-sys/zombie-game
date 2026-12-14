// Klinik 13: Nachbau von map.luau. Liefert Meshes, Kollision, Lichtquellen und Interaktionspunkte.
function buildClinic(scene) {
  const rng = KIT.rng;
  const col = KIT.col;
  const rad = (a) => (a || 0) * Math.PI / 180;
  const at = (x, y, z, a) => M(C(x, y, z), A(0, rad(a), 0));

  const W = { solids: [], lights: [], windows: [], gates: [], machines: [], boxes: [], rain: [], flicker: [], sparks: [], ceiling: null, alarms: [] };
  const statics = new KIT.Batch("Klinik");
  const city = new KIT.Batch("Stadt");
  const batches = [statics];
  const group = (parent, name, batch) => ({ name, batch: batch || (parent && parent.batch) || statics });

  function box(p, name, cf, x, y, z, h, m, solid, shape) {
    const part = { name, cf, size: new THREE.Vector3(x, y, z), color: col(h), material: m || "SmoothPlastic", shape: shape || "Block", transparency: 0 };
    p.batch.parts.push(part);
    if (solid) {
      const e = cf.elements, hx = x / 2, hy = y / 2, hz = z / 2;
      const ex = Math.abs(e[0]) * hx + Math.abs(e[4]) * hy + Math.abs(e[8]) * hz;
      const ey = Math.abs(e[1]) * hx + Math.abs(e[5]) * hy + Math.abs(e[9]) * hz;
      const ez = Math.abs(e[2]) * hx + Math.abs(e[6]) * hy + Math.abs(e[10]) * hz;
      const c = pos(cf);
      const s = { part, name, min: new THREE.Vector3(c.x - ex, c.y - ey, c.z - ez), max: new THREE.Vector3(c.x + ex, c.y + ey, c.z + ez), block: c.y > 0 && c.y - y / 2 < 5.7, gate: null };
      part.solid = s;
      W.solids.push(s);
    }
    return part;
  }
  const rod = (p, n, cf, r, h, c, m) => box(p, n, M(cf, A(0, 0, Math.PI / 2)), h, r * 2, r * 2, c, m, false, "Cylinder");
  // Lichter werden als virtuelle Quellen gesammelt; der Renderer nutzt nur die nächsten.
  function lamp(part, h, b, r, spot) {
    const p = pos(part.cf);
    if (spot) p.y -= 0.6;
    const l = { pos: p, color: col(h), base: b, power: b, range: r, spot: !!spot, part };
    W.lights.push(l);
    return l;
  }
  const white = "D5E4E4", ink = "192330", steel = "667A87", teal = "6BB4A4", pale = "A5D1CF", red = "FF331E", yellow = "FFC161", black = "0D131C";
  function sign(p, cf, width, height, str, c, bg) {
    const b = box(p, "Schild", cf, width, height, 0.16, bg || ink, "Metal");
    p.batch.signs.push({ cf, w: width, h: height, d: 0.16, text: str, color: c || white, bg: bg || ink });
    return b;
  }
  function cross(p, cf, s, c) { box(p, "Plus", cf, s, s * 0.33, 0.09, c, "Neon").glow = 1.1; box(p, "Plus", cf, s * 0.33, s, 0.1, c, "Neon").glow = 1.1; }
  function pulse(p, cf, h, k) {
    const pts = [[-2, 0], [-1, 0], [-0.7, 0.35], [-0.45, -0.5], [0, 1], [0.36, -0.76], [0.68, 0], [2, 0]];
    for (let i = 1; i < pts.length; i++) {
      const a = pts[i - 1], b = pts[i], x = (b[0] - a[0]) * k, y = (b[1] - a[1]) * k;
      box(p, "EKG", M(cf, C((a[0] + b[0]) * k * 0.5, (a[1] + b[1]) * k * 0.5, 0), A(0, 0, Math.atan2(y, x))), Math.hypot(x, y) + 0.03, 0.095 * k, 0.06, h, "Neon");
    }
  }
  function wall(p, cf, len, h) {
    box(p, "Beton", M(cf, C(0, 8.5, 0)), len, 17, 1, "5E6766", "Concrete", true);
    for (const s of [-1, 1]) {
      box(p, "Sockel", M(cf, C(0, 2.4, 0.51 * s)), len, 4.8, 0.08, "1E2F33", "Metal");
      box(p, "Fussleiste", M(cf, C(0, 0.35, 0.58 * s)), len, 0.7, 0.14, ink, "Metal");
      box(p, "Handlauf", M(cf, C(0, 3.2, 0.69 * s)), len, 0.35, 0.32, steel, "Metal");
      box(p, "Leitband", M(cf, C(0, 4.8, 0.57 * s)), len, 0.24, 0.14, h);
      box(p, "Kabelkanal", M(cf, C(0, 14.4, 0.84 * s)), len, 0.65, 0.6, ink, "Metal");
      for (let i = -Math.floor(len / 10); i <= Math.floor(len / 10); i++) box(p, "Fuge", M(cf, C(i * 4.8, 9.6, 0.51 * s)), 0.055, 9.3, 0.04, "4A5458", "Metal");
    }
  }
  function window_(p, cf) {
    for (const s of [-1, 1]) wall(p, M(cf, C(s * 21, 0, 0)), 18, "639598");
    box(p, "Brüstung", M(cf, C(0, 1.9, 0)), 24, 3.8, 1, ink, "Metal", true);
    box(p, "Sturz", M(cf, C(0, 15, 0)), 24, 4, 1, "52606A", "Concrete", true);
    const glass = box(p, "Nachtglas", M(cf, C(0, 8.4, 0)), 24, 9.2, 0.35, "39618A", "Glass", true);
    glass.transparency = 0.65;
    for (let i = -3; i <= 3; i++) box(p, "Rahmen", M(cf, C(i * 4, 8.4, 0.28)), 0.25, 9.2, 0.62, ink, "Metal");
    for (const j of [3.8, 10.8, 13]) box(p, "Rahmen", M(cf, C(0, j, 0.33)), 24, 0.27, 0.68, ink, "Metal");
    for (let i = 0; i < 40; i++) W.rain.push({ cf: M(cf, C(rng(-117, 117) * 0.1, rng(43, 125) * 0.1, -0.38), A(0, 0, -0.1)), len: rng(3, 14) / 10, speed: 8 + (i % 6) });
    const glow = box(p, "Fensterlicht", M(cf, C(0, 12.7, 0.58)), 23, 0.08, 0.08, "66BAFF", "Neon");
    glow.glow = 1.3;
    lamp(glow, "5CA8FF", 0.76, 17);
  }
  const vents = [];
  function outside(p, cf, id) {
    // Zwei Isolationseinstiege. Sims und Zargen bleiben nach einem Durchbruch fest.
    wall(p, cf, 26, "779BA4");
    for (const s of [-1, 1]) {
      wall(p, M(cf, C(s * 25.5, 0, 0)), 9, "779BA4");
      const f = M(cf, C(s * 17, 0, 0));
      const tag = String(id) + (s < 0 ? "A" : "B");
      box(p, "Sturz", M(f, C(0, 13, 0)), 8, 8, 1, "586664", "Concrete", true);
      box(p, "Brüstung", M(f, C(0, 1.05, 0)), 8, 2.1, 1.22, "263238", "Concrete", true);
      box(p, "Sims", M(f, C(0, 2.14, 0)), 8.65, 0.18, 1.85, "7E847E", "Metal", true);
      box(p, "Schacht", M(f, C(0, 4.7, -8)), 9, 10, 0.5, "0B1217", "Metal", true);
      box(p, "Boden", M(f, C(0, -0.2, -4)), 8, 0.4, 8, ink, "DiamondPlate", true);
      box(p, "Decke", M(f, C(0, 9.3, -4)), 8, 0.6, 8, ink, "Metal");
      for (const j of [-1, 1]) {
        box(p, "Schachtwand", M(f, C(4.21 * j, 4.5, -4)), 0.45, 9, 8, "1F272C", "Concrete", true);
        box(p, "Zarge", M(f, C(3.82 * j, 5.55, 0.18)), 0.41, 7.05, 1.4, ink, "DiamondPlate", true);
        box(p, "Sperrlicht", M(f, C(3.8 * j, 5.7, 0.91)), 0.082, 6.1, 0.07, red, "Neon");
        for (let k = 1; k <= 3; k++) box(p, "Rohr", M(f, C(j * (1.9 + k * 0.41), 4.4, -7.2)), 0.34, 9, 0.34, steel, "Metal");
      }
      const back = box(p, "Nachtlicht", M(f, C(0, 7.8, -6.9)), 4, 0.12, 0.19, "86D6FB", "Neon");
      lamp(back, "66C3FF", 2.4, 10);
      const glow = box(p, "Alarm", M(f, C(0, 9.15, 0.62)), 8, 0.15, 0.23, red, "Neon");
      W.alarms.push(lamp(glow, red, 1.35, 12));
      sign(p, M(f, C(0, 10.45, 0.68)), 8, 1.6, "ISOLATION   /   " + tag, "FFD4BC");
      for (let n = -5; n <= 5; n++) box(p, "Warnband", M(f, C(n * 0.65, 1.67, 0.66), A(0, 0, 0.54)), 0.31, 0.59, 0.056, "B5702B", "Metal");
      // Einstieg mit vier Brettern; jedes Brett ist ein eigenes Objekt.
      const vcf = M(f, C(0, 1, 0.95));
      const win = { tag, room: id, cf: vcf, pos: pos(vcf), dir: new THREE.Vector3(0, 0, 1).transformDirection(vcf), planks: [], amount: 2, busy: null, touch: 0, freeAt: 0 };
      for (let n = 1; n <= 4; n++) {
        const r = M(f, C(0, 2.55 + n * 1.05, 1.03 + n * 0.045), A(0, 0, [0.074, -0.134, 0.05, -0.083][n - 1] * s));
        const b = new KIT.Batch("Brett" + n, r);
        const g = { batch: b };
        box(g, "Brett" + n, r, 8.48, 0.77, 0.24, ["5E3C26", "7A5638", "4E3423", "735034"][n - 1], "Wood");
        for (const j of [-1, 1]) {
          for (const h of [-0.19, 0.19]) box(g, "Nagel", M(r, C(3.79 * j, h, 0.138)), 0.085, 0.085, 0.043, steel, "Metal");
          box(g, "Kerbe", M(r, C(2.72 * j, 0.19 * j, 0.126), A(0, 0, 0.04 * j)), 2.52, 0.04, 0.027, "2A190F", "Wood");
        }
        batches.push(b);
        win.planks.push({ batch: b, cf: r });
      }
      W.windows.push(win);
    }
  }
  function screen(p, cf) {
    box(p, "Monitor", cf, 3.2, 2, 0.34, black, "Metal");
    box(p, "Display", M(cf, C(0, 0, 0.18)), 2.96, 1.74, 0.06, "06161C");
    pulse(p, M(cf, C(0, 0.12, 0.23)), teal, 0.6);
    for (let i = 0; i <= 3; i++) box(p, "Status", M(cf, C(i * 0.54 - 0.85, -0.63, 0.24)), 0.4, 0.08, 0.03, i === 3 ? yellow : teal, "Neon");
  }
  function bed(p, f) {
    box(p, "Gestell", M(f, C(0, 1.22, 0)), 4.6, 2.44, 8.2, steel, "Metal", true);
    box(p, "Matratze", M(f, C(0, 2.7, 0)), 4.55, 0.65, 8.2, "A9B2AC", "Fabric");
    box(p, "Kissen", M(f, C(0, 3.23, -2.84), A(0.1, 0, 0)), 3.7, 0.5, 1.7, "8E9C98", "Fabric");
    box(p, "Decke", M(f, C(0, 3.13, 1.5)), 4.61, 0.3, 5.1, "28545E", "Fabric");
    // Blutflecken auf dem Laken
    box(p, "Fleck", M(f, C(0.6, 3.29, 0.4), A(0, 0.5, 0)), 1.6, 0.02, 1.1, "3A0A0A", "Fabric").transparency = 0.25;
    for (const s of [-1, 1]) {
      for (const j of [-1, 1]) {
        box(p, "Rolle", M(f, C(s * 2.35, 0.49, j * 3)), 0.45, 1, 1, ink, "Rubber", false, "Cylinder");
        box(p, "Stange", M(f, C(s * 2.37, 2.5, j * 2.1)), 0.12, 2.3, 0.14, white, "Metal");
      }
      box(p, "Reling", M(f, C(s * 2.36, 3.6, 0)), 0.15, 0.18, 4.4, steel, "Metal");
    }
    rod(p, "Infusion", M(f, C(-2.66, 3.75, -3)), 0.08, 7.5, steel, "Metal");
    box(p, "Haken", M(f, C(-2.66, 7.45, -3)), 1.6, 0.1, 0.13, steel, "Metal");
    box(p, "Beutel", M(f, C(-2.1, 6.6, -3)), 0.68, 1.3, 0.33, "5A1414", "Glass").transparency = 0.35;
    screen(p, M(f, C(0, 5.9, -4.2)));
  }
  function seats(p, f) {
    box(p, "Bank", M(f, C(0, 1, 0)), 12, 2, 3.6, ink, "Metal", true);
    for (let i = -1; i <= 1; i++) {
      box(p, "Sitz", M(f, C(3.96 * i, 2, 0)), 3.7, 0.56, 3.7, "2E4F60", "Fabric");
      box(p, "Lehne", M(f, C(3.96 * i, 3.42, -1.7), A(-0.12, 0, 0)), 3.7, 3.6, 0.55, "2A4A58", "Fabric");
    }
    for (const s of [-1, 1]) box(p, "Armlehne", M(f, C(5.83 * s, 2.75, 0)), 0.24, 0.23, 3.7, steel, "Metal");
  }
  function desk(p, f) {
    box(p, "Empfang", M(f, C(0, 1.85, 0)), 18, 3.7, 6, ink, "Metal", true);
    box(p, "Tresen", M(f, C(0, 3.82, 0)), 18.6, 0.35, 6.55, "B8C2C0", "Marble");
    for (let i = -8; i <= 8; i++) box(p, "Lamelle", M(f, C(i, 1.85, 3.05)), 0.75, 3.22, 0.13, "323F4A", "Wood");
    box(p, "Leiste", M(f, C(0, 3.54, 3.14)), 18, 0.14, 0.12, teal, "Neon");
    cross(p, M(f, C(-6.6, 1.95, 3.25)), 2.2, teal);
    sign(p, M(f, C(1.38, 1.88, 3.29)), 11.5, 2, "ANMELDUNG", white);
    for (const s of [-1, 1]) { box(p, "Fuss", M(f, C(5 * s, 4.7, 0)), 0.4, 1.5, 0.4, ink, "Metal"); screen(p, M(f, C(5 * s, 5.8, 0))); }
  }
  function cabinet(p, f) {
    box(p, "Schrank", M(f, C(0, 4, 0)), 7, 8, 2.6, "3F505B", "Metal", true);
    for (const s of [-1, 1]) {
      box(p, "Tür", M(f, C(1.68 * s, 4, 1.32)), 3.2, 7.6, 0.13, "66747A", "CorrodedMetal");
      box(p, "Griff", M(f, C(0.48 * s, 4, 1.54)), 0.18, 1.36, 0.3, ink, "Metal");
      for (let i = 1; i <= 4; i++) box(p, "Lüftung", M(f, C(1.7 * s, 6 + i * 0.28, 1.45)), 2, 0.09, 0.08, ink, "Metal");
    }
  }
  function circ(p, f, r, t, c, m, n) {
    for (let i = 0; i < n; i++) box(p, "Ring", M(f, A(0, 0, i * 2 * Math.PI / n), C(0, r, 0)), 2 * (r + t * 0.28) * Math.tan(Math.PI / n), t, t, c, m);
  }

  const root = group(null, "Klinik13");
  const ceilingBatch = new KIT.Batch("Deckenlicht"); batches.push(ceilingBatch);
  P.rooms.forEach((room, idx) => {
    const i = idx + 1;
    const p = root;
    const f = at(room.x, 0, room.z);
    const c = room.color;
    box(p, "Boden", M(f, C(0, -0.52, 0)), 60, 1, 60, ink, "Concrete", true);
    box(p, "Decke", M(f, C(0, 17.35, 0)), 60, 0.7, 60, "10161D", "Concrete", true);
    for (let a = -4; a <= 5; a++) for (let b = -4; b <= 5; b++) {
      const shade = ["2A3236", "323B3E", "283235", "2D3639"][rng(1, 4) - 1];
      box(p, "Fliese", M(f, C(a * 6 - 3, -0.05, b * 6 - 3)), 5.96, 0.1, 5.96, shade, "Marble");
    }
    for (let j = -2; j <= 2; j++) {
      box(p, "Träger", M(f, C(12 * j, 16.75, 0)), 0.55, 0.65, 60, steel, "Metal");
      box(p, "Profil", M(f, C(0, 16.56, 12 * j)), 60, 0.47, 0.47, steel, "Metal");
    }
    for (const s of [-1, 1]) for (const j of [-1, 1]) {
      const x = s * 25;
      box(p, "Rohr", M(f, C(x + j * 0.57, 15.46, 0), A(0, Math.PI / 2, 0)), 59, 0.74, 0.74, j === 1 ? "6E3426" : steel, j === 1 ? "CorrodedMetal" : "Metal", false, "Cylinder");
      box(p, "Spange", M(f, C(x, 15.25, 17 * j)), 2.7, 0.32, 0.5, ink, "Metal");
    }
    // Deckenleuchten: Mitte hell, Ecke rot flackernd, einige tot.
    for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) {
      const q = M(f, C(a * 18, 16, b * 18));
      box(p, "Lampe", q, 8, 0.6, 3, ink, "Metal");
      const flick = a === 1 && b === 1;
      const fb = flick ? new KIT.Batch("Flackerlicht" + i) : null;
      if (fb) batches.push(fb);
      for (let j = -1; j <= 1; j++) {
        const power = flick ? 0.62 : a === 0 && b === 0 ? 1.15 : (a + b + i) % 3 === 0 ? 0 : 0.54;
        const h = flick ? red : power === 0 ? "1E262A" : a === 0 && b === 0 ? "D8E6D2" : "8FA89A";
        const target = flick ? { batch: fb } : power === 0 ? p : { batch: ceilingBatch };
        const strip = box(target, flick ? "Flackerlicht" : "Lichtband", M(q, C(0, -0.36, j * 0.85)), 7.6, 0.15, 0.53, h, power === 0 ? "Metal" : "Neon");
        strip.glow = 2.2;
        if (j === 0 && power > 0) {
          const l = lamp(strip, h, power, 26, true);
          l.shadow = a === 0 && b === 0;
          l.ceiling = !flick;
          l.cone = !flick;
          if (flick) { l.flicker = true; W.flicker.push({ light: l, batch: fb, seed: i * 7.3 }); }
          // Gelegentliches Zucken auch bei normalen Röhren
          if (!flick && (a + b * 3 + i) % 4 === 1) l.stutter = i * 3.1 + a + b;
        }
      }
    }
    for (const s of [-1, 1]) for (const j of [-1, 1]) {
      const q = M(f, C(s * 21, 0, j * 20));
      box(p, "Pfeiler", M(q, C(0, 8.5, 0)), 2.8, 17, 2.8, "5F6B70", "Concrete", true);
      box(p, "Schutz", M(q, C(0, 2.1, 0)), 3, 4.2, 3, ink, "Metal");
      box(p, "Orientierung", M(q, C(0, 6, 0)), 2.91, 2.4, 2.91, c).color.multiplyScalar(0.55);
      box(p, "Lichtkante", M(q, C(0, 7.35, 0)), 3, 0.14, 3, c, "Neon").glow = 1.1;
      sign(p, M(q, at(0, 6, -1.47 * j, j > 0 ? 180 : 0)), 2.5, 2, "0" + i, "0B0F12", c);
    }
    for (let n = 1; n <= 38; n++) {
      const q = M(f, at(rng(-26, 26), 0.03, rng(-26, 26), rng(0, 180)));
      box(p, "Papier", q, 1.3, 0.03, 1.75, n % 4 === 0 ? "7C6B4E" : "8A8E88");
      if (n % 2 === 0) box(p, "Vermerk", M(q, C(0, 0.026, -0.49)), 0.9, 0.012, 0.14, "2F3E50");
    }
    for (let n = 1; n <= 14; n++) {
      const q = M(f, at(rng(-26, 26), 0.006, rng(-26, 26)));
      const o = rod(p, "Pfütze", q, rng(4, 22) / 10, 0.025, "0A1015", "Glass");
      o.transparency = 0.46;
    }
    // Blutspuren: Lachen, Schleifspuren und Handabdrücke
    for (let n = 1; n <= 7; n++) {
      const q = M(f, at(rng(-24, 24), 0.012 + n * 0.0004, rng(-24, 24), rng(0, 180)));
      const r = rng(8, 26) / 10;
      const o = rod(p, "Blutlache", q, r, 0.02, "2A0505", "Fabric"); o.transparency = 0.15;
      for (let k = 1; k <= 6; k++) { const s2 = rod(p, "Blutspur", M(q, C(0, 0.001 * k, r + k * 0.85), A(0, 0, 0)), 0.32 - k * 0.03, 0.02, "2A0505", "Fabric"); s2.transparency = 0.2 + k * 0.1; }
    }
    if (i === 1) {
      window_(p, at(-30, 0, 0, 90));
      outside(p, at(0, 0, 30, 180), i);
      desk(p, at(-3, 0, -10));
      seats(p, at(-16, 0, 7, 90));
      seats(p, at(17, 0, 9, -90));
      cabinet(p, at(26.9, 0, -16, -90));
      const q = C(-3, 11.38, -10);
      sign(p, q, 19, 3.35, "NOTAUFNAHME", teal);
      cross(p, M(q, C(-11.48, 0, 0)), 3, teal);
      for (const s of [-1, 1]) box(p, "Aufhängung", M(q, C(8 * s, 3, 0)), 0.11, 6, 0.11, steel, "Metal");
      for (let j = -1; j <= 1; j++) box(p, "Leitlinie", M(f, C(12.5, 0.04, 7 * j)), 22, 0.035, 0.23, c).color.multiplyScalar(0.45);
    } else if (i === 2) {
      window_(p, M(f, at(0, 0, 30, 180)));
      outside(p, M(f, at(30, 0, 0, -90)), i);
      for (const s of [-1, 1]) {
        bed(p, M(f, at(-12 * s, 0, -16)));
        bed(p, M(f, at(-10 * s, 0, 12, 180)));
        const q = M(f, at(17 * s, 0, -14, 90));
        box(p, "Schiene", M(q, C(0, 14, 0)), 14, 0.18, 0.18, steel, "Metal");
        for (let j = -4; j <= 4; j++) box(p, "Vorhang", M(q, C(j * 0.87, 8, (((j % 2) + 2) % 2) * 0.23)), 0.96, 10, 0.21, "2C6365", "Fabric");
        box(p, "Vorhangwand", M(q, C(0, 4, 0)), 8, 8, 0.35, "469596", "Fabric", true).transparency = 0.99;
      }
    } else if (i === 3) {
      window_(p, M(f, at(0, 0, -30)));
      outside(p, M(f, at(30, 0, 0, -90)), i);
      bed(p, M(f, at(0, 0, 0)));
      for (const s of [-1, 1]) {
        const q = M(f, at(4 * s, 0, 0));
        rod(p, "OP-Arm", M(q, C(0, 13.6, 0)), 0.17, 6.8, white, "Metal");
        rod(p, "OP-Leuchte", M(q, C(0, 10.43, 0)), 2.7, 0.64, "9AA3A2", "Metal");
        for (let j = 0; j <= 5; j++) { const a = j * Math.PI / 3; rod(p, "Linse", M(q, C(Math.sin(a) * 1.58, 10, Math.cos(a) * 1.58)), 0.64, 0.24, pale, "Neon").glow = 1.6; }
        cabinet(p, M(f, at(-26, 0, s * 14, 90)));
        screen(p, M(f, at(12 * s, 5, -12)));
        box(p, "EKG-Wagen", M(f, at(12 * s, 1.95, -12)), 3.7, 3.9, 3, steel, "Metal", true);
      }
      circ(p, M(f, C(0, 0.08, 0), A(Math.PI / 2, 0, 0)), 9, 0.12, c, "Neon", 48);
    } else {
      window_(p, M(f, at(-30, 0, 0, 90)));
      outside(p, M(f, at(0, 0, -30)), i);
      const q = M(f, at(-6, 0, -4));
      box(p, "Tomograph", M(q, C(0, 3.5, 0)), 15, 7, 6, "A8B0AE", "Metal", true);
      rod(p, "Öffnung", M(q, C(0, 5, 3.06), A(Math.PI / 2, 0, 0)), 4.6, 0.18, black, "Metal");
      for (let j = 0; j <= 6; j++) circ(p, M(q, C(0, 5, 3)), 4.3 + j * 0.47, 0.52, j === 1 ? c : "8D9593", j === 1 ? "Neon" : "Metal", 32);
      bed(p, M(f, at(-6, 0, 4)));
      cabinet(p, M(f, at(17, 0, 27, 180)));
      desk(p, M(f, at(16, 0, 0, -90)));
    }
  });
  // Korridore und Schleusen
  P.doors.forEach((door, idx) => {
    const i = idx + 1;
    const f = at(door.x, 0, door.z, door.yaw);
    const arch = root;
    for (const s of [-1, 1]) {
      wall(arch, M(f, C(18 * s, 0, 0)), 24, "76AEB4");
      box(arch, "Zarge", M(f, C(6 * s, 5.55, 0)), 1, 11.1, 2.3, ink, "Metal", true);
      box(arch, "Licht", M(f, C(5.58 * s, 5.6, 0)), 0.26, 10, 2.4, pale, "Neon").glow = 0.9;
      const q = M(f, at(0, 12.85, 1.1 * s, s === 1 ? 0 : 180));
      const dest = P.rooms[(s === 1 ? door.b : door.a) - 1];
      sign(arch, q, 14, 2.6, dest.name, dest.color);
      for (const a of [-1, 1]) box(arch, "Bodenmarkierung", M(f, C(4 * a, 0.048, s * 8)), 0.24, 0.04, 12, dest.color).color.multiplyScalar(0.4);
    }
    box(arch, "Sturz", M(f, C(0, 14, 0)), 12, 6, 1.85, "556570", "Concrete", true);
    const gb = new KIT.Batch("Schleuse" + i); batches.push(gb);
    const g = { batch: gb };
    const tor = box(g, "Tor", M(f, C(0, 5.5, 0)), 11, 11, 0.88, "1D2A33", "Metal", true);
    tor.solid.gate = i;
    for (const s of [-1, 1]) {
      for (const j of [-1, 1]) {
        const q = M(f, at(2.74 * j, 5.45, 0.49 * s, s > 0 ? 0 : 180));
        box(g, "Flügel", q, 5.28, 10.7, 0.12, "445660", "CorrodedMetal");
        box(g, "Sichtfeld", M(q, C(0, 1.56, 0.1)), 3.88, 2.2, 0.15, black, "Glass");
        box(g, "Sperrlicht", M(q, C(0, 4.68, 0.17)), 4.8, 0.22, 0.21, red, "Neon");
        for (let k = -2; k <= 2; k++) box(g, "Warnung", M(q, C(k * 0.9, -3.3, 0.12), A(0, 0, 0.4)), 0.45, 0.86, 0.04, "B88A3A");
      }
      sign(g, M(f, at(0, 4, 0.72 * s, s > 0 ? 0 : 180)), 7.5, 1.6, "ZUTRITT   /   " + door.price + " CR", yellow);
    }
    W.gates.push({ i, door, batch: gb, tor, pos: pos(M(f, C(0, 5.5, 0))), open: false });
  });
  // Automaten
  for (const m of P.machines) {
    const p = root;
    const f = at(m.x, 0, m.z, m.yaw);
    const c = m.color;
    const forge = m.id === "forge";
    const width = forge ? 10 : 5;
    const core = box(p, "Kern", M(f, C(0, 4, 0)), width, 8, 3.6, ink, "Metal", true);
    box(p, "Sockel", M(f, C(0, 0.45, 0)), width + 0.5, 0.9, 4, steel, "DiamondPlate");
    box(p, "Krone", M(f, C(0, 8.25, 0)), width + 0.45, 0.5, 4, steel, "Metal");
    for (const s of [-1, 1]) {
      box(p, "Rahmen", M(f, C(s * width * 0.46, 4, 1.89)), 0.32, 7.85, 0.3, c, "Neon").glow = 1.6;
      box(p, "Seite", M(f, C(s * (width * 0.5 + 0.03), 4, 0)), 0.1, 5.3, 2.5, c, "Metal").color.multiplyScalar(0.5);
    }
    sign(p, M(f, C(0, 7.22, 1.94)), width - 0.6, 1.38, m.name.toUpperCase(), c);
    sign(p, M(f, C(0, 1.47, 1.96)), width - 0.6, 1, forge ? "BEREIT" : m.price + " CR", white);
    const glow = box(p, "Quelle", M(f, C(0, 2.6, 2.15)), width * 0.77, 0.16, 0.66, c, "Neon");
    lamp(glow, c, 1.18, 12);
    if (forge) {
      circ(p, M(f, C(0, 4.62, 2.05)), 1.85, 0.33, c, "Neon", 24);
      circ(p, M(f, C(0, 4.62, 2.08)), 1.32, 0.16, pale, "Neon", 24);
      for (const s of [-1, 1]) {
        rod(p, "Spule", M(f, C(3.35 * s, 4.6, 2.16)), 0.52, 3.6, steel, "Metal");
        for (let j = -3; j <= 3; j++) rod(p, "Energie", M(f, C(3.35 * s, 4.6 + j * 0.46, 2.16)), 0.6, 0.16, c, "Neon");
      }
    } else if (m.gun) pulse(p, M(f, C(0, 4.6, 1.93)), c, 0.87);
    else cross(p, M(f, C(0, 4.6, 1.93)), 2.8, c);
    W.machines.push({ cfg: m, pos: pos(core.cf), front: pos(M(f, C(0, 4, 3))) });
  }
  // Stadt vor den Fenstern
  const cg = { batch: city };
  for (let i = 1; i <= 52; i++) {
    const a = i * Math.PI / 26;
    const f = at(30 + Math.sin(a) * rng(89, 134), 0, -30 + Math.cos(a) * rng(94, 147), 180 - a * 180 / Math.PI);
    const h = rng(14, 86);
    box(cg, "Hochhaus", M(f, C(0, h * 0.5 - 25, 0)), 17, h + 12, 17, "070D16", "Concrete");
    for (let j = 1; j <= 12; j++) { const w = box(cg, "Fenster", M(f, C(rng(-3, 3) * 2, rng(-16, h - 19), 8.56)), 1.25, 1.65, 0.08, j % 3 === 0 ? "BE8A5E" : "426B9A", "Neon"); w.glow = 0.55; }
  }
  // Verfall: hängende Kabel, Risse, Rost und Quarantänesperren
  const decay = root;
  function line(p, a, b, t, color, mat) {
    const m = new THREE.Matrix4().lookAt(a.clone().add(b).multiplyScalar(0.5), b, new THREE.Vector3(0, 1, 0));
    m.setPosition(a.clone().add(b).multiplyScalar(0.5));
    return box(p, "Leitung", m, t, t, a.distanceTo(b) + 0.02, color, mat);
  }
  P.rooms.forEach((room, idx) => {
    const n = idx + 1;
    const f = at(room.x, 0, room.z);
    for (let j = 1; j <= 5; j++) {
      const q = M(f, at(rng(-17, 17), 16.1, rng(-17, 17), rng(-60, 60)));
      const depth = rng(18, 46) / 10;
      let prev = null;
      for (let i = 0; i <= 10; i++) {
        const p = pos(M(q, C(i - 5, -depth * Math.sin(Math.PI * i / 10), 0.3 * Math.sin(i * 0.4))));
        if (prev) line(decay, prev, p, 0.108, black, "Metal");
        prev = p;
      }
      if (j === 1) {
        const endp = pos(M(q, C(4, -5.7, 0.1)));
        line(decay, prev, endp, 0.13, ink, "Metal");
        const sb = new KIT.Batch("Kontakt"); batches.push(sb);
        const spark = box({ batch: sb }, "Kontakt", C(endp.x, endp.y, endp.z), 0.17, 0.23, 0.17, "FFCC82", "Neon");
        const l = lamp(spark, "FFA75C", 1, 7);
        W.sparks.push({ batch: sb, light: l, pos: endp, i: n });
      }
    }
    for (let j = 1; j <= 14; j++) {
      let q = M(f, at(rng(-24, 24), 0.036, rng(-24, 24), rng(-180, 180)));
      for (let i = 1, e = rng(3, 7); i <= e; i++) {
        const nq = M(q, at(0, 0, rng(6, 14) * 0.1, rng(-45, 45)));
        line(decay, pos(q), pos(nq), 0.044, "0A0F10", "Slate");
        q = nq;
      }
    }
    for (const s of [-1, 1]) for (const j of [-1, 1]) {
      const q = M(f, at(21 * s, 0, 20 * j, j < 0 ? 0 : 180));
      for (let k = 1; k <= 6; k++) {
        const length = rng(7, 51) / 10;
        box(decay, "Oxid", M(q, C(rng(-12, 12) * 0.1, 16.3 - length * 0.5, 1.413)), rng(1, 5) * 0.11, length, 0.02, "1E2620", "Concrete").transparency = rng(34, 66) * 0.01;
      }
      const q2 = M(f, at(s * 17, 0, j * 15, rng(-40, 40)));
      for (let k = 1; k <= 7; k++) {
        const r = rod(decay, "Spur", M(q2, at((k % 2) * 0.69, 0.046, k * 1.03, rng(-20, 20))), 0.23, 0.025, "2E0A0C", "Concrete");
        r.transparency = 0.13 + 0.075 * k;
      }
    }
    const q = M(f, at(0, 0, 0, [180, -90, -90, 0][idx]), C(0, 0, -29));
    sign(decay, M(q, C(0, 9, 0.5)), 16, 2.4, "QUARANTÄNE   /   13", "FF7849", "250F12");
    for (const s of [-1, 1]) {
      const light = box(decay, "Notstrom", M(q, C(s * 7, 10.6, 0.6)), 1.8, 0.24, 0.34, red, "Neon");
      W.alarms.push(lamp(light, red, 1.1, 12));
      for (let j = 1; j <= 2; j++) {
        const stripe = M(q, C(0, 4.7 + j * 0.85, 0.6 + j * 0.11), A(0, 0, s * 0.19));
        box(decay, "Absperrband", stripe, 16, 0.47, 0.04, "8A6A28", "Fabric");
        for (let k = -6; k <= 6; k++) box(decay, "Warnmuster", M(stripe, C(k * 1.16, 0, 0.03), A(0, 0, -0.55)), 0.46, 0.46, 0.04, "171614");
      }
    }
    // Blutige Schrift an der Wand gegenüber dem Eingang
    W.writing = W.writing || [];
    W.writing.push(M(f, at(0, 0, 0, [0, 90, 90, 180][idx]), C(0, 0, -29.4)));
  });
  // Fundsache 13: eigenes Kistenmodell. Die Sockel bleiben bei einem Ortswechsel stehen.
  P.boxes.forEach((v, idx) => {
    const id = idx + 1;
    const f = at(v.x, 0, v.z, v.yaw);
    const pad = root;
    box(pad, "Wagen", M(f, C(0, 0.82, 0)), 6.6, 1.64, 3.55, "1F262C", "DiamondPlate", true);
    for (const s of [-1, 1]) for (const j of [-1, 1]) box(pad, "Rad", M(f, C(s * 3.23, 0.41, j * 1.36)), 0.33, 0.81, 0.81, black, "Metal", false, "Cylinder");
    const cb = new KIT.Batch("Truhe" + id); batches.push(cb);
    const chest = { batch: cb };
    const hinge = M(f, C(0, 3.54, -1.79));
    const lb = new KIT.Batch("Deckel" + id, hinge); batches.push(lb);
    const lid = { batch: lb };
    const core = box(chest, "Kern", M(f, C(0, 2.56, 0)), 6.42, 1.88, 3.48, "3A2219", "WoodPlanks");
    box(chest, "Fuge", M(f, C(0, 3.43, 0)), 6.48, 0.13, 3.56, "FFB23B", "Neon").glow = 1.8;
    box(lid, "Holz", M(f, C(0, 3.88, 0)), 6.5, 0.76, 3.57, "452A1E", "WoodPlanks");
    for (const s of [-1, 1]) {
      box(chest, "Band", M(f, C(s * 2.52, 2.5, 0)), 0.38, 1.82, 3.64, steel, "DiamondPlate");
      box(lid, "Band", M(f, C(s * 2.52, 3.88, 0)), 0.4, 0.84, 3.67, steel, "DiamondPlate");
      for (const j of [-1, 1]) {
        box(chest, "Ecke", M(f, C(3.1 * s, 2.51, j * 1.69)), 0.37, 1.81, 0.32, ink, "Metal");
        box(chest, "Bolzen", M(f, C(2.53 * s, 2.54 + j * 0.58, 1.86)), 0.17, 0.17, 0.08, yellow, "Metal");
      }
    }
    sign(chest, M(f, C(0, 2.55, 1.83)), 3.7, 1.25, "?   13   ?", "FFD68A");
    box(chest, "Innenlicht", M(f, C(0, 3.54, 0)), 5.87, 0.07, 2.96, yellow, "Neon");
    const sig = box(chest, "Signal", M(f, C(0, 4.45, 0)), 0.14, 0.14, 0.14, yellow, "Neon");
    const l = lamp(sig, "FFAE5A", 2.3, 15);
    l.box = id;
    W.boxes.push({ id, cfg: v, f, hinge, chest: cb, lid: lb, light: l, pos: pos(core.cf) });
  });

  // Alles bauen
  for (const b of batches) scene.add(b.build());
  scene.add(city.build({ fog: false, shadows: false }));
  W.statics = statics.object;
  W.ceiling = ceilingBatch;
  for (const g of W.gates) g.batch.object.updateMatrixWorld();
  return W;
}

// Nachtschicht: Spiellogik (Dienst.luau), Darstellung (Visite.luau) und Grafik.
(async function () {
  const $ = (id) => document.getElementById(id);
  const loadText = $("loadText");
  const step = (t) => { loadText.textContent = t; return new Promise((r) => setTimeout(r, 16)); };

  // Schriften müssen geladen sein, bevor Schilder und Wandschrift gemalt werden.
  try { await Promise.race([Promise.all([document.fonts.load('700 40px "Barlow Condensed"'), document.fonts.load('40px "Rock Salt"')]), new Promise((r) => setTimeout(r, 2500))]); } catch (e) {}

  // --- Renderer und Nachbearbeitung -----------------------------------------
  await step("Licht wird eingerichtet …");
  const canvas = $("view");
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: "high-performance" });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.5));
  renderer.setSize(innerWidth, innerHeight, false);
  renderer.toneMapping = THREE.NoToneMapping;
  renderer.outputEncoding = THREE.LinearEncoding;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x020304);
  const fogColor = new THREE.Color(0x06090b);
  scene.fog = new THREE.FogExp2(fogColor, 0.026);
  const camera = new THREE.PerspectiveCamera(76, innerWidth / innerHeight, 0.08, 400);
  camera.rotation.order = "YXZ";
  scene.add(camera);

  // Schwache Umgebungsspiegelung: dunkler Raum mit ein paar Leuchtstreifen.
  {
    const env = new THREE.Scene();
    env.add(new THREE.Mesh(new THREE.BoxGeometry(40, 20, 40), new THREE.MeshBasicMaterial({ color: 0x07090b, side: THREE.BackSide })));
    for (let i = -1; i <= 1; i++) { const s = new THREE.Mesh(new THREE.BoxGeometry(8, 0.3, 1.2), new THREE.MeshBasicMaterial({ color: new THREE.Color(1.6, 1.8, 1.7) })); s.position.set(i * 12, 9.5, 0); env.add(s); }
    const r = new THREE.Mesh(new THREE.BoxGeometry(0.4, 3, 6), new THREE.MeshBasicMaterial({ color: new THREE.Color(1.4, 0.15, 0.1) })); r.position.set(19.5, 3, 0); env.add(r);
    const b = new THREE.Mesh(new THREE.BoxGeometry(10, 6, 0.4), new THREE.MeshBasicMaterial({ color: new THREE.Color(0.1, 0.25, 0.45) })); b.position.set(0, 6, -19.5); env.add(b);
    const pm = new THREE.PMREMGenerator(renderer);
    scene.environment = pm.fromScene(env, 0.04).texture;
  }

  const target = new THREE.WebGLRenderTarget(innerWidth, innerHeight, { type: THREE.HalfFloatType, samples: 4 });
  const composer = new THREE.EffectComposer(renderer, target);
  composer.setPixelRatio(renderer.getPixelRatio());
  composer.addPass(new THREE.RenderPass(scene, camera));
  const bloom = new THREE.UnrealBloomPass(new THREE.Vector2(innerWidth, innerHeight), 0.7, 0.55, 0.9);
  composer.addPass(bloom);
  const grade = new THREE.ShaderPass({
    uniforms: { tDiffuse: { value: null }, time: { value: 0 }, exposure: { value: 1.45 }, hurt: { value: 0 }, low: { value: 0 }, dead: { value: 0 }, grain: { value: 0.032 }, res: { value: new THREE.Vector2(innerWidth, innerHeight) }, flash: { value: 0 } },
    vertexShader: "varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0); }",
    fragmentShader: `
      uniform sampler2D tDiffuse; uniform float time, exposure, hurt, low, dead, grain, flash; uniform vec2 res; varying vec2 vUv;
      vec3 aces(vec3 x){ return clamp((x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14),0.0,1.0); }
      float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
      vec3 srgb(vec3 c){ return mix(c*12.92, 1.055*pow(c,vec3(1.0/2.4))-0.055, step(0.0031308,c)); }
      void main(){
        vec2 d = vUv-0.5;
        float r2 = dot(d,d);
        // Chromatische Aberration zum Rand hin, stärker bei Treffern
        float ca = 0.0025 + hurt*0.02 + low*0.008;
        vec3 c = vec3(texture2D(tDiffuse, vUv - d*ca).r, texture2D(tDiffuse, vUv).g, texture2D(tDiffuse, vUv + d*ca).b);
        c *= exposure * (1.0 + flash);
        c = aces(c);
        float l = dot(c, vec3(0.2126,0.7152,0.0722));
        // Entsättigt, kühle Schatten, kränkliche Mitten
        c = mix(vec3(l), c, mix(0.72, 0.0, dead));
        c += (1.0-smoothstep(0.0,0.18,l))*vec3(-0.004,0.003,0.010);
        c *= vec3(0.97,1.0,0.95);
        c = pow(c, vec3(1.12));
        // Vignette und Blut am Rand
        float v = smoothstep(0.78, 0.18, sqrt(r2)*1.25);
        c *= mix(0.22, 1.0, v);
        float edge = (1.0 - v);
        float beat = 0.55 + 0.45*sin(time*7.0);
        c = mix(c, vec3(0.32,0.0,0.0), clamp(hurt*0.9*edge + low*beat*0.75*edge, 0.0, 0.95));
        c = mix(c, c*vec3(0.6,0.1,0.1), dead*0.6);
        // Filmkorn und leichtes Flimmern
        float n = h(vUv*res + fract(time*7.13)*vec2(91.7,37.3));
        c += (n-0.5)*grain*(0.6+0.8*(1.0-l));
        c *= 0.985 + 0.015*sin(time*90.0);
        gl_FragColor = vec4(srgb(max(c,0.0)), 1.0);
      }`,
  });
  composer.addPass(grade);

  // --- Klinik bauen --------------------------------------------------------
  await step("Klinik 13 wird gebaut …");
  const W = buildClinic(scene);
  // Eigene Materialien für Leuchten, die gedimmt werden (Notstrom, Flackern, Funken)
  const dimmable = (batch) => { const m = new THREE.MeshBasicMaterial({ vertexColors: true }); batch.object.traverse((o) => { if (o.isMesh && o.name === "Neon") o.material = m; }); return m; };
  const ceilingMat = dimmable(W.ceiling);
  for (const f of W.flicker) f.mat = dimmable(f.batch);
  for (const s of W.sparks) s.mat = dimmable(s.batch);

  // Blutige Wandschrift
  await step("Die Wände werden beschrieben …");
  const scrawl = [
    [29.42, 7.6, -17, -90, "SIE KOMMEN DURCH DIE FENSTER"],
    [75, 7.4, -29.42, 0, "NICHT SCHLAFEN"],
    [45, 8, -30.58, 180, "13  13  13  13"],
    [29.42, 7.2, -46, -90, "WIR WAREN NIE ALLEIN"],
  ];
  for (const [x, y, z, a, text] of scrawl) {
    const c = document.createElement("canvas"); c.width = 1024; c.height = 256;
    const g = c.getContext("2d");
    g.font = '64px "Rock Salt", cursive'; g.textAlign = "center"; g.textBaseline = "middle";
    g.fillStyle = "rgba(120,6,6,0.95)"; g.fillText(text, 512, 120);
    // Tropfspuren
    for (let i = 0; i < 26; i++) { const dx = 90 + Math.random() * 840, len = 20 + Math.random() * 110; const gr = g.createLinearGradient(0, 140, 0, 140 + len); gr.addColorStop(0, "rgba(110,5,5,0.9)"); gr.addColorStop(1, "rgba(110,5,5,0)"); g.fillStyle = gr; g.fillRect(dx, 135, 2 + Math.random() * 4, len); }
    const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(16, 4), new THREE.MeshStandardMaterial({ map: t, transparent: true, roughness: 0.35, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -4 }));
    m.position.set(x, y, z); m.rotation.y = a * Math.PI / 180; scene.add(m);
  }

  // --- Licht ---------------------------------------------------------------
  scene.add(new THREE.HemisphereLight(0x1a2630, 0x050403, 0.35));
  const POOL = 12;
  const pool = [];
  for (let i = 0; i < POOL; i++) { const l = new THREE.PointLight(0xffffff, 0, 20, 2); scene.add(l); pool.push({ l, src: null }); }
  const flashLight = new THREE.PointLight(0xffc890, 0, 14, 2); scene.add(flashLight);
  const boomLight = new THREE.PointLight(0x71e4fc, 0, 30, 2); scene.add(boomLight);
  // Taschenlampe mit Lichtmaske und weichem Schatten
  const torch = new THREE.SpotLight(0xffe2c0, 2.4, 62, 0.62, 0.6, 1.05);
  torch.map = KIT.cookie;
  torch.castShadow = true;
  torch.shadow.mapSize.set(1024, 1024);
  torch.shadow.camera.near = 0.3; torch.shadow.camera.far = 62;
  torch.shadow.bias = -0.0006; torch.shadow.normalBias = 0.03;
  scene.add(torch, torch.target);
  const bounce = new THREE.PointLight(0x8bb6bd, 0.35, 10, 2); scene.add(bounce);
  const gunFill = new THREE.PointLight(0xffe6cc, 0.9, 3.2, 2); gunFill.position.set(-0.2, 0.55, -0.7); camera.add(gunFill);
  const flashSprite = new THREE.Sprite(new THREE.SpriteMaterial({ map: KIT.dot, color: new THREE.Color(3, 2.2, 1.2), blending: THREE.AdditiveBlending, depthWrite: false, transparent: true }));
  flashSprite.visible = false; camera.add(flashSprite);

  // Sichtbare Lichtkegel unter den Deckenleuchten
  const coneMat = (color) => new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
    uniforms: { color: { value: color.clone() }, power: { value: 1 }, time: { value: 0 } },
    vertexShader: "varying float vY; varying vec3 vN; varying vec3 vV; varying float vD; void main(){ vY=uv.y; vec4 w=modelMatrix*vec4(position,1.0); vN=normalize(mat3(modelMatrix)*normal); vV=normalize(cameraPosition-w.xyz); vD=length(cameraPosition-w.xyz); gl_Position=projectionMatrix*viewMatrix*w; }",
    fragmentShader: "uniform vec3 color; uniform float power, time; varying float vY; varying vec3 vN; varying vec3 vV; varying float vD; void main(){ float edge=pow(abs(dot(vN,vV)),2.2); float fall=pow(vY,1.6); float near=smoothstep(1.0,5.0,vD); float far=exp(-vD*0.028); float a=edge*fall*near*far*power*0.16*(0.9+0.1*sin(time*1.3+vD)); gl_FragColor=vec4(color*a,1.0); }",
  });
  const cones = [];
  for (const l of W.lights) if (l.cone) {
    const m = new THREE.Mesh(new THREE.CylinderGeometry(1.4, 8.5, 15.2, 24, 1, true), coneMat(l.color));
    m.position.set(l.pos.x, l.pos.y - 7.6, l.pos.z);
    m.renderOrder = 2;
    scene.add(m); cones.push({ m, l });
  }
  // Staub, der im Lampenlicht sichtbar wird
  const DUST = 900;
  const dustGeo = new THREE.BufferGeometry();
  const dustPos = new Float32Array(DUST * 3), dustSeed = new Float32Array(DUST);
  for (let i = 0; i < DUST; i++) { dustPos[i * 3] = (Math.random() - 0.5) * 40; dustPos[i * 3 + 1] = Math.random() * 16; dustPos[i * 3 + 2] = (Math.random() - 0.5) * 40; dustSeed[i] = Math.random(); }
  dustGeo.setAttribute("position", new THREE.BufferAttribute(dustPos, 3));
  dustGeo.setAttribute("seed", new THREE.BufferAttribute(dustSeed, 1));
  const dustMat = new THREE.ShaderMaterial({
    transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    uniforms: { time: { value: 0 }, center: { value: new THREE.Vector3() }, dir: { value: new THREE.Vector3() }, torch: { value: 1 }, map: { value: KIT.dot } },
    vertexShader: `uniform float time; uniform vec3 center, dir; uniform float torch; attribute float seed; varying float vA;
      void main(){ vec3 p=position; p.x+=sin(time*0.11+seed*40.0)*1.5; p.y=mod(p.y - time*(0.05+seed*0.12), 16.0); p.z+=cos(time*0.09+seed*30.0)*1.5;
        p.x=center.x+mod(p.x-center.x+20.0,40.0)-20.0; p.z=center.z+mod(p.z-center.z+20.0,40.0)-20.0;
        vec3 to=p-cameraPosition; float d=length(to); float inBeam=smoothstep(0.86,0.97,dot(to/d,dir))*torch*smoothstep(26.0,2.0,d);
        vA=(0.02+inBeam*0.55)*smoothstep(1.5,4.0,d); vec4 mv=viewMatrix*vec4(p,1.0); gl_PointSize=(1.0+seed*2.0)*26.0/max(1.0,-mv.z); gl_Position=projectionMatrix*mv; }`,
    fragmentShader: "uniform sampler2D map; varying float vA; void main(){ float a=texture2D(map,gl_PointCoord).r*vA; gl_FragColor=vec4(vec3(1.0,0.95,0.85)*a,1.0); }",
  });
  const dust = new THREE.Points(dustGeo, dustMat); dust.frustumCulled = false; scene.add(dust);

  // Regen hinter den Fenstern
  const rainMesh = new THREE.InstancedMesh(new THREE.BoxGeometry(0.027, 1, 0.04), new THREE.MeshBasicMaterial({ color: new THREE.Color(0.25, 0.45, 0.65), transparent: true, opacity: 0.5 }), W.rain.length);
  scene.add(rainMesh);

  // --- Navigation (Wege.luau) ---------------------------------------------
  const NAV = (() => {
    const S = 59;
    const points = []; for (let i = 0; i < S * S; i++) points.push({ x: -28 + 2 * (i % S), z: -88 + 2 * Math.floor(i / S) });
    const walls = W.solids.filter((s) => s.block).map((s) => ({ x: (s.min.x + s.max.x) / 2, z: (s.min.z + s.max.z) / 2, dx: (s.max.x - s.min.x) / 2, dz: (s.max.z - s.min.z) / 2, gate: s.gate }));
    const nav = { points, links: [] };
    nav.build = function (open) {
      const blocked = new Uint8Array(S * S);
      for (const o of walls) {
        if (o.gate && open[o.gate]) continue;
        const x = (o.x + 28) / 2, z = (o.z + 88) / 2, dx = (o.dx + 1.12) / 2, dz = (o.dz + 1.12) / 2;
        for (let a = Math.max(0, Math.ceil(x - dx)); a <= Math.min(S - 1, Math.floor(x + dx)); a++)
          for (let b = Math.max(0, Math.ceil(z - dz)); b <= Math.min(S - 1, Math.floor(z + dz)); b++) blocked[b * S + a] = 1;
      }
      this.links = new Array(S * S).fill(null);
      for (let k = 0; k < S * S; k++) {
        if (blocked[k]) continue;
        const t = [];
        for (const off of [-S, S, -1, 1]) { const j = k + off; if (j >= 0 && j < S * S && !blocked[j] && Math.abs(points[j].x - points[k].x) < 3) t.push(j); }
        this.links[k] = t;
      }
    };
    nav.nearest = function (x, z) {
      const a = clamp(Math.round((x + 28) / 2), 0, S - 1), b = clamp(Math.round((z + 88) / 2), 0, S - 1);
      const k = b * S + a;
      if (this.links[k]) return k;
      let best = null, dist = Infinity;
      for (let i = Math.max(0, a - 5); i <= Math.min(S - 1, a + 5); i++) for (let j = Math.max(0, b - 5); j <= Math.min(S - 1, b + 5); j++) {
        const n = j * S + i, p = points[n], d = (p.x - x) ** 2 + (p.z - z) ** 2;
        if (this.links[n] && d < dist) { best = n; dist = d; }
      }
      return best;
    };
    nav.flow = function (goal) {
      const next = new Int32Array(S * S).fill(-1), d = new Int32Array(S * S).fill(-1);
      next[goal] = goal; d[goal] = 0;
      const q = [goal];
      for (let k = 0; k < q.length; k++) { const a = q[k]; for (const j of this.links[a]) if (next[j] < 0) { next[j] = a; d[j] = d[a] + 1; q.push(j); } }
      return { next, d, goal };
    };
    return nav;
  })();

  // --- Strahlen gegen feste Teile -----------------------------------------
  const gateOpen = (s) => s.gate && W.gates[s.gate - 1].open;
  I.world.solids = W.solids; I.world.open = gateOpen;
  function raycast(o, delta) {
    const len = delta.length(); if (len < 1e-6) return null;
    let best = Infinity;
    for (const s of W.solids) {
      if (gateOpen(s)) continue;
      let lo = 0, hi = 1, ok = true;
      for (const k of ["x", "y", "z"]) {
        const q = delta[k];
        if (Math.abs(q) < 1e-6) { if (o[k] < s.min[k] || o[k] > s.max[k]) { ok = false; break; } }
        else { let a = (s.min[k] - o[k]) / q, b = (s.max[k] - o[k]) / q; if (a > b) [a, b] = [b, a]; lo = Math.max(lo, a); hi = Math.min(hi, b); if (hi < lo) { ok = false; break; } }
      }
      if (ok && lo * len < best) best = lo * len;
    }
    return best < Infinity ? best : null;
  }
  const V = (x, y, z) => new THREE.Vector3(x, y, z);
  const clear = (a, b) => raycast(a, b.clone().sub(a)) === null;

  // --- Spielzustand -------------------------------------------------------
  const G = { phase: "lobby", wave: 0, untilTime: 0, remaining: 0, total: 0, count: 0, serial: 0, spawnTimer: 0, hpBase: 0, speedBase: 0, opened: {}, available: { 1: true }, boxIndex: 1, roll: null, nextBoxAt: 0, orbs: [], nightfall: -100, overAt: 0 };
  const infected = new Map();
  let best = 0; try { best = +localStorage.getItem("nachtschicht.best") || 0; } catch (e) {}
  const S = { alive: false, best };
  const player = { p: V(0, 0, 9), vel: V(), yaw: Math.PI, pitch: 0, air: 0, vy: 0 };
  let T = 0;
  function reset() {
    Object.assign(S, { orbs: P.stock, nextOrb: 0, credits: P.startCredits, kills: 0, perks: {}, owned: P.guns.map((_, i) => i === 0), running: false, diving: 0, nextDive: 0, gun: 1, level: 0, hp: 100, max: 100, ammo: P.guns.map((g) => ({ mag: g.mag, res: g.reserve })), boost: { kill: 0, cash: 0, ammo: 0 }, reloading: 0, reloadStart: 0, reloadGun: 0, lastHit: 0, lastShot: 0, nextFire: 0, purchase: 0, protect: 0, headshots: 0, earned: 0, stabs: 0, paid: false });
  }
  reset();
  function access() {
    G.available = { 1: true };
    for (let j = 0; j < 4; j++) P.doors.forEach((v, i) => { if (G.opened[i + 1] && (G.available[v.a] || G.available[v.b])) { G.available[v.a] = true; G.available[v.b] = true; } });
    NAV.build(G.opened);
    S.flow = null;
  }
  function gate(i, yes) {
    G.opened[i] = yes;
    const g = W.gates[i - 1];
    g.open = yes; g.batch.object.visible = !yes;
  }
  function boards(w, n) {
    w.amount = n;
    w.planks.forEach((p, i) => { p.batch.object.visible = i < n; });
  }
  function resetWindows() { for (const w of W.windows) { w.busy = null; w.touch = 0; w.freeAt = 0; boards(w, 2); } }
  function relocate(index) {
    G.boxIndex = index;
    for (const b of W.boxes) { const on = b.id === index; b.chest.object.visible = on; b.lid.object.visible = on; b.light.power = on ? b.light.base : 0; }
  }
  const speedOf = () => (S.perks.sprint ? 23 : 17) + (S.running ? 8 : 0);

  // --- Effekte ------------------------------------------------------------
  class Particles {
    constructor(n, additive) {
      this.n = n; this.i = 0;
      this.p = new Float32Array(n * 3); this.v = new Float32Array(n * 3); this.c = new Float32Array(n * 3); this.life = new Float32Array(n); this.max = new Float32Array(n); this.size = new Float32Array(n); this.g = new Float32Array(n);
      const geo = new THREE.BufferGeometry();
      geo.setAttribute("position", new THREE.BufferAttribute(this.p, 3));
      geo.setAttribute("color", new THREE.BufferAttribute(this.c, 3));
      this.alpha = new Float32Array(n); geo.setAttribute("alpha", new THREE.BufferAttribute(this.alpha, 1));
      geo.setAttribute("size", new THREE.BufferAttribute(this.size, 1));
      this.geo = geo;
      this.mesh = new THREE.Points(geo, new THREE.ShaderMaterial({
        transparent: true, depthWrite: false, blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending,
        uniforms: { map: { value: KIT.dot } },
        vertexShader: "attribute float alpha; attribute float size; attribute vec3 color; varying float vA; varying vec3 vC; void main(){ vA=alpha; vC=color; vec4 mv=modelViewMatrix*vec4(position,1.0); gl_PointSize=size*300.0/max(0.2,-mv.z); gl_Position=projectionMatrix*mv; }",
        fragmentShader: `uniform sampler2D map; varying float vA; varying vec3 vC; void main(){ float a=texture2D(map,gl_PointCoord).r*vA; if(a<0.01) discard; gl_FragColor=vec4(vC*${additive ? "a" : "1.0"}, ${additive ? "1.0" : "a"}); }`,
      }));
      this.mesh.frustumCulled = false;
      scene.add(this.mesh);
    }
    add(p, v, color, life, size, grav) {
      const i = this.i; this.i = (this.i + 1) % this.n;
      this.p[i * 3] = p.x; this.p[i * 3 + 1] = p.y; this.p[i * 3 + 2] = p.z;
      this.v[i * 3] = v.x; this.v[i * 3 + 1] = v.y; this.v[i * 3 + 2] = v.z;
      this.c[i * 3] = color.r; this.c[i * 3 + 1] = color.g; this.c[i * 3 + 2] = color.b;
      this.life[i] = life; this.max[i] = life; this.size[i] = size; this.g[i] = grav ?? 30;
    }
    update(dt) {
      for (let i = 0; i < this.n; i++) {
        if (this.life[i] <= 0) { this.alpha[i] = 0; continue; }
        this.life[i] -= dt;
        this.v[i * 3 + 1] -= this.g[i] * dt;
        for (let k = 0; k < 3; k++) this.p[i * 3 + k] += this.v[i * 3 + k] * dt;
        if (this.p[i * 3 + 1] < 0.03) { this.p[i * 3 + 1] = 0.03; this.v[i * 3] *= 0.6; this.v[i * 3 + 2] *= 0.6; this.v[i * 3 + 1] = 0; }
        this.alpha[i] = Math.min(1, this.life[i] / this.max[i] * 2);
      }
      for (const k of ["position", "color", "alpha", "size"]) this.geo.attributes[k].needsUpdate = true;
    }
  }
  const sparks = new Particles(500, true);
  const gore = new Particles(1600, false);
  const rnd = (a) => (Math.random() - 0.5) * 2 * a;
  function bloodBurst(p, dir, n, big) {
    for (let i = 0; i < n; i++) gore.add(p, V(dir.x * 6 + rnd(5), 2 + Math.random() * 6, dir.z * 6 + rnd(5)), new THREE.Color(0.16 + Math.random() * 0.1, 0.005, 0.005), 0.6 + Math.random() * 0.8, big ? 0.06 + Math.random() * 0.06 : 0.035 + Math.random() * 0.03, 30);
  }
  function sparkBurst(p, color, n, speed) {
    for (let i = 0; i < n; i++) sparks.add(p, V(rnd(speed), Math.random() * speed, rnd(speed)), color, 0.15 + Math.random() * 0.35, 0.012 + Math.random() * 0.02, 25);
  }
  function splinters(cf, fixed) {
    const p = pos(cf);
    for (let j = 0; j < (fixed ? 6 : 22); j++) gore.add(V(p.x + rnd(3.5), p.y + rnd(0.3), p.z + rnd(0.3)), V(rnd(3), -1 + Math.random() * 4, rnd(3)), new THREE.Color(j % 2 ? 0.16 : 0.09, j % 2 ? 0.09 : 0.05, 0.03), 0.8 + Math.random(), 0.04 + Math.random() * 0.05, 25);
  }
  // Blutlachen am Boden
  const pools = [];
  const poolTex = (() => { const c = document.createElement("canvas"); c.width = c.height = 128; const g = c.getContext("2d"); for (let i = 0; i < 14; i++) { const r = 10 + Math.random() * 38, x = 64 + rnd(28), y = 64 + rnd(28); const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, "rgba(60,2,2,0.95)"); gr.addColorStop(0.7, "rgba(40,0,0,0.8)"); gr.addColorStop(1, "rgba(30,0,0,0)"); g.fillStyle = gr; g.beginPath(); g.arc(x, y, r, 0, 7); g.fill(); } const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding; return t; })();
  function bloodPool(x, z, s) {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshStandardMaterial({ map: poolTex, transparent: true, roughness: 0.12, metalness: 0.1, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3 }));
    m.rotation.x = -Math.PI / 2; m.rotation.z = Math.random() * 6; m.position.set(x, 0.02 + pools.length * 0.0005, z);
    m.scale.setScalar(0.1); m.userData = { goal: s, t: 0 };
    scene.add(m); pools.push(m);
    if (pools.length > 40) { const o = pools.shift(); scene.remove(o); o.material.dispose(); }
  }
  // --- Power-ups, die Infizierte fallen lassen ---------------------------------
  const DROPS = [
    { id: "ammo", name: "Volle Munition", color: "6CFF8A" },
    { id: "boards", name: "Bretterwerk", color: "FFB84A" },
    { id: "kill", name: "Todesstoß", color: "FF4A3A" },
    { id: "double", name: "Doppelsold", color: "FFD24A" },
    { id: "purge", name: "Säuberung", color: "BFEFFF" },
  ];
  function dropIcon(d) {
    const c = document.createElement("canvas"); c.width = c.height = 256;
    const g = c.getContext("2d"), col = "#" + d.color;
    g.translate(128, 128);
    g.shadowColor = col; g.shadowBlur = 24; g.fillStyle = col; g.strokeStyle = col; g.lineWidth = 12; g.lineCap = "round"; g.lineJoin = "round";
    g.beginPath(); g.arc(0, 0, 112, 0, 7); g.lineWidth = 6; g.globalAlpha = 0.6; g.stroke(); g.globalAlpha = 1; g.lineWidth = 12;
    if (d.id === "ammo") {
      for (const x of [-46, 0, 46]) { g.beginPath(); g.moveTo(x - 15, 60); g.lineTo(x - 15, -20); g.quadraticCurveTo(x - 15, -62, x, -74); g.quadraticCurveTo(x + 15, -62, x + 15, -20); g.lineTo(x + 15, 60); g.closePath(); g.fill(); }
      g.fillStyle = "#000"; g.globalAlpha = 0.5; g.fillRect(-70, 30, 140, 8); g.globalAlpha = 1;
    } else if (d.id === "boards") {
      g.rotate(0.5); g.fillRect(-85, -16, 170, 32); g.rotate(-1); g.fillRect(-85, -16, 170, 32); g.rotate(0.5);
      g.fillStyle = "#000"; for (const [x, y] of [[-50, -26], [50, -26], [-50, 26], [50, 26]]) { g.beginPath(); g.arc(x, y, 6, 0, 7); g.fill(); }
    } else if (d.id === "kill") {
      g.beginPath(); g.ellipse(0, -16, 62, 58, 0, 0, 7); g.fill(); g.fillRect(-36, 20, 72, 42);
      g.fillStyle = "#000"; g.beginPath(); g.ellipse(-24, -14, 17, 20, 0, 0, 7); g.ellipse(24, -14, 17, 20, 0, 0, 7); g.fill();
      g.beginPath(); g.moveTo(0, 6); g.lineTo(-9, 24); g.lineTo(9, 24); g.fill();
      for (let i = -2; i <= 2; i++) g.fillRect(i * 14 - 2, 40, 4, 22);
    } else if (d.id === "double") {
      g.font = "800 132px 'Barlow Condensed', Arial, sans-serif"; g.textAlign = "center"; g.textBaseline = "middle"; g.fillText("2×", 0, 8);
    } else {
      for (let i = 0; i < 12; i++) { g.rotate(Math.PI / 6); g.beginPath(); g.moveTo(0, -30); g.lineTo(9, -88); g.lineTo(-9, -88); g.fill(); }
      g.beginPath(); g.arc(0, 0, 30, 0, 7); g.fill();
    }
    const t = new THREE.CanvasTexture(c); t.encoding = THREE.sRGBEncoding; return t;
  }
  const drops = [];
  function spawnDrop(x, z) {
    const d = DROPS[Math.floor(Math.random() * DROPS.length)];
    d.tex = d.tex || dropIcon(d);
    const icon = new THREE.Sprite(new THREE.SpriteMaterial({ map: d.tex, color: new THREE.Color(2.2, 2.2, 2.2), transparent: true, depthWrite: false, fog: false }));
    icon.scale.setScalar(2.4);
    const halo = new THREE.Sprite(new THREE.SpriteMaterial({ map: KIT.dot, color: KIT.col(d.color).multiplyScalar(0.9), blending: THREE.AdditiveBlending, depthWrite: false, transparent: true, fog: false }));
    halo.scale.setScalar(6);
    const grp = new THREE.Group(); grp.add(halo, icon); grp.position.set(x, 2.6, z); scene.add(grp);
    drops.push({ d, grp, icon, halo, t: 0, x, z });
    G.drops = (G.drops || 0) + 1; G.sinceDrop = 0;
    SFX.spawnDrop(V(x, 2, z));
  }
  function updateDrops(dt) {
    for (let i = drops.length - 1; i >= 0; i--) {
      const o = drops[i];
      o.t += dt;
      o.grp.position.y = 2.6 + 0.35 * Math.sin(T * 2.4 + i);
      o.icon.material.rotation = 0.15 * Math.sin(T * 1.7 + i);
      o.halo.material.opacity = 0.55 + 0.25 * Math.sin(T * 6);
      o.grp.visible = o.t < 20 || Math.floor(o.t * (o.t > 24 ? 10 : 5)) % 2 === 0;
      const take = S.alive && Math.hypot(player.p.x - o.x, player.p.z - o.z) < 3.8;
      if (take) collect(o.d);
      if (take || o.t > 27) { scene.remove(o.grp); drops.splice(i, 1); }
    }
  }
  function collect(d) {
    SFX.powerup();
    note(d.name.toUpperCase(), "#" + d.color, 3);
    if (d.id === "ammo") { S.ammo.forEach((_, i) => { if (S.owned[i]) refill(i + 1); }); S.orbs = P.limit; S.reloading = 0; }
    else if (d.id === "boards") { for (const w of W.windows) boards(w, P.planks); S.credits += 200; SFX.board(player.p, true); moneyPop("+200"); }
    else if (d.id === "kill") S.boost.kill = T + 20;
    else if (d.id === "double") S.boost.cash = T + 20;
    else if (d.id === "purge") {
      boom = 1; boomLight.position.copy(player.p).add(V(0, 8, 0));
      for (const e of [...infected.values()]) { const off = V(e.x - player.p.x, 0, e.z - player.p.z).normalize(); damage(e, 1e9, off, { blast: Math.random() < 0.5, power: 1.4 }); }
      S.credits += 400; moneyPop("+400");
    }
    update();
  }
  I.fx = {
    blood: (p, dir, n) => bloodBurst(p, dir, n, true),
    spurt: (p, dir, k) => { for (let i = 0; i < 3; i++) gore.add(p.clone(), V(dir.x * 5 * k + rnd(1.2), dir.y * 5 * k + 1 + Math.random() * 2, dir.z * 5 * k + rnd(1.2)), new THREE.Color(0.2, 0.006, 0.006), 0.7 + Math.random() * 0.5, 0.04 + Math.random() * 0.04, 30); },
    drip: (p) => gore.add(p, V(rnd(0.5), -1, rnd(0.5)), new THREE.Color(0.18, 0.005, 0.005), 0.6, 0.035, 30),
    splat: (p, s) => { bloodPool(p.x, p.z, 0.9 + s * 4); for (let i = 0; i < 6; i++) gore.add(p.clone(), V(rnd(3), 1 + Math.random() * 3, rnd(3)), new THREE.Color(0.18, 0.005, 0.005), 0.5, 0.04, 30); },
  };
  // Leuchtstrahlen (Schüsse)
  const beams = [];
  function beam(a, b, color, life) {
    const l = a.distanceTo(b); if (l < 0.05) return;
    const m = new THREE.Mesh(new THREE.BoxGeometry(0.035, 0.035, l), new THREE.MeshBasicMaterial({ color: color.clone().multiplyScalar(3.2), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false }));
    m.position.copy(a).add(b).multiplyScalar(0.5); m.lookAt(b);
    scene.add(m); beams.push({ m, t: 0, life: life || 0.07 });
  }
  function puff(p, color, size, life, goal) {
    const m = new THREE.Mesh(new THREE.SphereGeometry(0.5, 16, 10), new THREE.MeshBasicMaterial({ color: color.clone().multiplyScalar(2.2), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false }));
    m.position.copy(p); m.scale.setScalar(size); scene.add(m); beams.push({ m, t: 0, life, from: size, goal });
  }

  // --- Figuren ------------------------------------------------------------
  const actors = new Map();
  const fallen = [];
  let preview = null;

  // --- Oberfläche ---------------------------------------------------------
  const hud = $("hud"), menu = $("menu");
  let noteTimer = 0;
  function note(text, color, sec) { const n = $("note"); n.textContent = text; n.style.color = color || ""; n.classList.add("on"); noteTimer = T + (sec || 2.4); }
  let popTimer = 0, dmgTimer = 0, hitAt = -1, critical = false;
  function moneyPop(text) { const m = $("money"); m.textContent = text; m.classList.remove("pop"); void m.offsetWidth; m.classList.add("pop"); }

  function update() {
    const play = S.alive && (G.phase === "fight" || G.phase === "pause");
    hud.classList.toggle("on", play || G.phase === "over");
    menu.classList.toggle("on", G.phase === "lobby" || (G.phase === "over" && T - G.overAt > 2.2));
    const rank = P.rank(S.best);
    const medal = rank > 0 ? P.medals[rank - 1][1] : "Anwärter";
    if (G.phase === "lobby" || G.phase === "over") {
      const over = G.phase === "over";
      $("tag").textContent = over ? "Klinik 13  /  Welle " + G.wave : "Klinik 13  /  Durchbruch";
      $("title").textContent = over ? "SCHICHTENDE" : "NACHTSCHICHT";
      $("caption").textContent = over ? "Sie haben dich erwischt. Die Klinik gehört wieder ihnen." : "Sie kommen durch die Isolationsfenster. Verbarrikadiere die Öffnungen und überlebe die Nacht.";
      $("record").textContent = medal + "   /   Rekord " + S.best + " Wellen";
      $("sub").textContent = over ? `${S.kills} Abschüsse   /   ${S.headshots} Kopftreffer   /   ${S.credits} CR` : "Kopftreffer ×2,25   /   2 Impulsgranaten zum Start";
      $("start").textContent = over ? "Neue Schicht" : "Schicht beginnen";
      menu.classList.toggle("over", over);
      if (over && !$("score").dataset.done) { $("score").innerHTML = scoreHTML(); $("score").dataset.done = 1; }
      if (!over) delete $("score").dataset.done;
      return;
    }
    $("hpText").textContent = Math.ceil(S.hp) + " / " + S.max;
    $("hpBar").style.width = (100 * S.hp / S.max) + "%";
    $("hpBar").classList.toggle("low", S.hp < 40);
    $("credits").textContent = S.credits;
    $("perks").innerHTML = P.machines.filter((m) => !m.gun && m.id !== "forge" && S.perks[m.id]).map((m) => `<i style="--c:#${m.color}" title="${m.name}">${m.name[0]}</i>`).join("");
    const g = P.guns[S.gun - 1];
    $("weapon").textContent = g.name;
    $("weapon").style.color = "#" + g.color;
    $("level").textContent = "Stufe " + S.level + (S.owned.filter(Boolean).length > 1 ? "   ·   Q wechseln" : "");
    const am = S.ammo[S.gun - 1];
    $("heat").style.background = am.mag === 0 ? "#c3271e" : "#" + g.color;
    $("thermal").innerHTML = `<b>${am.mag}</b> / ${am.res}`;
    $("thermal").classList.toggle("empty", am.mag === 0);
    $("orbs").innerHTML = Array.from({ length: P.limit }, (_, i) => `<b class="${i < S.orbs ? "on" : ""}"></b>`).join("");
  }

  // --- Spiel-Logik ----------------------------------------------------------
  const active = () => S.alive && (G.phase === "fight" || G.phase === "pause");
  function permitted(o, range) {
    if (!active() || Math.hypot(player.p.x - o.x, player.p.z - o.z) > (range || 11)) return false;
    if (T - S.purchase < 0.42) return false;
    S.purchase = T; return true;
  }
  function spend(c) {
    if (S.credits < c) { note("Dir fehlen " + (c - S.credits) + " CR", "#ff8a7a", 1.6); SFX.deny(); return false; }
    S.credits -= c; SFX.buy(); return true;
  }
  try { $("name").value = localStorage.getItem("nachtschicht.name") || ""; } catch (e) {}
  $("name").addEventListener("change", () => { try { localStorage.setItem("nachtschicht.name", $("name").value); } catch (e) {} });
  $("name").addEventListener("keydown", (e) => e.stopPropagation());
  function unlocked(sk) {
    if (!sk.need) return true;
    const tot = store("nachtschicht.totals") || { kills: 0, heads: 0 };
    return (sk.need.waves && S.best >= sk.need.waves) || (sk.need.kills && tot.kills >= sk.need.kills) || (sk.need.heads && tot.heads >= sk.need.heads);
  }
  function skins() {
    const chosen = store("nachtschicht.skin") || "std";
    I.skin = I.SKINS.some((k) => k.id === chosen && unlocked(k)) ? chosen : "std";
    $("skins").innerHTML = I.SKINS.map((k) => {
      const open = unlocked(k), need = k.need ? (k.need.waves ? "Welle " + k.need.waves : k.need.kills ? k.need.kills + " Kills" : k.need.heads + " Kopfschüsse") : "";
      const sw = k.c ? "#" + k.c.alu.toString(16).padStart(6, "0") : k.pattern === "wood" ? "linear-gradient(135deg,#3c4a2c,#6e6648 50%,#2a2a1e)" : k.pattern === "digi" ? "linear-gradient(135deg,#1e2632,#46546a 50%,#141a22)" : "#2b2e31";
      return `<button class="skin${k.id === I.skin ? " on" : ""}${open ? "" : " locked"}" data-id="${k.id}" ${open ? "" : "disabled"} title="${open ? k.name : "Freischalten: " + need}"><i style="background:${sw}"></i><span>${k.name}</span>${open ? "" : `<small>${need}</small>`}</button>`;
    }).join("");
  }
  $("skins").addEventListener("click", (e) => {
    const b = e.target.closest(".skin"); if (!b || b.disabled) return;
    store("nachtschicht.skin", b.dataset.id); skins(); devKey = "";
  });
  function start() {
    G.phase = "pause"; G.wave = 0; G.untilTime = T + 7;
    for (const a of actors.values()) a.dispose(); actors.clear(); infected.clear();
    for (const f of fallen) f.dispose(); fallen.length = 0;
    for (const g of I.gibs) scene.remove(g.obj); I.gibs.length = 0;
    for (const o of drops) scene.remove(o.grp); drops.length = 0;
    G.count = 0; G.remaining = 0; G.total = 0; G.orbs = [];
    G.roll = null; G.nextBoxAt = 0; relocate(1); endDraw();
    resetWindows();
    for (let i = 1; i <= 4; i++) gate(i, false);
    access();
    reset();
    S.alive = true; S.protect = T + 8;
    player.p.set(0, 0, 9); player.yaw = Math.PI; player.pitch = 0; player.vel.set(0, 0, 0); player.air = 0; player.vy = 0;
    G.nightfall = -100;
    if (preview) { preview.dispose(); preview = null; }
    update();
  }
  function waveStart() {
    G.wave++; G.drops = 0;
    const old = G.total;
    [G.total, G.hpBase, G.speedBase] = P.wave(G.wave, 1);
    G.total = Math.max(G.total, old + 3);
    G.remaining = G.total; G.phase = "fight"; G.spawnTimer = 0;
    const boss = G.wave % 5 === 0;
    if (boss) G.nightfall = T;
    note(boss ? "KOLOSS   /   WELLE " + G.wave : "WELLE   " + G.wave, boss ? "#ff5a4a" : "#c8ded6", 3);
    $("wave").classList.remove("flash"); void $("wave").offsetWidth; $("wave").classList.add("flash");
    SFX.round(boss);
    update();
  }
  function cleared() {
    G.phase = "pause"; G.untilTime = T + 11;
    const old = P.rank(S.best);
    S.best = Math.max(S.best, G.wave);
    try { localStorage.setItem("nachtschicht.best", S.best); } catch (e) {}
    const rank = P.rank(S.best);
    S.orbs = Math.min(P.limit, S.orbs + 1);
    S.credits += P.bonus(G.wave);
    if (G.wave % 5 === 0) S.level++;
    S.hp = S.max;
    // Notration, damit niemand ganz ohne Munition dasteht
    if (S.ammo.every((a, i) => !S.owned[i] || a.mag + a.res === 0)) { S.ammo[0].res += P.guns[0].mag * 2; note("Notration  /  Pistolenmunition", "#ffcb72", 2.5); }
    note(rank > old ? "Abzeichen  ·  " + P.medals[rank - 1][1] + "  /  +1 Resonanz" : G.wave % 5 === 0 ? "+1 Resonanz  /  +250 CR" : "Welle geschafft  /  +60 CR", "#ffcb72", 3.8);
    update();
  }
  // Bestenlisten: getrennt nach Läufen ohne und mit gekauften Vorteilen.
  // Hier lokal im Browser gespeichert; eine weltweite Liste braucht einen Server.
  const store = (k, v) => { try { if (v === undefined) return JSON.parse(localStorage.getItem(k) || "null"); localStorage.setItem(k, JSON.stringify(v)); } catch (e) { return null; } };
  function record() {
    const tot = store("nachtschicht.totals") || { kills: 0, heads: 0 };
    tot.kills += S.kills; tot.heads += S.headshots; store("nachtschicht.totals", tot);
    skins();
    const deaths = (store("nachtschicht.deaths") || 0) + 1; store("nachtschicht.deaths", deaths);
    const run = { name: ($("name").value || "Namenlos").slice(0, 16), waves: Math.max(0, G.wave - 1), kills: S.kills, heads: S.headshots, earned: S.earned, date: Date.now() };
    const key = S.paid ? "nachtschicht.board.paid" : "nachtschicht.board.legit";
    const list = (store(key) || []).concat([run]).sort((a, b) => b.waves - a.waves || b.kills - a.kills).slice(0, 10);
    store(key, list);
    G.lastRun = run;
  }
  function boardHTML(key, title, empty) {
    const list = store(key) || [];
    const rows = list.map((r, i) => `<tr class="${G.lastRun && r.date === G.lastRun.date ? "me" : ""}"><td>${i + 1}</td><td>${r.name.replace(/[<&]/g, "")}</td><td>${r.waves}</td><td>${r.kills}</td></tr>`).join("");
    return `<div class="board"><h3>${title}</h3>${list.length ? `<table><tr><th>#</th><th>Name</th><th>Wellen</th><th>Kills</th></tr>${rows}</table>` : `<p>${empty}</p>`}</div>`;
  }
  function scoreHTML() {
    const deaths = store("nachtschicht.deaths") || 0;
    const stats = [["Wellen überlebt", Math.max(0, G.wave - 1)], ["Zombies getötet", S.kills], ["Kopfschüsse", S.headshots], ["Messer-Kills", S.stabs], ["Verdient", S.earned + " CR"], ["Gestorben (gesamt)", deaths]];
    return `<div class="stats">${stats.map(([a, b]) => `<div><span>${a}</span><b>${b}</b></div>`).join("")}</div>
      <div class="boards">${boardHTML("nachtschicht.board.legit", "Bestenliste  ·  Legit", "Noch keine Einträge.")}${boardHTML("nachtschicht.board.paid", "Bestenliste  ·  Mit Käufen", "Noch keine Einträge mit gekauften Vorteilen.")}</div>`;
  }
  function down() {
    if (!S.alive) return;
    S.alive = false; S.running = false; S.hp = 0;
    G.phase = "over"; G.overAt = T;
    S.best = Math.max(S.best, G.wave - 1);
    try { localStorage.setItem("nachtschicht.best", S.best); } catch (e) {}
    record();
    SFX.hurt(); SFX.scream(player.p.clone().add(V(0, 5, 0)));
    if (document.pointerLockElement) document.exitPointerLock();
    update();
  }
  function hurt(e) {
    if (T < S.protect || T < e.cool) return;
    e.cool = T + 1.15;
    S.hp = Math.max(0, S.hp - (e.kind === 3 ? 33 : 18));
    S.lastHit = T;
    hurtFx = 1; shake = Math.max(shake, e.kind === 3 ? 1 : 0.6);
    SFX.hurt();
    const a = actors.get(e.id); if (a) a.scream = 1;
    if (S.hp <= 0) down(); else update();
  }
  function release(e) {
    if (e.window) { const w = e.window; w.busy = null; e.window = null; e.stage = 0; w.freeAt = T + 1.12; }
  }
  function center(e) { const u = clamp((e.stage - 101) / 154, 0, 1); return V(e.x, 3 + 2.39 * Math.pow(Math.sin(Math.PI * u), 2), e.z); }
  function damage(e, amount, dir, opts) {
    if (!infected.has(e.id)) return 0;
    e.hp -= amount;
    if (e.hp > 0) return 0;
    const outside = !!e.window && e.stage < 101;
    release(e);
    G.sinceDrop = (G.sinceDrop || 0) + 1;
    if (!outside && G.phase === "fight" && (G.drops || 0) < 4 && (Math.random() < 0.035 || G.sinceDrop > 34)) spawnDrop(e.x, e.z);
    infected.delete(e.id); G.count--;
    S.kills++;
    const cash = P.rewards[e.kind - 1] * (T < S.boost.cash ? 2 : 1);
    S.earned += cash;
    S.credits += cash;
    if (S.perks.heal && S.alive) S.hp = Math.min(S.max, S.hp + 12);
    const a = actors.get(e.id);
    if (a) {
      actors.delete(e.id);
      a.collapse(dir || V(0, 0, 1), opts || {});
      fallen.push(a);
      if (fallen.length > 9) fallen.shift().dispose();
      bloodBurst(center(e), dir || V(0, 0, 1), e.kind === 3 ? 60 : 30, true);
      setTimeout(() => bloodPool(e.x + (dir ? dir.x : 0) * 2.5, e.z + (dir ? dir.z : 0) * 2.5, e.kind === 3 ? 5.5 : 3.5), 650);
      SFX.kill(center(e));
    }
    return cash;
  }
  function addEnemy() {
    let points = [], safe = [];
    for (const w of W.windows) {
      if (G.available[w.room] && !w.busy && T >= w.freeAt) {
        points.push(w);
        if (!(S.alive && Math.hypot(player.p.x - w.pos.x, player.p.z - w.pos.z) < 15)) safe.push(w);
      }
    }
    if (safe.length) points = safe;
    if (!points.length) return false;
    const w = points[Math.floor(Math.random() * points.length)];
    const kind = G.wave % 5 === 0 && G.remaining === G.total ? 3 : G.wave >= 3 && Math.random() < 0.24 ? 2 : 1;
    const hp = Math.floor(G.hpBase * (kind === 3 ? 5 : kind === 2 ? 0.78 : 1));
    G.serial++;
    const p = w.pos.clone().addScaledVector(w.dir, -6.45);
    const e = { id: G.serial, x: p.x, z: p.z, yaw: Math.atan2(-w.dir.x, -w.dir.z), hp, max: hp, kind, cool: 0, speed: G.speedBase * (kind === 2 ? 1.32 : kind === 3 ? 0.86 : 1), window: w, stage: 1, enter: 0, groan: T + 1 + Math.random() * 3 };
    w.busy = e.id;
    infected.set(e.id, e);
    G.count++; G.remaining--;
    const a = I.new(scene, e.id, kind, V(e.x, 0, e.z));
    a.yaw = a.rot = e.yaw; a.stage = 0;
    actors.set(e.id, a);
    return true;
  }
  function enter(e, dt) {
    const w = e.window;
    const base = w.pos.clone().addScaledVector(w.dir, -0.95);
    let z;
    e.enter += dt;
    if (e.enter < 0.82) { e.stage = 0; z = -5.5 + 3.85 * (e.enter / 0.82); }
    else if (w.amount > 0) {
      const period = e.kind === 3 ? 0.46 : e.kind === 2 ? 0.76 : 0.96;
      const progress = Math.min(1, (e.enter - 0.82) / period);
      e.stage = 1 + Math.floor(99 * progress);
      z = -1.65 + 0.61 * progress ** 3;
      if (progress >= 1) {
        const plank = w.planks[w.amount - 1];
        boards(w, w.amount - 1);
        splinters(plank.cf, false);
        SFX.board(pos(plank.cf), false);
        e.enter = 0.82;
      }
    } else {
      const u = clamp((e.enter - 0.82) / (e.kind === 2 ? 0.85 : 1.18), 0, 1);
      if (e.stage <= 100 && e.kind === 2) SFX.scream(V(e.x, 5, e.z));
      e.stage = 101 + Math.floor(154 * u);
      z = -1.65 + 5.25 * u ** 1.52;
      if (u >= 1) { release(e); e.cool = T + 0.44; }
    }
    const v = base.addScaledVector(w.dir, z);
    e.x = v.x; e.z = v.z;
  }
  let flow = null, flowGoal = -1, flowAt = 0;
  function think(dt) {
    let target = null;
    if (active()) {
      const v = player.p;
      let key = NAV.nearest(v.x, v.z);
      if (key === null || !G.available[P.room(v.x, v.z)]) { player.p.set(0, 0, 9); key = NAV.nearest(0, 9); }
      if (!flow || (flowGoal !== key && T >= flowAt)) { flow = NAV.flow(key); flowGoal = key; flowAt = T + 0.28; }
      target = player;
    }
    for (const e of infected.values()) {
      if (e.window) { enter(e, dt); continue; }
      if (!target) continue;
      const k = NAV.nearest(e.x, e.z);
      if (k === null || flow.d[k] < 0) continue;
      const pp = target.p;
      // Jeder Infizierte hat seine eigene Bahn: seitlicher Versatz, Schlenker, Tempo und kurze Aussetzer
      if (e.lane === undefined) { e.lane = (Math.random() - 0.5) * 2; e.pace = 0.85 + Math.random() * 0.3; e.sway = 0.6 + Math.random() * 0.9; e.stall = 0; }
      let dx = pp.x - e.x, dz = pp.z - e.z;
      const dist = Math.hypot(dx, dz);
      const direct = dist < 16 && clear(V(e.x, 1.25, e.z), V(pp.x, 1.25, pp.z));
      if (!direct) {
        // ein paar Felder vorausschauen, statt Feld für Feld zu laufen
        if (T > (e.aimT || 0) || e.aimFrom !== k) {
          let n = k; for (let j = 0; j < 3 && flow.next[n] >= 0 && flow.next[n] !== n; j++) { const nx = flow.next[n]; if (!clear(V(e.x, 1.25, e.z), V(NAV.points[nx].x, 1.25, NAV.points[nx].z))) break; n = nx; }
          e.aimN = n === k ? flow.next[k] : n; e.aimFrom = k; e.aimT = T + 0.3;
        }
        const st = NAV.points[e.aimN]; dx = st.x - e.x; dz = st.z - e.z;
      }
      let length = Math.hypot(dx, dz);
      if (length > 0.01) {
        const px = -dz / length, pz = dx / length;
        const weave = (e.lane * 2.2 * clamp((dist - 3) / 10, 0, 1)) + Math.sin(T * e.sway + e.id * 1.7) * (e.kind === 2 ? 0.6 : 1.4);
        dx += px * weave; dz += pz * weave;
        length = Math.hypot(dx, dz);
        e.yaw = Math.atan2(-dx, -dz);
      }
      if (dist < 3.8 && direct) hurt(e);
      if (e.kind !== 2 && T > e.stall && Math.random() < dt * 0.06) e.stall = T + 0.4 + Math.random() * 0.7;
      const stalled = T < e.stall && e.kind !== 2 && dist > 8;
      if (!stalled && length > 0.04 && (!direct || dist > 2.65)) {
        const travel = Math.min(e.speed * e.pace * dt, length);
        let ax = dx / length * travel, az = dz / length * travel, rx = 0, rz = 0;
        for (const o of infected.values()) {
          if (o === e) continue;
          let x = e.x - o.x, z = e.z - o.z, a = x * x + z * z;
          if (a < 5.4) {
            if (a < 0.0001) { x = Math.cos(e.id); z = Math.sin(e.id); a = 1; }
            const w = (2.33 - Math.sqrt(a)) * dt * 2.7 / Math.sqrt(a);
            rx += x * w; rz += z * w;
          }
        }
        const r = Math.hypot(rx, rz);
        if (r > travel * 0.48) { rx *= travel * 0.48 / r; rz *= travel * 0.48 / r; }
        const ok = (x, z) => { const nk = NAV.nearest(x, z); const cell = nk !== null && NAV.points[nk]; return cell && Math.abs(cell.x - x) < 1 && Math.abs(cell.z - z) < 1; };
        if (ok(e.x + ax + rx, e.z + az + rz)) { ax += rx; az += rz; }
        else if (!ok(e.x + ax, e.z + az)) {
          // Schlenker würde in die Wand führen: dem Flussfeld folgen
          const st = NAV.points[flow.next[k]]; const fx = st.x - e.x, fz = st.z - e.z, fl = Math.hypot(fx, fz) || 1;
          ax = fx / fl * travel; az = fz / fl * travel;
        }
        e.x += ax; e.z += az;
      }
    }
  }
  function intersection(origin, ray, point, r) {
    const delta = point.clone().sub(origin), dot = delta.dot(ray), disc = r * r - delta.dot(delta) + dot * dot;
    if (disc < 0 || dot < 0) return Infinity;
    return Math.max(0.02, dot - Math.sqrt(disc));
  }
  function zone(e, origin, ray) {
    const k = e.kind === 3 ? 1.32 : 1;
    const p = V(e.x, 0, e.z);
    const reach = e.stage > 0 ? 0 : clamp((6.3 - p.distanceTo(origin)) / 2.3, 0, 1) * Math.max(0, Math.sin(T * 5.7 + e.id)) ** 2;
    const q = P.pose(e.id, e.kind, p, e.yaw, T, e.stage, reach);
    const top = intersection(origin, ray, pos(q.head).add(up(q.head).multiplyScalar(0.05 * k)), 0.5 * k);
    const tu = up(q.torso);
    const mid = intersection(origin, ray, pos(q.torso).addScaledVector(tu, 0.85 * k), 0.66 * k);
    const waist = intersection(origin, ray, pos(q.torso).addScaledVector(tu, 0.2 * k), 0.58 * k);
    const legs = Math.min(intersection(origin, ray, pos(q.body).sub(V(0, 0.9 * k, 0)), 0.62 * k), intersection(origin, ray, pos(q.body).sub(V(0, 2.0 * k, 0)), 0.6 * k));
    const normal = Math.min(mid, waist, legs);
    if (top < normal) return [top, true];
    return [normal, false];
  }
  // Nahkampf: kurzer Stich in einem Kegel vor dem Spieler
  function stab() {
    if (!active() || T - knifeAt < 0.6) return;
    knifeAt = T; S.reloading = 0;
    SFX.dive();
    setTimeout(() => {
      const fwd = new THREE.Vector3(0, 0, -1).applyQuaternion(camera.quaternion); fwd.y = 0; fwd.normalize();
      let best = null, bd = 6.2;
      for (const e of infected.values()) {
        if (e.window && e.stage < 101) continue;
        const off = V(e.x - player.p.x, 0, e.z - player.p.z), d = off.length();
        if (d < bd && off.normalize().dot(fwd) > 0.55) { best = e; bd = d; }
      }
      if (!best) return;
      const dmg = Math.floor(150 * P.power(S.level)) * (S.boost && T < S.boost.kill ? 100 : 1);
      const c = center(best);
      bloodBurst(c, fwd, 22, true);
      SFX.hit(false); hitAt = T; critical = false;
      S.credits += 10;
      if (damage(best, dmg, fwd, { power: 1.2 }) > 0) S.stabs++;
      update();
    }, 140);
  }
  function refill(gun) { const g = P.guns[gun - 1]; S.ammo[gun - 1].mag = g.mag; S.ammo[gun - 1].res = g.reserve; }
  function reload() {
    if (!active() || S.reloading) return;
    const am = S.ammo[S.gun - 1], cap = P.guns[S.gun - 1].mag;
    if (am.mag >= cap || am.res <= 0) return;
    S.reloadGun = S.gun; S.reloadStart = T;
    S.reloading = T + P.guns[S.gun - 1].reload * (S.perks.frost ? 0.5 : 1);
    SFX.reload(S.gun, 0); update();
  }
  function emit(dir) {
    if (!active() || S.reloading) return;
    const am = S.ammo[S.gun - 1];
    if (am.mag <= 0) { if (T >= S.nextFire) { SFX.empty(); S.nextFire = T + 0.3; reload(); } return; }
    if (T < S.nextFire) return;
    const gun = P.guns[S.gun - 1];
    const interval = gun.interval * (S.perks.storm ? 0.74 : 1);
    S.nextFire = Math.max(T - 0.025, S.nextFire) + interval;
    S.lastShot = T;
    if (!(S.boost && T < S.boost.ammo)) am.mag--;
    if (am.mag === 0) setTimeout(reload, 250);
    update();
    const origin = camera.position.clone();
    const wall = raycast(origin, dir.clone().multiplyScalar(140));
    let dist = wall ?? 140, targetE = null, critical_ = false;
    for (const e of infected.values()) { const [entry, head] = zone(e, origin, dir); if (entry < dist) { dist = entry; targetE = e; critical_ = head; } }
    const endPoint = origin.clone().addScaledVector(dir, dist);
    const dmg = Math.floor(gun.damage * P.power(S.level)) * (T < S.boost.kill ? 1000 : 1);
    const direct = Math.floor(dmg * (critical_ ? P.headMultiplier : 1));
    let cash = 0;
    const jumps = [];
    if (targetE) {
      cash += damage(targetE, direct, dir, { head: critical_, power: S.gun === 3 ? 2.2 : S.gun === 6 ? 1.8 : S.gun === 1 || S.gun === 4 ? 0.9 : 1.3 });
      if (S.gun === 2 || S.gun === 3 || S.gun === 7) {
        const source = center(targetE);
        for (const e of [...infected.values()]) {
          if (e === targetE) continue;
          const point = center(e);
          if (point.distanceTo(source) < (S.gun === 2 ? 13 : S.gun === 7 ? 6 : 9) && clear(source, point)) {
            jumps.push(point);
            cash += damage(e, Math.floor(dmg * 0.72), dir);
            if (jumps.length >= (S.gun === 2 ? 2 : S.gun === 7 ? 3 : 7)) break;
          }
        }
      }
    }
    // Darstellung
    const c = KIT.col(gun.color);
    const muzzle = camera.localToWorld(S.gun === 1 ? V(0.38, -0.34, -2.2) : V(0.38, -0.44, -3.6));
    beam(muzzle, endPoint, c);
    for (const p of jumps) beam(endPoint, p, c, 0.14);
    kick = 1; muzzleT = 1;
    flashLight.color.copy(c).lerp(new THREE.Color(1, 0.8, 0.5), 0.5);
    flashLight.position.copy(muzzle);
    SFX.shot(S.gun);
    shake = Math.max(shake, S.gun === 3 ? 0.35 : 0.12);
    if (targetE) {
      hitAt = T; critical = critical_;
      if (critical_) S.headshots++;
      $("dmg").textContent = (critical_ ? "KOPF  ×2,25    " : "") + direct;
      $("dmg").className = "on" + (critical_ ? " crit" : "");
      dmgTimer = T + 0.5;
      bloodBurst(endPoint, dir, critical_ ? 16 : 8, false);
      SFX.hit(critical_);
      if (cash > 0) { moneyPop("+" + cash + " CR"); SFX.cash(); }
      if (S.gun === 3) puff(endPoint, c, 0.3, 0.25, 6);
      else puff(endPoint, c, 0.15, 0.18, 1.2);
    } else if (wall !== null) {
      sparkBurst(endPoint, new THREE.Color(2.4, 1.6, 0.8), 10, 5);
      for (let i = 0; i < 5; i++) gore.add(endPoint, V(rnd(1.5), Math.random() * 2, rnd(1.5)), new THREE.Color(0.25, 0.25, 0.24), 0.8, 0.07, 3);
      puff(endPoint, c, 0.15, 0.15, 0.5);
    }
    update();
  }
  function castOrb() {
    if (G.phase !== "fight") { note("Erst ab Wellenstart", "#a2c0b4", 1.2); return; }
    if (!active() || S.orbs <= 0) { note("Neue Granate nach der Welle", "#a2c0b4", 1.4); return; }
    if (T < S.nextOrb || T < S.diving) return;
    S.orbs--; S.nextOrb = T + 1.1;
    const start = camera.position.clone(), forward = new THREE.Vector3(0, 0, -1).applyQuaternion(camera.quaternion);
    let endpoint = start.clone();
    const points = [start.clone()];
    for (let i = 1; i <= 16; i++) {
      const q = i / 16;
      const p = start.clone().addScaledVector(forward, 36 * q).add(V(0, 6 * q - 14 * q * q, 0));
      const v = p.clone().sub(endpoint);
      const wall = raycast(endpoint, v);
      endpoint = wall !== null ? endpoint.clone().addScaledVector(v.normalize(), Math.max(0, wall - 0.24)) : p;
      points.push(endpoint.clone());
      if (wall !== null) break;
    }
    const duration = (points.length - 1) * 0.043;
    const m = new THREE.Mesh(new THREE.SphereGeometry(0.255, 16, 10), new THREE.MeshBasicMaterial({ color: new THREE.Color(0.9, 2.6, 3.2) }));
    scene.add(m);
    G.orbs.push({ endTime: T + duration + 0.25, pos: endpoint, points, start: T, duration, m });
    update();
  }
  function pulse() {
    for (let i = G.orbs.length - 1; i >= 0; i--) {
      const o = G.orbs[i];
      const f = clamp((T - o.start) / o.duration, 0, 0.99999) * (o.points.length - 1), idx = Math.floor(f);
      o.m.position.copy(o.points[idx]).lerp(o.points[idx + 1] || o.points[idx], f % 1);
      if (T < o.endTime) continue;
      G.orbs.splice(i, 1); scene.remove(o.m);
      let cash = 0, hits = 0;
      for (const e of [...infected.values()]) {
        const off = center(e).sub(o.pos);
        if (off.length() < 13 && clear(o.pos, center(e))) { hits++; cash += damage(e, Math.floor(150 * P.power(S.level)), off.length() > 0.01 ? off.normalize() : V(0, 1, 0), { blast: true, power: 2.5 }); }
      }
      const ice = new THREE.Color(0.44, 0.89, 0.99);
      puff(o.pos, ice, 1, 0.32, 19); puff(o.pos, new THREE.Color(1, 1, 1), 1, 0.42, 26);
      sparkBurst(o.pos, new THREE.Color(0.6, 1.8, 2.4), 60, 14);
      boomLight.position.copy(o.pos); boom = 1;
      SFX.pulse(o.pos);
      shake = Math.max(shake, 0.6 * clamp(1 - o.pos.distanceTo(player.p) / 40, 0, 1));
      if (hits > 0) note("Impuls   /   " + hits + " getroffen   ·   +" + cash + " CR", "#71e4fc", 1.4);
      update();
    }
  }
  function dive() {
    if (!active()) return;
    if (!S.running) { note("Erst sprinten, dann hechten", "#ffcb72", 1.5); return; }
    if (T < S.nextDive || player.air > 0) return;
    const ahead = V(-Math.sin(player.yaw), 0, -Math.cos(player.yaw));
    const motion = V(player.vel.x, 0, player.vel.z);
    if (motion.length() < 8) return;
    const ob = raycast(V(player.p.x, 2, player.p.z), ahead.clone().multiplyScalar(14));
    const room = ob !== null ? Math.max(0, ob - 1.6) : 14;
    if (room < 4) { note("Zu wenig Platz für den Sprung", "#ffcb72", 1.4); return; }
    S.nextDive = T + 3.2; S.diving = T + 0.68; S.nextFire = Math.max(S.nextFire, T + 0.68);
    diveStart = T;
    const v = ahead.multiplyScalar(Math.min(39, room / 0.29));
    player.vel.x = v.x; player.vel.z = v.z; player.vy = 28; player.air = 0.001;
    SFX.dive();
  }

  // Fundsache 13
  let reveal = null;
  function endDraw() {
    if (reveal) { const b = W.boxes[reveal.index - 1]; b.lid.object.matrix.copy(b.hinge); if (reveal.model) scene.remove(reveal.model); reveal = null; }
  }
  function finishBox() {
    if (!G.roll || T < G.roll.ends) return;
    const r = G.roll; G.roll = null;
    if (r.result === 0) {
      const dest = P.relocate(r.index, G.available);
      const old = W.boxes[r.index - 1];
      sparkBurst(old.pos.clone().add(V(0, 3, 0)), new THREE.Color(2, 1.2, 0.4), 40, 6);
      relocate(dest);
      note("Flick verschwindet  /  Kiste jetzt in " + P.rooms[P.boxes[dest - 1].room - 1].name, "#ffcb72", 3);
    }
  }
  function showDraw(dt) {
    const r = reveal; if (!r) return;
    const t = T - r.start;
    if (t >= 3.44) { endDraw(); return; }
    const b = W.boxes[r.index - 1];
    const alpha = clamp(Math.min(t / 0.42, (3.4 - t) / 0.38), 0, 1);
    b.lid.object.matrix.copy(M(b.hinge, A(-1.64 * (1 - (1 - alpha) ** 3), 0, 0)));
    const winner = t > 1.4;
    const n = winner ? r.result : 2 + (Math.floor(t * 5) % 6);
    if (n !== r.which) {
      if (r.model) scene.remove(r.model);
      r.which = n;
      r.model = n === 0 ? I.bear() : I.device(n, P.guns[n - 1].color, 0, null, 0, true);
      scene.add(r.model);
    }
    if (winner && !r.announced) {
      r.announced = true;
      if (n === 0) { note("Flick!   /   +750 CR zurück", "#ffcb72", 1.9); SFX.bear(); }
      else note(P.guns[n - 1].name + (r.payout > 0 ? "  /  Doppelt  ·  +375 CR" : "  /  Ausgerüstet"), "#ffcb72", 1.9);
      update();
    }
    let m = M(b.f, C(0, 3.42 + alpha * (2.44 + 0.09 * Math.sin(4 * t)), 0));
    m = n === 0 ? M(m, A(0, 0.43 * Math.sin(t * 4), -0.14)) : M(m, A(0, Math.PI * 0.5 + 0.35 * Math.sin(4 * t), 0), C(0, 0.12, 1.1));
    r.model.matrixAutoUpdate = false; r.model.matrix.copy(m);
  }

  // --- Interaktionen (E halten) --------------------------------------------
  let holdT = 0, holdTarget = null, holdLock = false;
  function findTarget() {
    if (!active()) return null;
    const p = player.p, fwd = V(-Math.sin(player.yaw), 0, -Math.cos(player.yaw));
    const list = [];
    const near = (o, r) => { const d = Math.hypot(p.x - o.x, p.z - o.z); const facing = (o.x - p.x) * fwd.x + (o.z - p.z) * fwd.z; return d < r && (facing > -1 || d < 3) ? d : null; };
    for (const w of W.windows) {
      if (!G.available[w.room] || w.amount >= P.planks || w.busy || T < w.touch) continue;
      const d = near(w.pos, 7); if (d !== null) list.push({ d, kind: "win", w, hold: 0.72, text: "Brett anbringen", sub: "Isolation " + w.tag + "   ·   " + w.amount + " von " + P.planks });
    }
    for (const g of W.gates) {
      if (g.open) continue;
      const d = near(g.pos, 9); if (d !== null) list.push({ d, kind: "gate", g, hold: 0.28, text: "Schleuse " + g.i + " öffnen", sub: g.door.price + " CR" });
    }
    for (const m of W.machines) {
      if (!G.available[m.cfg.room]) continue;
      const d = near(m.pos, 7.5); if (d === null) continue;
      const c = m.cfg;
      let sub = c.price + " CR";
      if (c.id === "forge") sub = "Stufe " + (S.level + 1) + "   ·   " + P.price(S.level) + " CR";
      else if (c.gun && S.owned[c.gun - 1]) sub = "Ausrüsten";
      else if (!c.gun && S.perks[c.id]) sub = "Aktiv";
      list.push({ d, kind: "machine", m, hold: 0.28, text: c.name, sub: c.desc + "   ·   " + sub });
    }
    const b = W.boxes[G.boxIndex - 1];
    if (!G.roll && T >= G.nextBoxAt && P.room(p.x, p.z) === b.cfg.room) { const d = near(b.pos, 7); if (d !== null) list.push({ d, kind: "box", b, hold: 0.42, text: "Fundsache 13", sub: "Ziehen   ·   " + P.boxCost + " CR   ·   12 % Bär" }); }
    list.sort((a, b) => a.d - b.d);
    return list[0] || null;
  }
  function trigger(t) {
    if (t.kind === "win") {
      const w = t.w;
      if (w.busy || w.amount >= P.planks || T < w.touch) return;
      w.touch = T + 0.68; w.freeAt = Math.max(w.freeAt, w.touch + 0.06);
      boards(w, w.amount + 1);
      const pl = w.planks[w.amount - 1];
      pl.batch.object.matrix.copy(M(pl.cf, C(0, 0, 1.2))); pl.anim = T;
      splinters(pl.cf, true); SFX.board(pos(pl.cf), true);
    } else if (t.kind === "gate") {
      const g = t.g;
      if (!permitted(g.pos) || !spend(g.door.price)) return;
      gate(g.i, true); access();
      note("Schleuse " + g.i + " geöffnet", "#c8ded6", 2.2);
      SFX.door(g.pos);
      sparkBurst(g.pos, new THREE.Color(2.4, 0.4, 0.2), 30, 6);
    } else if (t.kind === "machine") {
      const c = t.m.cfg;
      if (!permitted(t.m.pos, 9)) return;
      let info = c.name;
      if (c.gun) { if (!S.owned[c.gun - 1] && !spend(c.price)) return; S.owned[c.gun - 1] = true; S.gun = c.gun; refill(c.gun); }
      else if (c.id === "forge") { if (!spend(P.price(S.level))) return; S.level++; S.ammo.forEach((_, i) => refill(i + 1)); info = "Resonanz " + S.level + "  ·  Alle Waffen verstärkt und aufgefüllt"; }
      else {
        if (S.perks[c.id]) { note(c.name + " ist schon aktiv", "#c8ded6", 1.4); return; }
        if (!spend(c.price)) return;
        S.perks[c.id] = true;
        if (c.id === "vital") { S.max = 180; S.hp = 180; }
      }
      note(info, "#ffcb72", 3);
    } else if (t.kind === "box") {
      const b = t.b;
      if (G.roll || T < G.nextBoxAt || !permitted(b.pos, 8)) return;
      if (!spend(P.boxCost)) return;
      const result = P.draw(1 + Math.floor(Math.random() * 100));
      const duplicate = result > 0 && S.owned[result - 1];
      const payout = result === 0 ? P.boxCost : duplicate ? 375 : 0;
      S.credits += payout;
      G.roll = { index: b.id, result, ends: T + 3.45 };
      G.nextBoxAt = G.roll.ends + 0.2;
      endDraw();
      reveal = { index: b.id, result, start: T, payout };
      SFX.box();
      if (result !== 0) { S.owned[result - 1] = true; S.gun = result; refill(result); }
    }
    update();
  }

  // --- Eingabe --------------------------------------------------------------
  const keys = {};
  let held = false, kick = 0, muzzleT = 0, shake = 0, hurtFx = 0, boom = 0, diveStart = -100, speedBlend = 0, bobT = 0, nextStep = 0, locked = false, paused = false;
  const touchOnly = matchMedia("(pointer: coarse)").matches && !matchMedia("(pointer: fine)").matches;
  function lock() { try { const r = canvas.requestPointerLock(); if (r && r.catch) r.catch(() => {}); } catch (e) {} }
  document.addEventListener("pointerlockchange", () => {
    locked = document.pointerLockElement === canvas;
    paused = !locked && active() && pointerOk;
    $("pause").classList.toggle("on", paused);
    held = false; S.running = false;
  });
  let pointerOk = true;
  document.addEventListener("pointerlockerror", () => { pointerOk = false; });
  $("start").addEventListener("click", () => { SFX.init(); start(); lock(); });
  $("pause").addEventListener("click", () => { SFX.init(); lock(); });
  canvas.addEventListener("mousedown", (e) => {
    if (!active()) return;
    if (!locked && pointerOk) { lock(); return; }
    if (e.button === 0) held = true;
  });
  addEventListener("mouseup", (e) => { if (e.button === 0) held = false; });
  addEventListener("mousemove", (e) => {
    if (!active() || paused) return;
    if (!locked && pointerOk) return;
    player.yaw -= e.movementX * 0.0022; player.pitch = clamp(player.pitch - e.movementY * 0.0022, -1.45, 1.45);
  });
  addEventListener("keydown", (e) => {
    if (e.repeat) return;
    keys[e.code] = true;
    if ((G.phase === "lobby" || (G.phase === "over" && T - G.overAt > 2.2)) && e.code === "Enter") { SFX.init(); start(); lock(); return; }
    if (!active()) return;
    if (e.code === "ShiftLeft" || e.code === "ShiftRight") S.running = true;
    else if (e.code === "KeyC" || e.code === "ControlLeft") { e.preventDefault(); dive(); }
    else if (e.code === "KeyF") lightOn = !lightOn;
    else if (e.code === "KeyG") castOrb();
    else if (e.code === "KeyR") reload();
    else if (e.code === "KeyV") stab();
    else if (e.code === "KeyQ") { for (let i = 1; i <= P.guns.length; i++) { const k = (S.gun + i - 1) % P.guns.length + 1; if (S.owned[k - 1]) { S.gun = k; break; } } update(); }
    else if (/^Digit[1-7]$/.test(e.code)) { const g = +e.code.slice(5); if (S.owned[g - 1]) { S.gun = g; update(); } }
  });
  addEventListener("keyup", (e) => {
    keys[e.code] = false;
    if (e.code === "ShiftLeft" || e.code === "ShiftRight") S.running = false;
    if (e.code === "KeyE") holdLock = false;
  });
  addEventListener("blur", () => { held = false; S.running = false; for (const k in keys) keys[k] = false; });
  let lightOn = true;

  // --- Bewegung und Kollision -----------------------------------------------
  const blockers = W.solids.filter((s) => s.block);
  function collide(p) {
    const r = 1.15;
    for (let it = 0; it < 2; it++) for (const s of blockers) {
      if (gateOpen(s)) continue;
      if (p.y + 0.4 > s.max.y) continue;
      const cx = clamp(p.x, s.min.x, s.max.x), cz = clamp(p.z, s.min.z, s.max.z);
      const dx = p.x - cx, dz = p.z - cz, d2 = dx * dx + dz * dz;
      if (d2 < r * r) {
        if (d2 > 1e-8) { const d = Math.sqrt(d2), k = (r - d) / d; p.x += dx * k; p.z += dz * k; }
        else { const ox = Math.min(p.x - s.min.x, s.max.x - p.x), oz = Math.min(p.z - s.min.z, s.max.z - p.z); if (ox < oz) p.x = p.x - s.min.x < s.max.x - p.x ? s.min.x - r : s.max.x + r; else p.z = p.z - s.min.z < s.max.z - p.z ? s.min.z - r : s.max.z + r; }
      }
    }
  }
  function move(dt) {
    const f = (keys.KeyW ? 1 : 0) - (keys.KeyS ? 1 : 0), s = (keys.KeyD ? 1 : 0) - (keys.KeyA ? 1 : 0);
    if (!locked) player.yaw += ((keys.ArrowLeft ? 1 : 0) - (keys.ArrowRight ? 1 : 0)) * dt * 2.4;
    const fwd = V(-Math.sin(player.yaw), 0, -Math.cos(player.yaw)), right = V(-fwd.z, 0, fwd.x);
    const wish = fwd.multiplyScalar(f).addScaledVector(right, s);
    if (wish.lengthSq() > 1) wish.normalize();
    const speed = speedOf();
    if (player.air > 0) {
      player.air += dt; player.vy -= 196.2 * dt;
      player.p.y += player.vy * dt;
      if (player.p.y <= 0) { player.p.y = 0; player.air = 0; player.vy = 0; player.vel.multiplyScalar(0.35); SFX.step(true); shake = Math.max(shake, 0.25); }
    } else {
      const k = 1 - Math.exp(-dt * 14);
      player.vel.x += (wish.x * speed - player.vel.x) * k;
      player.vel.z += (wish.z * speed - player.vel.z) * k;
    }
    player.p.x += player.vel.x * dt; player.p.z += player.vel.z * dt;
    collide(player.p);
    const moving = Math.hypot(player.vel.x, player.vel.z) > 2 && player.air === 0;
    if (moving) { bobT += dt * Math.hypot(player.vel.x, player.vel.z) * 0.55; if (T > nextStep) { SFX.step(S.running); nextStep = T + (S.running ? 0.28 : 0.42); } }
    return moving;
  }

  // --- Licht-Pool -----------------------------------------------------------
  function lights(dt) {
    const age = T - G.nightfall;
    const dim = clamp(Math.min(age / 0.8, (6 - age) / 1.8), 0, 1);
    ceilingMat.color.setScalar(1 - 0.9 * dim);
    for (const c of cones) { c.m.material.uniforms.power.value = c.l.power / Math.max(0.01, c.l.base) * (c.l.base > 1 ? 1.3 : 1); c.m.material.uniforms.time.value = T; }
    for (const l of W.lights) {
      if (l.ceiling) {
        let k = 1 - 0.93 * dim;
        if (l.stutter !== undefined) { const n = Math.sin(T * 0.37 + l.stutter) * Math.sin(T * 1.13 + l.stutter * 2); if (n > 0.93) k *= Math.sin(T * 60) > 0 ? 0.15 : 1; }
        l.power = l.base * k;
      }
    }
    for (const f of W.flicker) {
      const on = Math.sin(T * 0.57 * 7 + f.seed) * Math.sin(T * 3.1 + f.seed * 2) > 0.2;
      const k = on ? 1 : 0.08;
      f.light.power = f.light.base * k * (1 - 0.6 * dim); f.mat.color.setScalar(k);
    }
    for (const a of W.alarms) a.power = a.base * (0.45 + 0.3 * Math.sin(3 * T)) * (1 + dim * 1.6);
    W.sparks.forEach((s) => {
      const spark = Math.sin(T * 1.72 + s.i * 3.86) > 0.954;
      s.light.power = spark ? 1.65 : 0.03; s.mat.color.setScalar(spark ? 1 : 0.12);
      if (spark && Math.random() < 0.25) { sparkBurst(s.pos, new THREE.Color(2.5, 1.5, 0.6), 2, 3); if (Math.random() < 0.1) SFX.spark(s.pos); }
    });
    // Die wichtigsten Quellen in der Nähe bekommen echte Lichter
    const eye = camera.position;
    const scored = [];
    for (const l of W.lights) {
      if (l.power <= 0.02) continue;
      const d = l.pos.distanceTo(eye);
      const s = l.power * l.range / (1 + d * d / 900);
      if (d < 75) scored.push([s, l]);
    }
    scored.sort((a, b) => b[0] - a[0]);
    const chosen = new Set(scored.slice(0, POOL).map((x) => x[1]));
    for (const slot of pool) if (slot.src && !chosen.has(slot.src)) slot.src = null;
    const taken = new Set(pool.map((s) => s.src).filter(Boolean));
    for (const l of chosen) if (!taken.has(l)) { const free = pool.find((s) => !s.src); if (free) free.src = l; }
    for (const slot of pool) {
      const l = slot.src;
      if (!l) { slot.l.intensity = 0; continue; }
      slot.l.position.copy(l.pos); slot.l.color.copy(l.color);
      slot.l.distance = l.range * (l.spot ? 1.55 : 1.4); slot.l.intensity = l.power * (l.spot ? 7.5 : 3.0);
    }
  }

  // --- Hauptschleife ----------------------------------------------------------
  await step("Die Nacht beginnt …");
  access(); resetWindows(); relocate(1); update();
  $("loading").classList.add("done");
  if (touchOnly) $("mobile").classList.add("on");
  let device = null, devKey = "", knifeAt = -10, boostHTML = "";
  const knife = I.knife(); knife.visible = false; camera.add(knife);
  skins();
  let last = performance.now();
  let groanAt = 0, heartAt = 0;
  const torchAim = new THREE.Quaternion();
  const tmpQ = new THREE.Quaternion();

  let perfN = 0, perfT = 0, ratio = renderer.getPixelRatio();
  function frame(now) {
    requestAnimationFrame(frame);
    const raw = (now - last) / 1000;
    let dt = Math.min(0.05, raw); last = now;
    if (!window.__test) { perfN++; perfT += raw; if (perfT > 2.5) { const ms = perfT / perfN * 1000; if (ms > 24 && ratio > 0.6) { ratio = Math.max(0.6, ratio - 0.2); renderer.setPixelRatio(ratio); composer.setPixelRatio(ratio); composer.setSize(innerWidth, innerHeight); bloom.resolution.set(innerWidth * ratio, innerHeight * ratio); } perfN = 0; perfT = 0; } }
    if (paused) dt = 0;
    tick(dt, now);
    composer.render();
  }
  function tick(dt, now) {
    T += dt;
    grade.uniforms.time.value = now / 1000;
    const play = active();

    if (play) {
      const moving = move(dt);
      speedBlend += ((S.running && moving ? 1 : 0) - speedBlend) * (1 - Math.exp(-dt * 9));
      // Server-Takt
      if (S.reloading) {
        if (S.gun !== S.reloadGun) S.reloading = 0;
        else if (T >= S.reloading) {
          const am = S.ammo[S.gun - 1], take = Math.min(P.guns[S.gun - 1].mag - am.mag, am.res);
          am.mag += take; am.res -= take; S.reloading = 0; SFX.reload(S.gun, 1); update();
        }
      }
      if (T - S.lastHit > 5) S.hp = Math.min(S.max, S.hp + dt * 9);
      pulse();
      if (G.roll) finishBox();
      if (G.phase === "pause" && T >= G.untilTime) waveStart();
      if (G.phase === "fight") {
        if (G.remaining + G.count === 0) cleared();
        else {
          G.spawnTimer -= dt;
          if (G.remaining > 0 && G.count < Math.min(40, 14 + 2 * G.wave + 2) && G.spawnTimer <= 0) G.spawnTimer = addEnemy() ? Math.max(0.33, 1.47 - G.wave * 0.076) : 0.14;
          think(Math.min(dt, 0.095));
        }
      }
      if (held && !S.reloading && T - diveStart > 0.68) emit(new THREE.Vector3(0, 0, -1).applyQuaternion(camera.quaternion));
      // E halten
      const tgt = findTarget();
      if (!tgt || !holdTarget || tgt.kind !== holdTarget.kind || (tgt.w || tgt.g || tgt.m || tgt.b) !== (holdTarget.w || holdTarget.g || holdTarget.m || holdTarget.b)) holdT = 0;
      holdTarget = tgt;
      if (tgt && keys.KeyE && !holdLock) { holdT += dt / tgt.hold; if (holdT >= 1) { trigger(tgt); holdT = 0; if (tgt.kind !== "win") holdLock = true; } }
      else if (!keys.KeyE) holdT = 0;
      $("prompt").classList.toggle("on", !!tgt);
      if (tgt) { $("promptText").textContent = tgt.text; $("promptSub").textContent = tgt.sub; $("ring").style.setProperty("--p", holdT); }
      if (Math.floor(T * 5) !== Math.floor((T - dt) * 5)) update();
    } else if (G.phase === "over") {
      $("prompt").classList.remove("on");
      if (Math.floor(T * 2) !== Math.floor((T - dt) * 2)) update();
    }

    // Figuren
    const eye = camera.position;
    let closest = 100, boss = null;
    for (const e of infected.values()) {
      const a = actors.get(e.id); if (!a) continue;
      a.goal.set(e.x, 0, e.z); a.yaw = e.yaw; a.stage = e.stage; a.health = e.hp / e.max;
      a.scream = Math.max(0, (a.scream || 0) - dt * 2);
      a.animate(dt, eye, T);
      const d = a.pos.distanceTo(eye);
      closest = Math.min(closest, d);
      if (e.kind === 3) boss = e;
      if (G.phase === "fight" && T > e.groan) { e.groan = T + (e.kind === 2 ? 2 : 3.5) + Math.random() * 5; if (d < 45) SFX.groan(V(e.x, 5, e.z), e.kind); }
    }
    for (let i = fallen.length - 1; i >= 0; i--) if (fallen[i].fall(dt)) { fallen[i].dispose(); fallen.splice(i, 1); }
    I.updateGibs(scene, dt);
    if (play) updateDrops(dt);
    $("boss").classList.toggle("on", !!boss);
    if (boss) $("bossBar").style.width = 100 * boss.hp / boss.max + "%";
    SFX.tension(play && G.phase === "fight" ? clamp((25 - closest) / 20, 0, 1) : 0);
    // Herzschlag bei wenig Leben
    const low = play ? clamp((45 - S.hp) / 35, 0, 1) : 0;
    if (low > 0 && T > heartAt) { SFX.heart(0.4 + low * 0.6); heartAt = T + 1.05 - low * 0.35; }

    // Kamera
    if (play || G.phase === "over") {
      const dip = clamp(Math.min((T - diveStart) / 0.16, (0.68 - T + diveStart) / 0.3), 0, 1);
      const dipS = dip * dip * (3 - 2 * dip);
      const deathK = G.phase === "over" ? clamp((T - G.overAt) / 1.2, 0, 1) : 0;
      const eyeH = 4.9 - 1.57 * dipS - deathK * 4.3 + Math.sin(bobT * 2) * 0.09 * (play ? 1 : 0);
      camera.position.set(player.p.x + Math.sin(bobT) * 0.05, player.p.y + eyeH, player.p.z);
      shake *= Math.exp(-dt * 6);
      camera.rotation.set(player.pitch + rnd(shake * 0.02) + deathK * 0.9, player.yaw + rnd(shake * 0.02), rnd(shake * 0.01) + deathK * 0.6 - speedBlend * Math.sin(bobT) * 0.01);
      camera.fov = 76 + speedBlend * 6 + dipS * 3;
    } else {
      // Menü: langsame Kamerafahrt durch die Notaufnahme
      const t = now / 1000;
      camera.position.set(11 + 3 * Math.sin(t * 0.15), 7, 19);
      camera.lookAt(-3, 6, -9);
      camera.fov = 69;
      if (!preview) { preview = I.new(scene, 17, 1, V(10, 0, 9)); }
      const p = V(10 + Math.sin(t * 0.25) * 1.45, 0, 9 + Math.cos(t * 0.41) * 1.8);
      preview.goal.copy(p);
      preview.yaw = Math.atan2(p.x - camera.position.x, p.z - camera.position.z);
      preview.animate(dt || 0.016, camera.position, t);
    }
    camera.updateProjectionMatrix();
    camera.updateMatrixWorld();
    SFX.listen(camera);

    // Taschenlampe folgt mit leichter Verzögerung
    torchAim.slerp(camera.quaternion, 1 - Math.exp(-dt * 16));
    if (!play && G.phase !== "over") torchAim.copy(camera.quaternion);
    torch.position.copy(camera.localToWorld(V(0.28, -0.12, -0.3)));
    torch.target.position.copy(torch.position).add(V(0, 0, -10).applyQuaternion(torchAim));
    torch.target.updateMatrixWorld();
    const battery = 0.94 + 0.06 * Math.sin(T * 0.7) * Math.sin(T * 2.3);
    const torchFlick = Math.sin(T * 0.13) > 0.985 ? (Math.sin(T * 70) > 0 ? 0.2 : 1) : 1;
    torch.intensity = (play && lightOn) ? 2.4 * battery * torchFlick : 0;
    bounce.position.copy(camera.position);
    bounce.intensity = play ? (lightOn ? 0.35 : 0.15) : 0.9;
    dustMat.uniforms.time.value = now / 1000;
    dustMat.uniforms.center.value.copy(camera.position);
    dustMat.uniforms.dir.value.set(0, 0, -1).applyQuaternion(torchAim);
    dustMat.uniforms.torch.value = torch.intensity / 2.4;

    // Waffe in der Hand
    if (play) {
      const rank = P.rank(S.best);
      const key = S.gun + ":" + S.level + ":" + rank;
      if (key !== devKey) {
        if (device) camera.remove(device);
        device = I.device(S.gun, P.guns[S.gun - 1].color, S.level, rank > 0 ? P.medals[rank - 1][2] : null, rank);
        camera.add(device); devKey = key;
      }
      kick *= Math.exp(-dt * 15);
      const pistol = S.gun === 1, pace = speedBlend, low_ = clamp(Math.min((T - diveStart) / 0.16, (0.68 - T + diveStart) / 0.3), 0, 1);
      const bob = Math.sin(bobT * 1.0) * 0.043 * (0.4 + pace);
      const x = pistol ? 0.535 : 0.72, y = pistol ? -0.445 : -0.644, z = pistol ? -1.27 : -1.82;
      const rl = S.reloading ? Math.sin(Math.PI * clamp((T - S.reloadStart) / (S.reloading - S.reloadStart), 0, 1)) : 0;
      const kn = clamp((T - knifeAt) / 0.42, 0, 1), ks = kn < 1 ? Math.sin(Math.PI * kn) : 0;
      device.position.set(x + bob + 0.15 * ks, y + 0.012 * Math.sin(3 * T) - pace * 0.18 - low_ * 0.84 - Math.abs(Math.cos(bobT)) * 0.02 - rl * 0.32 - ks * 0.55, z + kick * 0.145);
      device.rotation.set(kick * 0.118 - 0.21 * pace + rl * 0.55, 0.12 + 0.38 * pace, -0.16 * pace + 0.01 * Math.sin(T * 2) + rl * 0.75, "XYZ");
      // Messerstich von rechts nach links quer durchs Bild
      knife.visible = kn < 1;
      if (kn < 1) {
        const e = kn < 0.3 ? kn / 0.3 : 1 - (kn - 0.3) / 0.7 * 0.3;
        knife.position.set(0.9 - 1.4 * e, -0.55 + 0.2 * Math.sin(Math.PI * e), -1.5 + 0.2 * e);
        knife.rotation.set(-0.1, 0.9 - 1.3 * e, 0.6 - 0.9 * e, "YXZ");
      }
      device.visible = true;
    } else if (device) device.visible = false;
    muzzleT *= Math.exp(-dt * 30);
    if (device && muzzleT > 0.15) { flashSprite.visible = true; flashSprite.position.copy(device.position).add(device.userData.muzzle.clone().applyEuler(device.rotation)); flashSprite.scale.setScalar(0.5 + muzzleT * 0.6); flashSprite.material.rotation = Math.random() * 6; flashSprite.material.color.copy(KIT.col(P.guns[S.gun - 1].color)).multiplyScalar(3.5); } else flashSprite.visible = false;
    flashLight.intensity = muzzleT * 9;
    boom *= Math.exp(-dt * 5);
    boomLight.intensity = boom * 14;

    // Effekte
    lights(dt);
    showDraw(dt);
    sparks.update(dt); gore.update(dt);
    for (let i = beams.length - 1; i >= 0; i--) {
      const b = beams[i]; b.t += dt;
      const k = b.t / b.life;
      if (k >= 1) { scene.remove(b.m); b.m.geometry.dispose(); b.m.material.dispose(); beams.splice(i, 1); continue; }
      b.m.material.opacity = 1 - k;
      if (b.goal) b.m.scale.setScalar(b.from + (b.goal - b.from) * (1 - (1 - k) ** 2));
    }
    for (const m of pools) { const u = m.userData; u.t += dt; m.scale.setScalar(Math.max(0.1, u.goal * (1 - Math.exp(-u.t * 1.2)))); }
    for (const w of W.windows) for (const pl of w.planks) if (pl.anim !== undefined) {
      const k = clamp((T - pl.anim) / 0.18, 0, 1);
      pl.batch.object.matrix.copy(M(pl.cf, C(0, 0, 1.2 * (1 - k) ** 2)));
      if (k >= 1) pl.anim = undefined;
    }
    const rm = new THREE.Matrix4();
    W.rain.forEach((r, i) => {
      const y = ((((pos(r.cf).y - 4.2 - T * r.speed) % 8.4) + 8.4) % 8.4) + 4.2 - pos(r.cf).y;
      rm.copy(M(C(0, y, 0), r.cf, new THREE.Matrix4().makeScale(1, r.len, 1)));
      rainMesh.setMatrixAt(i, rm);
    });
    rainMesh.instanceMatrix.needsUpdate = true;

    // Oberfläche
    if (play) {
      if (G.phase === "pause") { $("waveNum").textContent = G.wave + 1; $("waveInfo").textContent = (G.wave === 0 ? "BEREIT MACHEN" : "PAUSE") + "   ·   " + Math.max(0, Math.ceil(G.untilTime - T)) + " s"; }
      else { $("waveNum").textContent = G.wave; $("waveInfo").textContent = (G.wave % 5 === 0 ? "KOLOSS   ·   " : "") + (G.count + G.remaining) + " ÜBRIG"; }
      const room = P.rooms[P.room(player.p.x, player.p.z) - 1];
      $("room").textContent = room.name; $("room").style.color = "#" + room.color;
      let hint = "";
      if (T < S.protect && G.wave > 0) hint = "Schutz   ·   " + Math.ceil(S.protect - T) + " s";
      else if (G.wave === 0) hint = "E halten   /   Fenster verbarrikadieren";
      else if (G.phase === "pause" && G.wave === 1) hint = "Bretter sind kostenlos   /   G Impulsgranate";
      else if (G.phase === "pause" && G.wave === 2) hint = "Schleuse 600 CR   /   Kiste 750 CR";
      else if (G.phase === "pause") hint = "Resonator im OP   ·   " + P.price(S.level) + " CR";
      else if (S.reloading) hint = "Nachladen …";
      else if (S.ammo[S.gun - 1].mag === 0 && S.ammo[S.gun - 1].res === 0) hint = "Keine Munition   ·   Q Waffe wechseln";
      else if (S.ammo[S.gun - 1].mag <= P.guns[S.gun - 1].mag * 0.25) hint = "R   Nachladen";
      $("hint").textContent = hint; $("hint").classList.toggle("on", !!hint && !holdTarget);
      $("heat").style.width = (S.reloading ? 100 * clamp((T - S.reloadStart) / (S.reloading - S.reloadStart), 0, 1) : 100 * S.ammo[S.gun - 1].mag / P.guns[S.gun - 1].mag) + "%";
      $("hpBar").style.width = (100 * S.hp / S.max) + "%";
      $("hpText").textContent = Math.ceil(S.hp) + " / " + S.max;
      let bh = "";
      if (T < S.boost.kill) bh += `<span style="--c:#FF4A3A">TODESSTOSS ${Math.ceil(S.boost.kill - T)}</span>`;
      if (T < S.boost.cash) bh += `<span style="--c:#FFD24A">DOPPELSOLD ${Math.ceil(S.boost.cash - T)}</span>`;
      if (bh !== boostHTML) { $("boosts").innerHTML = bh; boostHTML = bh; }
    }
    if (T > noteTimer) $("note").classList.remove("on");
    if (T > dmgTimer) $("dmg").classList.remove("on");
    $("cross").classList.toggle("hit", T - hitAt < 0.15);
    $("cross").classList.toggle("crit", T - hitAt < 0.15 && critical);
    hurtFx *= Math.exp(-dt * 3);
    grade.uniforms.hurt.value = hurtFx;
    grade.uniforms.low.value = low;
    grade.uniforms.dead.value = G.phase === "over" ? clamp((T - G.overAt) / 1.5, 0, 1) : 0;
    grade.uniforms.flash.value = muzzleT * 0.05 + boom * 0.2;
  }

  addEventListener("resize", () => {
    renderer.setSize(innerWidth, innerHeight, false);
    composer.setSize(innerWidth, innerHeight);
    camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix();
    grade.uniforms.res.value.set(innerWidth, innerHeight);
  });
  requestAnimationFrame(frame);
  window.__game = { sim: (sec) => { let n = performance.now(); for (let i = 0; i < sec / 0.05; i++) { n += 50; tick(0.05, n); } }, look: (x, z, yaw, pitch) => { player.p.set(x, 0, z); player.yaw = yaw; player.pitch = pitch || 0; }, fire: (on) => { held = on; }, G, S, player, W, camera, scene, renderer, start, T: () => T, infected, emit, castOrb, stab, spawnDrop, reload, trigger: () => holdTarget && trigger(holdTarget) };
})();

// Klang: alles wird mit der Web Audio API erzeugt, keine Sounddateien nötig.
const SFX = { ctx: null, on: false };
(function () {
  let ctx, master, dry, wet, noise;
  function impulse(sec, decay) {
    const len = Math.floor(ctx.sampleRate * sec), b = ctx.createBuffer(2, len, ctx.sampleRate);
    for (let c = 0; c < 2; c++) { const d = b.getChannelData(c); for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, decay); }
    return b;
  }
  SFX.init = function () {
    if (ctx) { if (ctx.state === "suspended") ctx.resume(); return; }
    try { ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch (e) { return; }
    SFX.ctx = ctx;
    const comp = ctx.createDynamicsCompressor(); comp.threshold.value = -14; comp.ratio.value = 4;
    master = ctx.createGain(); master.gain.value = 0.9;
    master.connect(comp); comp.connect(ctx.destination);
    dry = ctx.createGain(); dry.connect(master);
    const verb = ctx.createConvolver(); verb.buffer = impulse(2.8, 2.6);
    wet = ctx.createGain(); wet.gain.value = 0.42; wet.connect(verb); verb.connect(master);
    noise = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
    const d = noise.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    SFX.on = true;
    ambience();
  };
  const now = () => ctx.currentTime;
  function out(node, p, send = 0.5) {
    // Optional räumlich (HRTF), dazu ein Anteil in den Hall
    let last = node;
    if (p) {
      const pan = ctx.createPanner(); pan.panningModel = "HRTF"; pan.distanceModel = "inverse"; pan.refDistance = 5; pan.rolloffFactor = 1.3;
      pan.positionX.value = p.x; pan.positionY.value = p.y; pan.positionZ.value = p.z;
      node.connect(pan); last = pan;
    }
    last.connect(dry);
    const s = ctx.createGain(); s.gain.value = send; last.connect(s); s.connect(wet);
  }
  function env(g, t, a, peak, dec) { g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(peak, t + a); g.gain.exponentialRampToValueAtTime(0.0001, t + a + dec); }
  function burst(t, dur, type, freq, q, peak, p, send, rate) {
    const src = ctx.createBufferSource(); src.buffer = noise; src.playbackRate.value = rate || 1;
    const f = ctx.createBiquadFilter(); f.type = type; f.frequency.value = freq; f.Q.value = q;
    const g = ctx.createGain(); env(g, t, 0.003, peak, dur);
    src.connect(f); f.connect(g); out(g, p, send);
    src.start(t, Math.random()); src.stop(t + dur + 0.1);
    return f;
  }
  function tone(t, type, f0, f1, dur, peak, p, send, attack) {
    const o = ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(f0, t); if (f1) o.frequency.exponentialRampToValueAtTime(f1, t + dur);
    const g = ctx.createGain(); env(g, t, attack || 0.004, peak, dur);
    o.connect(g); out(g, p, send); o.start(t); o.stop(t + dur + (attack || 0) + 0.1);
    return o;
  }
  SFX.listen = function (cam) {
    if (!ctx) return;
    const l = ctx.listener, p = cam.position, f = new THREE.Vector3(0, 0, -1).applyQuaternion(cam.quaternion), u = new THREE.Vector3(0, 1, 0).applyQuaternion(cam.quaternion);
    if (l.positionX) { l.positionX.value = p.x; l.positionY.value = p.y; l.positionZ.value = p.z; l.forwardX.value = f.x; l.forwardY.value = f.y; l.forwardZ.value = f.z; l.upX.value = u.x; l.upY.value = u.y; l.upZ.value = u.z; }
    else { l.setPosition(p.x, p.y, p.z); l.setOrientation(f.x, f.y, f.z, u.x, u.y, u.z); }
  };
  SFX.shot = function (gun) {
    if (!ctx) return; const t = now();
    const pitch = [1.25, 1.05, 0.7, 1.4, 0.95, 0.8, 1.1][gun - 1];
    burst(t, 0.09, "highpass", 2400 * pitch, 0.7, 0.5, null, 0.25);
    burst(t, 0.22 / pitch, "lowpass", 1800 * pitch, 0.8, 0.9, null, 0.8);
    tone(t, "sine", 150 * pitch, 38, 0.18, 0.9, null, 0.3);
    if (gun === 2 || gun === 7) tone(t, "sawtooth", 900, 2400, 0.12, 0.12, null, 0.3);
    if (gun === 3) burst(t + 0.02, 0.4, "lowpass", 600, 1, 0.6, null, 1);
  };
  SFX.groan = function (p, kind) {
    if (!ctx) return; const t = now();
    const f0 = kind === 3 ? 42 + Math.random() * 8 : kind === 2 ? 95 + Math.random() * 30 : 62 + Math.random() * 22;
    const dur = kind === 2 ? 0.7 : 1.2 + Math.random() * 0.8;
    const o = ctx.createOscillator(); o.type = "sawtooth"; o.frequency.setValueAtTime(f0, t); o.frequency.linearRampToValueAtTime(f0 * (0.8 + Math.random() * 0.5), t + dur);
    const lfo = ctx.createOscillator(); lfo.frequency.value = 5 + Math.random() * 6; const lg = ctx.createGain(); lg.gain.value = f0 * 0.08; lfo.connect(lg); lg.connect(o.frequency);
    const g = ctx.createGain(); env(g, t, 0.15, kind === 3 ? 0.9 : 0.55, dur);
    const mix = ctx.createGain(); mix.gain.value = 1;
    for (const [fr, q, amt] of [[420, 6, 1], [880 + Math.random() * 300, 8, 0.6], [2400, 4, 0.2]]) {
      const b = ctx.createBiquadFilter(); b.type = "bandpass"; b.frequency.value = fr * (kind === 3 ? 0.7 : 1); b.Q.value = q; const bg = ctx.createGain(); bg.gain.value = amt;
      o.connect(b); b.connect(bg); bg.connect(mix);
    }
    mix.connect(g); out(g, p, 0.6);
    // Rauer Atem dazu
    const src = ctx.createBufferSource(); src.buffer = noise; const nf = ctx.createBiquadFilter(); nf.type = "bandpass"; nf.frequency.value = 700; nf.Q.value = 1.5; const ng = ctx.createGain(); env(ng, t, 0.2, 0.25, dur);
    src.connect(nf); nf.connect(ng); out(ng, p, 0.6); src.start(t, Math.random()); src.stop(t + dur + 0.3);
    o.start(t); lfo.start(t); o.stop(t + dur + 0.3); lfo.stop(t + dur + 0.3);
  };
  SFX.scream = function (p) {
    if (!ctx) return; const t = now();
    const o = ctx.createOscillator(); o.type = "sawtooth"; o.frequency.setValueAtTime(300, t); o.frequency.exponentialRampToValueAtTime(820, t + 0.25); o.frequency.exponentialRampToValueAtTime(380, t + 0.9);
    const b = ctx.createBiquadFilter(); b.type = "bandpass"; b.frequency.value = 1400; b.Q.value = 2;
    const g = ctx.createGain(); env(g, t, 0.05, 0.4, 0.9);
    o.connect(b); b.connect(g); out(g, p, 0.9); o.start(t); o.stop(t + 1.1);
    burst(t, 0.9, "bandpass", 2500, 1.2, 0.25, p, 0.9);
  };
  SFX.board = function (p, fixed) {
    if (!ctx) return; const t = now();
    if (fixed) for (let i = 0; i < 3; i++) { burst(t + i * 0.13, 0.05, "bandpass", 1900, 3, 0.6, p, 0.5); tone(t + i * 0.13, "triangle", 320, 180, 0.06, 0.3, p, 0.4); }
    else { burst(t, 0.35, "bandpass", 900, 0.8, 0.9, p, 0.7); burst(t + 0.05, 0.5, "lowpass", 400, 1, 0.6, p, 0.7, 0.5); tone(t, "sawtooth", 140, 70, 0.3, 0.15, p, 0.5); }
  };
  SFX.hit = function (head) {
    if (!ctx) return; const t = now();
    burst(t, 0.08, "lowpass", 700, 2, 0.5, null, 0.2, 0.6);
    if (head) { tone(t, "sine", 1650, 1500, 0.12, 0.22, null, 0.3); burst(t, 0.15, "bandpass", 300, 1, 0.6, null, 0.3, 0.4); }
  };
  SFX.kill = function (p) { if (!ctx) return; const t = now(); burst(t, 0.35, "lowpass", 500, 3, 0.7, p, 0.5, 0.5); tone(t, "sine", 90, 40, 0.3, 0.4, p, 0.4); };
  SFX.cash = function () { if (!ctx) return; const t = now(); tone(t, "triangle", 1318, 0, 0.18, 0.12, null, 0.4); tone(t + 0.07, "triangle", 1760, 0, 0.3, 0.1, null, 0.5); };
  SFX.hurt = function () {
    if (!ctx) return; const t = now();
    tone(t, "sine", 110, 45, 0.35, 1, null, 0.3); burst(t, 0.25, "lowpass", 900, 1, 0.6, null, 0.4);
    tone(t + 0.05, "sine", 3100, 3000, 1.2, 0.03, null, 0.1, 0.05);
  };
  SFX.heart = function (k) { if (!ctx) return; const t = now(); tone(t, "sine", 62, 40, 0.14, 0.9 * k, null, 0.05); tone(t + 0.21, "sine", 55, 38, 0.16, 0.7 * k, null, 0.05); };
  SFX.round = function (boss) {
    // Tiefer Glockenschlag mit unharmonischen Obertönen, darunter ein schweres Brummen
    if (!ctx) return; const t = now();
    const base = boss ? 41 : 55;
    for (const [r, a, d] of [[1, 0.5, 6], [2.76, 0.25, 4], [5.4, 0.12, 2.5], [8.93, 0.07, 1.6], [0.5, 0.4, 7]]) tone(t, "sine", base * r, base * r * 0.995, d, a, null, 1.2, 0.01);
    tone(t, "sawtooth", base / 2, base / 2.2, 5, boss ? 0.25 : 0.12, null, 0.6, 1.2);
    if (boss) burst(t, 4, "lowpass", 180, 1, 0.6, null, 1);
  };
  SFX.pulse = function (p) { if (!ctx) return; const t = now(); tone(t, "sine", 120, 30, 0.9, 1, p, 0.8); burst(t, 0.9, "lowpass", 1200, 0.7, 0.9, p, 1); tone(t, "sine", 2200, 300, 0.6, 0.08, p, 0.8); };
  SFX.box = function () {
    // Verstimmte Spieluhr
    if (!ctx) return; const t = now();
    const notes = [659, 622, 587, 554, 523, 494, 466, 523, 659, 784, 740, 659];
    notes.forEach((f, i) => { tone(t + i * 0.12, "triangle", f * 0.997, 0, 0.5, 0.09, null, 0.8); tone(t + i * 0.12, "sine", f * 2.01, 0, 0.3, 0.03, null, 0.8); });
  };
  SFX.bear = function () { if (!ctx) return; const t = now(); tone(t, "sine", 420, 160, 1.2, 0.2, null, 1); tone(t + 0.1, "sine", 427, 150, 1.4, 0.15, null, 1); };
  SFX.buy = function () { if (!ctx) return; const t = now(); tone(t, "square", 220, 0, 0.12, 0.08, null, 0.3); tone(t + 0.1, "square", 330, 0, 0.2, 0.08, null, 0.4); };
  SFX.reload = function (gun, part) { if (!ctx) return; const t = now(); if (part === 0) { burst(t, 0.06, "bandpass", 1800, 4, 0.35, null, 0.15); burst(t + 0.09, 0.05, "bandpass", 900, 3, 0.3, null, 0.15); } else { burst(t, 0.05, "bandpass", 2400, 5, 0.45, null, 0.15); burst(t + 0.12, 0.08, "bandpass", 1300, 4, 0.5, null, 0.2); tone(t + 0.12, "square", 180, 120, 0.05, 0.05, null, 0.1); } };
  SFX.empty = function () { if (!ctx) return; const t = now(); burst(t, 0.03, "highpass", 3000, 2, 0.3, null, 0.1); };
  SFX.powerup = function () { if (!ctx) return; const t = now(); [392, 523, 659, 784].forEach((f, i) => tone(t + i * 0.08, "triangle", f, 0, 0.5, 0.12, null, 0.6)); tone(t, "sine", 98, 60, 1.2, 0.3, null, 0.8); };
  SFX.spawnDrop = function (p) { if (!ctx) return; const t = now(); tone(t, "sine", 880, 1320, 0.4, 0.1, p, 0.6); tone(t + 0.15, "sine", 1320, 0, 0.6, 0.06, p, 0.8); };
  SFX.deny = function () { if (!ctx) return; const t = now(); tone(t, "square", 110, 90, 0.25, 0.1, null, 0.2); };
  SFX.step = function (run) { if (!ctx) return; const t = now(); burst(t, 0.07, "lowpass", run ? 650 : 450, 1.2, run ? 0.35 : 0.22, null, 0.3, 0.7); };
  SFX.door = function (p) { if (!ctx) return; const t = now(); burst(t, 1.6, "lowpass", 300, 2, 0.8, p, 0.8, 0.3); tone(t, "sawtooth", 70, 55, 1.6, 0.2, p, 0.8, 0.1); burst(t + 1.4, 0.3, "bandpass", 1200, 2, 0.5, p, 0.8); };
  SFX.spark = function (p) { if (!ctx) return; const t = now(); burst(t, 0.12, "highpass", 3500, 1, 0.3, p, 0.4); };
  SFX.dive = function () { if (!ctx) return; const t = now(); burst(t, 0.3, "bandpass", 500, 1, 0.3, null, 0.2); burst(t + 0.32, 0.12, "lowpass", 300, 1, 0.8, null, 0.3); };
  // Dauerhafte Kulisse: tiefes Brummen, Lüftung, entfernte Geräusche
  let drone, droneGain;
  function ambience() {
    droneGain = ctx.createGain(); droneGain.gain.value = 0.0001; droneGain.gain.exponentialRampToValueAtTime(0.09, now() + 4);
    const lp = ctx.createBiquadFilter(); lp.type = "lowpass"; lp.frequency.value = 140;
    for (const f of [41.2, 41.7, 61.7]) { const o = ctx.createOscillator(); o.type = "sawtooth"; o.frequency.value = f; o.connect(lp); o.start(); }
    lp.connect(droneGain); droneGain.connect(master);
    const air = ctx.createBufferSource(); air.buffer = noise; air.loop = true;
    const bf = ctx.createBiquadFilter(); bf.type = "bandpass"; bf.frequency.value = 320; bf.Q.value = 0.6;
    const ag = ctx.createGain(); ag.gain.value = 0.05; air.connect(bf); bf.connect(ag); ag.connect(master); air.start();
    const lfo = ctx.createOscillator(); lfo.frequency.value = 0.07; const lg = ctx.createGain(); lg.gain.value = 140; lfo.connect(lg); lg.connect(bf.frequency); lfo.start();
    drone = { lp };
    (function distant() {
      setTimeout(() => {
        if (!SFX.on) return distant();
        const t = now(), r = Math.random();
        const p = new THREE.Vector3((Math.random() - 0.5) * 160, 6, (Math.random() - 0.5) * 160 - 30);
        if (r < 0.35) { burst(t, 0.6, "bandpass", 700 + Math.random() * 900, 6, 0.25, p, 1.5); tone(t, "triangle", 180 + Math.random() * 300, 0, 1.4, 0.06, p, 1.5); }
        else if (r < 0.6) SFX.groan(p, 1);
        else if (r < 0.75) { const o = ctx.createOscillator(); o.type = "sine"; o.frequency.setValueAtTime(900, t); o.frequency.linearRampToValueAtTime(600, t + 2); const g = ctx.createGain(); env(g, t, 0.4, 0.03, 2.2); o.connect(g); out(g, p, 2); o.start(t); o.stop(t + 3); }
        else burst(t, 2.2, "lowpass", 220, 1, 0.3, p, 1.5, 0.3);
        distant();
      }, 7000 + Math.random() * 14000);
    })();
  }
  SFX.tension = function (k) { if (drone) drone.lp.frequency.setTargetAtTime(140 + k * 260, now(), 0.5); };
})();

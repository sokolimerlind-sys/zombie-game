# Klangbibliothek für NACHTSCHICHT 4.0 – vollständig synthetisch erzeugt (eigene Arbeit,
# keine Fremdaufnahmen): Ambiente, Foley, Gegnerstimmen (Formantsynthese), Musik, Stinger.
# Ausgabe: assets/audio/*.ogg (Vorbis) + assets/audio/hoerprobe_flur.mp3
# Aufruf: python klang/synth.py   (numpy, scipy, ffmpeg)
import os, subprocess, numpy as np
from scipy import signal

SR = 44100
HIER = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HIER, '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1313)

# ---------- Werkzeuge ----------
def t_(sec): return np.arange(int(sec*SR))/SR
def noise(n): return rng.standard_normal(n)
def sos(kind, f, order=2):
    return signal.butter(order, f, btype=kind, fs=SR, output='sos')
def filt(x, kind, f, order=2): return signal.sosfilt(sos(kind, f, order), x, axis=-1)
def bp(x, lo, hi, order=2): return filt(x, 'bandpass', [lo, hi], order)
def brown(n):
    b = np.cumsum(noise(n)); b -= signal.sosfilt(sos('lowpass', 8), b); return b/np.max(np.abs(b)+1e-9)
def pink(n):
    w = noise(n); b, a = [0.049922035, -0.095993537, 0.050612699, -0.004408786], [1, -2.494956002, 2.017265875, -0.522189400]
    return signal.lfilter(b, a, w)
def env(n, a, d, shape=4):
    t = np.arange(n)/SR; e = np.minimum(1, t/max(a, 1e-4))*np.exp(-np.maximum(0, t-a)*shape/max(d, 1e-4)); return e
def norm(x, peak=.89):
    m = np.max(np.abs(x)); return x*(peak/m) if m > 0 else x
def softclip(x, drive=1.0): return np.tanh(x*drive)/np.tanh(drive)
def resonator(x, f, q):
    w0 = 2*np.pi*f/SR; alpha = np.sin(w0)/(2*q)
    b = [alpha, 0, -alpha]; a = [1+alpha, -2*np.cos(w0), 1-alpha]
    return signal.lfilter(b, a, x)
def ir(rt60, sec=None, damp=6000, pre=.012, early=6):
    sec = sec or rt60*1.1; n = int(sec*SR); t = np.arange(n)/SR
    h = noise(n)*np.exp(-t*6.91/rt60); h = filt(h, 'lowpass', damp)
    h[:int(pre*SR)] = 0
    for _ in range(early):
        k = int(rng.uniform(pre*.4, .06)*SR); h[k] += rng.uniform(.3, .8)*rng.choice([-1, 1])
    return h/np.sqrt(np.sum(h**2))
def reverb(x, rt60=1.2, wet=.25, damp=6000, stereo=False):
    if stereo:
        L = signal.fftconvolve(x, ir(rt60, damp=damp))[:len(x)]; R = signal.fftconvolve(x, ir(rt60, damp=damp))[:len(x)]
        return np.stack([x*(1-wet)+L*wet*3, x*(1-wet)+R*wet*3])
    y = signal.fftconvolve(x, ir(rt60, damp=damp))
    out = np.zeros(len(x)+int(rt60*SR)); out[:len(x)] += x*(1-wet); out[:len(y)][:len(out)] += (y*wet*3)[:len(out)]
    return out
def loopify(x, fade=2.0, add=False):
    # Nahtlose Schleife: Flächen werden übergeblendet, Rhythmus-Ausklang wird addiert
    n = int(fade*SR); a = x[..., :-n].copy(); tail = x[..., -n:]
    if add: a[..., :n] += tail
    else:
        w = np.linspace(0, 1, n); a[..., :n] = a[..., :n]*w + tail*(1-w)
    return a
def trim(x, thresh=1e-4):
    m = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), axis=0)
    idx = np.where(m > thresh*np.max(m))[0]
    return x[..., :idx[-1]+int(.02*SR)] if len(idx) else x
LIST = []
def save(name, x, kind, desc, q=5):
    x = np.asarray(x, dtype=np.float64)
    x = norm(x)
    data = (np.clip(x, -1, 1)*32767).astype('<i2')
    ch = 1 if x.ndim == 1 else 2
    raw = data.tobytes() if ch == 1 else data.T.copy().tobytes()
    path = os.path.join(OUT, name+'.ogg')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', str(ch), '-i', '-',
                    '-c:a', 'libvorbis', '-q:a', str(q), path], input=raw, check=True)
    LIST.append((name, kind, x.shape[-1]/SR, ch, desc))
    return x

# ---------- Ambiente ----------
def hum(sec=24):
    t = t_(sec+2); x = np.zeros_like(t)
    for h, a in ((1, .25), (2, 1), (3, .35), (4, .5), (6, .22), (8, .12), (10, .06)):
        x += a*np.sin(2*np.pi*50*h*t+rng.uniform(0, 6))
    x *= 1+.08*np.sin(2*np.pi*.13*t)
    buzz = signal.square(2*np.pi*100*t, .12)*.5; buzz = bp(buzz, 1800, 4200)*(.6+.4*np.sin(2*np.pi*.07*t))
    room = filt(pink(len(t)), 'lowpass', 320)*3
    x = .5*x/np.max(np.abs(x)) + .06*buzz + .25*room/np.max(np.abs(room))
    st = np.stack([x, np.roll(x, 300)+.02*filt(noise(len(t)), 'lowpass', 300)])
    return loopify(st)
def vent(sec=30):
    n = int((sec+2)*SR); t = np.arange(n)/SR
    rumble = filt(brown(n), 'lowpass', 140)*.9
    air = bp(noise(n), 500, 2200)*.12*(1+.3*np.sin(2*np.pi*.05*t))
    rattle = bp(noise(n), 160, 300)*.25*(np.sin(2*np.pi*.031*t) > .6)
    x = rumble+air+rattle
    st = np.stack([x, np.roll(x, 2200)])
    return loopify(st)
def rain(sec=30):
    n = int((sec+2)*SR); t = np.arange(n)/SR
    hiss = filt(noise(n), 'highpass', 900)*(.55+.25*filt(noise(n), 'lowpass', 2))
    hiss = filt(hiss, 'lowpass', 9000)*.35
    drops = np.zeros(n)
    for _ in range(int(sec*90)):
        k = rng.integers(0, n-6000); f = rng.uniform(1800, 5200); d = rng.uniform(.004, .02)
        m = int(d*SR*5); tt = np.arange(m)/SR
        drops[k:k+m] += rng.uniform(.05, .4)*np.sin(2*np.pi*f*tt*(1-tt*8))*np.exp(-tt/d)
    pane = np.zeros(n)
    for _ in range(int(sec*12)):
        k = rng.integers(0, n-8000); m = 4000; tt = np.arange(m)/SR
        pane[k:k+m] += rng.uniform(.2, .6)*np.sin(2*np.pi*rng.uniform(90, 180)*tt)*np.exp(-tt/.02)
    far = filt(brown(n), 'lowpass', 90)*.25
    L = hiss+drops*.6+pane*.5+far; R = np.roll(hiss, 5000)+np.roll(drops, 3100)*.6+np.roll(pane, 9000)*.5+far
    return loopify(np.stack([L, R]))
def thunder(sec=9, seed=0):
    r = np.random.default_rng(seed); n = int(sec*SR); t = np.arange(n)/SR
    crack = filt(noise(n), 'highpass', 700)*np.exp(-t/.09)*(t < .6)
    roll = np.zeros(n)
    for _ in range(7):
        c = r.uniform(.1, 5); w = r.uniform(.4, 1.6)
        roll += r.uniform(.4, 1)*np.exp(-((t-c)/w)**2)
    body = filt(brown(n), 'lowpass', 260)*roll*np.exp(-t/4)
    deep = filt(brown(n), 'lowpass', 70)*np.exp(-t/3.2)*1.4
    x = .35*crack+body+deep
    return np.stack([x, np.roll(x, 900)*.95])
def drip():
    n = int(.25*SR); tt = np.arange(n)/SR
    f = 1100+900*np.exp(-tt/.006)
    x = np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt/.03)
    return reverb(x, 1.8, .45, 4000)
def heartbeat():
    n = int(1.1*SR); x = np.zeros(n)
    for start, f0, a in ((0, 70, 1), (.28, 62, .7)):
        m = int(.16*SR); tt = np.arange(m)/SR
        f = f0*(1+.6*np.exp(-tt/.02))
        s = np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt/.045)*(1-np.exp(-tt/.004))
        k = int(start*SR); x[k:k+m] += a*s
    return filt(x, 'lowpass', 180)
def monitor():
    n = int(.42*SR); tt = np.arange(n)/SR
    x = (np.sin(2*np.pi*960*tt)+.15*np.sin(2*np.pi*1920*tt))*np.minimum(1, tt/.006)*np.exp(-np.maximum(0, tt-.14)/.03)
    return reverb(x, .9, .25, 7000)
def creak(sec=2.4):
    n = int(sec*SR); t = np.arange(n)/SR
    rate = 35+60*np.abs(np.sin(2*np.pi*.35*t))+20*filt(noise(n), 'lowpass', 3)
    ph = np.cumsum(rate)/SR; pulses = (np.diff(np.floor(ph), prepend=0) > 0).astype(float)
    pulses *= 1+.5*noise(n)
    src = pulses+.03*noise(n)
    x = resonator(src, 420, 12)+.7*resonator(src, 960, 14)+.4*resonator(src, 1730, 18)+.2*resonator(src, 2900, 20)
    x *= np.minimum(1, t/.15)*np.minimum(1, (sec-t)/.3)
    return reverb(x, 1.4, .3, 5000)
def flicker():
    n = int(.7*SR); t = np.arange(n)/SR; x = np.zeros(n)
    for c in (.02, .11, .15, .31, .38, .55):
        m = int(rng.uniform(.02, .06)*SR); k = int(c*SR); tt = np.arange(m)/SR
        z = signal.square(2*np.pi*100*tt, .2)*.4+filt(noise(m), 'highpass', 3000)*.6
        x[k:k+m] += z*np.hanning(m)
    return reverb(x, .8, .2)
def board():
    # Brett wird aus der Barrikade gerissen: Knarzen, Splittern, Holzresonanz
    n = int(1.4*SR); t = np.arange(n)/SR
    x = .5*creak(.5)[:int(.5*SR)]; x = np.pad(x, (0, n-len(x)))
    for c in (.42, .47, .5, .56):
        k = int(c*SR); m = int(.5*SR); tt = np.arange(m)/SR
        hit = sum(np.sin(2*np.pi*f*tt+rng.uniform(0, 6))*np.exp(-tt/d) for f, d in ((190, .12), (430, .07), (770, .05), (1320, .03)))
        x[k:k+m] += rng.uniform(.5, 1)*hit[:n-k]
    spl = filt(noise(n), 'highpass', 2500)*(np.exp(-np.abs(t-.48)/.05))*.8
    x += spl*(rng.random(n) > .7)
    return reverb(x, 1.1, .22, 6000)

# ---------- Schritte ----------
def step(kind, seed):
    r = np.random.default_rng(seed); n = int(.45*SR); t = np.arange(n)/SR
    thump = filt(noise(n), 'lowpass', 260)*np.exp(-t/.018)*1.4
    if kind == 'fliese':
        click = bp(noise(n), 2200, 6500)*np.exp(-np.maximum(0, t-.012)/.006)*(t > .012)*.7
        scuff = bp(noise(n), 900, 4000)*np.exp(-np.maximum(0, t-.04)/.05)*(t > .04)*.12*r.uniform(.5, 1.5)
        x = thump+click+scuff
    elif kind == 'metall':
        ring = sum(np.sin(2*np.pi*f*r.uniform(.96, 1.04)*t)*np.exp(-t/d) for f, d in ((520, .25), (1340, .18), (2470, .12), (3910, .08)))
        x = thump*1.3+ring*.22+bp(noise(n), 3000, 8000)*np.exp(-t/.01)*.4
    elif kind == 'wasser':
        spl = bp(noise(n), 900, 6000)*np.exp(-t/.07)*.9
        bub = np.zeros(n)
        for _ in range(6):
            k = r.integers(int(.01*SR), int(.15*SR)); m = int(.05*SR); tt = np.arange(m)/SR
            f = r.uniform(700, 1600)*(1+tt*14)
            bub[k:k+m] += np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-tt/.012)*.3
        x = thump*.8+spl+bub
    else:  # schleifen: Zombie zieht den Fuß
        drag = bp(noise(n), 400, 2600)*np.minimum(1, t/.08)*np.exp(-t/.2)*.6
        x = thump*.7+drag
    return reverb(x*r.uniform(.8, 1.1), .7, .18, 7000)

# ---------- Gegnerstimmen (Formantsynthese) ----------
VOW = {'a': (730, 1090, 2440, 3400), 'o': (450, 800, 2830, 3500), 'u': (320, 870, 2240, 3300),
       'e': (530, 1840, 2480, 3500), 'ae': (660, 1700, 2400, 3400)}
def glottal(f0, fry=.3, jitter=.03, shimmer=.2, seed=0):
    r = np.random.default_rng(seed); n = len(f0)
    j = 1+jitter*filt(r.standard_normal(n), 'lowpass', 40)*4
    ph = np.cumsum(f0*j)/SR
    saw = 2*(ph % 1)-1
    pulse = np.maximum(0, np.sin(np.pi*(ph % 1)))**3-.2
    src = .5*saw+.8*pulse
    k = np.floor(ph).astype(int)
    amp = 1+shimmer*filt(r.standard_normal(n), 'lowpass', 30)*3
    amp *= np.where(k % 2 == 0, 1, 1-fry)            # Strohbass: jeder zweite Puls schwächer
    return filt(src*amp, 'lowpass', 5000)
def formants(src, path, times, bw=(90, 110, 160, 220)):
    # path: Liste von Vokalen, times: Zeitpunkte 0..1 – Formanten gleiten dazwischen.
    # Zeitvariable Resonatoren: Koeffizienten je Block, Filterzustand läuft durch.
    n = len(src); out = np.zeros(n); seg = 256
    tt = np.linspace(0, 1, n)
    F = np.array([np.interp(tt, times, [VOW[v][i] for v in path]) for i in range(4)])
    gains = (1, .6, .25, .12)
    for i in range(4):
        zi = np.zeros(2)
        for s0 in range(0, n, seg):
            e = min(n, s0+seg); f = F[i, s0]; q = f/bw[i]
            w0 = 2*np.pi*f/SR; al = np.sin(w0)/(2*q)
            b = np.array([al, 0, -al])/(1+al); a = np.array([1, -2*np.cos(w0)/(1+al), (1-al)/(1+al)])
            y, zi = signal.lfilter(b, a, src[s0:e], zi=zi)
            out[s0:e] += y*gains[i]
    return out
def voice(sec, f0a, f0b, path, times, fry=.35, breath=.25, rough=1.6, seed=0, gurgle=0):
    r = np.random.default_rng(seed); n = int(sec*SR); t = np.arange(n)/SR
    f0 = f0a+(f0b-f0a)*(t/sec)**1.3+4*np.sin(2*np.pi*r.uniform(3, 6)*t)
    src = glottal(f0, fry, seed=seed)
    asp = bp(r.standard_normal(n), 800, 6000)*breath
    x = formants(src+asp*.4, path, times)+bp(r.standard_normal(n), 1500, 5000)*breath*.15
    if gurgle:
        g = (filt(r.standard_normal(n), 'lowpass', 25) > .3).astype(float)
        x *= 1-gurgle*.6*filt(g, 'lowpass', 40)
        x += gurgle*bp(r.standard_normal(n), 200, 1200)*filt(g, 'lowpass', 30)*.6
    a = np.minimum(1, t/.12)*np.minimum(1, (sec-t)/(.35*sec))**1.5
    x = softclip(norm(x*a)*rough, rough)
    return reverb(x, .9, .14, 6500)
def roar(sec=3.2, seed=0):
    a = voice(sec, 62, 48, ['ae', 'a', 'o'], [0, .4, 1], fry=.6, breath=.4, rough=3.2, seed=seed)
    b = voice(sec, 124, 96, ['ae', 'a', 'o'], [0, .4, 1], fry=.3, breath=.3, rough=2.4, seed=seed+1)
    n = min(len(a), len(b)); sub = filt(brown(n), 'lowpass', 80)*np.exp(-np.arange(n)/SR/1.4)*.5
    return a[:n]+.45*b[:n]+sub

# ---------- Musik ----------
def note(f, sec, kind='pad'):
    n = int(sec*SR); t = np.arange(n)/SR
    if kind == 'pad':
        x = sum(signal.sawtooth(2*np.pi*f*d*t+rng.uniform(0, 6)) for d in (.995, 1, 1.006))/3
    elif kind == 'bell':
        x = sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t/(sec*d)) for m, a, d in ((1, 1, .5), (2.76, .4, .25), (5.4, .2, .1), (8.9, .1, .05)))
    elif kind == 'sub':
        x = np.sin(2*np.pi*f*t)
    return x
def drum(f0=60, sec=.7, click=.4):
    n = int(sec*SR); t = np.arange(n)/SR
    f = f0*(1+2.2*np.exp(-t/.03))
    return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/(sec*.3))+click*filt(noise(n), 'bandpass', [1500, 5000])*np.exp(-t/.008)
def place(buf, x, at):
    k = int(at*SR); m = min(x.shape[-1], buf.shape[-1]-k)
    if m > 0: buf[..., k:k+m] += x[..., :m]
def hz(midi): return 440*2**((midi-69)/12)
def music_calm(sec=64):
    n = int((sec+4)*SR); L = np.zeros(n); R = np.zeros(n); t = np.arange(n)/SR
    for m, a in ((38, .5), (45, .35), (53, .22), (60, .12), (63, .08)):   # D2 A2 F3 C4 Eb4: dunkel, unaufgelöst
        p = note(hz(m), sec+4); lfo = .5+.5*np.sin(2*np.pi*rng.uniform(.02, .05)*t+rng.uniform(0, 6))
        x = p*a*lfo
        L += x*rng.uniform(.6, 1); R += x*rng.uniform(.6, 1)
    cut = 500+400*np.sin(2*np.pi*.017*t)
    L = filt(L, 'lowpass', 900); R = filt(R, 'lowpass', 900)
    scale = [62, 65, 67, 69, 70, 74, 77]
    at = 2.0
    while at < sec:
        b = note(hz(rng.choice(scale)), 5, 'bell')*.18; pan = rng.uniform(.2, .8)
        place(L, b*(1-pan), at); place(R, b*pan, at); at += rng.uniform(4, 9)
    st = reverb(L, 4.5, .45, 3500, stereo=True)*.5+reverb(R, 4.5, .45, 3500, stereo=True)[::-1]*.5
    return loopify(st, 4)
def music_tension(beats=40):
    beat = 60/72; sec = beats*beat
    n = int((sec+2)*SR); t = np.arange(n)/SR; x = np.zeros((2, n)); y = np.zeros((2, n))
    drone = note(hz(38), sec+2, 'sub')*.6+filt(note(hz(50), sec+2), 'lowpass', 400)*.25
    x += drone
    for m in (74, 75, 80):                                # Cluster, langsam schwellend
        p = note(hz(m), sec+2)*(.5-.5*np.cos(2*np.pi*t/16))*.08
        p = filt(p, 'bandpass', [hz(m)*.8, hz(m)*4])
        x[0] += p*rng.uniform(.5, 1); x[1] += p*rng.uniform(.5, 1)
    for i in range(beats):                                # Herzschlag-Puls
        h = heartbeat()*.5; place(y, np.stack([h, h]), i*beat)
    tick = bp(noise(int(.02*SR)), 3000, 8000)*np.hanning(int(.02*SR))*.15
    for i in range(beats*2): place(y, np.stack([tick, tick*.7]) if i % 2 else np.stack([tick*.7, tick]), i*beat/2+.01)
    x = np.stack([reverb(x[0], 2.5, .3, 5000), reverb(x[1], 2.5, .3, 5000)])[:, :n]
    y = np.stack([reverb(y[0], 2.5, .3, 5000), reverb(y[1], 2.5, .3, 5000)])[:, :n]
    return loopify(x)+loopify(y, add=True)
def music_fight(sec=32, bpm=120):
    n = int((sec+1)*SR); x = np.zeros((2, n)); beat = 60/bpm
    riff = [38, 38, 41, 38, 39, 38, 36, 37]                # D D F D Eb D C C#
    for i in range(int(sec/beat)):
        at = i*beat
        if i % 4 in (0, 2) or (i % 8 == 7): k = drum(52, .7)*.9; place(x, np.stack([k, k]), at)
        if i % 4 in (1, 3):
            s = drum(180, .35, 1.2)*.45; s = s+filt(noise(len(s)), "bandpass", [800, 4000])*np.exp(-np.arange(len(s))/SR/.05)*.4
            place(x, np.stack([s*.9, s]), at)
        m = riff[i % 8]; b = note(hz(m), beat*.9)
        b = softclip(filt(b, 'lowpass', 700)*np.exp(-np.arange(len(b))/SR/(beat*.6)), 2.5)*.35
        place(x, np.stack([b, b]), at)
        hat = bp(noise(int(.05*SR)), 6000, 12000)*np.exp(-np.arange(int(.05*SR))/SR/.01)*.12
        place(x, np.stack([hat, hat*.6]), at+beat/2)
    t = np.arange(n)/SR
    for m in (62, 63):
        p = note(hz(m), sec+1)*.06*(.6+.4*np.sin(2*np.pi*t/8)); x[0] += p; x[1] += np.roll(p, 400)
    x = np.stack([reverb(x[0], 1.6, .18, 7000), reverb(x[1], 1.6, .18, 7000)])[:, :n]
    return loopify(x, 1, add=True)
def music_boss(sec=30, bpm=96):
    n = int((sec+1)*SR); x = np.zeros((2, n)); beat = 60/bpm; t = np.arange(n)/SR
    for i in range(int(sec/beat)):
        at = i*beat
        k = drum(44, 1.1)*1.1; place(x, np.stack([k, k]), at)
        if i % 2 == 1: s = drum(120, .6, 1.5)*.6; place(x, np.stack([s, s]), at)
    chords = [(38, 45, 50, 53), (38, 44, 50, 53), (36, 43, 48, 51), (37, 44, 49, 52)]
    for c, ch in enumerate(chords):
        at = c*sec/4; L = sec/4
        brass = sum(note(hz(m), L) for m in ch)/4
        e = np.minimum(1, np.arange(len(brass))/SR/.4)*np.minimum(1, (L-np.arange(len(brass))/SR)/.5)
        brass = softclip(filt(brass*e, 'lowpass', 1200), 1.8)*.32
        choir = sum(formants(glottal(np.full(int(L*SR), hz(m+12)), .05, .005, .05), ['a', 'o'], [0, 1]) for m in ch[1:])
        choir = norm(choir*e)*.18
        place(x, np.stack([brass+choir, brass*.95+choir]), at)
    x = np.stack([reverb(x[0], 2.2, .25, 5000), reverb(x[1], 2.2, .25, 5000)])[:, :n]
    return loopify(x, 1, add=True)
def stinger():
    n = int(2.6*SR); t = np.arange(n)/SR
    boom = filt(brown(n), 'lowpass', 90)*np.exp(-t/.7)*1.5; dr = drum(40, 2.2, .8); boom[:len(dr)] += dr[:n]
    clu = sum(signal.sawtooth(2*np.pi*hz(m)*(1+.04*t)*t) for m in (84, 85, 86, 88, 91))/5
    clu = bp(clu, 1500, 9000)*np.minimum(1, t/.03)*np.exp(-t/.6)*.6
    x = boom+clu
    return reverb(x, 2.2, .3, 6000)

# ---------- Erzeugen ----------
if __name__ == '__main__':
    lib = {}
    lib['amb_brummen'] = save('amb_brummen', hum(), 'Ambiente', 'Netzbrummen 50 Hz, Vorschaltgerät der Neonröhren, Raumton (Schleife)')
    lib['amb_lueftung'] = save('amb_lueftung', vent(), 'Ambiente', 'Lüftungsschacht, tiefes Rumpeln, Luftrauschen (Schleife)')
    lib['amb_regen'] = save('amb_regen', rain(), 'Ambiente', 'Regen am Fenster, Tropfen, Scheibe, ferner Donner (Schleife)')
    for i in range(2): lib[f'donner_{i+1}'] = save(f'donner_{i+1}', thunder(9, i), 'Ambiente', 'Donner: Krachen und Grollen')
    lib['tropfen'] = save('tropfen', drip(), 'Ambiente', 'Wassertropfen mit Hall')
    lib['herzschlag'] = save('herzschlag', heartbeat(), 'Spieler', 'Herzschlag (lub-dub), gedämpft')
    lib['monitor'] = save('monitor', monitor(), 'Spuk', 'Piepton eines Patientenmonitors')
    lib['tuer_knarren'] = save('tuer_knarren', creak(), 'Spuk', 'Knarrende Tür (Haft-Gleit-Reibung, Holzresonanzen)')
    lib['flackern'] = save('flackern', flicker(), 'Spuk', 'Flackernde Neonröhre, elektrisches Knistern')
    lib['barrikade_brett'] = save('barrikade_brett', board(), 'Foley', 'Brett wird aus der Barrikade gerissen')
    for kind in ('fliese', 'metall', 'wasser', 'schleifen'):
        for i in range(4 if kind == 'fliese' else 3):
            lib[f'schritt_{kind}_{i+1}'] = save(f'schritt_{kind}_{i+1}', step(kind, i*7+len(kind)), 'Foley', f'Schritt: {kind}')
    moans = [(2.4, 88, 72, ['u', 'o', 'a'], [0, .4, 1]), (1.9, 95, 80, ['o', 'a', 'u'], [0, .5, 1]),
             (2.8, 80, 66, ['a', 'o', 'u'], [0, .6, 1]), (1.6, 102, 84, ['ae', 'a', 'o'], [0, .3, 1])]
    for i, (s_, a_, b_, p_, t__) in enumerate(moans):
        lib[f'zombie_stoehnen_{i+1}'] = save(f'zombie_stoehnen_{i+1}', voice(s_, a_, b_, p_, t__, seed=i), 'Gegner', 'Zombie (Patient): Stöhnen')
    for i in range(3):
        lib[f'zombie_knurren_{i+1}'] = save(f'zombie_knurren_{i+1}', voice(.9, 58+i*6, 50, ['ae', 'o'], [0, 1], fry=.7, rough=3, seed=10+i), 'Gegner', 'Zombie: Knurren beim Angriff')
    for i in range(2):
        lib[f'hetzer_schrei_{i+1}'] = save(f'hetzer_schrei_{i+1}', voice(1.4, 340+i*60, 520, ['a', 'ae', 'e'], [0, .5, 1], fry=.15, breath=.5, rough=3.5, seed=20+i), 'Gegner', 'Hetzer: Schrei')
    for i in range(2):
        lib[f'kriecher_gurgeln_{i+1}'] = save(f'kriecher_gurgeln_{i+1}', voice(2.2, 70, 60, ['o', 'u', 'o'], [0, .5, 1], fry=.5, rough=2, seed=30+i, gurgle=1), 'Gegner', 'Kriecher: nasses Gurgeln')
    lib['pfoertner_bruellen'] = save('pfoertner_bruellen', roar(), 'Gegner', 'Pförtner (Boss): Brüllen')
    lib['musik_ruhe'] = save('musik_ruhe', music_calm(), 'Musik', 'Ruhige, dunkle Fläche (D-Moll-Cluster, Glocken), Schleife 60 s')
    lib['musik_spannung'] = save('musik_spannung', music_tension(), 'Musik', 'Spannung: Herzschlag-Puls (72 BPM), Cluster, Ticken, Schleife 40 Schläge')
    lib['musik_kampf'] = save('musik_kampf', music_fight(), 'Musik', 'Kampf: 120 BPM, Trommeln, verzerrter Bass-Riff, Schleife 16 Takte')
    lib['musik_boss'] = save('musik_boss', music_boss(), 'Musik', 'Boss: 96 BPM, Blech, Chor (Formantsynthese), Schleife 12 Takte')
    lib['stinger_schreck'] = save('stinger_schreck', stinger(), 'Musik', 'Schreck-Stinger: Tiefer Schlag, kreischender Cluster')
    # Liste
    with open(os.path.join(OUT, 'KLANGLISTE.txt'), 'w') as f:
        f.write('Klangbibliothek NACHTSCHICHT 4.0 – alle Klänge synthetisch erzeugt mit klang/synth.py\n')
        f.write('Urheber: eigenes Projekt. Keine Fremdaufnahmen, keine Samples. Frei verwendbar im Spiel.\n\n')
        f.write(f'{"Datei":28} {"Gruppe":9} {"Dauer":>6}  Kanäle  Beschreibung\n')
        for name, kind, dur, ch, desc in LIST:
            f.write(f'{name+".ogg":28} {kind:9} {dur:6.1f}s  {"stereo" if ch == 2 else "mono  "}  {desc}\n')
    print(len(LIST), 'Klänge')

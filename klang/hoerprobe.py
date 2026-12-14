# Hörprobe "Flur bei Nacht" (60 s, Stereo, MP3) aus der Klangbibliothek.
# Räumlichkeit wie im Spiel nachgebildet: Richtung (Panorama + Laufzeit), Entfernung
# (leiser, dumpfer, mehr Hall), Verdeckung durch Wände (Tiefpass), Raumhall des Flurs.
import os, subprocess, numpy as np
from scipy import signal
import synth as S

SR = S.SR
A = S.OUT
def load(name):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(A, name+'.ogg'), '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype='<f4').reshape(-1, 2).T.astype(np.float64)
DUR = 62
mix = np.zeros((2, DUR*SR))
def put(x, at, gain=1.0):
    k = int(at*SR); m = min(x.shape[-1], mix.shape[-1]-k)
    if m > 0: mix[:, k:k+m] += x[:, :m]*gain
def bed(name, start, end, gain, fade=3):
    x = load(name)
    n = int((end-start)*SR); reps = int(np.ceil(n/x.shape[-1]))
    y = np.tile(x, reps)[:, :n]
    t = np.arange(n)/SR; e = np.minimum(1, t/fade)*np.minimum(1, (end-start-t)/fade)
    put(y*e, start, gain)
def spat(name, at, az, dist, occluded=False, gain=1.0):
    x = load(name)[0]
    a = np.radians(az)
    g = 1/max(1, dist/2.5)                                     # Abstandsdämpfung
    cut = 16000/(1+dist/6)*(.35 if occluded else 1)            # Luft und Wände schlucken Höhen
    x = S.filt(x, 'lowpass', max(400, min(16000, cut)))
    wet = min(.6, .12+dist*.03)
    rv = S.reverb(x, 1.9, 1, 5200, stereo=True)                # Flur: Fliesen, langer Hall
    itd = int(abs(np.sin(a))*.00065*SR)
    pl, pr = np.cos((a+np.pi/2)/2), np.sin((a+np.pi/2)/2)
    L = np.pad(x, (itd if az > 0 else 0, 0))[:len(x)]*pl
    R = np.pad(x, (itd if az < 0 else 0, 0))[:len(x)]*pr
    n = rv.shape[-1]
    dry = np.zeros((2, n)); dry[0, :len(L)] = L; dry[1, :len(R)] = R
    put((dry*(1-wet)+rv*wet*.8)*g, at, gain)

bed('amb_brummen', 0, DUR, .16)
bed('amb_lueftung', 0, DUR, .14)
bed('amb_regen', 0, DUR, .10)
bed('musik_ruhe', 0, 27, .32, 4)
bed('musik_spannung', 24, 42, .36, 4)
bed('musik_kampf', 40, DUR, .34, 2)
spat('flackern', 2.5, 50, 3)
spat('tropfen', 6, -70, 7, gain=.6)
for i, t in enumerate(np.arange(4, 21, .56)):                # eigene Schritte auf nassen Fliesen
    spat(f'schritt_fliese_{i % 4+1}' if i % 7 else 'schritt_wasser_1', t, 0, 1.2, gain=.45)
spat('zombie_stoehnen_1', 10, -60, 16, occluded=True)
spat('tuer_knarren', 14, 75, 11, gain=.7)
spat('zombie_stoehnen_3', 17, -35, 10)
put(load('donner_1')*.5, 20)
spat('zombie_stoehnen_2', 23.5, -15, 6)
for i, t in enumerate(np.arange(25, 31, .9)): spat(f'schritt_schleifen_{i % 3+1}', t, -12, 6-i*.6, gain=.6)
spat('zombie_knurren_1', 30.5, 5, 2.5)
hb = load('herzschlag')
t, i = 32.0, 0
while t < DUR-1:                                             # Herzschlag wird schneller und lauter
    put(hb*min(.55, .15+i*.012), t); t += max(.5, .85-i*.009); i += 1
put(load('stinger_schreck')*.6, 38)
spat('hetzer_schrei_1', 38.3, 40, 4)
spat('barrikade_brett', 44, -50, 5)
spat('zombie_knurren_2', 45, -50, 5)
spat('kriecher_gurgeln_1', 48, 10, 3)
spat('monitor', 51, 80, 8, occluded=True, gain=.5)
spat('pfoertner_bruellen', 54, 0, 9, gain=1.3)
put(load('donner_2')*.6, 57)
mix = S.norm(mix, .9)
t = np.arange(mix.shape[-1])/SR
mix *= np.minimum(1, (DUR-t)/2)
raw = (np.clip(mix, -1, 1)*32767).astype('<i2').T.copy().tobytes()
out = os.path.join(A, 'hoerprobe_flur.mp3')
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libmp3lame', '-b:a', '192k', out],
               input=raw, check=True)
print(out)

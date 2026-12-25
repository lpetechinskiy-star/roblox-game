# Generates the original sound effects of the game into sounds/
import os, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(__file__), "..", "sounds")

def t(d): return np.arange(int(SR * d)) / SR
def env(x, a=0.002, k=8.0): return np.minimum(1, x / a) * np.exp(-k * x)
def low(x, fc):  # frequency domain filters
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(f / (1 + (q / fc) ** 4), len(x))
def high(x, fc): return x - low(x, fc)
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def sweep(d, f0, f1, k=20):  # pitch falls from f0 to f1
    x = t(d); return np.sin(2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-k * x)) / SR)
def bell(f, d, k=5):
    x = t(d); return sum(a * np.sin(2 * np.pi * f * m * x) * np.exp(-k * m ** .7 * x) for m, a in ((1, 1), (2.01, .45), (3.02, .22), (5.4, .1))) * np.minimum(1, x / .003)
def mix(d, *layers):
    out = np.zeros(int(SR * d))
    for at, gain, s in layers:
        i = int(at * SR); s = s[:len(out) - i]; out[i:i + len(s)] += gain * s
    return out
def room(x, wet=.18):  # short stereo-less reverb
    d = .5; ir = high(noise(d), 300) * np.exp(-9 * t(d)); n = len(x) + len(ir)
    r = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n); r /= np.abs(r).max() + 1e-9
    return np.concatenate([x, np.zeros(len(ir))]) + wet * r
def thud(f, d, k): return sweep(d, f * 2.4, f) * env(t(d), k=k)
def tap(fc, d, k): return high(low(noise(d), fc), 250) * env(t(d), .001, k)
def knock(s=1.0):  # brick on brick: dull body, ceramic ring, grit
    return mix(.2, (0, .8, thud(150 * s, .18, 28)), (0, .5, bell(910 * s, .15, 45)), (0, .4, bell(1430 * s, .12, 60)), (0, 1.3, tap(5200, .12, 55)))

def chord(notes, step, d, k=3.5): return mix(d, *[(i * step, .6, bell(f, d, k)) for i, f in enumerate(notes)])
C5, E5, G5, C6, E6, G6 = 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0
S = {
    "click": knock(1.15),
    "brick": room(knock(.85) * .9, .1),
    "lucky": room(mix(.8, (0, .7, knock(1.2)), (.03, .8, chord([E6, G6, 2093], .055, .75, 5))), .2),
    "wall": room(mix(.6, (0, 1, knock(.7)), (.09, .9, knock(.85)), (.18, 1.1, knock(.62)), (.2, .5, bell(G5, .4, 8))), .2),
    "floor": room(mix(1.7, (0, 1, thud(62, .7, 6)), (0, .5, tap(3000, .3, 14)), (.05, .9, chord([C5, E5, G5, C6], .11, 1.6, 2.6)), (.5, .5, chord([C5, G5, E6], 0, 1.2, 2.6))), .3),
    "coins": room(mix(.7, *[(p, g, bell(f, .45, 11)) for p, g, f in ((0, .6, 2350), (.05, .7, 2790), (.1, .5, 2500), (.17, .8, 3140))], (0, .3, tap(9000, .08, 60))), .12),
    "error": mix(.32, (0, .8, low(np.sign(np.sin(2 * np.pi * 175 * t(.13))), 900) * env(t(.13), .004, 12)), (.13, .8, low(np.sign(np.sin(2 * np.pi * 131 * t(.18))), 800) * env(t(.18), .004, 12))),
    "crate": room(mix(1.1, (0, .35, low(high(noise(.45), 400), 2600) * (t(.45) / .45) ** 2), (.45, 1.3, thud(48, .5, 8)), (.45, 1.1, tap(2200, .3, 16)), (.72, .5, thud(60, .3, 14)), (.72, .45, tap(2600, .2, 24))), .3),
    "open": mix(.16, (0, .5, sweep(.12, 420, 820, 30) * env(t(.12), .004, 26)), (0, .35, tap(7000, .05, 80))),
    "reward": room(mix(1.4, (0, .9, chord([G5, C6, E6, G6], .075, 1.3, 3.2)), (.3, .35, chord([2093, 2637, 3136], .05, .8, 6)), (0, .4, thud(80, .4, 10))), .3),
}
os.makedirs(OUT, exist_ok=True)
for name, x in S.items():
    x = np.tanh(1.3 * x / np.abs(x).max()); x *= .89 / np.abs(x).max()
    n = int(.02 * SR); x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, round(len(x) / SR, 2), "s")

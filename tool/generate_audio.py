"""Synthesises every sound: python3 tool/generate_audio.py (needs numpy, ffmpeg)."""
import os, subprocess, wave
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
rng = np.random.default_rng(7)
T = lambda d: np.arange(int(SR * d)) / SR


def env(n, a=.005, d=.2): t = np.arange(n) / SR; return np.minimum(t / a, 1) * np.exp(-t / d)
def band(x, lo, hi):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); f *= 1 / (1 + (lo / np.maximum(q, 1)) ** 4) / (1 + (q / hi) ** 4); return np.fft.irfft(f, len(x))
def nz(d, lo, hi): x = band(rng.standard_normal(int(SR * d)), lo, hi); return x / np.abs(x).max()
def tone(f, d, dec=.25, harm=((1, 1), (2, .3), (3, .1)), a=.004): t = T(d); return sum(k * np.sin(2 * np.pi * f * h * t) for h, k in harm) * env(len(t), a, dec)
def glide(f0, f1, d, dec=.2): t = T(d); return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * t / d) / SR) * env(len(t), .005, dec)
def mixat(total, *parts):
    o = np.zeros(int(SR * total))
    for at, x in parts: i = int(at * SR); x = x[:max(0, len(o) - i)]; o[i:i + len(x)] += x
    return o
def fade(x, n=300): x = x.copy(); x[-n:] *= np.linspace(1, 0, n); x[:40] *= np.linspace(0, 1, 40); return x
def wav(path, x, vol):
    os.makedirs(os.path.dirname(path), exist_ok=True); x = x / np.abs(x).max() * vol
    with wave.open(path, 'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())


BELL = ((1, 1), (2.01, .5), (2.99, .35), (4.2, .2), (5.4, .1)); MAR = ((1, 1), (4, .25), (9.2, .06))
def scrape(d, rate, lo, hi): x = nz(d, lo, hi); t = T(d); return x * (.35 + .65 * np.abs(np.sin(np.pi * rate * t)) ** 2) * np.sin(np.pi * t / d) ** .5
def voice(fs, d=.16): return mixat(d * len(fs) + .15, *[(i * d, tone(f, d + .1, .12, ((1, 1), (2, .6), (3, .35), (4, .12)), .02)) for i, f in enumerate(fs)])
FX = dict(
    bell=(mixat(1.3, (0, tone(1318, 1.2, .35, BELL)), (.16, tone(1046, 1.1, .4, BELL))), .5),
    chop=(mixat(.16, (0, nz(.05, 900, 7000) * env(int(.05 * SR), .001, .012)), (.004, glide(260, 120, .14, .03) * 1.2)), .7),
    grate=(scrape(.24, 22, 1800, 8500), .32), dough=(scrape(.3, 4, 120, 900), .5), toss=(nz(.4, 300, 2600) * np.sin(np.pi * T(.4) / .4) ** 2, .4),
    stir=(scrape(.4, 5, 250, 1500) + .25 * mixat(.4, (.08, glide(300, 520, .1, .04)), (.23, glide(260, 480, .1, .04))), .35),
    plop=(glide(620, 210, .16, .05), .6), sprinkle=(mixat(.3, *[(rng.uniform(0, .22), nz(.02, 3000, 11000) * env(882, .001, .005)) for _ in range(22)]), .35),
    oven_open=(mixat(.6, (0, scrape(.32, 9, 200, 1400) * .5), (.3, glide(150, 60, .25, .07)), (.3, nz(.06, 300, 3000) * env(2646, .001, .02) * .5)), .6),
    oven_ready=(mixat(1.5, *[(i * .2, tone(f, 1, .35, BELL)) for i, f in enumerate((1568, 1568, 2093))]), .5),
    cutter=(mixat(.32, (0, scrape(.26, 14, 1500, 7000)), (.22, glide(220, 110, .09, .03) * .8)), .5), box=(mixat(.3, (0, nz(.12, 200, 2200) * env(5292, .004, .04)), (.12, glide(180, 80, .15, .04))), .6),
    happy=(voice((523, 659, 784, 1046), .1), .45), meh=(voice((440, 415), .2), .35), sad=(voice((440, 370, 311), .18), .35),
    coin=(mixat(.7, (0, tone(1975, .3, .1, BELL)), (.08, tone(2637, .6, .2, BELL))), .4), star=(mixat(1.2, *[(i * .09, tone(f, 1, .3, MAR)) for i, f in enumerate((784, 988, 1175, 1568, 1976))]), .5),
    tap=(tone(720, .09, .02, MAR), .45), error=(mixat(.36, (0, tone(260, .16, .06)), (.15, tone(208, .2, .08))), .4),
    sizzle=(nz(.9, 2500, 10000) * (np.abs(nz(.9, 2, 18)) * .7 + .3) * np.sin(np.pi * T(.9) / .9) ** .6, .28), collect=(mixat(.4, (0, tone(880, .2, .08, MAR)), (.08, tone(1318, .3, .12, MAR))), .5))

N = {n: i for i, n in enumerate(('C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'G#', 'A', 'Bb', 'B'))}
hz = lambda n: 440 * 2 ** ((N[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12)


def music(name, bpm, chords, melody, swing=.0, shaker=False):
    b = 60 / bpm; beats = len(chords) * 4; n = int(beats * b * SR); o = np.zeros(n)
    def put(at, x, v):  # wraps so the loop is seamless
        i = int(at * b * SR) % n; idx = (i + np.arange(len(x))) % n; np.add.at(o, idx, x * v)
    for c, ch in enumerate(chords):
        bass, *notes = ch.split()
        put(c * 4, tone(hz(bass), 1.1, .5, ((1, 1), (2, .35), (3, .08)), .01), .55); put(c * 4 + 2, tone(hz(bass) * 1.5 if c % 2 else hz(bass), .9, .4, ((1, 1), (2, .3)), .01), .4)
        for k in (1, 3):
            for j, q in enumerate(notes): put(c * 4 + k + j * .03, tone(hz(q), .6, .16, ((1, 1), (2, .5), (3, .25), (4, .1)), .004), .16)
        if shaker:
            for k in range(8): put(c * 4 + k / 2 + (swing if k % 2 else 0), nz(.05, 5000, 12000) * env(2205, .004, .015), .07 if k % 2 else .04)
    at = 0
    for tok in melody.split():
        q, _, L = tok.partition(':'); L = float(L or 1)
        if q != '-': put(at + (swing if at % 1 else 0), tone(hz(q), 1.2, .28, MAR), .42)
        at += L
    tmp = os.path.join(OUT, name + '.wav'); wav(tmp, np.tanh(o * .9), .55)
    os.makedirs(os.path.join(OUT, 'music'), exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'aac', '-b:a', '96k', os.path.join(OUT, 'music', name + '.m4a')], check=True); os.remove(tmp)


if __name__ == '__main__':
    for k, (x, v) in FX.items(): wav(os.path.join(OUT, 'effects', k + '.wav'), fade(x), v)
    C, Am, F_, G_, Dm, Em = 'C3 E4 G4 C5', 'A2 E4 A4 C5', 'F2 F4 A4 C5', 'G2 D4 G4 B4', 'D3 F4 A4 D5', 'E3 E4 G4 B4'
    music('menu', 96, [C, Am, F_, G_, C, Em, F_, G_, Am, Em, F_, C, Dm, G_, C, G_],
          'E5 G5 C6:1.5 B5:.5 A5 C6 E5:2 F5 A5 C6:1.5 A5:.5 G5:3 -:1 E5 G5 C6:1.5 D6:.5 B5 G5 E5:2 A5 G5 F5 A5 G5:3 -:1 '
          'C6 A5 E5 A5 B5 G5 E5:2 A5 F5 C5 F5 G5 E5 C5:2 D5 F5 A5 F5 G5 B5 D6 B5 C6:3 -:1 G5 B5 D6:2', .12)
    music('kitchen', 118, [G_, G_, C, G_, Em, C, Dm, G_, C, G_, Am, Em, F_, C, Dm, G_],
          'D5 G5:.5 A5:.5 B5 G5 D6 B5 G5:2 E5 G5:.5 A5:.5 C6 E6 D6:3 -:1 B5 E5 G5 B5 C6 A5:.5 G5:.5 E5:2 F5 A5 D6 A5 B5:3 -:1 '
          'C6 E6:.5 D6:.5 C6 G5 B5 D6:.5 B5:.5 G5:2 A5 C6 E6 C6 B5 G5 E5:2 F5 A5 C6 A5 G5 C6 E5:2 D5 F5 A5 D6 B5:2 D6:2', .1, True)

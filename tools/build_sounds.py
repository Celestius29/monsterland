"""Synthesises every sound effect. Run: python tools/build_sounds.py"""
import wave
from pathlib import Path

import numpy as np
from scipy import signal

RATE, OUT = 32000, Path(__file__).resolve().parent.parent / "assets/audio"
rng = np.random.default_rng(3)
T = lambda s: np.arange(int(s * RATE)) / RATE
noise = lambda s: rng.standard_normal(int(s * RATE))
decay = lambda s, k, attack=.002: np.minimum(T(s) / attack, 1) * np.exp(-T(s) * k)


def band(x, lo, hi):
    return signal.sosfilt(signal.butter(2, [lo, min(hi, RATE * .49)], "band", fs=RATE, output="sos"), x)


def tone(s, start, end=None, k=0, shape=np.sin):
    f = np.linspace(start, end or start, int(s * RATE))
    return shape(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-T(s) * k)


def echo(x, gap=.09, level=.35, count=4):
    out = np.zeros(len(x) + int(gap * count * RATE))
    for i in range(count + 1):
        o = int(i * gap * RATE); out[o:o + len(x)] += x * level ** i
    return out


def save(name, x, level=.7, loop=False):
    if loop:  # Cross-fade the end into the start.
        n = RATE // 2; fade = np.linspace(0, 1, n)
        x[:n] = x[:n] * np.sqrt(fade) + x[-n:] * np.sqrt(1 - fade); x = x[:-n]
    else:
        x[-200:] *= np.linspace(1, 0, 200)
    x = x / (np.abs(x).max() + 1e-9) * level
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes((x * 32767).astype("<i2").tobytes())


OUT.mkdir(parents=True, exist_ok=True)
for i in range(3):
    save(f"step_grass_{i + 1}", band(noise(.18), 900 + i * 200, 6000) * decay(.18, 26, .015) + .5 * band(noise(.18), 80, 260) * decay(.18, 34), .30)
    save(f"step_stone_{i + 1}", band(noise(.12), 1300 + i * 260, 5200) * decay(.12, 55) + .9 * band(noise(.12), 110, 420) * decay(.12, 42), .34)
    save(f"step_sand_{i + 1}", band(noise(.22), 1800 + i * 200, 8000) * decay(.22, 20, .03), .26)
save("chop", band(noise(.22), 300, 1500) * decay(.22, 34) + .8 * tone(.22, 210, 130, 30) + .3 * band(noise(.22), 2500, 7000) * decay(.22, 80))
save("mine", tone(.28, 1850, 1700, 26) * .4 + tone(.28, 2930, 2890, 34) * .25 + band(noise(.28), 700, 5000) * decay(.28, 44))
save("dig", band(noise(.30), 250, 2600) * decay(.30, 16, .03))
save("tree_fall", np.concatenate([band(noise(.9), 500, 3000) * (rng.random(int(.9 * RATE)) < .012) * 9 + band(noise(.9), 200, 900) * np.linspace(0, .5, int(.9 * RATE)), band(noise(.7), 50, 420) * decay(.7, 7) * 3]))
save("rock_break", band(noise(.55), 120, 2600) * decay(.55, 9) + sum(np.roll(band(noise(.55), 900, 4200) * decay(.55, 60), int(o * RATE)) for o in (.06, .13, .21)))
save("place", band(noise(.18), 150, 900) * decay(.18, 26) + .8 * tone(.18, 165, 110, 26))
save("pickup", tone(.16, 520, 780, 14) + .4 * tone(.16, 1040, 1560, 18), .30)
save("craft", echo(tone(.16, 700, 690, 22) + .5 * band(noise(.16), 600, 3000) * decay(.16, 40), .14, .6, 2), .5)
save("swing", band(noise(.26), 500, 2600) * np.sin(np.linspace(0, np.pi, int(.26 * RATE))) ** 2, .34)
save("hit", band(noise(.20), 90, 700) * decay(.20, 24) * 1.4 + .5 * band(noise(.20), 1200, 5000) * decay(.20, 60) + tone(.20, 140, 60, 20))
save("hurt", band(noise(.24), 200, 1200) * decay(.24, 18) + .8 * tone(.24, 190, 95, 14), .6)
save("cast", tone(.45, 340, 920, 5) * .5 + band(noise(.45), 1500, 7000) * decay(.45, 9, .05) * .5, .5)
save("impact", band(noise(.5), 60, 1400) * decay(.5, 10) + tone(.5, 120, 45, 8), .7)
save("charm_throw", band(noise(.30), 1500, 6000) * np.sin(np.linspace(0, np.pi, int(.3 * RATE))) ** 2 * .4 + tone(.30, 900, 1300, 8) * .2, .3)
chime = lambda notes, gap, k: sum(np.pad(tone(1.2, n, n, k) + .35 * tone(1.2, n * 2.01, n * 2.01, k * 1.6) + .15 * tone(1.2, n * 3.98, n * 3.98, k * 2.4), (int(i * gap * RATE), int(len(notes) * gap * RATE) - int(i * gap * RATE))) for i, n in enumerate(notes))
save("bond_success", chime([523, 659, 784, 1047], .10, 3.5), .55)
save("bond_fail", chime([392, 330], .13, 6), .4)
save("level_up", chime([392, 523, 659, 784, 1047], .075, 3), .5)
save("evolve", chime([262, 330, 392, 523, 659, 784, 1047, 1319], .12, 2) + 0, .6)
save("objective", chime([587, 880], .12, 4), .42)
save("ui_click", tone(.05, 900, 700, 60) + .3 * band(noise(.05), 2000, 6000) * decay(.05, 90), .22)
save("splash", band(noise(.7), 400, 5000) * decay(.7, 7, .02), .5)
for i, (lo, hi, w) in enumerate(((420, 640, 9), (260, 380, 6), (720, 980, 13))):
    t = T(.42)
    carrier = signal.sawtooth(2 * np.pi * np.cumsum(lo + (hi - lo) * np.sin(np.pi * t / .42) + 24 * np.sin(2 * np.pi * w * 3 * t)) / RATE)
    save(f"call_{i + 1}", band(carrier + .2 * noise(.42), lo * .8, hi * 4) * np.sin(np.pi * t / .42) ** .7, .4)
growl = signal.sawtooth(2 * np.pi * np.cumsum(62 + 14 * np.sin(T(1.6) * 21)) / RATE) * (1 + .5 * band(noise(1.6), 20, 60))
save("warden_roar", echo((band(growl, 60, 900) + .4 * band(noise(1.6), 100, 700)) * np.sin(np.linspace(0, np.pi, int(1.6 * RATE))) ** .6, .16, .5, 4), .85)
save("slam", band(noise(1.1), 30, 300) * decay(1.1, 5) * 3 + tone(1.1, 70, 28, 4) + .3 * band(noise(1.1), 500, 3500) * decay(1.1, 9), .9)
seconds = 14.5
wind = band(noise(seconds), 90, 620) * (.55 + .45 * np.sin(2 * np.pi * T(seconds) / 7 + np.sin(2 * np.pi * T(seconds) / 14)))
birds = np.zeros(int(seconds * RATE))
for _ in range(15):
    start, f = rng.uniform(.2, seconds - 1.2), rng.uniform(2300, 4300)
    for k in range(rng.integers(2, 6)):
        chirp = tone(.09, f * rng.uniform(.9, 1.15), f * rng.uniform(.85, 1.3), 12) * np.sin(np.linspace(0, np.pi, int(.09 * RATE)))
        o = int((start + k * .13) * RATE); birds[o:o + len(chirp)] += chirp * rng.uniform(.1, .5)
save("ambience_day", wind * .8 + birds * .5, .34, True)
crickets = signal.square(2 * np.pi * 4300 * T(seconds)) * np.clip(np.sin(2 * np.pi * 17 * T(seconds)), 0, 1) * (np.sin(2 * np.pi * .85 * T(seconds)) > .1)
save("ambience_night", wind * .7 + band(crickets, 3500, 5200) * .10, .28, True)
save("fire", band(noise(8.5), 80, 700) * .5 + band(noise(8.5), 1200, 6000) * (signal.lfilter([1], [1, -.995], (rng.random(int(8.5 * RATE)) < .0006).astype(float))) * 1.5, .4, True)


def pad(chords, seconds):
    """Slow evolving chords for the background score."""
    out = np.zeros(int(len(chords) * seconds * RATE))
    for i, chord in enumerate(chords):
        length = seconds * 1.6; t = T(length); env = np.sin(np.pi * t / length) ** 1.4
        voice = sum(np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * .13 * t + n)) + .3 * np.sin(2 * np.pi * f * 2.003 * t) + .5 * np.sin(2 * np.pi * f * .5 * t) for n, f in enumerate(chord)) * env
        o = int(i * seconds * RATE); idx = np.arange(o, o + len(voice)) % len(out); np.add.at(out, idx, voice)
        for n, f in enumerate(np.tile(chord, 2)[:5]):
            pluck = tone(2.4, f * 2, f * 2, 2.2) * .8 + tone(2.4, f * 4.01, f * 4.01, 4) * .2
            idx = np.arange(int((i * seconds + .4 + n * seconds / 5.5) * RATE), int((i * seconds + .4 + n * seconds / 5.5) * RATE) + len(pluck)) % len(out); np.add.at(out, idx, pluck * .75)
    return out


A = 220.0
n = lambda *steps: [A * 2 ** (s / 12) for s in steps]
save("music_explore", pad([n(0, 3, 7), n(-4, 0, 3), n(-9, -2, 3), n(-2, 2, 5), n(0, 7, 10), n(-7, 0, 5)], 6.0), .34)
save("music_boss", pad([n(-12, -5, 0), n(-11, -4, 1), n(-12, -5, 3), n(-14, -7, -2)], 3.0) + np.resize(np.concatenate([band(noise(.375), 40, 160) * decay(.375, 14) * 14, band(noise(.375), 40, 160) * decay(.375, 24) * 6]), int(12 * RATE)), .6)
print(len(list(OUT.glob("*.wav"))), "sounds")

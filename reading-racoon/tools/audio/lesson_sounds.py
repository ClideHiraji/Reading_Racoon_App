# Builds the lessons' world background loops and the train sound from the downloaded sources.
# usage: python lesson_sounds.py <downloads dir> <assets/audio dir>
# Sources and credits: assets/audio/CREDITS.md. Short sound effects go through convert.py instead.
import os, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly

SR = 44100
src, out = sys.argv[1], sys.argv[2]


def load(name, start=0.0, length=None):
    x, sr = sf.read(os.path.join(src, name), always_2d=True, dtype="float64")
    x = x.mean(axis=1)                                    # mono: a phone speaker is mono anyway
    if sr != SR:
        x = resample_poly(x, SR, sr)
    a = int(start * SR)
    return x[a:a + int(length * SR)] if length else x[a:]


def band(x, lo=None, hi=None):
    if lo:
        x = sosfilt(butter(2, lo, "highpass", fs=SR, output="sos"), x)
    if hi:
        x = sosfilt(butter(2, hi, "lowpass", fs=SR, output="sos"), x)   # softer hiss: less in the way of /s/ and /f/
    return x


def fades(x, sec=0.03):
    f = min(int(sec * SR), len(x) // 2)
    x = x.copy()
    x[:f] *= np.linspace(0, 1, f)
    x[-f:] *= np.linspace(1, 0, f)
    return x


def loop(x, sec=2.0):
    # the end fades into the start, so the loop has no seam
    f = int(sec * SR)
    r = np.linspace(0, 1, f)
    y = x[:-f].copy()
    y[:f] = x[:f] * r + x[-f:] * (1 - r)
    return y


def level(x, target=-20.0):
    rms = 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-12)
    peak = 20 * np.log10(np.abs(x).max() + 1e-12)
    return x * 10 ** (min(target - rms, -1.0 - peak) / 20)


def busiest(x, sec, lo=2000, hi=8000, hop=5.0):
    # the window with the most energy between lo and hi Hz (where the birds sing)
    y = band(x, lo, hi)
    n, h = int(sec * SR), int(hop * SR)
    best = max(range(0, len(y) - n, h), key=lambda a: (y[a:a + n] ** 2).sum())
    return x[best:best + n]


def write(path, x):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    # small blocks: one big write overflows the stack in libsndfile's Vorbis encoder
    with sf.SoundFile(path, "w", SR, 1, format="OGG", subtype="VORBIS", compression_level=0.9) as o:
        for i in range(0, len(x), 4096):
            o.write(x[i:i + 4096])
    print(f"{os.path.basename(path):14s} {len(x) / SR:5.1f}s {os.path.getsize(path) / 1e3:5.0f} KB")


amb = os.path.join(out, "ambience")
write(os.path.join(amb, "meadow.ogg"), level(loop(band(load("meadow/birds_isaiah658.ogg"), lo=200))))
write(os.path.join(amb, "riverbank.ogg"), level(loop(band(load("creek/creek_231536.mp3"), hi=5000), 1.5)))
park = band(load("grove/park_ambience_birds.wav"), lo=300)   # the park recording rumbles below 300 Hz
write(os.path.join(amb, "grove.ogg"), level(loop(busiest(park, 42.0))))
write(os.path.join(amb, "village.ogg"), level(loop(load("village/chickens_192035.mp3", 0.0, 45.0))))
write(os.path.join(amb, "mountain.ogg"), level(loop(load("mountain/wind1.wav", 0.0, 42.0))))

# Bay: the four waves in turn, each one rolling in before the last has gone, and a gull now and then.
waves = [fades(band(load("bay/wave_0%d.flac" % i), hi=5000), 0.15) for i in range(1, 5)]
bay = np.zeros(int(42.0 * SR))
t, i = 0, 0
while t < len(bay):
    w = waves[i % 4][: len(bay) - t]
    bay[t:t + len(w)] += w
    t += int(len(waves[i % 4]) * 0.7)   # the whole wave's length: a cut-off last one still moves on
    i += 1
gull = band(load("bay/seagull_353416.mp3"), lo=600)          # just the calls, not the wind behind them
k = int(1.6 * SR)
calls = sorted(range(0, len(gull) - k, k // 2), key=lambda a: -(gull[a:a + k] ** 2).sum())[:2]
for at, a in zip([9.0, 27.0], calls):
    c = fades(gull[a:a + k], 0.2)
    c *= 0.5 * np.sqrt((bay ** 2).mean()) / (np.sqrt((c ** 2).mean()) + 1e-12)
    bay[int(at * SR):int(at * SR) + k] += c
write(os.path.join(amb, "bay.ogg"), level(loop(bay)))

# Syllable Train: a toy toot, then the engine chugs away and fades.
toot = fades(load("train/toot_196632.mp3"), 0.01)
chug = load("train/chug_619241.mp3", 1.0, 3.5)
chug = chug * np.concatenate([np.ones(len(chug) - 2 * SR), np.linspace(1, 0, 2 * SR)])
train = np.zeros(int(0.5 * SR) + len(chug))
train[:len(toot)] += toot
train[int(0.5 * SR):] += chug * 10 ** (-4 / 20)
write(os.path.join(out, "sfx", "train.ogg"), level(fades(train, 0.01)))

# Evens out loudness and writes small Ogg Vorbis files for the game.
# usage: python convert.py music|sfx <out_dir> name=src ...  (name@-28=src: that loudness instead of -20)
# Credits for every source file go in assets/audio/CREDITS.md.
import sys, os, numpy as np, soundfile as sf
kind, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
TARGET = -20.0          # dBFS RMS for every file
for arg in sys.argv[3:]:
    name, src = arg.split("=", 1)
    name, _, target = name.partition("@")
    target = float(target) if target else TARGET
    x, sr = sf.read(src, always_2d=True, dtype="float64")
    if kind == "sfx":
        x = x.mean(axis=1, keepdims=True)                 # mono is enough for a blip
    loud = np.where(np.abs(x).max(axis=1) > 10**(-50/20))[0]
    end = min(len(x), loud[-1] + int(0.4 * sr)) if kind == "music" else loud[-1] + 1
    x = x[loud[0]:end]
    f = min(int(0.02 * sr), len(x) // 4)                  # tiny fades: no click at the loop point
    ramp = np.linspace(0, 1, f)[:, None]
    x[:f] *= ramp; x[-f:] *= ramp[::-1]
    rms = 20*np.log10(np.sqrt((x**2).mean()) + 1e-12); peak = 20*np.log10(np.abs(x).max() + 1e-12)
    gain = min(target - rms, -1.0 - peak)
    x *= 10**(gain/20)
    dst = os.path.join(out, name + ".ogg")
    # small blocks: one big write overflows the stack in libsndfile's Vorbis encoder
    with sf.SoundFile(dst, "w", sr, x.shape[1], format="OGG", subtype="VORBIS",
                      compression_level=0.9 if kind == "music" else 0.7) as o:
        for i in range(0, len(x), 4096):
            o.write(x[i:i + 4096])
    print(f"{name:10s} {len(x)/sr:6.1f}s gain {gain:+5.1f} dB -> {os.path.getsize(dst)/1e3:7.0f} KB")

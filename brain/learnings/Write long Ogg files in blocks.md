---
type: learning
date: 2026-12-01
status: confirmed
tags: [learning, audio, python, tooling]
---

# Write long Ogg files in blocks

What happened: turning the music into Ogg Vorbis with Python's `soundfile`, `sf.write(..., format="OGG")` on a
one-minute track killed Python with "Windows fatal exception: stack overflow" (exit 127, no traceback without
`-X faulthandler`). Short sound effects wrote fine. libsndfile's Vorbis encoder overflows the stack when one call
hands it a long buffer.

Fix: open a `sf.SoundFile(..., "w", format="OGG", subtype="VORBIS")` and write 4,096 frames at a time.
`reading-racoon/tools/audio/convert.py` does this.

Also: `C:\Users\HP_Laptop\Downloads\Godot_v4.7.2-stable_win64.exe\` holds only the console wrapper (its main
exe is gone). Headless runs use `C:\Program Files\Godot\Godot.exe`, as the test headers say.

Related: [[D-059 Music and sound effects under the voice]]

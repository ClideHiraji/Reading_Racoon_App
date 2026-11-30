---
type: decision
status: accepted
date: 2026-12-01
issue: 50
graphify: submitted
tags: [decision, audio, music, sfx, voice]
---

# D-059 Music and sound effects under the voice

**Decision:** The game has background music on its main screens and recorded sound effects, all CC0, and the
buddy's recorded voice always stays on top. Three audio buses (`default_bus_layout.tres`): Voice, Music, SFX.
While Racoon talks, the Music bus drops 15 dB and the SFX bus 6 dB (down in 0.1 s, held 0.8 s after the line,
back up over 1 s). Music on reading screens (lessons, Practice, stories) plays 6 dB lower than on menus (Home,
map). Settings gets a Music row (Off / Soft / Medium / Loud) beside Voice and Sounds.

**Music by screen:** Home and menus: Cozy Puzzle Title (MintoDog). Map: Children's Game Music 2 Adventure.
Lessons by world: 1 Agusan River (meadow and riverbank) Down the River (Komiku), 2 Mango Grove Feel Good Island
Loop (marimba), 3 Bahay Kubo Village Children's Game Music 1 Picnic, 4 Balangay Bay Seaside Village
(KarateStudios), 5 Mount Mayapay Rise of the Early Dawn. Practice: Children's Game Music 4 Activity. Story
book, Library and reader: Children's Game Music 3 Home. Children's Game Music 1-4 are by heartade, made for an
educational game for children. No music while a video plays or on the lesson-complete screen (the win jingle
plays alone).

**Sound effects:** Kenney's Interface Sounds, 50 RPG sounds and 85 Music Jingles, all CC0: tap, pop, correct,
a soft falling "hmm?" for wrong (no buzzer), star chime, hop (Racoon jumps when tapped), steel-drum win
jingle, coins, page flip. They replace the beeps that `sfx.gd` made in code.

**Why**
- FR-20 asks for BGM and SFX besides narration. The user wanted the game to feel lively and immersive.
- The voice teaches phonics: a /s/ or /f/ lost under music is a wrong lesson. Voice clips speak at about
  -20 dBFS; music is evened out to the same level, then sits 10-16 dB under it and 25-31 dB under it while a line
  plays.
- CC0 only: the repo is public, so files must be free to redistribute (not Pixabay or Sonniss), and CC0 needs no
  in-game credits screen. Credits are kept anyway in `reading-racoon/assets/audio/CREDITS.md`.

**Consequences**
- `scripts/autoload/sfx.gd` now plays music too (the screen's loop by scene file name; a lesson's by
  `GameState.lesson_world`) and does the ducking. `speech.gd` plays on the Voice bus.
- About 5.5 MB more in the build (music Ogg at about 80 kbps; SFX 88 KB). `tools/audio/convert.py` trims,
  evens out loudness and encodes.
- Picked from tags and descriptions (the agent can't hear): the team should listen and swap any track that
  feels wrong. A swap is one file in `assets/audio/music` plus its line in CREDITS.md.

**Rejected:** a separate Music autoload (needs a new line in `project.godot`, which keeps local-only changes);
a sidechain compressor on the Music bus (how deep it ducks would depend on the voice's loudness and the Voice
chip); nature ambience under lessons (water and wind noise mask the hissing sounds /s/, /sh/, /f/).

Details: [[10-open-issues]]

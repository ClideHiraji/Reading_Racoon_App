# Music and sound effect credits

Every file here is **CC0 1.0** (public domain dedication, https://creativecommons.org/publicdomain/zero/1.0/).
No credit is required. We give it anyway, with thanks.

Changes made to every file: silence trimmed, loudness evened out (about -20 dBFS RMS), short fades at the
ends, and re-encoded as Ogg Vorbis (music about 80 kbps stereo, sound effects mono).
The scripts: `tools/audio/convert.py` (Python with soundfile and numpy) for music and short sounds, for example
`python tools/audio/convert.py music assets/audio/music home=cozy_puzzle_title_bpm95_0.ogg`, and
`tools/audio/lesson_sounds.py` (also scipy) for the lesson backgrounds and the train.

## Music (`music/`)

| Game file | Plays on | Title | Author | Licence | Source | Original file |
|---|---|---|---|---|---|---|
| home.ogg | Start, login, buddy, Home, shop, stickers, Watch list | Cozy Puzzle Title | MintoDog | CC0 | https://opengameart.org/content/cozy-puzzle-title | cozy_puzzle_title_bpm95_0.ogg |
| map.ogg | Learning path (map) | Children's Game Music 2 - Adventure | heartade | CC0 | https://opengameart.org/content/childrens-game-music-2-adventure | children_soundtrack_2.wav |
| river.ogg | World 1 lessons (Agusan River: meadow and riverbank) | Down the River (album "It's time for adventure vol. 2") | Komiku (uploaded by Loyalty Freak Music) | CC0 | https://opengameart.org/content/down-the-river | Komiku - It's time for adventure vol 2 - 05 Down the river_0.mp3 |
| grove.ogg | World 2 lessons (Mango Grove) | Feel Good Island Loop | Brandon Morris (HaelDB); loop edit by AntumDeluge | CC0 (also offered as OGA-BY 3.0; we use CC0) | https://opengameart.org/content/feel-good-island-loop | feel_good_island_loop_0.ogg |
| village.ogg | World 3 lessons (Bahay Kubo Village) | Children's Game Music 1 - Picnic | heartade | CC0 | https://opengameart.org/content/childrens-game-music-1-picnic | children_soundtrack_1.wav |
| bay.ogg | World 4 lessons (Balangay Bay) | Seaside Village | KarateStudios | CC0 | https://opengameart.org/content/seaside-village | Sea side Village.flac |
| mountain.ogg | World 5 lessons (Mount Mayapay) | Rise Of The Early Dawn | antonioraymond71 | CC0 | https://opengameart.org/content/rise-of-the-early-dawn | rise_of_the_early_dawn.mp3 |
| practice.ogg | Practice menu and games | Children's Game Music 4 - Activity | heartade | CC0 | https://opengameart.org/content/childrens-game-music-4-activity | children_soundtrack_4.wav |
| story.ogg | Story book, Library, reader | Children's Game Music 3 - Home | heartade | CC0 | https://opengameart.org/content/childrens-game-music-3-home | children_soundtrack_3.wav |

## Lesson backgrounds (`ambience/`)

Mono loops of about 30-45 seconds, the end cross-faded into the start, made by `tools/audio/lesson_sounds.py`.
Freesound files are the site's public preview MP3s of these CC0 sounds.

| Game file | Plays in | Title | Author | Licence | Source | What we took |
|---|---|---|---|---|---|---|
| meadow.ogg | World 1 meadow lessons (Feed the Buddy, Rhyme Pop, Sound Baskets) | Ambient Bird Sounds | isaiah658 | CC0 | https://opengameart.org/content/ambient-bird-sounds | birds-isaiah658_0.ogg, rumble under 200 Hz cut |
| riverbank.ogg | World 1 riverbank lessons (Fishing, River Hop) | Creek 06 (loop) | VKProduktion | CC0 | https://freesound.org/people/VKProduktion/sounds/231536/ | the whole loop, hiss over 5 kHz softened |
| grove.ogg | World 2 lessons (Mango Grove) | Park ambiences (birds) | Thimras | CC0 | https://opengameart.org/content/park-ambiences | park_ambience_birds.wav: the 42 s with the most birdsong, rumble under 300 Hz cut |
| village.ogg | World 3 lessons (Bahay Kubo Village) | Chickens | Dann93 | CC0 | https://freesound.org/people/Dann93/sounds/192035/ | the first 45 s |
| bay.ogg | World 4 lessons (Balangay Bay) | Beach Ocean Waves; Seagull on beach | jasinski (via OpenGameArt); squashy555 | CC0 | https://opengameart.org/content/beach-ocean-waves, https://freesound.org/people/squashy555/sounds/353416/ | the four waves in turn, two gull calls |
| mountain.ogg | World 5 lessons (Mount Mayapay) | wind1 | Luke.RUSTLTD | CC0 | https://opengameart.org/content/wind1 | wind1.wav, the first 42 s |

## Sound effects (`sfx/`)

All CC0. Kenney's (www.kenney.nl) come from the OpenGameArt copies of his packs.

| Game file | Used for | Author, pack | Original file | Source |
|---|---|---|---|---|
| tap.ogg | Button taps, wheel ticks, a tile lifted | Kenney, Interface Sounds | Audio/select_002.ogg | https://opengameart.org/content/interface-sounds |
| pop.ogg | Stickers, Racoon landing, choice pops, Racoon taps | Kenney, Interface Sounds | Audio/drop_002.ogg | same |
| correct.ogg | Right answer | Kenney, Interface Sounds | Audio/confirmation_001.ogg | same |
| wrong.ogg | Wrong answer (a soft falling "hmm?", no buzzer) | Kenney, Interface Sounds | Audio/question_002.ogg | same |
| star.ogg | Each star on the lesson-complete screen | Kenney, Interface Sounds | Audio/glass_001.ogg | same |
| hop.ogg | Racoon jumps when tapped, River Hop jumps | Kenney, Interface Sounds | Audio/drop_004.ogg | same |
| scratch.ogg | Pencil: Word Match lines, Word Search, Crossword letters | Kenney, Interface Sounds | Audio/scratch_001.ogg | same |
| fanfare.ogg | Lesson won, level up, trophy, rewards | Kenney, 85 Short music jingles (steel drum) | OGG/jingles_STEEL/jingles_STEEL02.ogg | https://opengameart.org/node/22000 |
| coin.ogg | Coins from chests and the shop | Kenney, 50 RPG sound effects | OGG/handleCoins.ogg | https://opengameart.org/content/50-rpg-sound-effects |
| page.ogg | Page turns in stories and the reader | Kenney, 50 RPG sound effects | OGG/bookFlip1.ogg | same |
| step_grass_1-4.ogg | Racoon's footsteps on the meadow and riverbank (quieter: -28 dBFS) | Kenney, 50 RPG sound effects | OGG/footstep00, 01, 03, 08.ogg | same |
| step_soil_1-4.ogg | Footsteps on the grove's soil path; landing on River Hop's rocks | Kenney, 50 RPG sound effects | OGG/footstep04, 05, 06, 09.ogg | same |
| click.ogg | Combination Lock rings | Kenney, 50 RPG sound effects | OGG/metalClick.ogg | same |
| drop.ogg | Sound Baskets, Sound Boxes | Kenney, 50 RPG sound effects | OGG/dropLeather.ogg | same |
| snap.ogg | A tile set in its slot | Kenney, 50 RPG sound effects | OGG/bookPlace1.ogg | same |
| splash.ogg | Fishing's hook, River Hop's fall | rubberduck, 40 CC0 water / splash / slime SFX | splash_04.ogg | https://opengameart.org/content/40-cc0-water-splash-slime-sfx |
| balloon.ogg | Rhyme Pop | AntumDeluge, Balloon Sounds | balloon_pop.flac | https://opengameart.org/content/balloon-sounds |
| crunch.ogg | Feed the Buddy, Racoon eats | AntumDeluge, Apple Bite (from freesound.org/s/333825) | apple_bite_0.ogg | https://opengameart.org/content/apple-bite |
| sparkle.ogg | Magic Wand, right answer | JaggedStone, Magic Spell SFX | magical_1_0.ogg | https://opengameart.org/content/magic-spell-sfx |
| train.ogg | Syllable Train leaving | FuriousGinger, toy train toot; LordPie1337, Steam Train Chugging ("just give credit") | the toot, then 3.5 s of chugging fading out | https://freesound.org/people/FuriousGinger/sounds/196632/, https://freesound.org/people/LordPie1337/sounds/619241/ |

---
type: decision
status: decided
date: 2026-11-28
issue: 45
graphify: submitted
tags: [decision, game-design, practice, lessons, fr-09, d-043]
---

# D-047 A game style for every lesson and 10 Practice levels

**Decision:** Each of a world's 5 lessons features one game style, and every style is also a Practice game with
10 levels of its own words (the user's choice, 2026-11-28). All 15 styles from the story pack are built at once.

| World | Lesson 1 | Lesson 2 | Lesson 3 | Lesson 4 | Lesson 5 |
|---|---|---|---|---|---|
| 1 Agusan River | Feed the Buddy | Sound Baskets | Rhyme Pop | Fishing | River Hop |
| 2 Mango Grove | Hidden Picture Hunt | Magic Wand Swap | Spin the Words | Word Catch | Syllable Train |
| 3 Bahay Kubo Village | Piko | Combination Lock | Sound Boxes | Sentence Builder | What Happens Next? |
| 4 Balangay Bay | Read It, Make It Happen | Story Detective | Story Shuffle | Word Search | Picture Crossword |
| 5 Mount Mayapay | Word Match | What Happens Next? | Story Detective | Sentence Builder | Story Shuffle |

(Changed 2026-11-29, [[D-053 Game style corrections from the canvas]]: River Hop is new in World 1, Sound Boxes moved to World 3, Bingo removed.)

- **A style is a look.** BKT still picks the skill of every question. The lesson prefers items its style can show;
  a question its style can't show keeps its usual look. Scoring, hints, hearts and the server don't change.
- **New item shapes** where a style needs one: `count` (Sound Boxes), `spot` choices (Read It, Make It Happen),
  `clues` (Story Detective), `from_word` (Magic Wand Swap), and the task types `word_search`, `crossword` and
  `combo_lock`. Word Search and Picture Crossword are vocabulary (Level 4).
- **Word Match** (World 5, lesson 1) replaced Echo Reading on 2026-11-29: see
  [[D-052 Word Match replaces Echo Reading]].
- **Practice:** one game per style (20). A game opens when its lesson is reached on the path. Its 10 levels open
  one after another (finishing a level opens the next), with 1-3 stars (5/5 = 3, 4 = 2, else 1). Levels get
  harder: more choices, longer words. Practice never changes BKT.
- **Reading Garden** (style 15) is not a game: each finished Practice level waters a plant on the Practice page,
  which grows in 5 stages. Nothing wilts and nothing is lost.
- Until word and sound clips are recorded, a "hear the word" style writes the word on a speaker card; the clip
  plays once it exists (the list of lines is `docs/voice/needed-lines.json`).

**Why**
- The user wanted each lesson to have its own game and the same games in Practice with real levels, not
  random rounds.
- Keeping styles as looks (D-043) keeps the BKT evidence the same whatever the look.

**Consequences**
- Rhyme Pop and Word Catch's own Practice screens are gone: every Practice game plays its levels with the lesson's
  task scene. Memory Match stays in My Word Book.
- Content is generated per language track (D-048) by `reading-racoon/tools/content-gen/build.py`, and all of it
  needs a teacher's check.
- The pilot (Dec 1-3) runs on the tag `pilot-2026-12-01`, before this change.

**Rejected:**
- Mixing every style in every lesson: the child can't tell what a lesson is about.
- Practice-only versions with their own rules (timers, Bingo across rounds): two versions of each game to build.

Details: [[10-open-issues]] (issue 45), [[D-043 Practice games come from the adventure]], [[D-048 Two language tracks]],
[[D-049 The way-home story as storybook pages]]

---
type: decision
status: accepted
date: 2026-11-29
issue: 45
graphify: submitted
tags: [decision, game-styles, lessons, bkt]
---

# D-055 A lesson keeps to its game

**Decision:** Every question in a lesson, the Racoon's Rescue questions too, is one the lesson's game style can
show. The session first takes a question for the skill BKT picked; if the game has none for that skill, it takes
one for another skill at that level, then at the lesson's level. Only a game with no question at all falls back to
any question in its own look. The four World 1 games with their own questions (Feed the Buddy, Sound Baskets,
Fishing, River Hop) take only the questions written for them (`variant` = the game), so the wording always fits
the game ("Dakpa ang isda...", "Lukso sa bato...", "Ibutang sa bukag o basket").

**In the game (2026-11-29):**
- `reading-racoon/scripts/core/lesson_session.gd` `_pick()`, `scripts/core/question_bank.gd` `pick(..., only_preferred)`,
  `scripts/core/game_styles.gd` `OWN_QUESTIONS`, `lesson_takes()`.
- `reading-racoon/tools/content-gen/build.py`: World 1 questions per game (8 each for Sound Baskets, Fishing and
  River Hop; Feed the Buddy has 8 food-sound and 8 food-letter questions), each block with its own random stream.
- `tests/run_tests.gd`: every World 1 lesson's questions and its rescue fit the game, both tracks.

**Why**
- The user's play test (2026-11-29): lessons showed questions from other games (a letter question in Feed the
  Buddy, a basket question in Fishing and River Hop, plain cards in the rescue). "The consistency of the game is
  always important."

**Consequences**
- Changes [[D-047 A game style for every lesson and 10 Practice levels]]: BKT still picks the skill, but the game
  can now override it when it has no question for that skill. A lesson in a one-skill game (Rhyme Pop: rhymes)
  practises that skill only; BKT still records each answer under the question's own skill.
- A game with few questions repeats one before the lesson ends (8 questions, 8 or more written per World 1 game).
- Worlds 2 to 5 follow the same rule with the questions their games already accept; they have no questions of
  their own yet.

**Rejected:** keeping mixed questions with the game's look only where it fits (what the play test showed as bugs).

Details: [[10-open-issues]] (issue 45), [[D-053 Game style corrections from the canvas]] (play-test fixes)

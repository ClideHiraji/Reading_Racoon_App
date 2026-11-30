---
type: decision
status: accepted
date: 2026-11-30
issue:
graphify: submitted
tags: [decision, bkt, content, difficulty]
---

# D-056 Easy, medium and hard questions picked from mastery

**Decision:** Every lesson question has a difficulty (1 easy, 2 medium, 3 hard). BKT still picks the skill;
the lesson then asks the difficulty that fits the child's P(L) for that skill: under 0.45 easy, under 0.75
medium, else hard. Racoon's Rescue asks easy ones. Each choice question has an easy version (2 choices, the
wrong one unlike the answer) and a hard version (4 choices, one that sounds or looks like the answer) beside
it; a lesson asks only one version of a question. Every lesson has at least 8 different questions with all
three difficulties, in both tracks.

**Why**
- The user: "since this is an adaptive gameplay and BKT adjusts the difficulty, there should be questions
  that are hard, medium and easy". Before, BKT changed only the skill and the world; all questions of a skill
  in a world counted the same.
- The user asked for the difficulty rules to come from research, not guesses: the features and sources are
  in [[07-curriculum-content]] ("Difficulty inside a level").

**Consequences**
- Content: `tools/content-gen/build.py` `difficulty()`, `variants()`, `more_for_thin_lessons()`; new draft
  questions for the thin lessons (Rhyme Pop, Sound Boxes, Spin the Words, Syllable Train, 3-ring locks,
  2-pair Word Match, long and short sentences, 4x4/5x5 word grids, five-event stories in English and
  Filipino). All are drafts for teacher review.
- Game: `QuestionBank.pick(..., difficulty)` takes the closest difficulty; `LessonSession.difficulty_for()`;
  a question's versions share `base`, so a lesson asks it once. The Combination Lock draws 3 rings.
- BKT's guess rate already follows the number of choices (1/2 for easy, 1/4 for hard).
- Not done: XP by difficulty or mastery (asked next), the teacher's per-skill L1-L5 grid.

**Rejected:** Grading each kind of question into thirds by rank (easy = the easiest third): it gave every
lesson three tiers, but "hard" could be no harder than "easy" when the questions were alike.

Details: [[10-open-issues]] · [[D-053 Game style corrections from the canvas]]

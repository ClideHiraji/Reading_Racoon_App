---
type: decision
status: accepted
date: 2026-11-29
issue: 45
graphify: submitted
tags: [decision, game-design, practice, lessons]
---

# D-052 Word Match replaces Echo Reading

**Decision:** World 5's first lesson (Mount Mayapay) and its Practice game are now **Word Match**: written words
on the left, their pictures mixed up on the right, and the child taps a word and then its picture (or the
picture first) to draw a line. Once every word has a line, that is the answer. Echo Reading (record yourself
reading, not scored) is gone, with its microphone code.

- **Content:** task type `word_match` with `pairs` [{id, picture, label}] and `answer` (the pair ids joined with
  "|"). Fluency, level 5, RL1PWS-I-5 (reading words automatically), in English on both tracks. Practice levels go
  from 2 pairs of short words (levels 1-3) to 4 pairs of longer words (levels 7-10); no two words in a set start
  with the same letter, so the first letter alone doesn't give it away. Lessons have 8 sets (3 or 4 pairs).
- **Scoring:** like a crossword, the whole set is one answer. A wrong line counts once every word has a line. On
  the second try the right lines stay (green) and only the wrong ones go. The words are never read aloud, since
  reading them is the task. The guess rate is the skill's table rate (pairs aren't `choices`).
- A lesson now gives any item with its own look (Word Search, Crossword, Word Match...) that look even outside
  its lesson's style, instead of the plain tap-choice screen.

**Why**
- The user (2026-11-29): Echo Reading is tricky to build (microphone permission, recording on 4 shared laptops,
  and it never counted for BKT anyway); connecting words to pictures is easy to build and checks real reading.

**Consequences**
- `audio/driver/enable_input` is off again; the local Android preset no longer needs the microphone permission.
- The story page lost its record buttons; Racoon still reads it aloud.
- Rejected: keeping Echo Reading in Practice only; scoring each line on its own (one item would give BKT several
  answers).

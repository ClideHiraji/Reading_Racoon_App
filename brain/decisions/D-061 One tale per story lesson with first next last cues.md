---
type: decision
status: accepted
date: 2026-12-01
issue: 49
graphify: submitted
tags: [decision, content, stories, lessons, comprehension, voice]
---

# D-061 One tale per story lesson, with First / Next / Last cues

**Decision:** Each story lesson reads one folk tale of medium length, and every question in that lesson is about
that tale. Six tales, one per lesson:

| Lesson | Tale | Words (en / fil) | Questions |
|---|---|---|---|
| World 3 What Next | The Monkey and the Crocodile | 59 / 57 | 9 |
| World 4 Story Detective | Why the Carabao's Hoof Is Split | 88 / 84 | 10 |
| World 4 Story Shuffle | The Greedy Crow | 64 / 62 | 11 orderings |
| World 5 What Next | The Man with the Coconuts | 91 | 9 |
| World 5 Story Detective | Who Broke the Pugu's Eggs? | 102 | 9 |
| World 5 Story Shuffle | The Hawk and the Coling | 93 | 11 orderings |

Story Shuffle now orders events from its tale (3 events easy, 4 medium, 5 hard), shown after the story, and
each slot has a mango tag with its number and cue word: FIRST, NEXT, (THEN, AFTER THAT,) LAST; Filipino UNA,
SUNOD, (PAGKATAPOS, SAKA,) HULI; Bisaya UNA, SUNOD, (DAYON, HUMAN,) KATAPUSAN. The question says "What happened
first, next and last? Put the story in order."

Same day, from the user's play test:
- The book button opens the story again as its own card that stays quiet until PLAY; PLAY / STOP lets the child
  hear it or read alone (the first showing still reads itself). CLOSE (or Back) stops the voice at once. The words
  scroll inside the card, so CLOSE stays on screen for long stories, on a phone and a laptop.
- English says "syllables", not "parts" ("How many syllables can you hear in ...?"). Filipino and Bisaya already
  said "pantig".
- Combination Lock asks for the right combination: "Find the right combination to make the word you hear. Then
  open the lock." (Filipino "Hanapin ang tamang kombinasyon...", Bisaya "Pangitaa ang sakto nga kombinasyon...").
  The old Filipino and Bisaya lines said "spin the wheels".
- The chest's coins card had no padding and a wrapping label with no width, so its words stacked: now padded
  and wide enough for one or two lines.

**Why**
- The user (2026-12-01): stories should be quick to read, not too short or long; a story lesson should have one
  story with all its questions about it; sequencing was "too hard and too confusing".
- Grade 1 sequencing activities use 3 picture or sentence cards on a First / Next / Last board, with the cue words
  in a row and numbered boxes, and fewer cards for the youngest (Super Teacher Worksheets, education.com,
  Boom Learning "First, Next, and Last"). DepEd's Grade 1 lesson exemplar on story sequencing uses the
  "Una... Sunod... Huli..." sentence starters.
- The book button used to play the story with `Speech.say` over a plain overlay; closing the overlay never stopped
  it, so it talked over the choices and the next lines.

**Consequences**
- 10 tales from D-058 left the game (git history has them). D-058's "4 tales per lesson" is replaced.
- Voice: 84 new lines in `docs/voice/needed-lines.json` (95 sentences per buddy without a clip), 176 dropped.
  Until they are recorded those lines stay silent (the words still show).
- Practice's Story Shuffle still uses the drafted event lists (`words.py` SEQUENCES); the pre/post-test stories
  stay as they are.
- Old device voice: no script calls `DisplayServer.tts_*` since 2026-11-26 and every pre/post-test sentence has a
  Roco and Rina clip, so a robotic voice can only come from a build older than that. `tests/run_tests.gd` now fails
  if any script calls the device voice.

**Rejected:**
- Keeping 4 short tales per lesson: the user wants one story per lesson.
- Numbers only on the Story Shuffle slots (as before): children didn't read them as "what came first".

Details: [[10-open-issues]] (issue 49), [[D-058 Lesson stories are real Filipino folk tales]]

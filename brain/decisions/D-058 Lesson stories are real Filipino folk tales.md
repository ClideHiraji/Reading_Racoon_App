---
type: decision
status: accepted
date: 2026-11-30
issue: 49
graphify: pending
tags: [decision, content, stories, lessons, comprehension]
---

# D-058 Lesson stories are real Filipino folk tales

**Decision:** The lessons that read a story and ask about it use real Filipino folk tales, retold in short
Grade 1 sentences, not stories we wrote. There are 16 tales, 4 for each story lesson, and each lesson reads only
its own: World 3 What Next, World 4 Story Detective, World 5 What Next and Story Detective. Each tale has 5-6
questions, with easy and hard versions made as in [[D-056 Easy medium and hard questions picked from mastery]].
The bridge track reads Worlds 3-4 in Filipino and World 5 in English; the English track reads all of them in
English. The game's built-in Library books and Watch & Listen songs are gone too: those come only from the
teacher site.

**Sources:** 15 tales from Dean S. Fansler, *Filipino Popular Tales* (1921, told by U.P. students from Cavite,
Batangas, Manila, Mindoro, Laguna, Pampanga, Iloilo and Ilocos), and one, The Man with the Cocoanuts (a Tinguian
tale), from Mabel Cook Cole, *Philippine Folk Tales* (1916). Both are public domain on Project Gutenberg (#8299,
#12814). Each passage names its tale, teller and book (`credit`, `source_url`).

**In the game (2026-11-30):**
- `reading-racoon/tools/content-gen/folk_stories.py`: the tales, their questions and a self-check (word caps,
  answers among the choices, 8+ questions per lesson). `build.py` leaves out the drafted level 3-5 stories and
  their questions (bridge from `content-draft-v2.json`, English from the pilot and `english.py`) and adds these.
- `scripts/core/game_styles.gd`: `OWN_QUESTIONS` now has `what_next` and `story_detective`; the questions carry
  `variant` = their lesson.
- `docs/review/lesson-questions.md` lists every story question for the teachers.

**Why**
- The user (2026-11-30): search for real stories, Pinoy and everyday ones from books that exist, write questions
  for them, give each lesson its own stories so none repeat, and "don't make it up".
- Retold, not pasted: the printed tales are long prose for adults, far over the word caps (60 / 100 / 130), and
  only the Filipino retelling fits the bridge track. The retelling keeps each tale's characters, events and
  ending; cruel parts are softened (the monkey only gets hurt, the men on the salt bridges aren't mentioned).

**Consequences**
- 16 stories replace 14 (bridge) and 8 (English) drafted ones. Voice lines to record
  (`docs/voice/needed-lines.json`): 204 new (102 per track), 130 drafted ones dropped, 1,640 in all.
- Story Shuffle still uses the short drafted event lists (`words.py` SEQUENCES), and Practice's What Next its
  drafted mini-stories (NEXT_STORIES). The pre- and post-test stories stay as they are (the study's fixed test).
- Teachers check the Filipino wording and the questions before the study.

**Rejected:**
- Copying open-licence picture books (Let's Read, StoryWeaver, Bloom): the sites only load in a browser, and we
  don't copy whole books into the app.
- Keeping the drafted stories: the user wants real ones.

**Changed 2026-12-01:** one tale per story lesson (6 tales), and Story Shuffle reads one too: [[D-061 One tale per story lesson with first next last cues]].

Details: [[10-open-issues]] (issue 49)

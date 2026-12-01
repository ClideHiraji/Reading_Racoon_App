---
type: decision
status: accepted
date: 2026-11-29
issue: 45
graphify: submitted
tags: [decision, game-design, game-styles, canvas]
---

# D-053 Game style corrections from the canvas

**Decision:** The user corrects the game styles one by one on the design canvas first. Each correction is
written here and built on the canvas; when the user says the style pass is done, the corrections go into the
game in one go (then each section gets ✅ and the date).

**Applied to the game (2026-11-29).** The user: "apply it now and we can change the rest or the world later".
Every section marked ✅ is in the game. **Still to do** (not in the game yet):
- **Practice:** the walking scenes show only in lessons. In Practice these styles lay their things out in their
  own field, with no scene behind them.
- **Racoon's own moves** (throw, eat, walk, cast, reel): for now he leans, turns and uses his `happy` move.
- **Shaders:** the balloon-string wiggle and the fish-body wiggle.
- **Art:** `assets/scenes/` holds 12 SVG layers (meadow and river bank, laptop and phone, back / trees / ground)
  drawn by `reading-racoon/tools/scene-art/make_scenes.py` in the canvas style; the user may redraw them in
  Inkscape (keep the left and right edges matching). The World 1 map background is drawn in code
  (`world_trail.gd`), not an SVG yet.
- **Food:** new food pictures (pineapple, papaya, ...) and the children's "What is this?" check. Feed the Buddy
  uses the 10 food pictures the game has.
- **River Hop's splash** (particles and sound) when he falls in.
- **Checks:** frame rate and memory of a full lesson on the 4 team laptops; the per-style tests of rule 9 (right,
  wrong then right, wrong twice, missed drag, rescue) are only partly written.

**Found while applying (in the game now):**
- A question the lesson's style can't show (for example a letter question in a Feed the Buddy lesson) keeps
  its usual cards, placed to the right of Racoon (`FitBox.left`), and he goes back to his spot first.
- Rhyme Pop takes only rhyme questions (competency RL1PA-I-3, with a picture); other questions in its lesson
  show in their usual look.
- The food first-sound questions now ask "Which food starts with this sound?" (fil "Aling pagkain ang
  nagsisimula sa tunog na ito?", bis "Asa nga pagkaon ang nagsugod sa kini nga tingog?"), so they read right
  in any style that shows them (Fishing, Sound Baskets), not only in Feed the Buddy.
- Racoon's bubble on the river bank: on a phone's Fishing it stays on the river and the fish swim below it; on
  a laptop's Fishing the river is too short for both, so it goes beside his head; in River Hop it goes over his
  head, no lower than the far bank. It follows him when he moves.
- Food and things lie on the grass with no paper card behind them (the card look is cleared after the button
  builds it).

Canvas: the "Reading Racoon game styles" Design artifact (Play board + one board per style). A copy of the
canvas code that runs these flows is kept at [[2026-11-29 canvas Play board.html]] (see `feed()`,
`basketFlow()`, `popFlow()`, `boxFlow()`, `dragStart()` and the `feed_buddy` / `sound_baskets` / `rhyme_pop` /
`sound_boxes` branches of
`screen()`): use it as the reference for the exact order of steps.

## Play-test fixes (user, 2026-11-29; bug numbers = the user's screenshot file names)
- **Bugs 1, 2, 5-9, 12, 15-17: a lesson keeps to its game**, the rescue too ([[D-055 A lesson keeps to its game]]).
  World 1 games ask their own questions: Feed the Buddy (food first sound, and bug 1's idea: one food on the grass,
  the letters above Racoon and the food, the right letter and he eats it), Sound Baskets ("Ibutang sa bukag o
  basket": bukag stays, basket beside it), Rhyme Pop (rhymes only), Fishing ("Dakpa ang isda nga adunay letra nga
  imong nadungog"), River Hop ("Lukso sa bato nga ang hulagway nagsugod sa kini nga tingog").
- **Bugs 4, 7, 9-11, 14: nothing written after the question.** The sound or word is only heard from the speaker. A
  line stays silent until its clip is recorded (`docs/voice/needed-lines.json`, now 1715 lines, made with the voice
  lab); the game no longer writes "(m)" or "(iring)" as a stand-in.
- **Bug 3: dragging.** The dragged copy of a food or thing has no white paper box (`ChunkyButton.bare`, kept by
  copies). A drag that lands on Racoon or the basket skips the trip there and plays the check or drop at once; a
  tap still flies it there.
- **Bug 5 note: bee in Bisaya is buyog** (was putyukan), `tools/content-gen/words.py`.
- **Bug 13: River Hop.** Racoon is drawn in front of the rocks (the lesson's answer card and dialogs stay above
  him), and each picture card sits on its rock instead of floating over it.
- **Bug 17: the bubble over the question card** came from a rescue question in plain cards with Racoon on the
  bank; gone with the rule above.
- **Bug 18 and the map (Artboard 3 on Page 2 of the canvas):** on a laptop the map sits in the middle and Racoon
  stands on the stone beside the current lesson, inside the map (the side column is gone). World 1's map: the
  river runs through every lesson, grass and flowers on both banks, Racoon's stone on the bank beside his lesson,
  and a dense forest down both sides, drawn with circles in `world_trail.gd` (no picture memory).

## World 2 · Mango Grove, redone (user, 2026-11-29) — canvas ✅, game: ✅ 2026-11-30 (every lesson walks the grove; what is left: "World 2 in the game" below)
- **Order (canvas Page 1, World 2 row):** 1 Magic Wand Swap, 2 Spin the Words, 3 Combination Lock, 4 Sound Boxes,
  5 Syllable Train. **Hidden Picture Hunt is removed** (no use for reading comprehension). On the canvas Word Catch
  now sits in the World 3 row: **World 3 becomes Piko, Word Match, Word Catch, Sentence Builder, What Happens Next?**
  (confirmed by the user, 2026-11-29). **World 5 is about sentences and reading, so Word Match leaves it** (user, 2026-11-29): World 5 becomes 1 Read It,
  Make It Happen, 2 What Happens Next?, 3 Story Detective, 4 Sentence Builder, 5 Story Shuffle (Read It, Make It
  Happen picked for lesson 1 as the reading-a-sentence game; the user may change it). Canvas updated (titles and a
  note).
- **Background (Artboard 4, Page 2):** a walking scene like World 1's: mango trees at the top, grass, and a soil
  path Racoon walks along. Things he finds lie on the path. Same scroll-and-walk rules as the World 1 scenes (praise
  first, then he walks on, rule 14).
- **Lesson 1, Magic Wand Swap:** walking the path, Racoon finds something. Question (voice only, never printed):
  "You found (word). Complete the word and pick it up." The word with an empty box; tap or drag a letter into the
  box. Right: he picks the thing up and walks on to the next find, until the lesson ends.
- **Lesson 2, Spin the Words:** Racoon comes to a wheel beside a picture and a word with a missing letter (the logic
  stays). The picture is on a **wooden sign in the ground**, the wheel stands on a **stand in the ground**, and the
  word's letters are on a **wooden sign in the ground**. Right: he walks past to the next picture, wheel and word.
- **Lesson 3, Combination Lock:** up to **4 syllables** at the hard levels (canvas 2026-11-29: Practice level 7 has 3 rings, level 10 has 4, one ring per syllable; the generator must make these words). Racoon finds a chest; the right
  combination of word parts opens it. The sound button goes where it fits best (our choice). **No word under the
  combination** (the child reads it). Right: the chest opens and gives **3 or more coins each time, no pop-up**; he
  walks past to the next chest.
- **Lesson 4, Sound Boxes:** boxes in the ground block the path; answering right clears them and he passes, box after
  box until the lesson ends.
- **Lesson 5, Syllable Train (Artboard 5, Page 2):** a mysterious train station on the path (soil path, rail road,
  a box of words, a picture sign board). The guardian won't let Racoon ride until every question is done: put the
  words in the right order to load them onto the train. Right: the train moves forward out of the frame, unloads,
  and a new train comes in with a new picture. Wrong: the box of words is thrown back out.
- **In the game (to do):** `GameStyles.WORLD_LESSONS[2]` and the generator's `GAME_WORLD` (drop hidden_hunt, move
  combo_lock and sound_boxes to World 2, word_match and word_catch to World 3, read_make into World 5 lesson 1), World 2 questions of their own like World 1
  (`OWN_QUESTIONS`), a "grove" scene in `ui/scene_stage.gd` + `tools/scene-art/make_scenes.py`, and each style on it.
  ✅ 2026-11-30: the order, the generator, the grove scene and every World 2 style on it. Not yet: World 2
  questions of their own (`OWN_QUESTIONS`).
- **Canvas:** the user asked for quick, low-cost canvas updates; the effort goes into the game. **The canvas is for the
  look only** (user, 2026-11-29: its behaviour is buggy): the game is built from these notes in Godot, not by copying
  the canvas code. Later canvas notes: no big speaker beside the chest (the question card's speaker stays); on a
  phone the Sound Boxes stand in a column with a check-mark-only DONE button; the train is big like Artboard 5 (a
  large engine and cars on the rail, the picture board and the box of words on the left).
- **Racoon and his bubble (user, 2026-11-30; canvas done, game ✅ 2026-11-30):** in every World 2 lesson his speech
  bubble sits **below him**, under his feet past the soil path, tail pointing up. In Magic Wand Swap Racoon is
  **bigger** (laptop 160 to 210 px wide, phone 150 to 200, like Combination Lock). **On the phone Racoon is the
  same size in every World 2 lesson: 200 px wide** (user, 2026-11-30: "be consistent"), **and on the laptop:
  210 px wide** in every World 2 lesson.
- **Magic Wand Swap on the laptop (user, 2026-11-30; canvas done, game ✅ 2026-11-30):** the found thing sits **left of**
  the word; the letter choices go **under** the word; all of it stands **on the soil path** (scaled down to fit
  the path). The phone layout stays as it is (user: "it's good"). Then (same day): the found thing **beside
  Racoon** (30 px gap) and Racoon with the found thing, word and letters **centred together** on the screen.
- **Spin the Words on the phone (user, 2026-11-30; canvas done, game ✅ 2026-11-30):** the picture sign goes **up above**
  the wheel and the word, **centred** over them, on a short leg that stands **in the grass** behind them (not a
  tall post down between them); the wheel and the word stay on the path. The row is narrower, so everything is
  drawn bigger to use the space. Laptop unchanged.
- **Combination Lock on the laptop (user, 2026-11-30; canvas done, game not yet: it moved to World 3 lesson 1 the same day, so its chest layout comes with the village walk):** Racoon **closer to the chest**
  (30 px gap, the pair centred on the screen); the OPEN button goes **under the chest** and is a bit smaller
  (200 x 76 instead of 260 x 100, text 30 px) but still easy to see. A **square undo button with an undo icon**
  (lighter orange `#ffc98a` with OPEN's darker edge, dark icon, as tall as OPEN) sits **left of OPEN**, on the laptop and the phone; it turns the rings back to where
  they started. The two buttons are centred under the chest and **keep the same size at every level**: a 3 or 4
  ring chest scales down to fit, the buttons don't. **Phone:** the chest is taller (ring arrows 76 px instead of
  56, word boxes 160 instead of 110, word 62 px) to use the free space above the path; it still stands on the path.
  The rings stay in **one row**. On the phone the chest is drawn at the **4-ring scale at every level**, so a 2 or
  3 ring chest has the same size rings and boxes as a 4 ring one (it is just narrower). (A two-row layout was
  tried and undone, user 2026-11-30.) A 2 ring chest on the phone has wider rings (190 instead of 150) so the
  chest looks about square. Racoon's bubble (under his feet) must never cover
  the buttons: on the laptop he stands farther from the chest when it would (gap 30 px or more).
- **Sound Boxes, World 2 lesson 4, now lesson 1 (user, 2026-11-30; canvas done, game ✅ 2026-11-30):** the check (DONE) button goes
  **under the boxes**, centred, below the path, on the laptop and the phone. Laptop: the boxes sit a little higher
  on the path. Phone: the column of boxes moves right, clear of Racoon's bubble, so the bubble never covers the
  check button and there is breathing space beside him.
- **Syllable Train on the laptop, matched to the updated Artboard 5 (user, 2026-11-30; canvas done, game ✅
  2026-11-30):** the picture on a **sign on its post, left of the train**; a **bigger engine**; **one long rail** across;
  the parts each in **their own wooden box ("box of choices") in a row on the path under the rail** (no single
  crate). A placed part leaves its box empty; a wrong answer puts the parts back in their boxes. Phone unchanged.
  Then (same day): the **train and its rail stand in the grass**, just above the soil path, and the rail runs
  **across the whole screen**; the boxes of parts (a bit smaller, 0.9) sit **on the path** under the rail. The
  **picture sign stands on the path**, left of the boxes, and is drawn **over the rail and the train**. The train
  **never covers the question card** (it shrinks to fit under it).
- **Syllable Train on the phone (user, 2026-11-30; canvas done, game ✅ 2026-11-30):** nothing is rescaled by the number
  of syllables. The **train stands in the grass, higher up**, on a rail across the screen; its cars always fit on
  screen and a long train lets its **engine run off the left edge**. The **picture sign stands in the grass behind
  the train, not on the rail**. The **boxes of parts sit on the path** right of Racoon, **2 per row** (3 or 4
  parts make 2 rows), never shrunk. His bubble is narrower here (220 px) so it stays clear of the boxes.
  The **parts (choices) are light wood brown** (`#dcae78`, edge `#a7753f`, dark text), not blue, on laptop and
  phone, in their boxes and in the cars.
- **Syllable Train motion (user, 2026-11-30, reminder):** right answer: the train **drives forward** (engine
  first, to the left) **out of the frame**, then **a new train rolls in** from the right with the next picture.
  The rail, the sign and the boxes stay. **Smoke puffs** rise from the chimney while the train moves (arriving
  and leaving), and stop when it stands still. Canvas done (laptop and phone), game ✅ 2026-11-30 (`CPUParticles2D`
  puffs; the scene does not scroll at the station).
- **World 2 in the game ✅ 2026-11-30.** Every World 2 lesson (Sound Boxes, Magic Wand Swap, Spin the Words, Letter
  Jumble, Syllable Train) walks the grove: `GameStyles.SCENES`, scene `grove` in `ui/scene_stage.gd` (no river; Racoon
  on the soil path). The lesson puts him at the canvas spot (laptop 40 px from the left, 210 px wide; phone 22 px,
  200 px), in front of the task's things, with his bubble under his feet, and stands the task on the path right of
  him (`FitBox.area`; a phone draws it up to 1.3x). Laptop Magic Wand and Letter Jumble put him and the found thing
  side by side in the middle; right, the thing flies into his paws. After each finished question (right, or the
  answer shown, like World 1 since the same day) he walks on and the task stays behind (`SceneStage.walk_past`); at
  the station the train drives off instead (`order_tiles_task.gd` `leave()`). Wooden signs and boxes: `ui/wood.gd`.
  Screenshots: [[2026-11-30 world 2 grove laptop.png]], [[2026-11-30 world 2 grove phone.png]]
  (`tests/scene_shots.gd -- --world=2`).
  **Still left for World 2:** its own questions (`OWN_QUESTIONS`, Magic Wand's voice-only "You found ..."); Practice
  has no scene (as World 1); Racoon's pick-up and throw moves (the found thing just flies into him); Sound Boxes'
  boxes don't sink into the ground (they turn green and stay behind as he walks); Letter Jumble's letters are blue
  (the canvas has plum); Spin the Words keeps the game's bigger wheel, so on a phone it is fitted to the narrow space
  right of Racoon; checks on a real phone and the team laptops (frame rate with the smoke).
- **World 3 background, Bahay Kubo Village (user, 2026-11-30, Artboard 4 on Page 2; canvas: Piko, game: not
  yet):** sun and clouds in the sky, **bahay kubo houses with trees between them along a dirt road**, green grass,
  and the same soil path at the bottom as the grove. Drawn by `tools/scene-art/make_scenes.py` (scene `village`,
  layers `assets/scenes/village_*`); SceneStage does not use it yet. **Piko walks it** (user, 2026-11-30): same
  walking rules as World 2 (Racoon on the soil path, 200 px phone / 210 px laptop, bubble under his feet, the
  cards stand on the path; right: praise, then he walks on and the village scrolls). **All five World 3 lessons
  walk the village** (user, 2026-11-30): Piko, Word Match, Word Catch, Sentence Builder, What Happens Next?. On the
  canvas Sentence Builder and What Happens Next? share their boards with World 5, so those show the village too
  until World 5 gets its own scene.
- **Lessons ordered by skill (user, 2026-11-30; canvas done, game ✅ 2026-11-30).** Inside each world the lessons go
  Phonological Awareness, Phonics, Vocabulary, Reading Fluency, Literal Comprehension; each world's story lesson
  stays last (River Hop, Syllable Train). Skill and level per lesson (L = world):
  - World 1: Feed the Buddy (PA L1), Rhyme Pop (PA L1), Sound Baskets (Phonics L1), Fishing (Phonics L1), River Hop (PA L1, story end).
  - World 2: Sound Boxes (PA L2), Magic Wand Swap (Phonics L2), Spin the Words (Phonics L2), Letter Jumble (Vocabulary L2), Syllable Train (Phonics L2, story end).
  - World 3: Combination Lock (Phonics L3), Word Match (Vocabulary L3), Word Catch (Vocabulary L3), Sentence Builder (Fluency L3), What Happens Next? (Comprehension L3).
  - World 4: Word Search (Vocabulary L4), Picture Crossword (Vocabulary L4), Read It, Make It Happen (Fluency L4), Story Detective (Comprehension L4), Story Shuffle (Comprehension L4).
  - World 5: Read It, Make It Happen (Fluency L5), Sentence Builder (Fluency L5), What Happens Next? (Comprehension L5), Story Detective (Comprehension L5), Story Shuffle (Comprehension L5).
  Judgement calls: Feed the Buddy and River Hop count as PA (L1 has no Vocabulary); Letter Jumble as Vocabulary L2
  (its only game). Syllable Train's questions are tagged PA L2 in the content, so it counts as PA, not Phonics.
  **In the game ✅ 2026-11-30** (user: "fix the gaps"): `GameStyles.WORLD_LESSONS` and the generator's
  `GAME_WORLD` follow this order; Piko and Hidden Picture Hunt are gone (scripts removed, old Practice stars
  dropped on load); **Letter Jumble** is a new style that reuses the order-tiles task (`variant: "letters"`).
  Content gaps filled (both tracks): Letter Jumble 10 vocabulary questions in World 2; Word Match moved from
  World 5 to World 3 and tagged vocabulary (8); Read It, Make It Happen tagged **fluency** (`RL1CAT-I-1`, 8 in
  World 4) plus 8 new in World 5. A test checks each of these lessons has at least 3 questions of its skill.
  Still mixed by design (BKT picks the skill): Feed the Buddy, Sound Baskets, Fishing, Word Catch. Not yet in the
  game: the World 3-4 walking scenes and layouts from the canvas (World 2 ✅ 2026-11-30, see above).
- **Swap (user, 2026-11-30; canvas done, game ✅ 2026-11-30: the order, and Letter Jumble walks the grove):** Letter Jumble moves to **World 2 lesson 3** (it walks
  the mango grove) and **Combination Lock moves to World 3 lesson 1** (it walks the bahay kubo village). World 2:
  Magic Wand Swap, Spin the Words, Letter Jumble, Sound Boxes, Syllable Train. World 3: Combination Lock, Word
  Match, Word Catch, Sentence Builder, What Happens Next?. Both keep every layout fix made on the canvas.
- **Piko is REMOVED; World 3 lesson 1 is now Letter Jumble (later swapped to World 2 lesson 3, see above) (user, 2026-11-30: "remove piko, it's hard to
  implement"; canvas done, game ✅ 2026-11-30: Piko gone, the `jumble` style in, laid out on the grove as below).** Racoon walks the village path and finds something (its picture); its
  word is only heard (speaker in the question card, never written). Empty boxes, one per letter, with the
  letters jumbled under them (never shown in the right order). Tap the letters in order; they fill the boxes
  left to right; tap a filled box to take it and the ones after it back. When every box is full the word is
  checked: right, he picks the thing up and walks on; wrong, the letters go back (usual 2-try rule). Practice
  levels 1 and 4 spell 3 letters, 7 spells 4, 10 spells 5. Laptop: the thing left of the word, beside Racoon,
  like Magic Wand Swap; phone: letters, boxes, then the thing, in a column. The game needs a `jumble` style and
  its own words with pictures (canvas stand-in list in `Play.dc.html`, `JUMBLE`). The canvas board keeps its file
  name `S_piko.dc.html`. The hopscotch design below is kept only as history.
- **(Removed) Piko = hopscotch, played on the ground (user, 2026-11-30):** the view looks down
  at the soil, where a chalk piko court is drawn (classic 1, 2, 1, 2 squares from the start line, one square per
  choice). The choices are written in the squares; the word is only heard (a round sound button, no text).
  Racoon stands at the start line. Tap a square: he **tosses his stone** onto it. Right: he **hops** up to that
  square and picks the stone up, then the view goes back to the village and he walks on. Wrong: the square
  shakes and the stone comes back; usual 2-try rule.
- **Picture signs (user, 2026-11-30; canvas done, game ✅ 2026-11-30, `Wood.picture`):** every wooden picture sign (Syllable Train,
  Spin the Words) has a **white sheet under the picture**, so brown pictures still show on the wood.

## Rules for every corrected style (the game must keep all of these)
1. **One answer per item:** each style still sends exactly one answer to the lesson (`answered` once per try);
   scoring, BKT, two tries, hearts and Racoon's Rescue stay as they are.
2. **Lock while animating:** from the moment a choice is picked until its animation ends, other picks and drags
   are ignored (no double answers).
3. **Let go after a wrong pick:** when a wrong pick's animation ends, the style releases it (nothing "held"),
   so the child can pick again. The tried choice can't be picked again (faded, or gone in Rhyme Pop).
   (A canvas bug broke this once; see Rhyme Pop.)
4. **A drag that misses** (dropped away from the target, more than 70 px) flies back and is **not** an answer:
   no heart lost, no try used.
5. **Tap = drag:** tapping a choice does the same as dragging it onto the target. After a drag, the tap that
   the release would also fire is ignored.
6. **Next question resets everything:** held choice, step, drag and the pointing hand; the new cards **pop in**
   (grow from small), nothing slides back from the last question.
7. **Stopping cancels timers:** closing the lesson, Next, or the rescue starting cancels any step still
   waiting (Godot: check the item is still current after each `await`).
8. **Pointing hand:** shows on the thing to tap for sound until it's tapped once in that question.
9. **Tests for every style:** right answer, wrong then right (second pick works), wrong twice (answer sheet),
   drag that misses (no score), and rescue mode.
10. **An arrival animation plays once per question.** Choices that fall in, pop in or swim in do it when the
    question appears, and never again in that question (not after a wrong pick, not when the hint shows).
    Canvas bug 2026-11-29: after a wrong pick the food fell from the trees again.
11. **No flash of the old question.** After a right answer the old choices stay hidden (eaten, faded, gone)
    through the praise, and the next question's choices appear only when it starts, already in their
    arrival animation. Canvas bug 2026-11-29: the old food reappeared for a moment before the new food fell.
    In Godot: free or hide the old choice nodes before building the new ones, and start new ones invisible.
12. **Racoon's speech bubble never covers anything the child needs** (the question, the pointing hand, choices,
    the basket, balloons). In the walking meadow scenes (Feed the Buddy, Sound Baskets, Rhyme Pop) it sits **on the
    river under him** (the water is only scenery there), with its tail pointing up at him (user, 2026-11-29). In
    the game, check each style's bubble spot on both laptop and phone. ✅ 2026-11-29 (river bank spots: see
    "Found while applying" at the top).
13. **XP only at the end of a finished lesson** (user, 2026-11-29). No XP is given during a lesson (no XP pops
    or counters per answer); all of the lesson's XP is added **once, on the lesson-complete screen**, after the
    last question. A lesson can't be "cut" for XP: stopping midway (the close button → STOP) gives **no XP**
    and nothing is saved, as today (`lesson.gd` `_leave()` skips `GameState.finish_lesson()`).
    - Today one case still pays part: when the hearts run out a third time the lesson ends early
      (`ended_early`) and `GameState.finish_lesson()` still adds the XP and coins of the questions answered.
      **Decided (user, 2026-11-29): keep the XP earned.** That early end is the game's kind ending, not the child
      cutting the lesson, so the XP (and coins) of the questions answered are still added, once, on the
      "Let's rest for now" end screen. Only the child stopping (STOP) gives nothing.
    - Tests: a stopped lesson adds 0 XP; a finished one adds its XP exactly once, at the end; a lesson the
      hearts ended adds the XP of the answered questions once.
    - ✅ 2026-11-29: already how the game works (XP is added once, in `GameState.finish_lesson()`); the three
      tests are not written yet.
14. **Racoon speaks first, then walks** (user, 2026-11-29). After a right answer the style does only the answer
    part (eat, into the basket, the word into his hands, the hop onto the rock), then Racoon says his praise,
    and only after it does he walk on (River Hop: the rock carries him on) and the next question comes. ✅
    2026-11-29: the style sets `walk_after`, and the lesson calls `leave()` after the praise pause
    (`lesson.gd` `_leave_task()`). Measured on a laptop window: Feed the Buddy praise 1.6 s, walk 3.0 s, next question
    4.2 s after the tap.

## How the canvas backgrounds go into the game (plan, 2026-11-29; SVG layers chosen) — game: ✅ 2026-11-29 (`ui/scene_stage.gd`, `ui/river_water.gdshader`, `assets/scenes/`; laptop check still to do)
The riverside meadow (Feed the Buddy, Sound Baskets, Rhyme Pop) and the river bank (Fishing, River Hop).
1. **SVG layers, drawn as art** (so the user can redraw them in Inkscape): one SVG per band, for laptop and for
   phone: far hills, trees (with fruit, bushes at their feet), meadow + soil edge, river base. Drawn in the
   game's paper style with the soft shadow drawn in. The canvas drawings are the starting point
   ([[2026-11-29 feed meadow scene.svg]], [[2026-11-29 fishing river scene.svg]] and their phone versions).
   Each layer's **left and right edges match**, so it repeats with no seam when it scrolls.
   (Rejected: drawing these scenes in code in `ui/paper_scenery.gd`; it fits any screen with no art files, but
   only code can change the look.)
2. **Small files, same quality:** keep the SVGs as the source; save them as "Optimized SVG" (Inkscape) — tested on
   the meadow: 17.8 KB → 13.6 KB, only edge pixels moved by less than a pixel. In Godot, import each layer
   **lossless at exactly the size the screen needs** (about 87 KB per full laptop scene inside the game). Memory
   while playing: about 3.7 MB per full-screen layer, about 15 MB per scene — fine on the laptops. Turn on
   graphics-card (VRAM) compression only later for phones, and only after a check on screen (the cheap mode can
   soften colour edges). The sky is a colour fade in code and the water a shader, not pictures.
3. **Scrolling:** each layer is a Control that is drawn once (two copies side by side) and only **moved**
   (`position.x`, wrapped by its width); far layers slower (hills 0.3x, trees 0.7x, meadow and river 1x). A right
   answer tweens the scroll one step (canvas: 520 px laptop / 300 px phone in 1.2 s; River Hop: exactly the rock's
   slide, in the same tween). The total scroll is kept for the lesson.
4. **Moving water:** a small `canvas_item` shader on the river (drifting wave lines, gentle shimmer).
5. **Which scene a lesson uses:** today `lesson.gd` sets `%Scenery.scene = world.scene`; the styles that need the
   meadow or river bank say so through `GameStyles`. Racoon, food, rocks and fish are placed relative to the
   ground line, not fixed pixels.
6. **Check:** screenshots on laptop and phone vs the canvas; no seam while scrolling; frame rate and memory of a
   full lesson measured on a copy of the game before the 4 team laptops use it.

## Feed the Buddy (World 1, lesson 1) — canvas 2026-11-29, game: ✅ 2026-11-29 (not yet: new food pictures, Racoon's eat and walk moves)

**Story:** Racoon is **lost and hungry**, walking along the river; the child feeds him (user, 2026-11-29). This
replaces the first canvas version (Racoon on a platform with a row of food cards).

**Placement (the user's Page 2 sketch: trees, grass ground, soil, river)**
- The whole screen is a **riverside meadow** (laptop and phone): **fruit trees** along the top (trunks, round
  canopies with fruit, bushes at their feet), a **grass meadow** in the middle where Racoon walks, then the
  **soil edge and the river** at the bottom. Drawings: [[2026-11-29 feed meadow scene.svg]],
  [[2026-11-29 feed meadow scene phone.svg]]. Corner Racoon hidden; his bubble on the river under him (rule 12).
- **Racoon stands on the meadow at the left**, near the river bank.
- The speaker (no word) and the pointing hand stay **in the question**.
- **The food lies on the grass in front of him** (laptop: one row of 2–4; phone: two rows), each with a soft
  shadow. It is the food picture itself, not a card.
- **Phone: use the space.** On the tall screen Racoon and the food are big (canvas: Racoon 210 px wide, food
  175 px, two rows filling the meadow down to the river bank), not small in the middle.

**Each question: food arrives**
- Food that grows **on trees falls from the trees** onto the grass (a drop with a little bounce, one after
  another). Food that grows **in the ground comes up from the ground** (pops up from the grass).
  Trees: apple, banana, coconut, mango, pear, grapes, papaya, guava, calamansi... Ground: corn, pumpkin/squash,
  tomato, watermelon, sweet potato, carrot... (the game keeps a list of which is which.)

**Flow**
1. The child drags a food to Racoon (or taps it). A drop on him or within 70 px counts; anywhere else it flies
   back and nothing is scored.
2. The food flies **into his hand** and is **checked there**: it turns green (right) or orange (wrong).
3. **Right:** he eats it ("Yum, yum! Thank you!"), then **walks on along the river**: the meadow, trees and
   river **scroll** (he walks in place with a little bounce), the **food he didn't eat fades** and stays behind,
   and the next question's food falls from the trees ahead. The scroll adds up over the lesson.
4. **Wrong:** he **tosses it back** to its spot ("Hmm, not this one!"); the usual hint, a heart lost, and that
   food fades (two tries, [[D-051 Hearts come back only through the rescue]]).
- Canvas timings: fly 0.45 s, check 0.55 s, eat 0.55 s, walk + scroll 1.2 s; wrong toss 0.45 s; the food falls in
  0.9 s, 0.15 s apart.
- The canvas shows food stand-ins (mansanas, saging, lubi, mais, ubas, mangga, peras, kalabasa, kamatis, pakwan)
  in place of the old non-food choices, until the generator makes food-only items.

**Choices are food (added 2026-11-29)**
- The lesson is about feeding Racoon, so **every choice (the right one and the wrong ones) must be edible**:
  fruits, vegetables, and a few sweets and snacks, never a shirt, a star or a pencil. This changes the content,
  not just the look.
- **Everything must be something a Filipino Grade 1 child knows by sight and by name** (from the market, home,
  school canteen, fiestas). The picture alone must make it clear: a child who knows the word must find it.
- Food pictures the game has now (`assets/pictures/`): apple, banana, coconut, corn, grapes, mango, pear,
  pumpkin, tomato, watermelon (10), plus bread and cake. Too few for 10 Practice levels of 2–4 choices.
- **Draw more**, in the same sticker style, but **only foods that stay recognisable as a small sticker**
  (reviewed 2026-11-29; the list is a plan, not tested yet):
  - **Clear (distinct shape or colour):** pineapple, papaya (cut, orange with black seeds), calamansi (small
    green halves), rambutan (red, hairy), durian (big spiky), eggplant (purple), carrot, okra, string beans
    (a bundle of long pods), ampalaya (bumpy green), corn and pumpkin (already drawn), cabbage, onion (with
    a red cut half), honey (jar + bee + dipper), lollipop, candy (twist wrapper), ice cream cone, ice candy
    (tube with a knot), turon (wrapped roll), banana cue (stick with two bananas), halo-halo (tall glass,
    layers), suman (rolled in a leaf), bibingka (round on a banana leaf), cookie.
  - **Risky (look like others; test with children first):** guava, santol, chico, star apple and orange
    (all round fruits), lanzones (looks like grapes or potatoes), jackfruit (looks like durian), sweet potato,
    potato and gabi (brown roots), sayote (looks like a pear or guava), cucumber, garlic (looks like onion),
    puto and kutsinta (small cakes), polvoron and pastillas (both small wrapped sweets), taho (a cup), chocolate
    (a brown bar).
  - **Leave out:** sugar (white crystals can't be told apart), malunggay and kangkong (thin leafy greens,
    alike at sticker size).
  - **Rule for every question:** never put two look-alikes in the same set (e.g. not guava with santol, not
    durian with jackfruit, not puto with kutsinta, not onion with garlic).
  - **Check before use:** show each new picture alone to a few Grade 1 children (or their teachers) and ask
    "What is this?"; keep only pictures most children name right. Do the same for the 10 food pictures already
    in the game.
  - Keep sweets a small share (most choices fruits and vegetables), so the game does not teach "feed sweets".
- Each new picture also needs its word in Bisaya, Filipino and English and a recorded voice line
  (`docs/voice/needed-lines.json`). Words should be short and common (the child hears the word).
- `tools/content-gen/build.py`: Feed the Buddy items (lesson extras and its Practice levels) draw the right
  word and the distractors **only from a food list**; keep the usual rules (no two choices starting alike when
  the skill is the first sound, 2–4 choices by level). Then regenerate `content/{bridge,english}`.
- Tests: every Feed the Buddy item's choices are all in the food list.

**In the game (to do)**
- `scenes/tasks/styles/feed_buddy_task.gd`: the riverside meadow (laptop and phone art, scrolling, ideally
  parallax: trees, meadow and river at different speeds; animated water as in Fishing), Racoon on the meadow
  with a **walk** move, food that falls from the trees or comes up from the ground, the drop zone on Racoon,
  the hand / check / eat / walk-on / toss steps above; Racoon's `happy` move for the smile. Racoon has no eating move yet (`assets/racoon/racoon_moves.tres`): add a short
  **eat** move (card to mouth, chew) or use `happy` after the card shrinks into his mouth.
- `scenes/lesson/lesson.gd`: hide the corner Racoon for this style and move his bubble.
- Tests: the scroll adds up once per right answer; unchosen food fades after a right answer; a wrong food is
  tossed back and can't be fed again.
- The prompt card: an icon-only speaker button inside it and the pointing hand (new icon in
  `assets/icons/`, from the drawing above).
- Tests: the flow (right eaten, wrong tossed back and faded, drop far away not scored) in `run_tests.gd` /
  `ui_smoke.gd`.

## Sound Baskets (World 1, lesson 2) — canvas 2026-11-29, game: ✅ 2026-11-29

**Scene (updated 2026-11-29: same as Feed the Buddy)**
- The **same riverside meadow** as Feed the Buddy (trees, meadow, river; laptop and phone), **scrolling**:
  Racoon **walks along the river** carrying on with his journey. Corner Racoon hidden; his bubble over his head
  (his bubble sits on the river under him, rule 12; on the laptop he stands near the left with the basket beside him).
- Racoon stands on the meadow with **his basket on the grass right beside him** (the basket with a face: calm,
  happy, sad — [[2026-11-29 basket calm.svg]], [[2026-11-29 basket happy.svg]], [[2026-11-29 basket sad.svg]]);
  the **sound's letter hangs on a tag** on the basket handle.
- The speaker (no letter) and the pointing hand stay **in the question**.
- **Things lie on the grass ahead of him** (laptop one row, phone two rows), each with a soft shadow: the
  picture itself, not a card, and no word under it (it's a listening task). They **come up from the grass**
  when the question starts (once per question, rule 10).

**Flow**
1. Drag a thing into the basket (or tap it); near the basket counts, anywhere else it flies back unscored.
2. **Drop:** it hangs over the basket, then drops in.
3. **Right:** the basket hops with a happy face and keeps it ("In it goes!"); then the **things he didn't pick
   fade and stay behind** and he **walks on** with his basket (the meadow scrolls, he and the basket bounce
   along). The next question's things come up from the grass ahead.
4. **Wrong:** the basket shakes with a sad face ("Hmm, not this sound!"), tosses it out, and it flies back to
   its spot; the usual hint, a heart lost, and it fades.
- Canvas timings: over 0.38 s, in 0.42 s, hop 0.6 s, walk + scroll 1.2 s; wrong: shake 0.52 s, out 0.38 s,
  back 0.45 s.

**In the game (to do)**
- `scenes/tasks/styles/sound_baskets_task.gd`: the shared scrolling riverside meadow (with Feed the Buddy),
  Racoon walking with the basket beside him as the drop zone, things on the grass, the steps above.
- Replace the drawn basket in `scenes/tasks/styles/drop_zone.gd` ("basket" shape) with the face drawings
  (three textures or a drawn face that swaps), caption tag on the handle.
- The prompt-card speaker + pointing hand shared with Feed the Buddy (one helper for both).
- Tests: right kept, wrong shaken out and back, drop far away unscored.

## Rhyme Pop (World 1, lesson 3) — canvas 2026-11-29, game: ✅ 2026-11-29 (not yet: the string wiggle shader)

**Placement (updated 2026-11-29: the same riverside meadow as Feed the Buddy and Sound Baskets)**
- The **same scrolling riverside meadow** (trees, meadow, river; laptop and phone). Corner Racoon hidden; his
  bubble on the river under him (rule 12).
- The picture card shows **no word**. It **stands on the grass** (laptop: at the left; phone: top-left of the
  meadow). A **pointing hand** on it (bobbing until the first tap) shows that tapping the picture plays its word
  again.
- The **balloons float over the meadow** on strings (laptop: a row of up to 4; phone: 2 x 2 on the right), and
  **blow in the wind**: each balloon sways side to side and drifts a little, at its own pace, leaning around the
  bottom of its string; the **string moves with it**. They stop when a balloon is picked or the answer shows. On
  the canvas the string stays straight and only leans; **in the game add a wind shader** that wiggles the string
  (a bending wave along it) and gently sways the balloon (vertex shader or `AnimationPlayer`). The pebble must
  still hit the balloon where it is at that moment.
- **Racoon stands on the grass** next to the picture (laptop: between the picture and the balloons; phone:
  bottom-left), holding a pebble.

**Flow**
1. The child taps a balloon. Racoon leans back and **throws a pebble** at it.
2. The balloon **pops**. On the canvas it just bursts (grows and fades); **in the game add a real pop effect**
   (burst pieces, a pop sound).
3. **Wrong:** the popped balloon is **gone** (not faded); then the usual hint and a heart lost.
4. **Right:** it pops and its **word drops into Racoon's hands** ("I got it!"); then the **other balloons drift up
   and fade**, and he **walks on along the river** (the meadow scrolls, he bounces as he walks), then the praise and
   the next question's balloons. The old balloons never show again (rule 11).
- Canvas timings: throw 0.45 s, pop 0.35 s, catch 0.55 s, walk + scroll 1.2 s.

**In the game (to do)**
- `scenes/tasks/rhyme_pop_task.gd` (+ `.tscn`): the shared scrolling riverside meadow, Racoon on the grass, the
  balloons over the meadow, the caught word card, and the walk-on after a right answer.
- **Racoon's throwing animation (must add):** a new **throw** move in `assets/racoon/racoon_moves.tres` (wind
  up, arm forward, pebble leaves his paw at the release frame). The pebble is a small node tweened from his
  paw to the chosen balloon; the pop starts when it arrives. On the canvas he only leans back.
- **Pop effect:** burst pieces (particles in the balloon's colour) + a pop sound; the balloon and its string
  disappear.
- Hide the corner Racoon for this style (like Feed the Buddy); the picture card is tappable to replay the word.
- Tests: wrong balloon gone, right word caught, tapping the picture replays the word.
- Canvas bug found 2026-11-29: after a wrong pop the balloon stayed "held", so no other balloon could be
  tapped. In the game, release the held choice after a wrong pick in every style, and test a second pick after a
  wrong one.

## Sound Boxes (now World 3, lesson 3) — canvas 2026-11-29, game: ✅ 2026-11-29 (not yet: Racoon's throw move)

**Placement**
- The speaker (no word) and the pointing hand go **in the question**, like Feed the Buddy.
- Racoon leaves the corner and stands **left of the boxes, facing them**; his bubble sits over his head.
- The 4 boxes look like **small wooden crates** (planks, a dark top rim). The stone sits on top of the box so
  it stays **visible**.
- **Laptop:** the 4 boxes in a row, DONE under them. **Phone:** the boxes **stacked in a column** (top box = the
  first stone), Racoon left of the column, DONE right of it.

**Flow**
1. The child taps a box: Racoon **throws a stone** from his paw into the next empty box (the stones always fill
   from the left). Tapping a full box takes stones out back to that box, as before. Up to 4 stones.
2. The child taps **DONE** (the answer is the number of stones).
3. **Right:** the full boxes turn **green**, the stones fade out, then the praise and the next question.
4. **Wrong:** the full boxes **shake and turn red**, the stones **jump out and fade**, the boxes turn back to
   normal (empty); then the usual hint and a heart lost, and the child counts again.
- Canvas timings: throw 0.42 s; right 0.7 s; wrong shake 0.5 s, stones out 0.45 s.

**In the game (to do)**
- `scenes/tasks/styles/sound_boxes_task.gd`: Racoon on the left in the task, crate-style boxes, the thrown
  stone (tween from his paw, his **throw** move as in Rhyme Pop), green / red-shake / stones-out steps.
- Hide the corner Racoon for this style; icon-only speaker + pointing hand in the question.
- Taps on boxes and DONE are ignored while a stone is flying or the boxes are reacting.
- Tests: right count, wrong then right (boxes empty and usable again), taking stones out, 4 stones max.

## Fishing (World 1, now lesson 4) — canvas 2026-11-29, game: ✅ 2026-11-29 (not yet: the fish wiggle shader, Racoon's cast and reel moves)

**Placement (laptop and phone)**
- The speaker (no word) and the pointing hand go **in the question**, like Feed the Buddy.
- **The whole screen is a river scene** (the user's sketch on canvas Page 2), top to bottom: a row of **trees
  with bushes** and daisies; **Racoon standing on the bank** with a **fishing rod** and a **bucket** beside
  him (corner Racoon hidden); a **grass → soil → water** edge; the **river** filling the bottom part with
  waves; the fish swim in the river. The question card stays at the top.
  - Laptop: Racoon in the middle of the bank, rod pointing up-left, bucket on his right, bubble on his right.
  - Phone: Racoon on the left of the bank, rod pointing up-right, bucket on his left, bubble over his head; the
    river fills the lower half of the tall screen.
  - Drawings: [[2026-11-29 fishing river scene.svg]] (laptop), [[2026-11-29 fishing river scene phone.svg]].
- **Art style** for this background (user's reference images): flat cartoon greens, layered rounded hills,
  round dark-green bushes, simple round-canopy trees, white daisies with yellow centres, soft shadows, no
  outlines. Only the background style, not the UI in those images.
- **Rod and line:** a brown rod from his paw; a white line hangs from the tip with a red-and-white float.

**Swimming**
- Each fish **swims in its own part of the river** (laptop: four zones, left/right x top/bottom; phone: the same
  on the tall river), so the fish **never cover each other**, and it wanders around that part at a calm speed,
  not just back and forth on one line.
- A fish always **faces the way it is swimming**: the head (eye side) leads. When it changes direction it
  **turns smoothly** (slows, squeezes through the turn in about a second, then swims off the other way); it
  never snaps or swims backwards. The **whole fish turns around its own middle** (tail, body and eye together),
  and the word on it never mirrors. They stop when the answer shows.
- Canvas bug fixed 2026-11-29: the fish parts each turned around their own centre (the turning pivot was only
  set when a fish was held), so a swimming fish looked flipped the wrong way. In the game, turn the fish as one
  node (one sprite, or a parent `Node2D` with `scale.x = -1`), never part by part.
- **In the game the fish are animated while they swim** (the canvas only slides them): use Godot's
  `AnimationPlayer` (body wiggle, tail flap, a smooth turn at each change of direction) **or** a sway / vertex
  shader on the fish sprite that bends the body and flaps the tail. A turning fish can ease through the turn
  (squash on the X axis) instead of snapping. Tapping must still work on the moving fish.
- **In the game the water is animated** too: a water shader (scrolling ripples, light caustics, moving wave
  lines) or an `AnimationPlayer`-driven texture. On the canvas the waves are still.

**Flow**
1. The child taps a fish (wherever it is at that moment). **Cast:** the line flies from the rod tip to that fish
   and hooks it; the fish stops swimming.
2. **Reel:** Racoon pulls; the fish comes out of the water and hangs under the rod tip.
3. **Right:** he **keeps it**: the fish goes into his **bucket** and stays there ("A keeper!"); then the praise
   and the next question.
4. **Wrong:** he **throws it away**: the fish spins off out of the screen and is **gone** ("Not this one.
   Splash!"); then the usual hint and a heart lost. The other fish keep swimming and can be picked.
- Canvas timings: cast 0.45 s, reel 0.55 s, keep or throw 0.55 s.

**In the game (to do)**
- `scenes/tasks/styles/fishing_task.gd`: the river scene (laptop and phone art + water shader), Racoon on the bank
  with a rod (a **fishing/cast** move and a **reel** move for Racoon, a `Line2D` for the line), the bucket, fish
  that wander on paths (`Path2D`/tweens) and flip with their direction, the cast / reel / keep / throw steps.
- The fish's position when tapped is wherever it has swum to: hook the moving fish, not its start spot.
- Hide the corner Racoon for this style; icon-only speaker + pointing hand in the question.
- Tests: tapping a moving fish answers once; wrong fish is gone and another can be picked; right fish ends in the
  bucket; nothing can be tapped during cast / reel.

## River Hop — NEW style, World 1's LAST lesson (lesson 5) — canvas 2026-11-29, game: ✅ 2026-11-29 (not yet: the splash)
Fills the World 1 slot left by Sound Boxes. On 2026-11-29 the user swapped lessons 4 and 5: **Fishing is lesson 4,
River Hop is lesson 5**, so crossing the river is how World 1 ends. Help Racoon cross the river on stepping stones without falling
into the shallow water.

**Placement (laptop and phone)**
- The **same river scene as Fishing** (trees, bushes, bank, river; laptop and phone drawings), with the speaker
  (no word) and the pointing hand **in the question**. Corner Racoon hidden; his bubble over his head.
- Racoon stands on **his rock** in the river (laptop: left; phone: bottom-left). The **next rocks** wait ahead in
  the river (2–4, one per choice, spread apart so they never overlap), each with a **picture card** on it; the
  rock and the card are both buttons.

**Flow**
1. The child hears the word and taps the rock with its picture.
2. Racoon **hops in an arc** (up, then down) onto that rock (the card is under him now).
3. **Right** (the user's 7-frame storyboard on canvas Page 2, 2026-11-29): the crossing is **continuous**.
   - He stays on the rock he landed on ("Hop! Safe and dry!"); the **rocks he didn't pick fade away**.
   - **That rock, with him on it, slides left to the front spot, keeping its height** (it does not jump back to
     the old starting height); his old rock is gone.
   - **The river and forest scroll left by exactly the same distance, in the same time, with the same easing**,
     so rock, Racoon and background move together at one pace (canvas: 0.6 s, ease-in-out).
   - The next question's rocks **pop in** ahead of him; he hops from where he now stands.
4. **Wrong:** the rock **cracks** (crack lines, a shake), he **falls into the shallow water** (splash ring), the
   rock sinks and is **gone**, and he **goes back to his previous rock**; then the usual hint and a heart lost.
- Wrong answers only: he climbs back onto the rock he stood on before the hop.
- Canvas timings: arc up 0.26 s + down 0.3 s; right: slide + scroll 0.6 s together; wrong: crack 0.45 s, fall and back 0.65 s.
- Canvas bug fixed 2026-11-29: the picked rock didn't slide with Racoon (it turned from a button into a plain
  box at the slide, so it was rebuilt in place). In the game, make Racoon a **child of the rock** while it slides
  (or move both in one tween) so the rock always carries him.
- In the game: move the rock, Racoon and the background with **one tween** (or a camera) so they can never drift apart; keep the scroll offset across the lesson.

**The end of World 1: the far bank and the guardian (user, 2026-11-29)**
- When River Hop's lesson ends **and this finishes World 1**, Racoon makes his last hop onto the **far bank** of
  the river. There **Kidlap, the guardian of Agusan River** (the firefly from [[D-049 The way-home story as storybook pages]]),
  flies in and **talks** (his finish line: "Kidlap-kidlap! You heard every sound of the river! Here's my light
  for you!"), **gives his gift** (the firefly light charm, which then shows on the buddy), and **shows the path
  to World 2** (Mango Grove): a glowing path opens and leads on, and World 2 opens on the map.
- **Only when the child finished World 1 by playing it.** If the system skipped the child past World 1 (the
  pre-test placed them higher), this river ending does **not** play; they never crossed the river.
- This **replaces** World 1's separate "finish" storybook pages from D-049: the guardian meets Racoon inside the
  game, at the river.
- **A skipped child still gets the charm** (decided by the user, 2026-11-29, as D-049): no river scene, but
  Kidlap's skip line (storybook pages, as now) and his firefly light charm, so every child has all the charms.
- If the lesson ends but World 1 is not finished yet (BKT says some sounds need more practice), Racoon stays on
  his rock with the usual lesson-done screen; the far bank comes when World 1 is finished.
- Canvas: the lesson-done card shows Kidlap, his line, the gift and a "TO MANGO GROVE" button (a stand-in for the
  far-bank scene).
- **In the game (to do):** the far-bank scene at the end of `river_hop_task.gd` (bank slides in, final hop,
  Kidlap flies in, his lines with their voice clips, the charm flying onto the buddy, the glowing path); in
  `scripts/autoload/game_state.gd`, the World 1 finish story is told here instead of as storybook pages, and only
  when `path.world(1).done > 0` (played, not skipped); tests for both (played → scene and charm; skipped → no
  river scene).

**Questions it takes (open, decide when building the game):** on the canvas it uses Feed the Buddy's questions
(hear a word, pick its picture). For World 1 it could also take first-sound or rhyme items (any tap-choice item
whose answers have pictures). Add `river_hop` to `GAME_WORLD` (1) in `tools/content-gen/build.py`, give it
Practice levels like the other styles, and put it in `WORLD_LESSONS` world 1 as lesson 5 in
`scripts/core/game_styles.gd`.

**In the game (to do)**
- New `scenes/tasks/styles/river_hop_task.gd`: the river scene with a **seamless, scrolling background** (the
  canvas drawing repeats with a visible seam; the game needs art that tiles, or parallax layers: far hills,
  trees, bank, water moving at different speeds), animated water (shader, as in Fishing), rocks with picture
  cards, Racoon's **hop** (an arc tween + a jump move), **crack** (crack sprite + shake), **fall + splash**
  (particles, splash sound), climbing back.
- Tests: right moves forward and scrolls once; wrong cracks, sinks that rock and returns him; a sunk rock
  can't be tapped; a second pick works after a wrong one.

## The map (learning path) — asked 2026-11-29, not on the canvas yet, game: ✅ 2026-11-29 (World 1 map art drawn in code for now)
The lesson map in `scenes/path/` (`learning_path.gd`, `world_trail.gd`, `path_node.gd`).

1. **Trophy = replay the guardian scene.** When a world (its skill) is mastered, its trophy on the map becomes a
   **button that replays that world's cut scene** (World 1: the far-bank scene with Kidlap from River Hop; other
   worlds: their guardian scene). A skipped world replays its skip pages. Before the world is mastered the trophy
   works as now (Racoon's encouraging line). Today a won trophy only plays a fanfare and a line
   (`_on_node_pressed`, `"trophy"`).
2. **Chest: one pop-up, once.** Tapping a ready chest opens it and shows a **pop-up: "You got N coins!"** (the
   coins it gives, `PathProgress.CHEST_COINS`), with the coins counting into the wallet. That happens **only the
   first time**. After the chest is open, tapping it does **nothing** (no pop-up, no repeated Racoon line; today
   it says `path_chest_opened` every tap, which the user finds annoying). A locked chest keeps its short
   "finish the lessons first" shake.
3. **Each world gets its own map background**, starting with **World 1** (Agusan River: the river scene's style,
   trees, bushes, daisies, water). The other worlds follow later, each in its own setting (Mango Grove, Bahay
   Kubo Village, Balangay Bay, Mount Mayapay).
4. **Rocks to stand on.** Beside each lesson stop on the trail there is a **rock (a stepping stone)**; Racoon
   **stands on the rock of the lesson the child is at**, and **hops from rock to rock** when the child moves on
   to the next lesson (like River Hop). In World 1 the rocks sit along the river.
5. **Locked worlds are dark.** A world that is still locked is shown **dark** (dimmed scenery, trail and stops)
   and **cannot be tapped** at all, until the previous world is finished. Today a locked world fades its
   scenery and its stops still react to a tap (shake + "finish above" line); the user wants it dark and
   untappable instead (a small lock and "Finish World N first" label can stay on its banner).

- **In the game (to do):** trophy button → `GameState.story_pages(["guardian_%d_finish"/"_skip"])` replay,
  never giving the charm or coins twice; chest pop-up shown once (a flag in the save, so it does not come back
  after a restart); World 1 map art; a rock under each lesson stop and Racoon's hop between rocks on the map;
  locked worlds darkened (`modulate`) with `mouse_filter = IGNORE` on their stops.
- **Tests:** trophy replays without new rewards; an open chest tapped again shows nothing and gives nothing; a
  locked world's stops take no taps; Racoon stands on the current lesson's rock.

## World change: Sound Boxes to World 3, Bingo removed — decided 2026-11-29, game: ✅ 2026-11-29
- The user moved **Sound Boxes to World 3 as lesson 3** (Bingo's slot) and **removed Bingo**. World 1's
  lesson 4 is now **Fishing** and lesson 5 the new **River Hop** (see its section).
- (Advice given and not taken: Sound Boxes' items are phonological awareness, `RL1PA-I-2`, World 1's skill.
  Its items keep that skill and competency; only the world where the style shows changes.)
- **In the game (to do):**
  - `reading-racoon/scripts/core/game_styles.gd`: `WORLD_LESSONS` world 1 becomes `feed_buddy, sound_baskets, rhyme_pop, fishing, river_hop`; world 3 becomes `piko, combo_lock, sound_boxes, sentence_builder, what_next`;
    remove the `bingo` entry and its `accepts` case.
  - `reading-racoon/tools/content-gen/build.py`: `GAME_WORLD["sound_boxes"] = 3`, drop `bingo` (its Practice
    game and lesson extras), then regenerate `content/{bridge,english}` and `docs/voice/needed-lines.json`.
  - Delete `scenes/tasks/styles/bingo_task.gd` (+ `.uid`) and remove bingo from every file that names it
    (checked 2026-11-29): `scripts/core/game_styles.gd`, `scripts/core/practice_pool.gd`,
    `scenes/tasks/styles/choice_style.gd`, `tests/style_shots.gd`, `tools/content-gen/build.py`; grep again first.
  - Check the lesson map and Practice list still work with a 4-lesson World 1 (or block the empty slot).
  - Update D-047's table and open issue 45.

**Why**
- Feed the Buddy, the user (2026-11-29): Racoon is lost and hungry, so he walks along the river under fruit
  trees and the food falls from them; earlier: the buddy should be part of the game, the word must not show on the hear tile (it
  gives the answer away in a listening task), and children need to see where to tap for the sound.
- Sound Baskets, the user (2026-11-29): the same walking scene as Feed the Buddy, with things on the ground
  picked up into the basket; earlier: cards above the basket are easier to drag into it; the old basket
  looked rough, and a face shows the right/wrong feeling.
- Rhyme Pop, the user (2026-11-29): the same walking meadow as lessons 1 and 2; earlier: the word under the picture gives the rhyme away, and throwing a pebble to
  pop the balloon makes Racoon part of the game.
- World change, the user (2026-11-29): Sound Boxes is a syllable game, so it goes with World 3; Bingo is dropped.
- River Hop, the user (2026-11-29): a new World 1 game where Racoon crosses the river rock by rock; wrong
  answers crack the rock and drop him in the water.
- Fishing, the user (2026-11-29): a real river scene, Racoon fishing out the picked fish (keep if right, throw
  away if wrong), and fish that swim freely and face their way.
- Map, the user (2026-11-29): replay the cut scene from the trophy, no repeated chest message, a real World 1 map
  with rocks to hop on, and locked worlds clearly dark and untappable.
- Sound Boxes, the user (2026-11-29): Racoon throwing stones into the boxes, with clear green/red feedback, and
  boxes that look like boxes while the stones stay visible.

**Consequences**
- Scoring and BKT are unchanged: the same item, two tries, one answer.
- The same "check it in the hand" flow may suit other drag styles (Sound Baskets, Magic Wand Swap, Read It,
  Make It) if the user asks; not applied to them yet.

**Rejected:** applying each correction to the game right away (the user wanted to finish the style pass on the
canvas first; then, 2026-11-29, asked to apply it and change the rest later).

Details: [[10-open-issues]] (issue 45)

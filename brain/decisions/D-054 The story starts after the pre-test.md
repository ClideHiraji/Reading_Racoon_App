---
type: decision
status: accepted
date: 2026-11-29
issue: 47
graphify: submitted
tags: [decision, story, pre-test, map]
---

# D-054 The story starts after the pre-test

**Decision:** Nothing of the way-home story is available until the child has **finished** the pre-test
(Reading Adventure). The opening (6 storybook pages) no longer plays the first time Adventure opens: it plays the
first time the map opens **after** the pre-test, followed by any guardian skip pages for worlds the pre-test placed
the child past. The storybook button that replays the opening is hidden until then too. A pre-test stopped halfway
keeps nothing, so it counts as not finished. This is the same rule the map already follows: before the pre-test,
lessons, chests and trophies can't be played (Racoon points to the test card), and Practice stays closed.

**In the game (2026-11-29):**
- `reading-racoon/scripts/autoload/game_state.gd` `pending_stories()`: returns nothing while `needs_pretest()`.
- `reading-racoon/scenes/path/learning_path.gd` `_add_story_button()`: no button while `needs_pretest()` (the button
  is named `StoryButton` for the tests).
- `reading-racoon/tests/ui_smoke.gd`: no story and no story button before the pre-test (even when the opening was
  seen before); after it, the opening comes first and the button appears.
- The map's lesson lock before the pre-test was already in place (`_on_node_pressed`, `path_first_top`); unchanged.

**Why**
- The user (2026-11-29): no cut scene and no replay until the pre-test is answered, the same way the map doesn't let
  the child play a lesson before the pre-test.

**Consequences**
- The first screen a new child sees in Adventure is the map with the Reading Adventure card, not the story.
- The opening's line "I'll help you get home!" now comes right after the test, as the start of the journey on the
  map. Its pages still read the same; the teachers may want a first page that says the test is done.
- Changes [[D-049 The way-home story as storybook pages]] (it said the opening plays before the pre-test).

**Rejected:** keeping the opening before the pre-test and only hiding its replay button.

Details: [[10-open-issues]] (issue 47)

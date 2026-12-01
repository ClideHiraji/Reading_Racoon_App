---
type: decision
status: decided
date: 2026-11-28
issue: 46
graphify: submitted
tags: [decision, content, language, curriculum, d-045]
---

# D-048 Two language tracks

**Decision:** The game has two language tracks (the user's yes to the 2026-11-27 proposal, after the teacher
re-interview):

| Track | Levels 1-2 | Levels 3-4 | Level 5 | Pre/post-test | Extra |
|---|---|---|---|---|---|
| **Bridge** (Regular section, Teacher Estremos) | Bisaya | Filipino | English | Filipino | as D-045 |
| **English** (Advanced section, Teacher Delgado) | English | English | English | English | computer words in Word Search |

- The teacher sets the track per section on the dashboard; a child can get their own track (override).
- A child's track is **fixed from the pre-test to the post-test**: the game keeps the track the pre-test was taken
  in, and only takes a new one before the pre-test or after the post-test. The dashboard says so.
- Items are written per language, not translated word for word. Every line is a draft for a teacher's check
  (CVI per track).
- The server sends `language_track` with the login and the access status; events don't change.

**Why**
- The Advanced section reads English well and is weak in the mother tongue; the Regular section is just starting
  English. One language would measure language, not reading, for one of the two sections.

**Consequences**
- Content lives in `reading-racoon/content/bridge/` and `content/english/`.
- Chapter 4 analyses each section (track) on its own.
- Updates D-045: D-045 is now the Bridge track.

**Rejected:** one track for both sections (above); a free choice per child in the game (a 6-year-old could switch
mid-study).

**Changed (2026-12-01):** the child's language pick sets the track, not the teacher; the pre-test to post-test
lock stays. See [[D-060 The picked language picks the track]].

Details: [[10-open-issues]] (issue 46), [[D-045 Lesson language follows MATATAG]]

---
type: decision
status: decided
date: 2026-12-01
issue: 46
graphify: submitted
tags: [decision, content, language, d-048]
---

# D-060 The picked language picks the track

**Decision:** The language the child picks with the buddy (first launch, the profile chip on Home, or
Settings > Buddy and language) decides the language track (the user, 2026-12-01: "when user pick english,
that is the cue to make all question english, if tagalog or bisaya, that is a bridge language"):

| Picked language | Track | Questions |
|---|---|---|
| English | **English** (Advanced) | every lesson, Practice level, story and test in English (`content/english/`) |
| Filipino or Bisaya | **Bridge** (Regular) | mother tongue first, then English, as D-045 (`content/bridge/`) |

- Kept from D-048: the track is **fixed from the pre-test to the post-test**. A child who changes language
  between the two tests gets the new talk language (buddy and menus) but keeps the questions of the track the
  pre-test was taken in, so the pre-test and post-test stay comparable. Before the pre-test and after the
  post-test, a new pick changes the track at once. The lock reads the track saved with the pre-test, so a
  pre-test with no track (the dev menu's "Skip the pre-test") doesn't lock it.
- Before a child has picked (a new or reset profile), the track is Bridge.
- The game no longer takes `language_track` from the server, and the server no longer sends it. The save file
  keeps the track each test was taken in (`assessments.pre.track`), and each test result (`assessment` event)
  sends it to the server.

**Why**
- The user's rule above. The Advanced section reads English and the Regular section starts in the mother
  tongue (D-048), so the child's own pick is the same split without a teacher setting it.

**Consequences**
- Changes D-048: the teacher no longer sets the track on the dashboard; the child's pick does. The study lock
  stays.
- In the game: `GameState._follow_language()` (called by `set_buddy` and `load_profile`); the smoke test checks
  English, Filipino, Bisaya, a skipped pre-test, the lock after the pre-test and the change after the post-test.
- Dashboard (2026-12-01): the section and per-learner track settings are gone (`TrackController`, its routes,
  and the `language_track` columns, dropped by migration `2026_12_01_100000_drop_language_track`). The learner
  page shows the track of the child's latest test (`Student::testTrack()`), or "Shows here after the pre-test";
  the research export has a `language_track` column, so Chapter 4 can split by track.
- **Confirmed (user, 2026-12-01):** keep the lock. A child who switches language mid-study keeps the pre-test's
  questions until the post-test is done.

**Rejected:** the teacher's setting winning over the pick (the user named the pick as the cue); dropping the
lock so the questions switch mid-study too (the pre-test and post-test would be in different languages).

Details: [[10-open-issues]] (issue 46), [[D-048 Two language tracks]], [[D-045 Lesson language follows MATATAG]]

---
type: decision
status: accepted
date: 2026-11-28
issue: 5
graphify: submitted
tags: [decision, game-logic, hearts]
---

# D-051 Hearts come back only through the rescue

**Decision:** A right answer no longer gives a heart back. Every wrong try still costs a heart. Hearts come back
only at the end of Racoon's Rescue: one per right rescue answer, at least 1, 3 for 3/3
([[D-004 Heart Recovery rules]]). This replaces the "+1 heart per right answer" part of
[[D-021 Second try hints and finished-only progress]].

**Why**
- The user played the game-style canvas and saw hearts refill right after a rescue that only gave 1 heart. The
  refill made the rescue result meaningless and the hearts never ran low for long.

**Consequences**
- `HeartSystem.on_answer(true)` leaves hearts as they are. Unit and `ui_smoke` checks changed to match; the Regain
  Heart animation now shows only during the rescue (one heart per right rescue answer).
- Children reach the rescue more often in a long lesson: 3 wrong tries in total, not 3 in a row without a right
  answer between. Still at most 2 rescues per session, then the session ends kindly. Watch this on the first
  laptop day; if too many sessions end early, raise `MAX_HEARTS` or `MAX_RECOVERIES`.
- The game-style canvas (Play and Rules boards) follows the same rule.

**Rejected:** keeping +1 per right answer (the user's call); a heart back after a streak of right answers.

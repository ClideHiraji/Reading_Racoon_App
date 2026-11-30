---
type: learning
date: 2026-11-29
status: confirmed
tags: [learning, godot, signals]
---

# A deferred call that re-queues itself never ends

What happened: the lesson's speech bubble follows Racoon in the walking scenes. `_queue_bubble()` set a flag
and called `_place_bubble.call_deferred()`; it was connected to `item_rect_changed` on Racoon, the stage and
the bubble itself. `_place_bubble()` cleared the flag first, then set the bubble's size and position, which
fired `item_rect_changed` again, which queued another deferred call. Godot runs calls queued during the
deferred flush in the same flush, so the game never reached the next frame and crashed (signal 11) when the
scene changed.

**So:**
- When a deferred "place it" function moves the very node whose signal queues it, clear the "queued" flag
  **last**, after the moves, so its own changes are ignored.
- A crash with a GDScript backtrace of `_queue_x` → `_place_x` → `_queue_x` is this loop.

Seen in: `reading-racoon/scenes/lesson/lesson.gd` (`_queue_bubble`, `_place_bubble`). Related:
[[A fit-to-box scale can flip-flop with wrapped text]].

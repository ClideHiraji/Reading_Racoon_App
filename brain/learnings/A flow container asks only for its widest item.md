---
type: learning
date: 2026-11-30
status: confirmed
tags: [learning, godot, ui]
---

# A flow container asks only for its widest item

What happened: on the grove path the lesson puts Racoon and Letter Jumble's found thing side by side, centred
together, so it sizes the task from `get_combined_minimum_size()`. The jumble's boxes and letters were in
`HFlowContainer`s, which report a minimum width of their widest child, not the whole row. The task got a box
one letter wide and the word wrapped into a column.

**So:**
- When a layout is sized from a minimum size, use `HBoxContainer` rows (they ask for the full width), or measure
  the children yourself. Keep flow containers for places that may wrap.
- Related: a box whose children are all hidden asks for 0 height, so the content above it jumps when the last
  tile is placed; pin `custom_minimum_size.y` when the row must keep its place.

Where: `scenes/tasks/order_tiles_task.gd` `_box()` and `_found_layout()`, `scenes/lesson/lesson.gd` `_fit_path()`.
Related: [[Godot autowrap labels collapse in grids]], [[A fit-to-box scale can flip-flop with wrapped text]].

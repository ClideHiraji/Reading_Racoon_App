---
type: learning
date: 2026-12-01
status: confirmed
tags: [learning, game, testing, language-track]
---

# The dev menu's pre-test skip has no track

What happened: after the language pick started choosing the track ([[D-060 The picked language picks the track]]),
the user picked English and still got Bridge lessons. Their save had a pre-test from the dev menu's "Skip the
pre-test" (`total: 0`, no `track`), and the study lock checked only "has a pre-test, no post-test", so it held
the Bridge track the profile started on.

Lesson: a fake record from the dev menu passes a "has it" check. Check what the record says instead: the lock
now reads `assessments.pre.track`, which only a real pre-test saves.

To check a save by hand: `%APPDATA%\Godot\app_userdata\Reading Racoon\profile.json`, keys `track`, `buddy`,
`assessments`.

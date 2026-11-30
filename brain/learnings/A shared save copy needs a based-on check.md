---
type: learning
date: 2026-11-30
tags: [learning, sync, laravel, godot]
---

# A shared save copy needs a based-on check

What happened: each laptop uploaded the child's whole save file to `PUT /api/student/profile`, and the server kept the last upload. A laptop left signed in re-saves its profile on every sync (the clock offset changes by a second), so it kept re-uploading an old save. Example: the child played Tuesday on laptop B, then laptop A, still holding Monday's save, came online and overwrote Tuesday's copy. The child's next sign-in downloaded Monday.

**So:** when several devices write one shared copy, each upload carries the version it started from (`based_on` = the `saved_at` it last uploaded or downloaded). The server checks and writes in one `UPDATE ... WHERE profile_saved_at <= based_on` and answers 409 with the newer copy otherwise. The device then takes that copy, with the same rule as sign-in. Leave out the check when `based_on` is missing, so older builds keep working.

This still isn't a merge: if two laptops really both played offline, the device that uploads second loses its own save-file changes. Its answers still reach the server, and the teacher pages come from those.

Related: [[D-008 Offline sync contract]], [[2026-11-30]]

---
type: decision
status: accepted
date: 2026-12-01
issue: 51
graphify: submitted
tags: [decision, teacher-dashboard, design]
---

# D-062 Teacher site redesign

**Decision:** The teacher site gets the game's look and a new frame (plan A, picked by the user from before screenshots):
- The game's yellow (#ffc918) and raccoon icon, and the Nunito font (a Latin subset, self-hosted as `public/fonts/nunito.woff`).
- A side menu on laptops (each section, All sections, Library & Videos, Sign out) and a bottom bar on phones (Sections, Library, Sign out).
- The class page's Needs your help / Class progress / Learners are real tabs. Any link to something in a hidden tab ("3 need help", "Add learners", a map world) switches to it. Without the script, and when printing, all three show.
- Learner rows are shorter: the flag badge sits beside the name, with the student ID and Report link under it, and the map level on one line.
- Add a book and Upload a video are four steps (About, Pages or Video file, Questions, Sections and save). It's still one form and one POST. Next checks the step's fields. After a server error the form opens the first step that has one. Book pages show one empty page at a time with "+ Add a page", and a small tablet preview next to each page (its words, scene and chosen picture).
- Library & Videos is a grid of cards (type, draft or published, sections, Publish / Edit / Delete). When it's empty, it explains that the game's Library stays blank until something is published.
- Sign in and Register sit beside a yellow raccoon panel.

**Why**
- The built-in Library books and songs were removed from the game today, so teacher uploads are now the only content the children see. The one long book form (12 page boxes, about 3,000 px) would put a teacher off.
- The old class page stacked three long panels, and its tabs only scrolled down the page.

**Consequences**
- Only the pages changed: the routes, controllers, policies and data are the same, and all 199 PHP tests pass.
- `public/css/teacher.css` loads after `portal.css` on teacher pages only, so the admin portal and the error pages keep their look.
- `portal.js` gained the tabs, the step-by-step forms and the page preview.
- The class tick boxes moved to `teacher/content/partials/sections.blade.php`.
- The site keeps the word "section".

**Rejected:** Plan B, a smaller change: only the upload flow and the Library page, with the old look.

Details: [[10-open-issues]] (issue 51)

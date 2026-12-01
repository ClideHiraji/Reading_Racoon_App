---
type: learning
date: 2026-12-02
tags: [learning, ai-report, llm]
---

# A small model breaks format rules, so tidy before checking

What happened: the prompt says "exactly two paragraphs, no lists". Gemini followed it. Qwen 2.5 3B on the live
server broke it in 8 of 13 replies (bullet lists of activities, or a third paragraph). The facts in those replies were
fine, but the check refused them, so the teacher got the template.

**So:** with a small local model, fix the layout in code before checking: join list items into sentences and merge extra
paragraphs. Keep the checks that guard facts (numbers, codes, skill names, length) strict. Test the check by replaying
the real replies stored in `ai_logs` (output plus input JSON) through it.

Related: [[2026-12-02]], [[D-057 A free local model writes the teacher report]]

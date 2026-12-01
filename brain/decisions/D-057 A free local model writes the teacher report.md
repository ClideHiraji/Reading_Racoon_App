---
type: decision
status: accepted
date: 2026-11-30
issue: 2
graphify: submitted
tags: [decision, ai, report, privacy]
---

# D-057 A free local model writes the teacher report

**Decision:** The teacher report is written by a free open model running on the home-server laptop:
**Qwen 2.5 3B through Ollama** (`http://127.0.0.1:11434/v1/`). Gemini stays possible by changing the three
`LLM_*` settings back; the template report is still the fallback when the model is down or a reply fails the
checks.

**Why**
- The user asked for a free AI they can run on their own laptop.
- Nothing leaves the laptop: the strongest privacy for Grade 1 children's data (RA 10173), with no free-tier
  terms to worry about, and no cost.
- Measured on this laptop (i7-6700HQ, CPU only): about 24 s per report, 85 s for the first one after the
  model loads; a test report with the real prompt passed AiReportCheck. 30 reports a day is about 15 minutes
  of work, done one at a time in the background.

**Consequences**
- `backend/.env`: `LLM_BASE_URL`, `LLM_API_KEY=ollama`, `LLM_MODEL=qwen2.5:3b`, `LLM_TIMEOUT_SECONDS=180`,
  `LLM_JOB_TIMEOUT_SECONDS=600`, `DB_QUEUE_RETRY_AFTER=660` (the call, job and queue retry limits are now
  settings; Gemini keeps the old 30 s / 150 s defaults).
- Ollama must be running for reports. If it's off, the report falls back to the template. Since 2026-12-02
  `install-tasks.ps1` registers `ReadingRacoon-Ollama`: `ollama serve` at boot as SYSTEM, like the queue
  worker, reading the user's models. The tray app's Startup shortcut alone only started it after a login, and
  on 2026-12-01 the server was simply off while the tray app ran.
- The model sometimes copies raw numbers ("mastery probability of 0.96"); the prompt may need to ask for
  levels in words. Teachers' rating (accept at weighted mean >= 4.0) decides if 3B is good enough; a 4B model
  is the next step up.
- Manuscript: "a locally run open-weight model (Qwen 2.5 3B via Ollama)" instead of Gemini for the report.
  The raccoon dialogue still uses the local fallback library.

**Rejected:** Gemini free tier (free-tier data may be used by Google; paid terms were the plan); 7-8B models
(3-5 minutes per report on this CPU); the laptop's GPU (Quadro M1000M, too old for Ollama's CUDA build).

Details: [[10-open-issues]] (issue 2) · [[D-018 Gemini teacher report]] · [[08-ai-integration]]

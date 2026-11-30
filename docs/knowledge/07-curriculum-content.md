# 07 — Curriculum and Content

## Framework
- **MATATAG Curriculum** (DepEd, SY 2024–25): Language and Reading & Literacy (LRL) domain, based on the **Science of Reading** (explicit, systematic instruction).
- **ARAL Program** (RA 12028, from SY 2025–26): tiers are **ARAL Basic** (non-readers) and **ARAL Plus** (emerging readers). The game's difficulty bands line up with these tiers (see [05-bkt-engine.md](05-bkt-engine.md)).
- The thesis positions the system as a localized implementation of DepEd **Project AGAP.AI** / **E-CAIR**.

## Five tracked sub-skills → MATATAG Grade 1 competencies → levels (thesis Table 3.7)

| Sub-skill | Competency codes | Levels |
|---|---|---|
| Phonological Awareness | RL1PA-I-1 chant rhymes/poems · I-2 segment 2–3 syllable words · I-3 identify rhyming words · I-4 say 2–3 rhyming words · I-5 identify initial sounds | 1–2 |
| Phonics and Word Study | RL1PWS-I-1 produce letter sounds (L1) · I-2 identify letters · I-3 isolate beginning/ending sounds · I-4 substitute sounds · I-5 sound out CVC, CVCC, CVVC | 1–3 |
| Vocabulary and Word Knowledge | RL1VWK-I-1 self/family/school/community words · I-2a/b naming and describing words · I-3 high-frequency words · I-4 content words (Math, SiKaP, GMRC) | 2–4 |
| Reading Fluency | RL1CAT-I-1 speed/accuracy/expression · RL1PWS-I-5 automaticity · RL1BPK-I-3a/b/c left-to-right, top-to-bottom, return sweep | 3–5 |
| Literal Comprehension | RL1CAT-I-2a details (character, setting, events) · 2b sequence · 2c infer feelings/traits · 2d predict ending · 2f cause–effect · 3a/b informational details, problem–solution | 3–5 |

Content follows the spiral progression RL1CAT-I-2a → 2g: literal questions come first, then inferential ones.

## Content rules
| Rule | Value |
|---|---|
| Language per level | **L1–2: Mother Tongue**, **L3–4: Filipino**, **L5: English** (MATATAG "bridge" strategy) |
| Passage length cap | **L3: 60 words**, **L4: 100 words**, **L5: 130 words** |
| Readability | Calibrated with the **Fry Readability Graph** |
| Cultural relevance | L3–5 use community-centric narratives familiar to Butuan City learners |
| Review | Teachers Delgado and Estremos check grade-appropriateness, vocabulary and cultural fit |
| Audio | Passages have narration support (TTS / recorded WAV) |

## Difficulty inside a level: easy, medium, hard (D-056)
Every lesson question has `difficulty` 1–3. The lesson picks it from the child's P(L) for that skill: under 0.45 easy, under 0.75 medium, else hard. Racoon's Rescue asks easy ones. The content tool (`tools/content-gen/build.py`, `difficulty()` and `variants()`) sets it from these features:

| Question | Easy | Medium | Hard | Why |
|---|---|---|---|---|
| Choice questions (sounds, letters, words, stories) | 2 choices, the wrong one unlike the answer | 3 choices | 4 choices, one that sounds or looks like the answer (same first sound, b/d, a non-rhyme that starts the same, a lure from the same story) | sound-alike foils are harder to turn down |
| Sound Boxes, Syllable Train, Combination Lock | 1–2 syllables, open syllables (ma, sa) | 3 syllables, a closed syllable | 4 syllables / 3 rings | larger units are easier than smaller ones; more parts is more to hold |
| Magic Wand (missing letter) | first letter | last letter | middle letter | first sound easiest, then final, then medial |
| Letter Jumble, Word Match, Word Search, Crossword | 3 letters, 2 pairs, 4×4 grid, 2 short words | 4 letters, 3 pairs, 5×5, 2 longer | 5+ letters, 4 pairs, 6×6, 3 words | word length and number of items |
| Sentence Builder | up to 4 words | 5–6 words | 7+ words | sentence length |
| Read It, Make It Happen | 2 places | 3 places | 3 places, answer "beside" | in/on/under are learned before beside/behind |
| Story Shuffle | 3 events | 4 events | 5 events, or 4 with long sentences | more events, more text |

A choice question's easy and hard versions share its id as `base`; a lesson asks only one version of a question.

Sources: phonological awareness grows from larger to smaller units and the first sound in a syllable is easiest, then the last, then the middle ([AISSA](https://www.ais.sa.edu.au/wp-content/uploads/Pages/Phonics_Screening_Check/Phonological-Awareness.pdf), [Hempenstall](https://www.nifdi.org/resources/hempenstall-blog/hempenstalls-referenced-documents/304-phonemic-awareness-what-is-it/file.html), [Phillips et al.](https://pmc.ncbi.nlm.nih.gov/articles/PMC4450148/)); phonologically similar distractors are harder for young children to reject ([Cambridge, Applied Psycholinguistics](https://www.cambridge.org/core/journals/applied-psycholinguistics/article/abs/the-effects-of-global-similarity-between-stimuli-on-childrens-judgment-of-rime-andalliteration/841E816015AF665991298BF6A0ED6B50), [Reading and Writing 2025](https://link.springer.com/article/10.1007/s11145-025-10665-5)); word difficulty follows frequency, concreteness, length and syllables ([Hiebert et al. 2019](https://www.mdpi.com/2227-7102/9/1/8), [Open Mind 2024](https://pmc.ncbi.nlm.nih.gov/articles/PMC10990573/)); story sequencing gets harder with more events and out-of-order structure ([ERIC ED153205](https://files.eric.ed.gov/fulltext/ED153205.pdf)); Phil-IRI literal questions ask what the story states. The spatial-word order (in/on/under before beside) is the classic child-language finding (Johnston & Slobin, 1979). The exact cut-offs (0.45, 0.75; 4 vs 5 words) are our choice; teachers should review them.

## Notes for content authoring
- Tag every question with sub-skill, level, competency code, language, task type, and correct answer + distractors.
- LLMs are weak at generating good distractors (Xiaochr et al., 2026), so humans should write or review all distractors.
- The fluency competency "read with speed and expression" needs speech input to assess properly. The game uses proxy tasks (word ordering, reading-order taps). State this limitation in the thesis.
- Advisor comment: the curriculum may have changed with the **three-term school year** next SY. Re-check with teachers. See open issues.

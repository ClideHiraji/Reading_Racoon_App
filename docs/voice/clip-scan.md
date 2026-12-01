# Voice clip check (2026-12-01)

Every English clip in `reading-racoon/assets/voice` was transcribed with torchaudio's wav2vec2 (English) and
compared with the line it should say. Full results, worst first: `clip-scan.tsv` (word error rate, buddy,
clip key, kind, line, what was heard). Single syllables and letter sounds score badly even when right, so only
lines checked by hand or clearly shifted are listed below. Filipino and Bisaya clips can't be checked this way.

Found because Rina said "pencil" in the pre-test's elephant clap question.

## Clips that said the wrong thing (all re-recorded 2026-12-02)

| Buddy | Line | Clip | Heard | Problem |
|---|---|---|---|---|
| rina | El. | 73824e4db6f7f180.mp3 | dark | elephant syllable: wrong sound |
| rina | E. | 7ed5b4c8cf14d89d.mp3 | sell | elephant syllable: sounds like '-cil' |
| rina | Pen. | 92861c718cfab970.mp3 | guraq | pencil syllable: wrong sound |
| rina | Where will the mouse hide? | a64aa41f6ece9a59.mp3 | where will the mouse hide which foot starts with this sound | has the next line on its end |
| rina | Cil. | bd43ec299568a99e.mp3 | te | pencil syllable: wrong sound |
| rina | Which letter does this food start with? | ddb4f0fedfb4e5d6.mp3 | which letter says like fan | says another line |
| rina | Phant. | df4085db1b155e14.mp3 | penso | elephant syllable: sounds like 'pencil' |
| rina | Which food starts with this sound? | fbec6497cb17ed8d.mp3 | which letter does fish start with | says another line |
| roco | 0 of 6 right! | 0858dd0a467641cc.mp3 | zero of five right | says the wrong score |
| roco | 1 of 4 right! | 26f6c97b4737092a.mp3 | one of three right | says the wrong score |
| roco | Welcome back, reader! | 34994904488e090c.mp3 | type your coat again | says another line |
| roco | 2 of 6 right! | 6775fb5c17f193f3.mp3 | two of five right | says the wrong score |
| roco | Type your code again. | 6800e1e1e4a5a407.mp3 | type the coat on your card | says another line |
| roco | 2 of 4 right! | 7675db9e0673afa8.mp3 | two of three right | says the wrong score |
| roco | 0 of 4 right! | 77425ab11bd9232a.mp3 | zero of three right | says the wrong score |
| roco | 0 of 3 right! | 9baae9dce4206daf.mp3 | welcome back reader | says another line |
| roco | 2 of 3 right! | c13af40b4971b14f.mp3 | one of six right | says the wrong score |
| roco | 1 of 3 right! | ce8c1fdec4ae1e35.mp3 | zero of six right | says the wrong score |
| roco | 1 of 6 right! | ffa141e1d1c9a9fc.mp3 | one of five right | says the wrong score |

Roco's score lines ("N of M right!") came out one line off in their batch, and Rina's English syllables
(`kind` phonics) miss much more often than Roco's (58% against 41%), so her syllable batch likely needs the
same check by ear.

class_name HeartSystem
extends RefCounted
## Hearts and "Racoon's Rescue".
## A wrong try costs a heart. A right answer keeps the hearts as they are;
## only the rescue gives hearts back.
## At zero hearts the rescue starts. It can run twice per session;
## a third time ends the session kindly.
## The rescue's 3 questions give back one heart per right answer, at least 1 to go on with.

const MAX_HEARTS := 3
const MAX_RECOVERIES := 2
const RECOVERY_ITEMS := 3

enum Result { OK, RECOVERY, END_SESSION }

var hearts := MAX_HEARTS
var recoveries := 0


func on_answer(correct: bool) -> Result:
	if correct:
		return Result.OK
	hearts -= 1
	if hearts > 0:
		return Result.OK
	if recoveries >= MAX_RECOVERIES:
		return Result.END_SESSION
	recoveries += 1
	return Result.RECOVERY


## Called after the 3 rescue items. Returns true if all 3 were right.
## The lesson goes on with a heart per right answer (1 if none were right).
func finish_recovery(correct_count: int) -> bool:
	hearts = clampi(correct_count, 1, MAX_HEARTS)
	return correct_count >= RECOVERY_ITEMS

extends SceneTree
## Screenshots of the walking-scene lessons (World 1: the meadow and the river bank; World 2: the mango grove
## path), for comparing with the design canvas: each lesson as it opens, mid-way through a right answer, and
## after Racoon walked on to the next question. Needs a window (not headless):
##   "C:\Program Files\Godot\Godot.exe" --path reading-racoon --resolution 1280x720
##       -s res://tests/scene_shots.gd -- --profile=shots --fresh --out=C:/some/folder [--world=2]
## A phone shape: --resolution 540x960 (a taller window gets cut to the screen).

var _out := "user://shots"
var _worlds := [1, 2]


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		if a.begins_with("--world="):
			_worlds = [int(a.trim_prefix("--world="))]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(30)
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("saved ", name)


func _run() -> void:
	var gs: Node = root.get_node("GameState")
	var shape := "laptop" if root.size.x > root.size.y else "phone"
	var cases := []
	for w in _worlds:
		for n in 5:
			cases.append([w, n])
	for case in cases:
		gs.lesson_mode = "lesson"
		gs.lesson_world = case[0]
		gs.lesson_node = case[1]
		gs.lesson_as_bonus = false
		change_scene_to_file("res://scenes/lesson/lesson.tscn")
		await _frames(90)
		var style := GameStyles.for_lesson(case[0], case[1])
		await _shot("%s_%s_1_open" % [shape, style])
		var lesson := current_scene
		var task: Control = lesson.get("_task")
		var item: Dictionary = lesson.get("_item") if lesson.get("_item") else {}
		if task and item.has("tiles") and task.has_method("_on_tile"):   # Letter Jumble, Syllable Train: the right order
			for key in str(item.answer).split("|"):
				task.call("_on_tile", key)
				await _frames(20)
			await _shot("%s_%s_2_picked" % [shape, style])
			await _frames(260)
			await _shot("%s_%s_3_walked" % [shape, style])
		elif task and task.has_method("_on_picked"):   # Spin the Words: the right sound
			for i in item.choices.size():
				if str(item.choices[i].id) == str(item.answer):
					task.call("_on_picked", i)
			await _frames(50)
			await _shot("%s_%s_2_picked" % [shape, style])
			await _frames(260)
			await _shot("%s_%s_3_walked" % [shape, style])
		elif task and task.has_method("pick") and not item.is_empty():
			if style == "sound_boxes":
				for i in int(item.answer):
					task.call("_on_box", 3)
					await _frames(40)
				await _shot("%s_%s_2_stones" % [shape, style])
				task.call("pick", str(item.answer))
				await _frames(320)
				await _shot("%s_%s_3_walked" % [shape, style])
			else:
				task.call("pick", str(item.answer))
				await _frames(50)
				await _shot("%s_%s_2_picked" % [shape, style])
				await _frames(40)
				await _shot("%s_%s_3_after" % [shape, style])
	quit()

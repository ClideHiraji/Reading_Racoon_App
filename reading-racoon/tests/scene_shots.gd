extends SceneTree
## Screenshots of the walking-scene lessons (Feed the Buddy, Sound Baskets, Rhyme Pop, Fishing, River Hop) and
## Sound Boxes, for comparing with the design canvas: each lesson as it opens, then mid-way through a right
## answer. Needs a window (not headless):
##   "C:\Program Files\Godot\Godot.exe" --path reading-racoon --resolution 1280x720
##       -s res://tests/scene_shots.gd -- --profile=shots --fresh --out=C:/some/folder
## A phone shape: --resolution 540x960 (a taller window gets cut to the screen).

var _out := "user://shots"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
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
	for case in [[1, 0], [1, 1], [1, 2], [1, 3], [1, 4], [3, 2]]:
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
		if task and task.has_method("pick") and lesson.get("_item"):
			var item: Dictionary = lesson.get("_item")
			if style == "sound_boxes":
				for i in int(item.answer):
					task.call("_on_box", 3)
					await _frames(40)
				await _shot("%s_%s_2_stones" % [shape, style])
			else:
				task.call("pick", str(item.answer))
				await _frames(50)
				await _shot("%s_%s_2_picked" % [shape, style])
				await _frames(40)
				await _shot("%s_%s_3_after" % [shape, style])
	quit()

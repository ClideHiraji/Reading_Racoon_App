extends SceneTree
## Screenshots of every lesson's game style, showing that style's Practice level 1 first round,
## for comparing the design canvas with the game (needs a window, not headless):
##   "C:\Program Files\Godot\Godot.exe" --path reading-racoon --resolution 1280x720
##       -s res://tests/style_shots.gd -- --profile=shots --fresh --out=C:/some/folder
## Names are w<world>_<lesson>_<style>.png. Add --styles=river_hop,crossword for just those.

var _out := "user://shots"
var _only: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--styles="):
			_only = Array(a.trim_prefix("--styles=").split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var gs := root.get_node("GameState")
	gs.reset_progress()
	gs.model.highest_unlocked = 5
	# Monday at Reading time, whatever the real clock says, so lessons are open.
	gs.access.schedule = AccessPolicy.DEFAULTS.duplicate()
	gs._debug_now = {"year": 2026, "month": 10, "day": 19, "weekday": 1, "hour": 7, "minute": 45,
			"second": 0}
	var data := PracticePool.load_data("res://content/%s/practice.json" % gs.track)
	for w in GameStyles.WORLD_LESSONS:
		var list: Array = GameStyles.WORLD_LESSONS[w]
		for n in list.size():
			var style: String = list[n]
			if not _only.is_empty() and not _only.has(style):
				continue
			gs.start_lesson(w, n, false)
			await _frames(10)
			var lesson := current_scene
			var item: Dictionary = PracticePool.level_items(data, style, 1)[0]
			lesson._item = item
			lesson._start_task()
			await _frames(50)
			root.get_texture().get_image().save_png("%s/w%d_%d_%s.png" % [_out, w, n, style])
			print("saved ", style)
	quit()

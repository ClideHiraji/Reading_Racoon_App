extends ChoiceStyle
## Echo Reading in Practice: Racoon reads a sentence (when its clip exists), the child reads it
## aloud and records it, hears it back, then taps I READ IT. It isn't scored: the answer is
## always "read". Never in a lesson, so it never reaches BKT.
## Content: task_type "echo" with "sentence" and "answer": "read".


func build(item: Dictionary) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 28, 6, Vector4(28, 22, 28, 22)))
	card.custom_minimum_size = Vector2(620, 0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(card)
	var text := ReadAlong.new()
	text.language = lang()
	text.font_size = 46
	# The words go in once the read-along is ready (it may be already, inside a Practice round).
	text.ready.connect(func():
		text.set_text(str(item.get("sentence", "")))
		text.play(), CONNECT_ONE_SHOT)
	card.add_child(text)
	var listen := ChunkyButton.new()
	listen.text = "LISTEN"
	listen.icon_name = "speaker"
	listen.face_color = Palette.BLUE
	listen.radius = 26
	listen.custom_minimum_size = Vector2(260, 100)
	listen.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	listen.pressed.connect(func(): text.play())
	add_child(listen)
	var rec := EchoRecorder.new()
	rec.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(rec)
	var go := ChunkyButton.new()
	go.text = "I READ IT!"
	go.icon_name = "check"
	go.face_color = Palette.ORANGE
	go.radius = 28
	go.custom_minimum_size = Vector2(360, 110)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		text.stop()
		pick("read"))
	add_child(go)
	_cards["read"] = go

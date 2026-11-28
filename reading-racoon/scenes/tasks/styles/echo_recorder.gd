class_name EchoRecorder
extends HBoxContainer
## Echo Reading's two buttons: a red one records the child reading aloud (tap again to stop,
## or it stops by itself after MAX_SECONDS), and the speaker plays it back.
## The take stays in memory only: it's dropped when this closes, never saved or sent.
## Needs audio/driver/enable_input in project.godot; on Android, the microphone permission.
## Debug by hand: AudioServer.get_input_device_list() lists the microphones Godot sees.

signal recorded

const BUS := &"Echo"
const MAX_SECONDS := 20.0

var _mic: AudioStreamPlayer
var _player: AudioStreamPlayer
var _effect: AudioEffectRecord
var _take: AudioStreamWAV
var _rec: ChunkyButton
var _hear: ChunkyButton
var _timer: SceneTreeTimer


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	_rec = _button("RECORD", Palette.CORAL)
	_rec.pressed.connect(_toggle)
	_hear = _button("HEAR ME", Palette.BLUE)
	_hear.icon_name = "speaker"
	_hear.disabled = true
	_hear.pressed.connect(_play_back)
	add_child(_rec)
	add_child(_hear)
	_player = AudioStreamPlayer.new()
	add_child(_player)
	if not available():
		_rec.disabled = true
		_rec.text = "NO MIC"


func _button(text: String, col: Color) -> ChunkyButton:
	var b := ChunkyButton.new()
	b.text = text
	b.face_color = col
	b.radius = 26
	b.custom_minimum_size = Vector2(210, 110)
	return b


## A microphone is there to record with (none in headless test runs).
static func available() -> bool:
	return DisplayServer.get_name() != "headless" and AudioServer.get_input_device_list().size() > 0


static func _bus() -> int:
	var i := AudioServer.get_bus_index(BUS)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, BUS)
		AudioServer.set_bus_mute(i, true)   # the mic is recorded, not played through the speakers
		AudioServer.add_bus_effect(i, AudioEffectRecord.new())
	return i


func recording() -> bool:
	return _effect != null and _effect.is_recording_active()


func _toggle() -> void:
	if recording():
		_stop()
		return
	if OS.get_name() == "Android" and not OS.request_permission("android.permission.RECORD_AUDIO"):
		return   # Android asks the child's teacher; the next tap records
	var speech := get_node_or_null("/root/Speech")   # not the autoload name: tests load this alone
	if speech:
		speech.stop()
	var bus := _bus()
	_effect = AudioServer.get_bus_effect(bus, 0) as AudioEffectRecord
	_mic = AudioStreamPlayer.new()
	_mic.stream = AudioStreamMicrophone.new()
	_mic.bus = BUS
	add_child(_mic)
	_mic.play()
	_effect.set_recording_active(true)
	_rec.text = "STOP"
	_hear.disabled = true
	var t := get_tree().create_timer(MAX_SECONDS)
	_timer = t
	t.timeout.connect(func():
		if _timer == t and recording():
			_stop())


func _stop() -> void:
	_effect.set_recording_active(false)
	_take = _effect.get_recording()
	if _mic:
		_mic.stop()
		_mic.queue_free()
		_mic = null
	_rec.text = "RECORD"
	_hear.disabled = _take == null
	if _take:
		recorded.emit()
		_play_back()


func _play_back() -> void:
	if _take:
		_player.stream = _take
		_player.play()


func _exit_tree() -> void:
	if recording():
		_effect.set_recording_active(false)
	_take = null

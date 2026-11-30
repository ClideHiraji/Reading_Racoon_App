extends Node
## Sound effects and background music (autoload "Sfx").
## Files live in assets/audio/sfx and assets/audio/music; who made them is in assets/audio/CREDITS.md.
##
## Three buses (default_bus_layout.tres): Voice (Racoon), Music and SFX. The voice always wins:
## while Racoon talks, music drops DUCK_MUSIC dB and sounds DUCK_SFX dB, then come back up slowly.
## Music follows the screen (SCREEN_MUSIC); a lesson plays its world's loop.
## A wrong answer gets a soft falling "hmm?", never a buzzer.
## No sound? Check the Settings chips (user://settings.cfg) and the buses in the editor's Audio dock.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const SOUNDS := ["correct", "wrong", "tap", "pop", "fanfare", "coin", "star", "page", "hop"]
## The loop each screen plays, by its scene file name. "" = quiet. A screen not listed keeps the music
## that is playing (a card or dev screen in between doesn't restart it).
const SCREEN_MUSIC := {
	"main": "home", "login": "home", "choose_buddy": "home", "hub": "home", "coming_soon": "home",
	"lock_screen": "home", "shop": "home", "stickers": "home", "today": "home", "words": "home",
	"watch": "home", "player": "",   # a video has its own sound
	"learning_path": "map", "practice": "practice", "practice_round": "practice", "memory_match": "practice",
	"story_book": "story", "library": "story", "reader": "story",
	"lesson_complete": "",           # the win jingle plays alone
}
## A lesson's loop by world: 1 Agusan River (meadow and riverbank) ... 5 Mount Mayapay.
const WORLD_MUSIC := ["river", "grove", "village", "bay", "mountain"]
## Menus play music a bit louder than reading screens, where every sound of a word must be heard.
const MENU_TRACKS := ["home", "map"]
const MENU_DB := -10.0
const READING_DB := -16.0
const DUCK_MUSIC := -15.0
const DUCK_SFX := -6.0
const DUCK_HOLD := 0.8       # seconds the duck stays after a line, so it doesn't pump between sentences
const FADE := 1.2            # seconds to cross-fade from one loop to the next

## Sound volume 0-100 from Settings. 0 = silent. 80 is 0 dB.
var volume := 80
## Music volume 0-100 from Settings. 0 = silent. 80 is 0 dB.
var music_volume := 80
## The loop playing now, "" for none (the tests read it).
var track := ""

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _music: Array[AudioStreamPlayer] = []   # two, so one fades out while the next fades in
var _scene: Node = null
var _since_talk := 99.0
var _duck := 0.0                            # 0 = full volume, 1 = fully ducked


func _ready() -> void:
	for s in SOUNDS:
		_streams[s] = load(SFX_DIR + s + ".ogg")
	for i in 4:
		_players.append(_player("SFX"))
	for i in 2:
		_music.append(_player("Music"))


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func play(sound: String) -> void:
	if not _streams.has(sound) or volume <= 0:
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound]
			p.play()
			return


## Cross-fades to loop `loop` ("" fades to quiet). The loop already playing just keeps going.
func play_music(loop: String) -> void:
	if loop == track:
		return
	track = loop
	var old := _music[0]
	var now := _music[1]
	_music.reverse()   # `now` is first from here on
	_fade(old, -60.0, true)
	if loop == "":
		return
	var stream: AudioStreamOggVorbis = load(MUSIC_DIR + loop + ".ogg")
	stream.loop = true
	now.stream = stream
	now.volume_db = -60.0
	now.play()
	_fade(now, MENU_DB if loop in MENU_TRACKS else READING_DB, false)


func _fade(p: AudioStreamPlayer, to_db: float, stop_after: bool) -> void:
	if p.has_meta("fade"):
		(p.get_meta("fade") as Tween).kill()   # a quick second switch: its last fade is cut short
	var t := create_tween()
	t.tween_property(p, "volume_db", to_db, FADE)
	if stop_after:
		t.tween_callback(p.stop)
	p.set_meta("fade", t)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		_scene = scene
		var screen := scene.scene_file_path.get_file().get_basename() if scene else ""
		var gs := get_node_or_null("/root/GameState")
		if screen == "lesson" and gs:
			play_music(WORLD_MUSIC[clampi(gs.lesson_world, 1, WORLD_MUSIC.size()) - 1])
		elif SCREEN_MUSIC.has(screen):
			play_music(SCREEN_MUSIC[screen])
	var speech := get_node_or_null("/root/Speech")
	_since_talk = 0.0 if speech and speech.speaking() else _since_talk + delta
	var want := 1.0 if _since_talk < DUCK_HOLD else 0.0
	# down in a tenth of a second, so a word's first sound is clear; back up over a second
	_duck = move_toward(_duck, want, delta / (0.1 if want > _duck else 1.0))
	_set_bus("Music", music_volume, DUCK_MUSIC * _duck)
	_set_bus("SFX", volume, DUCK_SFX * _duck)


func _set_bus(bus: String, level: int, duck_db: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, level <= 0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxi(level, 1) / 80.0) + duck_db)

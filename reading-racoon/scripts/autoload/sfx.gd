extends Node
## Sound effects and background music (autoload "Sfx").
## Files live in assets/audio/sfx, music and ambience; who made them is in assets/audio/CREDITS.md.
##
## Buses (default_bus_layout.tres): Voice (Racoon), Music, SFX, and Ambience (feeds Music). The voice always
## wins: while Racoon talks, music drops DUCK_MUSIC dB, the world's sounds a further DUCK_AMBIENCE dB and
## sounds DUCK_SFX dB, then all come back up slowly.
## Music follows the screen (SCREEN_MUSIC); a lesson plays its world's loop and its world's background
## (birds, the creek, chickens, waves, wind), under the Music chip.
## A sound with numbered files (step_grass_1.ogg, _2 ...) plays one of them at random.
## A wrong answer gets a soft falling "hmm?", never a buzzer.
## No sound? Check the Settings chips (user://settings.cfg) and the buses in the editor's Audio dock.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const AMBIENCE_DIR := "res://assets/audio/ambience/"
const SOUNDS := ["correct", "wrong", "tap", "pop", "fanfare", "coin", "star", "page", "hop",
	"step_grass", "step_soil", "splash", "balloon", "crunch", "sparkle", "click", "scratch", "drop", "snap",
	"train"]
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
## A lesson's background by world. A lesson on a walking scene uses that scene's ("meadow", "riverbank",
## "grove"), so World 1 is birds on the meadow and the creek on the riverbank.
const WORLD_AMBIENCE := ["meadow", "grove", "village", "bay", "mountain"]
## Menus play music a bit louder than reading screens, where every sound of a word must be heard.
const MENU_TRACKS := ["home", "map"]
const MENU_DB := -10.0
const READING_DB := -16.0
const AMBIENCE_DB := -28.0    # far behind the music: a faint backdrop, never a main sound
const DUCK_MUSIC := -15.0
const DUCK_AMBIENCE := -10.0  # on top of the music's: water and wind hide /s/ and /f/ more than music does
const DUCK_SFX := -6.0
const DUCK_HOLD := 0.8       # seconds the duck stays after a line, so it doesn't pump between sentences
const FADE := 1.2            # seconds to cross-fade from one loop to the next

## Sound volume 0-100 from Settings. 0 = silent. 80 is 0 dB.
var volume := 80
## Music volume 0-100 from Settings. 0 = silent. 80 is 0 dB.
var music_volume := 80
## The loop playing now, "" for none (the tests read it).
var track := ""
## The lesson's background playing now, "" for none.
var ambience := ""

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _music: Array[AudioStreamPlayer] = []   # two, so one fades out while the next fades in
var _amb: Array[AudioStreamPlayer] = []
var _scene: Node = null
var _since_talk := 99.0
var _duck := 0.0                            # 0 = full volume, 1 = fully ducked


func _ready() -> void:
	for s in SOUNDS:
		var files := []
		if ResourceLoader.exists(SFX_DIR + s + ".ogg"):
			files.append(load(SFX_DIR + s + ".ogg"))
		while ResourceLoader.exists(SFX_DIR + "%s_%d.ogg" % [s, files.size() + 1]):
			files.append(load(SFX_DIR + "%s_%d.ogg" % [s, files.size() + 1]))
		_streams[s] = files
	for i in 4:
		_players.append(_player("SFX"))
	for i in 2:
		_music.append(_player("Music"))
		_amb.append(_player("Ambience"))


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func play(sound: String) -> void:
	if _streams.get(sound, []).is_empty() or volume <= 0:
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sound].pick_random()
			p.play()
			return


## Cross-fades to loop `loop` ("" fades to quiet). The loop already playing just keeps going.
func play_music(loop: String) -> void:
	if loop != track:
		track = loop
		_switch(_music, MUSIC_DIR, loop, MENU_DB if loop in MENU_TRACKS else READING_DB)


## The lesson's background (WORLD_AMBIENCE), the same way: "" fades it out.
func play_ambience(loop: String) -> void:
	if loop != ambience:
		ambience = loop
		_switch(_amb, AMBIENCE_DIR, loop, AMBIENCE_DB)


## Cross-fades a pair of players to `loop` from `dir`.
func _switch(pair: Array[AudioStreamPlayer], dir: String, loop: String, to_db: float) -> void:
	var old := pair[0]
	var now := pair[1]
	pair.reverse()   # `now` is first from here on
	_fade(old, -60.0, true)
	if loop == "":
		return
	var stream: AudioStreamOggVorbis = load(dir + loop + ".ogg")
	stream.loop = true
	now.stream = stream
	now.volume_db = -60.0
	now.play()
	_fade(now, to_db, false)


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
			var w := clampi(gs.lesson_world, 1, WORLD_MUSIC.size())
			play_music(WORLD_MUSIC[w - 1])
			var walk := GameStyles.scene_of(GameStyles.for_lesson(w, gs.lesson_node))
			play_ambience(walk if walk != "" else WORLD_AMBIENCE[w - 1])
		else:
			play_ambience("")
			if SCREEN_MUSIC.has(screen):
				play_music(SCREEN_MUSIC[screen])
	var speech := get_node_or_null("/root/Speech")
	_since_talk = 0.0 if speech and speech.speaking() else _since_talk + delta
	var want := 1.0 if _since_talk < DUCK_HOLD else 0.0
	# down in a tenth of a second, so a word's first sound is clear; back up over a second
	_duck = move_toward(_duck, want, delta / (0.1 if want > _duck else 1.0))
	_set_bus("Music", music_volume, DUCK_MUSIC * _duck)
	_set_bus("SFX", volume, DUCK_SFX * _duck)
	_set_bus("Ambience", 80, DUCK_AMBIENCE * _duck)   # the Music bus above it carries the Music chip


func _set_bus(bus: String, level: int, duck_db: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, level <= 0)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxi(level, 1) / 80.0) + duck_db)

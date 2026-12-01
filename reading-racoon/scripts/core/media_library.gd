class_name MediaLibrary
extends RefCounted
## Books for the Library and videos for Watch & Listen.
## The app ships none: they're what the teacher uploaded on the teacher site, downloaded by
## Sync into user://content/ (videos as Ogg Theora), and show as "From your teacher".
## Empty Library or Watch & Listen? Check user://content/library.json and watch.json.

const DOWNLOADED := "user://content/"
const LANGUAGES := {"en": "English", "fil": "Filipino", "bis": "Bisaya"}
## The Watch & Listen tabs. Teachers upload only videos, so songs and read-alongs have no tab
## (the player still plays them).
const KINDS := {"video": "Videos"}

var books: Array = []
var watch: Array = []


func load_all() -> void:
	books = []
	watch = []
	for b in _read(DOWNLOADED + "library.json", "books"):
		b["teacher"] = true
		books.append(b)
	for w in _read(DOWNLOADED + "watch.json", "items"):
		w["teacher"] = true
		watch.append(w)


func _read(path: String, key: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.get(key, []) if typeof(data) == TYPE_DICTIONARY else []


func book(id: String) -> Dictionary:
	for b in books:
		if b.id == id:
			return b
	return {}


func media(id: String) -> Dictionary:
	for m in watch:
		if m.id == id:
			return m
	return {}


## Books in one language ("" = all), easiest first.
func books_in(lang: String) -> Array:
	var out := books.filter(func(b): return lang == "" or Collection.lang_of(b.language) == lang)
	out.sort_custom(func(a, b): return _rank(a) < _rank(b))
	return out


func watch_in(kind: String) -> Array:
	return watch.filter(func(m): return kind == "" or m.kind == kind)


## The lines Watch & Listen plays: a song's lines, or a read-along's pages.
func lines_of(item: Dictionary) -> Array:
	if item.get("kind", "") == "read_along":
		var b := book(str(item.get("book", "")))
		return b.get("pages", [])
	return item.get("lines", [])


## A video plays only once its file is downloaded to the tablet.
static func video_ready(item: Dictionary) -> bool:
	return item.get("kind", "") != "video" or FileAccess.file_exists(str(item.get("file", "")))


## A downloaded page picture as a texture, or null if there is none yet
## (the page then shows its paper scene).
static func page_texture(page: Dictionary) -> Texture2D:
	var path := str(page.get("image", ""))
	if not ContentPlan.safe_local(path) or not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	return ImageTexture.create_from_image(img) if img and not img.is_empty() else null


static func _rank(b: Dictionary) -> int:
	return {"easy": 0, "medium": 1, "hard": 2}.get(str(b.get("level", "easy")), 0)

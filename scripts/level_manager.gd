extends Node
## LevelManager (Autoload)
## Läser res://data/alphabet_levels.json, håller reda på stationer,
## upplåsning, stjärnbetyg, lärda bokstäver och sparar framsteg i user://.

signal progress_changed

const DATA_PATH: String = "res://data/alphabet_levels.json"
const SAVE_PATH: String = "user://progress.json"
const DEFAULT_COLOR: Color = Color("ffd166")

var game_title: String = "Udhëtimi i ABC-së"
var game_subtitle: String = ""
var total_letters: int = 36
var stations: Array[Dictionary] = []

var station_stars: Dictionary = {}
var learned_letters: Array[String] = []
var collected_stars: int = 0
var muted: bool = false
## Fel per bokstav, används för repetition ("Përsërit").
var letter_errors: Dictionary = {}
## Arushas garderob: köpta saker och vad hon har på sig (slot -> id).
var owned_items: Array[String] = []
var equipped: Dictionary = {}
var child_name: String = ""


func _ready() -> void:
	_load_data()
	load_progress()


# ---------- Data ----------

func _load_data() -> void:
	stations.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("LevelManager: hittar inte %s" % DATA_PATH)
		return
	var file: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("LevelManager: kunde inte öppna %s (fel %d)" % [DATA_PATH, FileAccess.get_open_error()])
		return
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("LevelManager: ogiltig JSON i %s" % DATA_PATH)
		return
	var root: Dictionary = parsed
	game_title = str(root.get("game_title", game_title))
	game_subtitle = str(root.get("game_subtitle", ""))
	total_letters = int(root.get("total_letters", 36))
	var raw_stations: Variant = root.get("stations", [])
	if typeof(raw_stations) != TYPE_ARRAY:
		return
	for raw_station in raw_stations:
		if typeof(raw_station) == TYPE_DICTIONARY:
			stations.append(_normalize_station(raw_station))


func _normalize_station(raw: Dictionary) -> Dictionary:
	var letters: Array[Dictionary] = []
	var raw_letters: Variant = raw.get("letters", [])
	if typeof(raw_letters) == TYPE_ARRAY:
		for raw_letter in raw_letters:
			if typeof(raw_letter) == TYPE_DICTIONARY:
				letters.append(_normalize_letter(raw_letter))

	var build_words: Array[Dictionary] = []
	var raw_build: Variant = raw.get("build_words", [])
	if typeof(raw_build) == TYPE_ARRAY:
		for raw_word in raw_build:
			if typeof(raw_word) == TYPE_DICTIONARY:
				var word: Dictionary = _normalize_build_word(raw_word, letters)
				if not word.is_empty():
					build_words.append(word)

	var preview: String = str(raw.get("preview", ""))
	if preview == "":
		var parts: PackedStringArray = PackedStringArray()
		for entry in letters:
			parts.append(str(entry["letter"]))
		preview = " ".join(parts)

	return {
		"id": str(raw.get("id", "station_%d" % stations.size())),
		"name_al": str(raw.get("name_al", "")),
		"name_sv": str(raw.get("name_sv", "")),
		"color": Color.from_string(str(raw.get("color", "")), DEFAULT_COLOR),
		"coming_soon": bool(raw.get("coming_soon", false)),
		"preview": preview,
		"emoji": str(raw.get("emoji", "📍")),
		"mini_game": raw.get("mini_game", {}) if typeof(raw.get("mini_game", {})) == TYPE_DICTIONARY else {},
		"letters": letters,
		"build_words": build_words,
	}


func _normalize_letter(raw: Dictionary) -> Dictionary:
	var letter: String = str(raw.get("letter", "?"))
	return {
		"letter": letter,
		"letter_name": str(raw.get("letter_name", letter.to_lower())),
		"word_al": str(raw.get("word_al", "")),
		"word_sv": str(raw.get("word_sv", "")),
		"emoji": str(raw.get("emoji", "❓")),
		"color": Color.from_string(str(raw.get("color", "")), DEFAULT_COLOR),
		"phonetic_hint": str(raw.get("phonetic_hint", "")),
		"image_path": str(raw.get("image_path", "")),
		"audio_letter_path": str(raw.get("audio_letter_path", "")),
		"audio_word_path": str(raw.get("audio_word_path", "")),
	}


func _normalize_build_word(raw: Dictionary, letters: Array[Dictionary]) -> Dictionary:
	var tiles: Array[String] = []
	var raw_tiles: Variant = raw.get("tiles", [])
	if typeof(raw_tiles) == TYPE_ARRAY:
		for tile in raw_tiles:
			tiles.append(str(tile).to_upper())
	if tiles.is_empty():
		return {}
	var source: Dictionary = {}
	var ref: String = str(raw.get("letter_ref", ""))
	for entry in letters:
		if str(entry["letter"]) == ref:
			source = entry
			break
	return {
		"tiles": tiles,
		"word_al": str(raw.get("word_al", source.get("word_al", "".join(PackedStringArray(tiles)).capitalize()))),
		"word_sv": str(raw.get("word_sv", source.get("word_sv", ""))),
		"emoji": str(raw.get("emoji", source.get("emoji", "❓"))),
		"color": source.get("color", DEFAULT_COLOR),
		"image_path": str(raw.get("image_path", source.get("image_path", ""))),
		"audio_word_path": str(raw.get("audio_word_path", source.get("audio_word_path", ""))),
	}


# ---------- Frågor om stationer ----------

func get_station(index: int) -> Dictionary:
	if index < 0 or index >= stations.size():
		return {}
	return stations[index]


func get_letters(index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var station: Dictionary = get_station(index)
	if not station.is_empty():
		result.assign(station["letters"])
	return result


func get_build_words(index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var station: Dictionary = get_station(index)
	if not station.is_empty():
		result.assign(station["build_words"])
	return result


func is_station_playable(index: int) -> bool:
	var station: Dictionary = get_station(index)
	if station.is_empty():
		return false
	return not bool(station["coming_soon"]) and not get_letters(index).is_empty()


func is_station_unlocked(index: int) -> bool:
	if not is_station_playable(index):
		return false
	if index == 0:
		return true
	return get_station_stars(index - 1) > 0


func get_station_stars(index: int) -> int:
	var station: Dictionary = get_station(index)
	if station.is_empty():
		return 0
	return int(station_stars.get(str(station["id"]), 0))


func get_rating_total() -> int:
	var total: int = 0
	for i in stations.size():
		total += get_station_stars(i)
	return total


func get_learned_count() -> int:
	return mini(learned_letters.size(), total_letters)


## Fyra svarsalternativ: rätt bokstav + andra ord från stationen
## (fylls på från andra stationer om stationen har färre än fyra).
func get_quiz_options(station_index: int, target: Dictionary, count: int = 4) -> Array[Dictionary]:
	var options: Array[Dictionary] = [target]
	var pool: Array[Dictionary] = []
	for entry in get_letters(station_index):
		if str(entry["letter"]) != str(target["letter"]):
			pool.append(entry)
	pool.shuffle()
	var extra: Array[Dictionary] = []
	for i in stations.size():
		if i == station_index:
			continue
		for entry in get_letters(i):
			extra.append(entry)
	extra.shuffle()
	pool.append_array(extra)
	for entry in pool:
		if options.size() >= count:
			break
		options.append(entry)
	options.shuffle()
	return options


## Extra "fel" bokstavsbrickor till Bygg ordet, tagna från stationens bokstäver.
func get_distractor_tiles(station_index: int, exclude: Array[String], count: int) -> Array[String]:
	var candidates: Array[String] = []
	for entry in get_letters(station_index):
		var tile: String = str(entry["letter"]).to_upper()
		if not exclude.has(tile) and not candidates.has(tile):
			candidates.append(tile)
	candidates.shuffle()
	var result: Array[String] = []
	for tile in candidates:
		if result.size() >= count:
			break
		result.append(tile)
	return result


# ---------- Framsteg ----------

func all_letters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in stations.size():
		for entry in get_letters(i):
			var e: Dictionary = entry.duplicate()
			e["station"] = i
			out.append(e)
	return out


func find_letter(letter: String) -> Dictionary:
	for e in all_letters():
		if str(e["letter"]) == letter:
			return e
	return {}


func add_letter_error(letter: String) -> void:
	letter_errors[letter] = int(letter_errors.get(letter, 0)) + 1
	save_progress()


func reduce_letter_error(letter: String) -> void:
	var n: int = int(letter_errors.get(letter, 0)) - 1
	if n <= 0:
		letter_errors.erase(letter)
	else:
		letter_errors[letter] = n
	save_progress()
	progress_changed.emit()


## Bokstäver att repetera, flest fel först.
func weak_letters(limit: int = 6) -> Array[String]:
	var keys: Array = letter_errors.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(letter_errors[a]) > int(letter_errors[b]))
	var out: Array[String] = []
	for k in keys:
		if out.size() >= limit:
			break
		if int(letter_errors[k]) > 0 and not find_letter(str(k)).is_empty():
			out.append(str(k))
	return out


func is_journey_complete() -> bool:
	for i in stations.size():
		if get_station_stars(i) == 0:
			return false
	return not stations.is_empty()


func spend_stars(amount: int) -> bool:
	if collected_stars < amount:
		return false
	collected_stars -= amount
	save_progress()
	progress_changed.emit()
	return true


func buy_item(id: String, price: int) -> bool:
	if owned_items.has(id):
		return true
	if not spend_stars(price):
		return false
	owned_items.append(id)
	save_progress()
	return true


func equip(slot: String, id: String) -> void:
	if id == "" or equipped.get(slot, "") == id:
		equipped.erase(slot)
	else:
		equipped[slot] = id
	save_progress()
	progress_changed.emit()


func set_child_name(value: String) -> void:
	child_name = value.strip_edges()
	save_progress()

func mark_letter_learned(letter: String) -> void:
	if learned_letters.has(letter):
		return
	learned_letters.append(letter)
	save_progress()
	progress_changed.emit()


func add_collected_stars(amount: int) -> void:
	collected_stars += amount
	save_progress()
	progress_changed.emit()


func complete_station(index: int, stars: int) -> void:
	var station: Dictionary = get_station(index)
	if station.is_empty():
		return
	var id: String = str(station["id"])
	station_stars[id] = maxi(int(station_stars.get(id, 0)), clampi(stars, 1, 3))
	for entry in get_letters(index):
		var letter: String = str(entry["letter"])
		if not learned_letters.has(letter):
			learned_letters.append(letter)
	save_progress()
	progress_changed.emit()


func set_muted(value: bool) -> void:
	muted = value
	save_progress()


func reset_progress() -> void:
	station_stars.clear()
	learned_letters.clear()
	collected_stars = 0
	letter_errors.clear()
	owned_items.clear()
	equipped.clear()
	save_progress()
	progress_changed.emit()


func save_progress() -> void:
	var data: Dictionary = {
		"station_stars": station_stars,
		"learned_letters": learned_letters,
		"collected_stars": collected_stars,
		"muted": muted,
		"letter_errors": letter_errors,
		"owned_items": owned_items,
		"equipped": equipped,
		"child_name": child_name,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("LevelManager: kunde inte spara framsteg (fel %d)" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	var raw_stars: Variant = data.get("station_stars", {})
	if typeof(raw_stars) == TYPE_DICTIONARY:
		for key in raw_stars:
			station_stars[str(key)] = int(raw_stars[key])
	var raw_letters: Variant = data.get("learned_letters", [])
	if typeof(raw_letters) == TYPE_ARRAY:
		for letter in raw_letters:
			var text: String = str(letter)
			if not learned_letters.has(text):
				learned_letters.append(text)
	collected_stars = int(data.get("collected_stars", 0))
	muted = bool(data.get("muted", false))
	var raw_errors: Variant = data.get("letter_errors", {})
	if typeof(raw_errors) == TYPE_DICTIONARY:
		for k in raw_errors:
			letter_errors[str(k)] = int(raw_errors[k])
	var raw_owned: Variant = data.get("owned_items", [])
	if typeof(raw_owned) == TYPE_ARRAY:
		for item in raw_owned:
			owned_items.append(str(item))
	var raw_eq: Variant = data.get("equipped", {})
	if typeof(raw_eq) == TYPE_DICTIONARY:
		for k in raw_eq:
			equipped[str(k)] = str(raw_eq[k])
	child_name = str(data.get("child_name", ""))

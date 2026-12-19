extends Node
## LevelManager (Autoload)
## Läser res://data/alphabet_levels.json, håller reda på stationer,
## upplåsning, stjärnbetyg, lärda bokstäver och sparar framsteg i user://.

signal progress_changed

const DATA_PATH: String = "res://data/alphabet_levels.json"
const SAVE_PATH: String = "user://progress.json"
const SAVE_TMP_PATH: String = "user://progress.json.tmp"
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
## Daglig gåva: senaste dag (ÅÅÅÅ-MM-DD) och antal dagar i rad.
var last_gift_day: String = ""
var gift_streak: int = 0
## Antal minispel spelade i Lojëra (visas för föräldrarna).
var games_played: int = 0
## Svårighetsnivå: "easy" (Lehtë), "normal" (Normale), "hard" (Sfidë). Väljs i föräldrahörnet.
var difficulty_level: String = "normal"
## Kronor från stationernas utmaning (Sfida): station-id -> true.
var station_crowns: Dictionary = {}
## Räknare för medaljer: games, memory_perfect, fills, reviews, hard_stations, fish, words, stars_earned.
var stats: Dictionary = {}
## Upplåsta medaljer: id -> datum.
var medals: Dictionary = {}

signal medal_unlocked(id: String)

## Uppslag bokstav -> bokstavsdata (med "station"), byggs en gång när datan laddas.
var _letter_index: Dictionary = {}


func _ready() -> void:
	_load_data()
	load_progress()


# ---------- Data ----------

func _load_data() -> void:
	stations.clear()
	_letter_index.clear()
	if not FileAccess.file_exists(DATA_PATH):
		push_error("LevelManager: hittar inte %s" % DATA_PATH)
		return
	var file: FileAccess = FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("LevelManager: kunde inte öppna %s (fel %d)" % [DATA_PATH, FileAccess.get_open_error()])
		return
	var text: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		push_error("LevelManager: JSON-fel i %s rad %d: %s" % [DATA_PATH, json.get_error_line(), json.get_error_message()])
		return
	if typeof(json.data) != TYPE_DICTIONARY:
		push_error("LevelManager: %s måste vara ett JSON-objekt överst" % DATA_PATH)
		return
	var root: Dictionary = json.data
	game_title = str(root.get("game_title", game_title))
	game_subtitle = str(root.get("game_subtitle", ""))
	total_letters = int(root.get("total_letters", 36))
	var raw_stations: Variant = root.get("stations", [])
	if typeof(raw_stations) != TYPE_ARRAY:
		return
	for raw_station in raw_stations:
		if typeof(raw_station) == TYPE_DICTIONARY:
			stations.append(_normalize_station(raw_station))
	_build_letter_index()


func _build_letter_index() -> void:
	_letter_index.clear()
	for i in stations.size():
		for entry in stations[i]["letters"]:
			var key: String = str(entry["letter"])
			if _letter_index.has(key):
				continue  # första förekomsten vinner om en bokstav står på två stationer
			var e: Dictionary = (entry as Dictionary).duplicate()
			e["station"] = i
			_letter_index[key] = e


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

	var raw_game: Variant = raw.get("mini_game", {})
	var mini_game: Dictionary = raw_game if typeof(raw_game) == TYPE_DICTIONARY else {}

	return {
		"id": str(raw.get("id", "station_%d" % stations.size())),
		"name_al": str(raw.get("name_al", "")),
		"name_sv": str(raw.get("name_sv", "")),
		"color": Color.from_string(str(raw.get("color", "")), DEFAULT_COLOR),
		"coming_soon": bool(raw.get("coming_soon", false)),
		"preview": preview,
		"emoji": str(raw.get("emoji", "📍")),
		"mini_game": mini_game,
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
		"word_al": _pick(raw, source, "word_al", "".join(PackedStringArray(tiles)).capitalize()),
		"word_sv": _pick(raw, source, "word_sv", ""),
		"emoji": _pick(raw, source, "emoji", "❓"),
		"color": source.get("color", DEFAULT_COLOR),
		"image_path": _pick(raw, source, "image_path", ""),
		"audio_word_path": _pick(raw, source, "audio_word_path", ""),
	}


## Värdet från byggordet, annars från bokstaven det hänvisar till, annars reserven – tomma strängar räknas som saknade.
func _pick(raw: Dictionary, source: Dictionary, key: String, fallback: String) -> String:
	var own: String = str(raw.get(key, "")).strip_edges()
	if own != "":
		return own
	var from_source: String = str(source.get(key, "")).strip_edges()
	return from_source if from_source != "" else fallback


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


## Minispelets regler med omgångar: stationernas egna ord blir omgång 2, 3 … i ordläget.
## Standard: 2 omgångar på de tre första stationerna, sedan 3.
func game_config(index: int, base: Dictionary, rounds: int = -1) -> Dictionary:
	var cfg: Dictionary = base.duplicate(true)
	cfg["rounds"] = rounds if rounds > 0 else (2 if index < 3 else 3)
	# svårighetsnivå: tempo, antal omgångar, mål och hur ofta rätt bokstav dyker upp
	var spd: float = float(cfg.get("speed", 1.0))
	match difficulty_level:
		"easy":
			cfg["speed"] = spd * 0.82
			cfg["rounds"] = maxi(1, int(cfg["rounds"]) - 1)
			cfg["assist"] = 0.12
			if cfg.has("goal"):
				cfg["goal"] = maxi(3, int(cfg["goal"]) - 2)
		"hard":
			cfg["speed"] = spd * 1.15
			cfg["rounds"] = int(cfg["rounds"]) + 1
			cfg["assist"] = -0.06
			if cfg.has("goal"):
				cfg["goal"] = int(cfg["goal"]) + 1
	if str(cfg.get("mode", "")) == "word":
		# först stationens egna ord, sedan ord från tidigare stationer (bokstäver barnet redan kan)
		var words: Array = []
		for i in range(index, -1, -1):
			for w in get_build_words(i):
				words.append((w["tiles"] as Array).duplicate())
		cfg["words"] = words
	return cfg


func is_station_playable(index: int) -> bool:
	var station: Dictionary = get_station(index)
	if station.is_empty():
		return false
	return not bool(station["coming_soon"]) and not get_letters(index).is_empty()


func is_station_unlocked(index: int) -> bool:
	if not is_station_playable(index):
		return false
	# Närmaste spelbara station före; platshållare (coming_soon/utan bokstäver) hoppas över.
	for prev in range(index - 1, -1, -1):
		if is_station_playable(prev):
			return get_station_stars(prev) > 0
	return true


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


## Räknar bara bokstäver som finns i datan – borttagna/omdöpta bokstäver i en gammal sparfil räknas inte.
func get_learned_count() -> int:
	var n: int = 0
	for letter in learned_letters:
		if _letter_index.has(letter):
			n += 1
	return mini(n, total_letters)


## Fyra svarsalternativ: rätt bokstav + andra ord från stationen
## (fylls på från andra stationer om stationen har färre än fyra).
func get_quiz_options(station_index: int, target: Dictionary, count: int = 4) -> Array[Dictionary]:
	var options: Array[Dictionary] = [target]
	var used: Dictionary = {str(target["letter"]): true, str(target.get("word_al", "")): true}
	var pool: Array[Dictionary] = []
	pool.assign(get_letters(station_index))
	pool.shuffle()
	var extra: Array[Dictionary] = []
	for i in stations.size():
		if i != station_index:
			extra.append_array(get_letters(i))
	extra.shuffle()
	pool.append_array(extra)
	for entry in pool:
		if options.size() >= count:
			break
		# Varken samma bokstav eller samma ord får förekomma två gånger.
		var l: String = str(entry["letter"])
		var w: String = str(entry.get("word_al", ""))
		if used.has(l) or (w != "" and used.has(w)):
			continue
		used[l] = true
		used[w] = true
		options.append(entry)
	options.shuffle()
	return options


## Extra "fel" bokstavsbrickor till Bygg ordet: först stationens bokstäver,
## sedan (om de inte räcker) redan inlärda från tidigare stationer, sist vilka som helst.
func get_distractor_tiles(station_index: int, exclude: Array[String], count: int) -> Array[String]:
	var result: Array[String] = []
	var groups: Array = [[], [], []]
	for i in stations.size():
		var g: int = 0 if i == station_index else (1 if i < station_index else 2)
		for entry in get_letters(i):
			groups[g].append(str(entry["letter"]).to_upper())
	for group in groups:
		var candidates: Array = group.duplicate()
		candidates.shuffle()
		for tile in candidates:
			if result.size() >= count:
				return result
			if not exclude.has(tile) and not result.has(tile):
				result.append(tile)
	return result


# ---------- Framsteg ----------

## Alla bokstäver i resans ordning, med "station". Returnerar kopior så att anroparen inte kan ändra uppslaget.
func all_letters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in stations.size():
		for entry in get_letters(i):
			var e: Dictionary = entry.duplicate()
			e["station"] = i
			out.append(e)
	return out


## Snabbt uppslag (ingen lista byggs). Tom ordbok om bokstaven inte finns.
func find_letter(letter: String) -> Dictionary:
	var e: Dictionary = _letter_index.get(letter, {})
	return e.duplicate() if not e.is_empty() else {}


func add_letter_error(letter: String) -> void:
	letter_errors[letter] = int(letter_errors.get(letter, 0)) + 1
	save_progress()
	progress_changed.emit()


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
		if int(letter_errors[k]) > 0 and _letter_index.has(str(k)):
			out.append(str(k))
	return out


## Klar när alla spelbara stationer har stjärnor (platshållare med coming_soon räknas inte).
func is_journey_complete() -> bool:
	var playable: int = 0
	for i in stations.size():
		if not is_station_playable(i):
			continue
		playable += 1
		if get_station_stars(i) == 0:
			return false
	return playable > 0


func spend_stars(amount: int) -> bool:
	if amount < 0 or collected_stars < amount:
		return false
	collected_stars -= amount
	save_progress()
	progress_changed.emit()
	return true


func buy_item(id: String, price: int) -> bool:
	if owned_items.has(id):
		return true
	if price < 0 or collected_stars < price:
		return false
	# Dra stjärnorna och lägg till saken innan något sparas eller signaleras – en sparning, en signal.
	collected_stars -= price
	owned_items.append(id)
	save_progress()
	progress_changed.emit()
	return true


func equip(slot: String, id: String) -> void:
	if id != "" and not owned_items.has(id):
		return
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
	stats["stars_earned"] = int(stats.get("stars_earned", 0)) + maxi(amount, 0)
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


# ---------------------------------------------------------------- daglig gåva

static func _today() -> String:
	return Time.get_date_string_from_system()


static func _day_before(day: String) -> String:
	var unix: int = Time.get_unix_time_from_datetime_string(day + "T12:00:00")
	return Time.get_date_string_from_unix_time(unix - 86400)


func can_claim_gift(today: String = "") -> bool:
	return last_gift_day != (today if today != "" else _today())


## Hur många stjärnor dagens gåva ger: 3 första dagen, sedan +1 per dag i rad upp till 6.
static func gift_reward(streak: int) -> int:
	return clampi(2 + streak, 3, 6)


## Öppnar dagens gåva. Returnerar {"stars": int, "streak": int}, eller tom ordbok om den redan är öppnad.
func claim_daily_gift(today: String = "") -> Dictionary:
	var day: String = today if today != "" else _today()
	if last_gift_day == day:
		return {}
	gift_streak = gift_streak + 1 if last_gift_day == _day_before(day) else 1
	stats["best_streak"] = maxi(int(stats.get("best_streak", 0)), gift_streak)
	last_gift_day = day
	var stars: int = gift_reward(gift_streak)
	collected_stars += stars
	stats["stars_earned"] = int(stats.get("stars_earned", 0)) + stars
	save_progress()
	progress_changed.emit()
	check_medals()
	return {"stars": stars, "streak": gift_streak}


func record_game_played() -> void:
	games_played += 1
	bump_stat("games")


## Ökar en räknare, sparar och kollar medaljer.
func bump_stat(key: String, amount: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + amount
	save_progress()
	check_medals()


# ---------------------------------------------------------------- svårighet

const DIFFICULTIES: Array[String] = ["easy", "normal", "hard"]


func set_difficulty(level: String) -> void:
	if DIFFICULTIES.has(level):
		difficulty_level = level
		save_progress()


## Timer för stationens utmaning (sekunder) och antal bokstäver att hitta.
func boss_rules() -> Dictionary:
	match difficulty_level:
		"easy":
			return {"time": 50.0, "goal": 8}
		"hard":
			return {"time": 30.0, "goal": 12}
	return {"time": 40.0, "goal": 10}


# ---------------------------------------------------------------- kronor

## Regler för stationens utmaning (Sfida e kurorës).
func boss_config(index: int) -> Dictionary:
	var rules: Dictionary = boss_rules()
	var letters: Array[Dictionary] = get_letters(index)
	var pool: Array[String] = []
	for e in letters:
		pool.append(str(e["letter"]).to_upper())
	# blanda in några bokstäver från tidigare stationer
	var earlier: Array[String] = []
	for i in index:
		for e in get_letters(i):
			earlier.append(str(e["letter"]).to_upper())
	earlier.shuffle()
	pool.append_array(earlier.slice(0, 4))
	return {"type": "boss", "mode": "letter", "target": pool[0], "goal": int(rules["goal"]), "time": float(rules["time"]), "pool": pool, "rounds": 1}


func has_crown(index: int) -> bool:
	var st: Dictionary = get_station(index)
	return not st.is_empty() and station_crowns.has(str(st["id"]))


func set_crown(index: int) -> void:
	var st: Dictionary = get_station(index)
	if st.is_empty():
		return
	station_crowns[str(st["id"])] = true
	save_progress()
	progress_changed.emit()
	check_medals()


func crown_count() -> int:
	var n: int = 0
	for i in stations.size():
		if has_crown(i):
			n += 1
	return n


# ---------------------------------------------------------------- medaljer

func medal_progress(m: Dictionary) -> int:
	var kind: String = str(m["kind"])
	if kind.begins_with("stat:"):
		var key: String = kind.substr(5)
		return games_played if key == "games" else int(stats.get(key, 0))
	match kind:
		"stations":
			var n: int = 0
			for i in stations.size():
				if get_station_stars(i) > 0:
					n += 1
			return n
		"all_three":
			for i in stations.size():
				if is_station_playable(i) and get_station_stars(i) < 3:
					return 0
			return 1 if not stations.is_empty() else 0
		"letters":
			return get_learned_count()
		"stars":
			return int(stats.get("stars_earned", 0))
		"crowns":
			return crown_count()
		"streak":
			return int(stats.get("best_streak", gift_streak))
		"owned":
			return owned_items.size()
	return 0


func medal_goal(m: Dictionary) -> int:
	return maxi(1, int(m["n"]))


## Låser upp medaljer vars villkor är uppfyllda. Returnerar nya id:n (och skickar medal_unlocked för var och en).
func check_medals() -> Array[String]:
	var fresh: Array[String] = []
	for m in Medals.LIST:
		var id: String = str(m["id"])
		if medals.has(id):
			continue
		if medal_progress(m) >= medal_goal(m):
			medals[id] = _today()
			fresh.append(id)
	if not fresh.is_empty():
		save_progress()
		for id in fresh:
			medal_unlocked.emit(id)
	return fresh


## Stationer med minst en stjärna (deras bokstäver har barnet lärt sig) – används av Lojëra.
func completed_stations() -> Array[int]:
	var out: Array[int] = []
	for i in stations.size():
		if is_station_playable(i) and get_station_stars(i) > 0:
			out.append(i)
	return out


func reset_progress() -> void:
	station_stars.clear()
	learned_letters.clear()
	collected_stars = 0
	letter_errors.clear()
	owned_items.clear()
	equipped.clear()
	last_gift_day = ""
	gift_streak = 0
	games_played = 0
	station_crowns.clear()
	stats.clear()
	medals.clear()
	child_name = ""  # nytt barn = nytt namn på diplomet; ljud av/på är en enhetsinställning och behålls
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
		"last_gift_day": last_gift_day,
		"gift_streak": gift_streak,
		"games_played": games_played,
		"difficulty": difficulty_level,
		"station_crowns": station_crowns,
		"stats": stats,
		"medals": medals,
	}
	# Atomisk skrivning: skriv till .tmp, stäng, byt sedan namn. En krasch mitt i skrivningen lämnar den gamla filen hel.
	var file: FileAccess = FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("LevelManager: kunde inte spara framsteg (fel %d)" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		push_warning("LevelManager: skrivfel %d, behåller förra sparningen" % write_error)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_TMP_PATH))
		return
	var err: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE_TMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
	if err != OK:
		push_warning("LevelManager: kunde inte byta namn på sparfilen (fel %d)" % err)


func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json: JSON = JSON.new()
	var err: Error = json.parse(file.get_as_text())
	file.close()
	if err != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("LevelManager: trasig sparfil %s (rad %d: %s)" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data


func load_progress() -> void:
	var data: Dictionary = _read_save(SAVE_PATH)
	if data.is_empty():
		# Appen dog mellan skrivning och namnbyte: .tmp är då den senaste hela sparningen.
		data = _read_save(SAVE_TMP_PATH)
	if data.is_empty():
		return
	# Nollställ allt innan inläsning så att ett andra anrop inte ger dubbletter eller gamla värden.
	station_stars.clear()
	learned_letters.clear()
	letter_errors.clear()
	owned_items.clear()
	equipped.clear()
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
	last_gift_day = str(data.get("last_gift_day", ""))
	gift_streak = int(data.get("gift_streak", 0))
	games_played = int(data.get("games_played", 0))
	var level: String = str(data.get("difficulty", "normal"))
	difficulty_level = level if DIFFICULTIES.has(level) else "normal"
	station_crowns.clear()
	stats.clear()
	medals.clear()
	for key in ["station_crowns", "stats", "medals"]:
		var raw: Variant = data.get(key, {})
		if typeof(raw) == TYPE_DICTIONARY:
			var target_dict: Dictionary = station_crowns if key == "station_crowns" else (stats if key == "stats" else medals)
			for k in raw:
				target_dict[str(k)] = raw[k] if key != "stats" else int(raw[k])
	var raw_errors: Variant = data.get("letter_errors", {})
	if typeof(raw_errors) == TYPE_DICTIONARY:
		for k in raw_errors:
			letter_errors[str(k)] = int(raw_errors[k])
	var raw_owned: Variant = data.get("owned_items", [])
	if typeof(raw_owned) == TYPE_ARRAY:
		for item in raw_owned:
			if not owned_items.has(str(item)):
				owned_items.append(str(item))
	var raw_eq: Variant = data.get("equipped", {})
	if typeof(raw_eq) == TYPE_DICTIONARY:
		for k in raw_eq:
			equipped[str(k)] = str(raw_eq[k])
	child_name = str(data.get("child_name", ""))

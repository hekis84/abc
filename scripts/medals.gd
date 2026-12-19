class_name Medals
extends RefCounted
## 🏅 Medaljet – utmärkelser som låses upp av framsteg och statistik i LevelManager.
## kind: stations | all_three | letters | stars | stat:<nyckel> | crowns | streak | owned
## n: gränsvärde.

const LIST: Array = [
	{"id": "first_station", "icon": "👣", "name": "Hapi i parë", "desc": "Mbaro stacionin e parë", "kind": "stations", "n": 1},
	{"id": "half_journey", "icon": "🗺", "name": "Gjysma e rrugës", "desc": "Mbaro 5 stacione", "kind": "stations", "n": 5},
	{"id": "journey", "icon": "🏁", "name": "Udhëtari", "desc": "Mbaro të gjitha stacionet", "kind": "stations", "n": 9},
	{"id": "all_three", "icon": "🌟", "name": "Yjet e plota", "desc": "3 yje në çdo stacion", "kind": "all_three", "n": 0},
	{"id": "letters_10", "icon": "🔤", "name": "10 shkronja", "desc": "Mëso 10 shkronja", "kind": "letters", "n": 10},
	{"id": "letters_all", "icon": "🎓", "name": "Gjithë alfabeti", "desc": "Mëso të 36 shkronjat", "kind": "letters", "n": 36},
	{"id": "stars_50", "icon": "⭐", "name": "50 yje", "desc": "Fito 50 yje", "kind": "stars", "n": 50},
	{"id": "stars_250", "icon": "💫", "name": "250 yje", "desc": "Fito 250 yje", "kind": "stars", "n": 250},
	{"id": "games_10", "icon": "🎮", "name": "Lojtar", "desc": "Luaj 10 lojëra", "kind": "stat:games", "n": 10},
	{"id": "games_50", "icon": "🏆", "name": "Kampion", "desc": "Luaj 50 lojëra", "kind": "stat:games", "n": 50},
	{"id": "memory_perfect", "icon": "🧠", "name": "Kujtesë e fortë", "desc": "Kujtesa pa asnjë gabim", "kind": "stat:memory_perfect", "n": 1},
	{"id": "crown_1", "icon": "👑", "name": "Kurora e parë", "desc": "Fito një sfidë", "kind": "crowns", "n": 1},
	{"id": "crown_all", "icon": "🏰", "name": "Mbret i kurorave", "desc": "Kurora në çdo stacion", "kind": "crowns", "n": 9},
	{"id": "streak_3", "icon": "🔥", "name": "3 ditë radhazi", "desc": "Hap dhuratën 3 ditë radhazi", "kind": "streak", "n": 3},
	{"id": "streak_7", "icon": "📅", "name": "Një javë!", "desc": "Hap dhuratën 7 ditë radhazi", "kind": "streak", "n": 7},
	{"id": "fashion", "icon": "🎩", "name": "Modelist", "desc": "Bli 3 rroba për Arushën", "kind": "owned", "n": 3},
	{"id": "painter", "icon": "🎨", "name": "Piktor", "desc": "Ngjyros 30 herë", "kind": "stat:fills", "n": 30},
	{"id": "reviewer", "icon": "🔁", "name": "Përsëritës", "desc": "Mbaro një përsëritje", "kind": "stat:reviews", "n": 1},
	{"id": "brave", "icon": "💪", "name": "Sfidues", "desc": "Mbaro një stacion në nivelin Sfidë", "kind": "stat:hard_stations", "n": 1},
	{"id": "fisher", "icon": "🎣", "name": "Peshkatar", "desc": "Kap 20 peshq me shkronjën e duhur", "kind": "stat:fish", "n": 20},
	{"id": "words_20", "icon": "📖", "name": "Fjalëtar", "desc": "Ndërto 20 fjalë", "kind": "stat:words", "n": 20},
]


static func find(id: String) -> Dictionary:
	for m in LIST:
		if str(m["id"]) == id:
			return m
	return {}

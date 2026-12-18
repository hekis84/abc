class_name ArushaAvatar
extends RefCounted
## Arushas garderob: saker som köps för stjärnor och visas på björnen överallt i spelet.

const ITEMS: Array = [
	{"id": "bow", "emoji": "🎀", "slot": "neck", "price": 4, "name": "Fjongo"},
	{"id": "cap", "emoji": "🧢", "slot": "head", "price": 5, "name": "Kapelë"},
	{"id": "glasses", "emoji": "👓", "slot": "eyes", "price": 6, "name": "Syze"},
	{"id": "scarf", "emoji": "🧣", "slot": "neck", "price": 7, "name": "Shall"},
	{"id": "sunglasses", "emoji": "🕶", "slot": "eyes", "price": 8, "name": "Syze dielli"},
	{"id": "tophat", "emoji": "🎩", "slot": "head", "price": 12, "name": "Cilindër"},
	{"id": "crown", "emoji": "👑", "slot": "head", "price": 20, "name": "Kurorë"},
	{"id": "grad", "emoji": "🎓", "slot": "head", "price": 30, "name": "Kapelë diplome"},
]

## Placering (andel av björnens storlek): mitt och storlek per plats.
const SLOTS: Dictionary = {
	"head": {"center": Vector2(0.5, 0.06), "size": 0.56},
	"eyes": {"center": Vector2(0.5, 0.47), "size": 0.5},
	"neck": {"center": Vector2(0.5, 0.93), "size": 0.42},
}


static func item(id: String) -> Dictionary:
	for it in ITEMS:
		if str(it["id"]) == id:
			return it
	return {}


## Lägger på de saker Arusha har på sig som barn till björnbilden (tar bort gamla först).
static func dress(bear: Control, equipped: Dictionary) -> void:
	for child in bear.get_children():
		if child.has_meta("accessory"):
			child.queue_free()
	var s: float = maxf(bear.size.x, bear.custom_minimum_size.x)
	if s <= 0.0:
		s = 150.0
	for slot in ["neck", "eyes", "head"]:
		var id: String = str(equipped.get(slot, ""))
		if id == "":
			continue
		var it: Dictionary = item(id)
		if it.is_empty():
			continue
		var spec: Dictionary = SLOTS[slot]
		var px: float = s * float(spec["size"])
		var l: Label = Label.new()
		l.text = str(it["emoji"])
		l.add_theme_font_size_override("font_size", int(px))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(px * 1.3, px * 1.3)
		var center: Vector2 = spec["center"]
		l.position = center * s - l.size * 0.5
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_meta("accessory", true)
		bear.add_child(l)

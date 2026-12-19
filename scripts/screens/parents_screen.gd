extends OverlayScreen
## 👪 Për prindërit – vuxenhörna bakom en "håll in 3 sekunder"-spärr:
## barnets namn, ljud, framsteg per station/bokstav, svåra bokstäver, statistik och återställning.

const HOLD_SECONDS: float = 3.0

## Sätts när framstegen nollställts – kartan måste då byggas om helt.
var needs_refresh: bool = false
var _content: VBoxContainer
var _sound_button: Button


func _ready() -> void:
	build("Për prindërit", Color("cdb4db"), Color("f8f0fb"))
	var gate: VBoxContainer = VBoxContainer.new()
	gate.name = "Gate"
	gate.alignment = BoxContainer.ALIGNMENT_CENTER
	gate.add_theme_constant_override("separation", 30)
	gate.custom_minimum_size = Vector2(0, 1200)
	body.add_child(gate)
	gate.add_child(UiKit.label("👪", 160))
	var txt: Label = UiKit.label("Kjo pjesë është për prindërit.\nMbaje shtypur butonin 3 sekonda.", 44, UiKit.TEXT)
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gate.add_child(txt)
	var hold: Button = hold_button("✋ Mbaje shtypur", Color("7b2cbf"), func() -> void:
		gate.queue_free()
		_build_content())
	hold.name = "GateButton"
	hold.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gate.add_child(hold)


## Knapp som bara aktiveras om den hålls in HOLD_SECONDS (en fyllning visar hur länge).
func hold_button(text: String, color: Color, on_done: Callable) -> Button:
	var b: Button = UiKit.button(text, color, Color.WHITE, 44, Vector2(700, 150))
	var fill: Panel = Panel.new()
	fill.name = "Fill"
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.add_theme_stylebox_override("panel", UiKit.flat(Color(1, 1, 1, 0.35), 34, 0, Color.TRANSPARENT, 0.0))
	fill.position = Vector2.ZERO
	fill.size = Vector2(0, 140)
	b.add_child(fill)
	var state: Dictionary = {"tw": null}
	b.button_down.connect(func() -> void:
		fill.size = Vector2(0, b.size.y - 10.0)
		var tw: Tween = fill.create_tween()
		state["tw"] = tw
		tw.tween_property(fill, "size:x", b.size.x, HOLD_SECONDS)
		tw.tween_callback(func() -> void:
			AudioManager.play_sfx("correct")
			on_done.call()))
	b.button_up.connect(func() -> void:
		var tw: Variant = state["tw"]
		if tw is Tween and (tw as Tween).is_valid() and (tw as Tween).is_running():
			(tw as Tween).kill()
			if is_instance_valid(fill):
				fill.create_tween().tween_property(fill, "size:x", 0.0, 0.2))
	return b


func _card(title: String) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.flat(Color.WHITE, 36, 8, Color("d8c7e6"), 26.0))
	_content.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var t: Label = UiKit.label(title, 46, Color("5a189a"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(t)
	return box


func _build_content() -> void:
	_content = VBoxContainer.new()
	_content.name = "Content"
	_content.add_theme_constant_override("separation", 22)
	body.add_child(_content)

	# --- översikt
	var stats: VBoxContainer = _card("📊 Përmbledhje")
	var learned: int = LevelManager.get_learned_count()
	var total: int = LevelManager.total_letters
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = total
	bar.value = learned
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 40)
	bar.add_theme_stylebox_override("background", UiKit.flat(Color("eee4f5"), 20, 0, Color.TRANSPARENT, 0.0))
	bar.add_theme_stylebox_override("fill", UiKit.flat(Color("2bb673"), 20, 0, Color.TRANSPARENT, 0.0))
	stats.add_child(_row("🔤 Shkronja të mësuara", "%d / %d" % [learned, total]))
	stats.add_child(bar)
	stats.add_child(_row("⭐ Yje të mbledhura", str(LevelManager.collected_stars)))
	stats.add_child(_row("🎮 Lojëra të luajtura", str(LevelManager.games_played)))
	stats.add_child(_row("🎁 Ditë radhazi", str(LevelManager.gift_streak)))
	stats.add_child(_row("👑 Kurora", "%d / %d" % [LevelManager.crown_count(), LevelManager.stations.size()]))
	stats.add_child(_row("🏅 Medalje", "%d / %d" % [LevelManager.medals.size(), Medals.LIST.size()]))

	# --- inställningar
	var settings: VBoxContainer = _card("⚙️ Cilësimet")
	settings.add_child(UiKit.label("Emri i fëmijës (për diplomën)", 34, UiKit.TEXT))
	var name_edit: LineEdit = LineEdit.new()
	name_edit.name = "NameEdit"
	name_edit.text = LevelManager.child_name
	name_edit.placeholder_text = "Emri…"
	name_edit.max_length = 24
	name_edit.custom_minimum_size = Vector2(0, 100)
	name_edit.add_theme_font_size_override("font_size", 46)
	name_edit.add_theme_stylebox_override("normal", UiKit.flat(Color("f6f0fa"), 24, 4, Color("c8b6d8"), 18.0))
	name_edit.text_changed.connect(func(v: String) -> void: LevelManager.set_child_name(v.strip_edges()))
	settings.add_child(name_edit)
	settings.add_child(UiKit.label("Niveli i vështirësisë", 34, UiKit.TEXT))
	var levels: HBoxContainer = HBoxContainer.new()
	levels.name = "DifficultyRow"
	levels.add_theme_constant_override("separation", 14)
	settings.add_child(levels)
	_build_difficulty(levels)
	var level_hint: Label = UiKit.label("Lehtë: më ngadalë, më pak raunde · Sfidë: më shpejt, më shumë raunde", 28, Color("6c757d"))
	level_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings.add_child(level_hint)
	_sound_button = UiKit.button("", Color("3a86ff"), Color.WHITE, 40, Vector2(0, 120))
	_sound_button.name = "SoundButton"
	_sound_button.pressed.connect(_toggle_sound)
	settings.add_child(_sound_button)
	_update_sound_button()

	# --- framsteg per station
	var prog: VBoxContainer = _card("🗺 Stacionet")
	for i in LevelManager.stations.size():
		prog.add_child(_station_row(i))

	# --- svåra bokstäver
	var weak: Array[String] = LevelManager.weak_letters(36)
	var weak_card: VBoxContainer = _card("🔁 Shkronja të vështira")
	if weak.is_empty():
		weak_card.add_child(UiKit.label("Asnjë – shumë mirë! 👏", 38, Color("2bb673")))
	else:
		var flow: HFlowContainer = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 12)
		weak_card.add_child(flow)
		for l in weak:
			var chip: Label = UiKit.label("%s  ×%d" % [l, int(LevelManager.letter_errors.get(l, 0))], 38, Color.WHITE)
			chip.add_theme_stylebox_override("normal", UiKit.flat(Color("9d4edd"), 26, 0, Color.TRANSPARENT, 12.0))
			flow.add_child(chip)
		var tip: Label = UiKit.label("Butoni 🔁 Përsërit në hartë i ushtron këto.", 30, Color("6c757d"))
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		weak_card.add_child(tip)

	# --- återställning
	var danger: VBoxContainer = _card("🗑 Fillo nga e para")
	var warn: Label = UiKit.label("Fshin të gjitha yjet, shkronjat, rrobat e Arushës dhe emrin. Nuk kthehet pas.", 32, Color("9d0208"))
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	danger.add_child(warn)
	var reset: Button = hold_button("Mbaje shtypur për të fshirë", Color("d00000"), _do_reset)
	reset.name = "ResetButton"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	danger.add_child(reset)
	var version: Label = UiKit.label("ABC Shqip %s" % str(ProjectSettings.get_setting("application/config/version", "")), 28, Color("9a8aa8"))
	_content.add_child(version)


const LEVELS: Array = [
	{"id": "easy", "text": "🐢 Lehtë", "color": "2bb673"},
	{"id": "normal", "text": "🐇 Normale", "color": "3a86ff"},
	{"id": "hard", "text": "🚀 Sfidë", "color": "e63946"},
]


func _build_difficulty(row: HBoxContainer) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for lv in LEVELS:
		var active: bool = LevelManager.difficulty_level == str(lv["id"])
		var color: Color = Color(str(lv["color"])) if active else Color("ced4da")
		var b: Button = UiKit.button(str(lv["text"]), color, Color.WHITE if active else Color("495057"), 36, Vector2(0, 120))
		b.name = "Level_" + str(lv["id"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("tap")
			LevelManager.set_difficulty(str(lv["id"]))
			_build_difficulty(row))
		row.add_child(b)


func _row(left: String, right: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var a: Label = UiKit.label(left, 38, UiKit.TEXT)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	row.add_child(UiKit.label(right, 40, Color("5a189a")))
	return row


func _station_row(i: int) -> Control:
	var st: Dictionary = LevelManager.get_station(i)
	var stars: int = LevelManager.get_station_stars(i)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_label: Label = UiKit.label("%s %d. %s" % [str(st.get("emoji", "")), i + 1, str(st.get("name_al", ""))], 34, UiKit.TEXT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.custom_minimum_size = Vector2(330, 0)
	name_label.clip_text = true
	row.add_child(name_label)
	for entry in LevelManager.get_letters(i):
		var l: String = str(entry["letter"])
		var known: bool = LevelManager.learned_letters.has(l)
		var color: Color = UiKit.readable(entry.get("color", Color("3a86ff"))) if known else Color("ced4da")
		var chip: Label = UiKit.label(l, 32, Color.WHITE)
		chip.custom_minimum_size = Vector2(76, 64)
		chip.add_theme_stylebox_override("normal", UiKit.flat(color, 18, 0, Color.TRANSPARENT, 4.0))
		row.add_child(chip)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	row.add_child(UiKit.label("⭐".repeat(stars) + "⚪".repeat(3 - stars), 30, Color("f4a300")))
	return row


func _toggle_sound() -> void:
	var now_muted: bool = not AudioManager.muted
	AudioManager.set_muted(now_muted)
	LevelManager.set_muted(now_muted)
	_update_sound_button()
	if not now_muted:
		AudioManager.play_sfx("tap")


func _update_sound_button() -> void:
	_sound_button.text = "🔇 Zëri: fikur" if AudioManager.muted else "🔊 Zëri: ndezur"


func _do_reset() -> void:
	LevelManager.reset_progress()
	needs_refresh = true
	close()

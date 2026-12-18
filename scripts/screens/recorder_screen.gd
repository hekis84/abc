extends OverlayScreen
## 🎙 Zëri – spela in egna röster för alla bokstäver och ord (håll inne knappen och prata).

var _status: Label


func _ready() -> void:
	AudioManager.request_mic_permission()
	build("Zëri ynë", Color("caffbf"), Color("f1fff0"))
	_status = UiKit.label("Mbaj shtypur 🎙 dhe fol. Lësho kur mbaron.", 38, UiKit.TEXT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_status)
	for e in LevelManager.all_letters():
		body.add_child(_row(e))


func _row(e: Dictionary) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	var color: Color = e.get("color", Color("ffd166"))
	panel.add_theme_stylebox_override("panel", UiKit.flat(Color.WHITE, 30, 8, color.darkened(0.2), 14.0))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var letter: Label = UiKit.label(str(e["letter"]), 64, color.darkened(0.35))
	letter.custom_minimum_size = Vector2(120, 0)
	row.add_child(letter)
	var word: Label = UiKit.label(str(e["word_al"]), 40, UiKit.TEXT)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(word)
	row.add_child(_rec_button("🎙 %s" % str(e["letter"]), str(e["audio_letter_path"]), str(e["letter_name"])))
	row.add_child(_rec_button("🎙 Fjala", str(e["audio_word_path"]), str(e["word_al"])))
	return panel


func _rec_button(text: String, res_path: String, what: String) -> Button:
	var has_own: bool = AudioManager.has_user_voice(res_path)
	var b: Button = UiKit.button(("✔ " if has_own else "") + text, UiKit.GREEN if has_own else UiKit.RED, Color.WHITE, 30, Vector2(200, 120))
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.button_down.connect(func() -> void:
		AudioManager.start_recording()
		_status.text = "🔴 Duke regjistruar: %s ..." % what)
	b.button_up.connect(func() -> void:
		if AudioManager.stop_recording(res_path):
			_status.text = "✔ U ruajt: %s" % what
			b.text = "✔ " + text
			AudioManager.play_voice(res_path)
		else:
			_status.text = "Shumë shkurt – mbaj shtypur më gjatë.")
	return b

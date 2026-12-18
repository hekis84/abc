extends Node
## AudioManager (Autoload)
## - play_sfx(type): spelar res://audio/sfx/<type>.ogg|wav|mp3 om den finns,
##   annars ett syntetiserat ljud som genereras i kod (inga filer krävs).
## - play_voice(path, fallback_text): spelar en röstinspelning om den finns.
##   Saknas filen används Androids text-till-tal om en albansk röst finns,
##   annars skickas signalen voice_missing – spelet kraschar aldrig.

signal voice_missing(path: String)

const SFX_DIR: String = "res://audio/sfx/"
const SFX_EXTENSIONS: Array = ["ogg", "wav", "mp3"]
const SFX_POOL_SIZE: int = 4
const MIX_RATE: int = 22050
const TTS_LANGUAGE: String = "sq"
## Egna inspelningar (gjorda i appen under 🎙 Zëri) sparas här och går före allt annat.
const VOICE_DIR: String = "user://voices/"
const RECORD_BUS: String = "Record"

## Varje ljud: lista av toner [startfrekvens, slutfrekvens, längd i sekunder]
const SFX_DEFINITIONS: Dictionary = {
	"tap": {"notes": [[880.0, 880.0, 0.05]], "volume": 0.35, "square": false},
	"pop": {"notes": [[520.0, 980.0, 0.08]], "volume": 0.45, "square": false},
	"correct": {"notes": [[523.25, 523.25, 0.09], [659.25, 659.25, 0.09], [783.99, 783.99, 0.18]], "volume": 0.45, "square": false},
	"wrong": {"notes": [[262.0, 196.0, 0.16], [196.0, 147.0, 0.22]], "volume": 0.35, "square": true},
	"star": {"notes": [[1318.5, 1318.5, 0.06], [1760.0, 1760.0, 0.14]], "volume": 0.35, "square": false},
	"win": {"notes": [[523.25, 523.25, 0.1], [659.25, 659.25, 0.1], [783.99, 783.99, 0.1], [1046.5, 1046.5, 0.35]], "volume": 0.45, "square": false},
	"whoosh": {"notes": [[300.0, 900.0, 0.18]], "volume": 0.3, "square": false},
}

var muted: bool = false

var _sfx_players: Array[AudioStreamPlayer] = []
var _next_sfx_player: int = 0
var _voice_player: AudioStreamPlayer
var _sfx_cache: Dictionary = {}
var _voice_token: int = 0
var _tts_voice_id: String = ""
var _tts_started_at: float = -1.0
var _rec_effect: AudioEffectRecord
var _mic_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_sfx_players.append(player)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Master"
	add_child(_voice_player)
	_find_tts_voice()
	_setup_recording()


# ---------------------------------------------------------------- inspelning

func _setup_recording() -> void:
	if AudioServer.get_bus_index(RECORD_BUS) == -1:
		AudioServer.add_bus()
		var idx: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, RECORD_BUS)
		AudioServer.set_bus_volume_db(idx, -80.0)
		AudioServer.add_bus_effect(idx, AudioEffectRecord.new())
	var bus: int = AudioServer.get_bus_index(RECORD_BUS)
	_rec_effect = AudioServer.get_bus_effect(bus, 0) as AudioEffectRecord
	_mic_player = AudioStreamPlayer.new()
	_mic_player.stream = AudioStreamMicrophone.new()
	_mic_player.bus = RECORD_BUS
	add_child(_mic_player)


func request_mic_permission() -> void:
	if OS.get_name() == "Android" and not OS.get_granted_permissions().has("android.permission.RECORD_AUDIO"):
		OS.request_permission("android.permission.RECORD_AUDIO")


func user_voice_path(res_path: String) -> String:
	return VOICE_DIR + res_path.get_file().get_basename() + ".res"


func has_user_voice(res_path: String) -> bool:
	return res_path != "" and FileAccess.file_exists(user_voice_path(res_path))


func start_recording() -> void:
	stop_voice()
	if _rec_effect == null:
		return
	_mic_player.play()
	_rec_effect.set_recording_active(true)


## Stoppar och sparar inspelningen för en röstfil. Returnerar true om något spelades in.
func stop_recording(res_path: String) -> bool:
	if _rec_effect == null or not _rec_effect.is_recording_active():
		return false
	_rec_effect.set_recording_active(false)
	_mic_player.stop()
	var wav: AudioStreamWAV = _rec_effect.get_recording()
	if wav == null:
		return false
	var channels: int = 2 if wav.stereo else 1
	var seconds: float = float(wav.data.size()) / float(2 * channels * maxi(wav.mix_rate, 1))
	if seconds < 0.4 or _peak(wav.data) < 600:
		return false
	DirAccess.make_dir_recursive_absolute(VOICE_DIR)
	return ResourceSaver.save(wav, user_voice_path(res_path)) == OK


## Högsta amplitud (16-bitars PCM), för att inte spara tysta inspelningar.
func _peak(data: PackedByteArray) -> int:
	var peak: int = 0
	var i: int = 0
	while i + 1 < data.size():
		peak = maxi(peak, absi(data.decode_s16(i)))
		i += 64
	return peak


func delete_user_voice(res_path: String) -> void:
	if has_user_voice(res_path):
		DirAccess.remove_absolute(user_voice_path(res_path))


func set_muted(value: bool) -> void:
	muted = value
	var bus_index: int = AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		AudioServer.set_bus_mute(bus_index, value)
	if value:
		stop_voice()


func play_sfx(type: String) -> void:
	if muted:
		return
	var stream: AudioStream = _get_sfx_stream(type)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_next_sfx_player]
	_next_sfx_player = (_next_sfx_player + 1) % _sfx_players.size()
	player.stream = stream
	player.play()


## Spelar en röstfil. Returnerar true om något ljud (fil eller TTS) startade.
func play_voice(path: String, fallback_text: String = "") -> bool:
	stop_voice()
	return _start_voice(path, fallback_text)


## Spelar flera röstklipp efter varandra, t.ex. bokstaven och sedan ordet.
## items: [{"path": "res://...", "text": "reservtext för TTS"}, ...]
func play_voice_sequence(items: Array) -> void:
	stop_voice()
	var token: int = _voice_token
	for item in items:
		if token != _voice_token:
			return
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = item
		var started: bool = _start_voice(str(entry.get("path", "")), str(entry.get("text", "")))
		if not started:
			continue
		await _wait_until_voice_done(token)
		if token != _voice_token:
			return
		await get_tree().create_timer(0.2).timeout


func stop_voice() -> void:
	_voice_token += 1
	if _voice_player != null:
		_voice_player.stop()
	if _tts_voice_id != "":
		DisplayServer.tts_stop()
	_tts_started_at = -1.0


func has_tts_voice() -> bool:
	return _tts_voice_id != ""


func _start_voice(path: String, fallback_text: String) -> bool:
	if muted:
		return false
	if has_user_voice(path):
		var own: Resource = ResourceLoader.load(user_voice_path(path), "", ResourceLoader.CACHE_MODE_IGNORE)
		if own is AudioStream:
			_voice_player.stream = own as AudioStream
			_voice_player.play()
			return true
	if path != "" and ResourceLoader.exists(path):
		var resource: Resource = load(path)
		if resource is AudioStream:
			_voice_player.stream = resource as AudioStream
			_voice_player.play()
			return true
	if fallback_text != "" and _tts_voice_id != "":
		DisplayServer.tts_speak(fallback_text, _tts_voice_id, 80, 1.0, 0.85, 0, true)
		_tts_started_at = Time.get_ticks_msec() / 1000.0
		return true
	voice_missing.emit(path)
	return false


func _wait_until_voice_done(token: int) -> void:
	var waited: float = 0.0
	while token == _voice_token and waited < 8.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		var tts_busy: bool = false
		if _tts_started_at >= 0.0:
			var since_start: float = Time.get_ticks_msec() / 1000.0 - _tts_started_at
			tts_busy = since_start < 0.4 or DisplayServer.tts_is_speaking()
		if not _voice_player.playing and not tts_busy:
			_tts_started_at = -1.0
			return


func _tts_available() -> bool:
	if not bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)):
		return false
	return DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)


func _find_tts_voice() -> void:
	if not _tts_available():
		return
	var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language(TTS_LANGUAGE)
	if voices.size() > 0:
		_tts_voice_id = voices[0]


func _get_sfx_stream(type: String) -> AudioStream:
	if _sfx_cache.has(type):
		return _sfx_cache[type] as AudioStream
	var stream: AudioStream = null
	for extension in SFX_EXTENSIONS:
		var path: String = "%s%s.%s" % [SFX_DIR, type, extension]
		if ResourceLoader.exists(path):
			var resource: Resource = load(path)
			if resource is AudioStream:
				stream = resource as AudioStream
				break
	if stream == null:
		var key: String = type if SFX_DEFINITIONS.has(type) else "tap"
		var definition: Dictionary = SFX_DEFINITIONS[key]
		stream = _synthesize(definition["notes"], float(definition["volume"]), bool(definition["square"]))
	_sfx_cache[type] = stream
	return stream


func _synthesize(notes: Array, volume: float, square: bool) -> AudioStreamWAV:
	var samples: PackedFloat32Array = PackedFloat32Array()
	for note in notes:
		var freq_start: float = float(note[0])
		var freq_end: float = float(note[1])
		var duration: float = float(note[2])
		var count: int = int(duration * MIX_RATE)
		var phase: float = 0.0
		var attack_samples: float = 0.006 * MIX_RATE
		for i in count:
			var t: float = float(i) / float(count)
			var freq: float = lerpf(freq_start, freq_end, t)
			phase += TAU * freq / float(MIX_RATE)
			var value: float = sin(phase) + 0.25 * sin(phase * 2.0)
			if square:
				value = 0.55 * signf(sin(phase)) + 0.45 * sin(phase)
			var envelope: float = minf(1.0, float(i) / attack_samples) * pow(1.0 - t, 1.6)
			samples.append(value * envelope * volume)
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav

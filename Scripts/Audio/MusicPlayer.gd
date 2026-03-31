extends AudioStreamPlayer

signal music_restarted

var streams: Array[AudioStream] = [
	preload("res://Audio/Music/MadspaceTheme-BassLineLoop.wav"),
	preload("res://Audio/Music/MadspaceTheme-DrumLineLoop.wav"),
	preload("res://Audio/Music/MadspaceTheme-GuitarLineLoop.wav"),
	preload("res://Audio/Music/MadspaceTheme-HiHatLineLoop.wav")
]
var enabled_layers: Array[bool] = [true, false, false, false]
var _playback: AudioStreamPlaybackPolyphonic
var _ids: Array = []
const LOOP_LENGTH: float = 60.0 / 140.0 * 8  # BPM / BEATS

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	stream = AudioStreamPolyphonic.new()
	play()
	_playback = get_stream_playback()
	_start_layers()

func _get_anchor_id() -> int:
	for id in _ids:
		if id != -1:
			return id
	return -1

func _process(_delta: float) -> void:
	var anchor = _get_anchor_id()
	_apply_volume()
	if anchor != -1 and not _playback.is_stream_playing(anchor):
		_start_layers()
		music_restarted.emit()

func _start_layers() -> void:
	_ids.clear()
	for i in range(len(streams)):
		if enabled_layers[i]:
			_ids.append(_playback.play_stream(streams[i]))
		else:
			_ids.append(-1)

func apply_tension(mask: int) -> void:
	for i in range(len(enabled_layers)):
		enabled_layers[i] = bool(mask & (1 << i))

func _apply_volume() -> void:
	var d = SaveLoad.save_data.data
	var raw = d.get("music_volume", 100.0)
	volume_db = linear_to_db(raw / 100.0)
	print(volume_db)

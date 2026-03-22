extends AudioStreamPlayer
class_name AudioPlayer

var _playback: AudioStreamPlaybackPolyphonic
var active_events: Dictionary[AudioEvent, Dictionary] = {}

func _ready() -> void:
	stream = AudioStreamPolyphonic.new()
	play()
	_playback = get_stream_playback()

func _process(_delta: float) -> void:
	for event in active_events.keys():
		if active_events[event].id != null and not _playback.is_stream_playing(active_events[event].id):
			if active_events[event].stage == 0:
				if event.continued:
					var id = _playback.play_stream(event.continued.pick_random(), 0, event.continued_db, active_events[event].pitch)
					active_events[event] = {"id": id, "stage": 1, "pitch": active_events[event].pitch}
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": active_events[event].pitch}
			elif active_events[event].stage == 1 or active_events[event].stage == 2:
				if event.loop:
					var id = _playback.play_stream(event.loop.pick_random(), 0, event.loop_db, active_events[event].pitch)
					active_events[event] = {"id": id, "stage": 2, "pitch": active_events[event].pitch}
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": active_events[event].pitch}
			elif active_events[event].stage == 3:
				active_events.erase(event)

func play_event(audio_event: AudioEvent) -> void:
	if not audio_event:
		return
	var pitch = randf_range(audio_event.pitch_min, audio_event.pitch_max)
	var id = _playback.play_stream(audio_event.start.pick_random(), 0, audio_event.start_db, pitch)
	active_events[audio_event] = {"id": id, "stage": 0, "pitch": pitch}

func stop_event(audio_event: AudioEvent) -> void:
	for event in active_events.keys():
		if event == audio_event:
			if active_events[event].stage != 3:
				if active_events[event].id != null:
					_playback.stop_stream(active_events[event].id)
				if event.over:
					active_events[event] = {"id": _playback.play_stream(event.over.pick_random(), 0, event.over_db, active_events[event].pitch), "stage": 3, "pitch": active_events[event].pitch}
				else:
					active_events.erase(event)
			return

extends AudioStreamPlayer
class_name AudioPlayer

var _playback: AudioStreamPlaybackPolyphonic
var active_events: Dictionary[AudioEvent, Dictionary] = {}

func _ready() -> void:
	stream = AudioStreamPolyphonic.new()
	play()
	_playback = get_stream_playback()

func _process(delta: float) -> void:
	for event in active_events.keys():
		if active_events[event].get("duration") != null:
			active_events[event].duration -= delta
			if active_events[event].duration <= 0.0 and active_events[event].stage != 3:
				if active_events[event].id != null:
					_playback.stop_stream(active_events[event].id)
				if event.last:
					var id = _playback.play_stream(event.last.pick_random(), 0, event.last_db, active_events[event].pitch)
					active_events[event] = {"id": id, "stage": 3, "pitch": active_events[event].pitch}
				else:
					stop_event(event)
				continue
		
		if active_events[event].id != null and not _playback.is_stream_playing(active_events[event].id):
			if active_events[event].stage == 0:
				if event.continued:
					var id = _playback.play_stream(event.continued.pick_random(), 0, event.continued_db, active_events[event].pitch)
					active_events[event] = {"id": id, "stage": 1, "pitch": active_events[event].pitch, "duration": active_events[event].get("duration")}
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": active_events[event].pitch, "duration": active_events[event].get("duration")}
			elif active_events[event].stage == 1 or active_events[event].stage == 2:
				if event.loop:
					var id = _playback.play_stream(event.loop.pick_random(), 0, event.loop_db, active_events[event].pitch)
					active_events[event] = {"id": id, "stage": 2, "pitch": active_events[event].pitch, "duration": active_events[event].get("duration")}
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": active_events[event].pitch, "duration": active_events[event].get("duration")}
			elif active_events[event].stage == 3:
				active_events.erase(event)
	
	if get_parent() == get_tree().current_scene and len(active_events) == 0:
		queue_free()

func play_event(audio_event: AudioEvent, duration: float = -1.0) -> void:
	if not audio_event:
		return
	var pitch = randf_range(audio_event.pitch_min, audio_event.pitch_max)
	var data = {"id": null, "stage": 0, "pitch": pitch}
	if audio_event.start:
		var id = _playback.play_stream(audio_event.start.pick_random(), 0, audio_event.start_db, pitch)
		data.id = id
	if duration >= 0.0:
		var last_length = 0.0
		if audio_event.last:
			last_length = audio_event.last[0].get_length()
		data.duration = max(0.0, duration - last_length)
	active_events[audio_event] = data

func stop_event(audio_event: AudioEvent) -> void:
	for event in active_events.keys():
		if event == audio_event:
			if active_events[event].stage != 3:
				if active_events[event].id != null and (active_events[event].stage == 0 and not event.play_over_concurrently):
					_playback.stop_stream(active_events[event].id)
				if event.over:
					active_events[event] = {"id": _playback.play_stream(event.over.pick_random(), 0, event.over_db, active_events[event].pitch), "stage": 3, "pitch": active_events[event].pitch}
				else:
					active_events.erase(event)
			return

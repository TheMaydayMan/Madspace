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
		var ev = active_events[event]
		var ptch_scale = ev.pitch * ev.get("speed", 1.0)   # ← combined scale

		if ev.get("duration") != null:
			active_events[event].duration -= delta
			if ev.duration <= 0.0 and ev.stage != 3:
				if ev.id != null:
					_playback.stop_stream(ev.id)
				if event.last:
					var id = _playback.play_stream(event.last.pick_random(), 0, event.last_db, ptch_scale)
					active_events[event] = {"id": id, "stage": 3, "pitch": ev.pitch, "speed": ev.get("speed", 1.0)}
				else:
					stop_event(event)
				continue

		if ev.id != null and not _playback.is_stream_playing(ev.id):
			if ev.stage == 0:
				if event.continued:
					var id = _playback.play_stream(event.continued.pick_random(), 0, event.continued_db, ptch_scale)
					active_events[event] = {"id": id, "stage": 1, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration")}
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration")}
			elif ev.stage == 1 or ev.stage == 2:
				if event.loop:
					var id = _playback.play_stream(event.loop.pick_random(), 0, event.loop_db, ptch_scale)
					active_events[event] = {"id": id, "stage": 2, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration")}
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration")}
			elif ev.stage == 3:
				active_events.erase(event)

	if get_parent() == get_tree().current_scene and len(active_events) == 0:
		queue_free()

func play_event(audio_event: AudioEvent, duration: float = -1.0) -> void:
	if not audio_event:
		return
	if audio_event in active_events:
		_playback.stop_stream(active_events[audio_event].id)
		active_events.erase(audio_event)
	var pitch = randf_range(audio_event.pitch_min, audio_event.pitch_max)
	var speed = audio_event.speed
	var ptch_scale = pitch * speed
	var data = {"id": null, "stage": 0, "pitch": pitch, "speed": speed}
	if audio_event.start:
		var id = _playback.play_stream(audio_event.start.pick_random(), 0, audio_event.start_db, ptch_scale)
		data.id = id
	if duration >= 0.0:
		var last_length = 0.0
		if audio_event.last:
			last_length = audio_event.last[0].get_length() / speed   # ← scale duration by speed
		data.duration = max(0.0, duration - last_length)
	active_events[audio_event] = data

func stop_event(audio_event: AudioEvent) -> void:
	for event in active_events.keys():
		if event == audio_event:
			var ev = active_events[event]
			var ptch_scale = ev.pitch * ev.get("speed", 1.0)   # ← combined scale
			if ev.stage != 3:
				if ev.id != null and ((ev.stage == 0 and not event.play_over_concurrently) or (ev.stage == 1 or ev.stage == 2)):
					_playback.stop_stream(ev.id)
				if event.over:
					active_events[event] = {"id": _playback.play_stream(event.over.pick_random(), 0, event.over_db, ptch_scale), "stage": 3, "pitch": ev.pitch, "speed": ev.get("speed", 1.0)}
				else:
					active_events.erase(event)
			return

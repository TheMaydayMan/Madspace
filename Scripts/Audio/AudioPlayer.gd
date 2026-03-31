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

		# --- Fade-out handling (runs instead of normal stage logic while fading) ---
		if ev.get("fade_remaining") != null:
			var remaining = ev.fade_remaining - delta
			if remaining <= 0.0:
				active_events[event].erase("fade_remaining")
				active_events[event].erase("fade_total")
				active_events[event].erase("fade_start_volume")
				_do_stop_event(event)
			else:
				var t = remaining / ev.fade_total
				active_events[event].fade_remaining = remaining
				active_events[event].volume = ev.fade_start_volume * t
				_apply_event_volume(event)
			continue

		var ptch_scale = ev.pitch * ev.get("speed", 1.0)
		if ev.get("duration") != null:
			active_events[event].duration -= delta
			if ev.duration <= 0.0 and ev.stage != 3:
				if ev.id != null:
					_playback.stop_stream(ev.id)
				if event.last:
					var id = _playback.play_stream(event.last.pick_random(), 0, event.last_db, ptch_scale)
					active_events[event] = {"id": id, "stage": 3, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "volume": ev.get("volume", 1.0)}
					_apply_event_volume(event)
				else:
					stop_event(event)
				continue
		if ev.id != null and not _playback.is_stream_playing(ev.id):
			if ev.stage == 0:
				if event.continued:
					var id = _playback.play_stream(event.continued.pick_random(), 0, event.continued_db, ptch_scale)
					active_events[event] = {"id": id, "stage": 1, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration"), "volume": ev.get("volume", 1.0)}
					_apply_event_volume(event)
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration"), "volume": ev.get("volume", 1.0)}
			elif ev.stage == 1 or ev.stage == 2:
				if event.loop:
					var id = _playback.play_stream(event.loop.pick_random(), 0, event.loop_db, ptch_scale)
					active_events[event] = {"id": id, "stage": 2, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration"), "volume": ev.get("volume", 1.0)}
					_apply_event_volume(event)
				elif event.loop_silently:
					active_events[event] = {"id": null, "stage": 2, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "duration": ev.get("duration"), "volume": ev.get("volume", 1.0)}
			elif ev.stage == 3:
				active_events.erase(event)
	if get_parent() == get_tree().current_scene and len(active_events) == 0:
		queue_free()

func play_event(audio_event: AudioEvent, duration: float = -1.0) -> void:
	if not audio_event:
		return
	_apply_volume()
	if audio_event in active_events:
		_playback.stop_stream(active_events[audio_event].id)
		active_events.erase(audio_event)
	var pitch = randf_range(audio_event.pitch_min, audio_event.pitch_max)
	var speed = audio_event.speed
	var ptch_scale = pitch * speed
	var data = {"id": null, "stage": 0, "pitch": pitch, "speed": speed, "volume": 1.0}
	if audio_event.start:
		var id = _playback.play_stream(audio_event.start.pick_random(), 0, audio_event.start_db, ptch_scale)
		data.id = id
	if duration >= 0.0:
		var last_length = 0.0
		if audio_event.last:
			last_length = audio_event.last[0].get_length() / speed
		data.duration = max(0.0, duration - last_length)
	active_events[audio_event] = data

## Stops an active event. If [param fade_time] > 0, fades out over that many
## seconds before stopping. The [code]over[/code] clip (if any) plays after the fade.
func stop_event(audio_event: AudioEvent, fade_time: float = 0.0) -> void:
	if not audio_event in active_events:
		return
	var ev = active_events[audio_event]
	if ev.stage == 3:
		return
	if fade_time > 0.0:
		active_events[audio_event].fade_remaining = fade_time
		active_events[audio_event].fade_total = fade_time
		active_events[audio_event].fade_start_volume = ev.get("volume", 1.0)
		return
	_do_stop_event(audio_event)

func _do_stop_event(audio_event: AudioEvent) -> void:
	if not audio_event in active_events:
		return
	var ev = active_events[audio_event]
	var ptch_scale = ev.pitch * ev.get("speed", 1.0)
	if ev.id != null and ((ev.stage == 0 and not audio_event.play_over_concurrently) or ev.stage == 1 or ev.stage == 2):
		_playback.stop_stream(ev.id)
	if audio_event.over:
		active_events[audio_event] = {"id": _playback.play_stream(audio_event.over.pick_random(), 0, audio_event.over_db, ptch_scale), "stage": 3, "pitch": ev.pitch, "speed": ev.get("speed", 1.0), "volume": 1.0}
		_apply_event_volume(audio_event)
	else:
		active_events.erase(audio_event)

## Sets the playback volume of an active event. [param volume] is linear 0.0–1.0.
## Has no effect if the event is not currently active.
func set_event_volume(audio_event: AudioEvent, volume: float) -> void:
	if not audio_event in active_events:
		return
	volume = clampf(volume, 0.0, 1.0)
	active_events[audio_event].volume = volume
	_apply_event_volume(audio_event)

func _apply_event_volume(audio_event: AudioEvent) -> void:
	var ev = active_events.get(audio_event)
	if ev == null or ev.id == null:
		return
	_playback.set_stream_volume(ev.id, linear_to_db(ev.get("volume", 1.0)))

func _apply_volume() -> void:
	var d = SaveLoad.save_data.data
	var raw = d.get("sound_volume", 100.0)
	volume_db = linear_to_db(raw / 100.0)

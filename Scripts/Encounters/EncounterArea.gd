extends Area3D
class_name EncounterArea

@export var prerequisites: Array[EncounterArea]
@export var wait_for_music_loop_for_doors: bool = false

@export_category("Start")
@export var open_on_start: Array[Door]
@export var close_on_start: Array[Door]
@export var start_audio: AudioEvent

@export_category("End")
@export var open_on_end: Array[Door]
@export var close_on_end: Array[Door]
@export var end_door_delay: float
@export var end_audio: AudioEvent
@export var end_timewarp: float = 0.5
@export var end_timewarp_duration: float = 1.0
@export_flags("Bass", "Drums", "Guitar", "HiHat") var end_tension: int = 0

var waves: Array[EncounterWave] = []
var encounter_index = -1
var audio_player: AudioPlayer
var done = false

func _ready() -> void:
	body_entered.connect(_body_entered)
	audio_player = AudioPlayer.new()
	add_child(audio_player)

func _body_entered(body: Node3D) -> void:
	if body is PlayerController and encounter_index == -1:
		for c in get_children():
			if c is EncounterWave:
				waves.append(c)
		
		next_wave()
		
		if wait_for_music_loop_for_doors: await MusicPlayer.music_restarted
		
		for door in open_on_start:
			door.open()
		for door in close_on_start:
			door.close()
		audio_player.play_event(start_audio)

func next_wave() -> void:
	encounter_index += 1
	if encounter_index == len(waves):
		for prereq in prerequisites:
			if not prereq.done: return
		end_encounter()
	else:
		waves[encounter_index].start()

func end_encounter() -> void:
	done = true
	
	audio_player.play_event(end_audio)
	audio_player.reparent(get_tree().current_scene)
	
	var tween = get_tree().create_tween()
	tween.tween_method(func(v): Engine.time_scale = v, end_timewarp, 1.0, end_timewarp_duration)
	
	MusicPlayer.apply_tension(end_tension)
	
	get_tree().create_timer(end_door_delay).timeout.connect(func():
		for door in open_on_end:
			door.open()
		for door in close_on_end:
			door.close()
	)

func _process(_delta: float) -> void:
	if done: return
	if encounter_index == -1: return
	if encounter_index == len(waves): return
	if waves[encounter_index].done():
		next_wave()

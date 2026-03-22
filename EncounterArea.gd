extends Area3D
class_name EncounterArea

@export var enable_on_start: Array[CSGPrimitive3D]
@export var destroy_on_start: Array[Node3D]
@export var destroy_on_end: Array[Node3D]
@export var start_audio: AudioEvent
@export var end_audio: AudioEvent

var groups = []
var encounter_index = -1
var audio_player: AudioPlayer

func _ready() -> void:
	body_entered.connect(_body_entered)
	audio_player = AudioPlayer.new()
	add_child(audio_player)

func _body_entered(body: Node3D) -> void:
	if body is PlayerController and encounter_index == -1:
		MusicPlayer.enabled_layers[2] = true
		MusicPlayer.enabled_layers[3] = true
		
		await MusicPlayer.music_restarted
		
		encounter_index = 0
		
		for c in get_children():
			if c.get_class() == "Node":
				groups.append(c)
		
		spawn_enemies(groups[0])
		
		for n in enable_on_start:
			n.visible = true
			n.use_collision = true
		for n in destroy_on_start:
			n.queue_free()
		
		audio_player.play_event(start_audio)

func _process(_delta: float) -> void:
	if encounter_index == -1: return
	if are_enemies_dead(groups[encounter_index]):
		encounter_index += 1
		if encounter_index == len(groups):
			for n in destroy_on_end:
				n.queue_free()
			audio_player.play_event(end_audio)
			audio_player.reparent(get_tree().current_scene)
			var tween = get_tree().create_tween()
			tween.tween_method(func(v): Engine.time_scale = v, 0.5, 1.0, 0.5)
			MusicPlayer.enabled_layers[2] = false
			MusicPlayer.enabled_layers[3] = false
			queue_free()
		else:
			spawn_enemies(groups[encounter_index])

func spawn_enemies(n: Node) -> void:
	for c in n.get_children():
		if c is EnemySpawn:
			c.spawn_enemy()

func are_enemies_dead(n: Node) -> bool:
	for c in n.get_children():
		if c is EnemySpawn:
			if c.enemy_alive:
				return false
	return true

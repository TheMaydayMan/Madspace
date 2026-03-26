extends StaticBody3D
class_name Door

@export var open_position: Vector3
@export var close_position: Vector3
@export var open_scale: Vector3 = Vector3.ONE
@export var close_scale: Vector3 = Vector3.ONE
@export var slide_time: float = 0.5
@export var open_audio: AudioEvent
@export var close_audio: AudioEvent

@onready var obstacle: NavigationObstacle3D = get_node("NavigationObstacle3D")
var audio_player: AudioPlayer

@export var is_open = false

@onready var old_collision_layer = collision_layer
@onready var start_position = position

func _ready() -> void:
	if is_open:
		position = start_position + open_position
		scale = open_scale
	else:
		position = start_position + close_position
		scale = close_scale
	
	audio_player = AudioPlayer.new()
	add_child(audio_player)

func open() -> void:
	if is_open: return
	is_open = true
	obstacle.avoidance_enabled = false
	audio_player.play_event(open_audio)
	var tween = create_tween()
	tween.tween_property(self, "position", start_position+open_position, slide_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", open_scale, slide_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	collision_layer = 0

func close() -> void:
	if not is_open: return
	is_open = false
	audio_player.play_event(close_audio)
	var tween = create_tween()
	tween.tween_property(self, "position", start_position+close_position, slide_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "scale", close_scale, slide_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): obstacle.avoidance_enabled = true)
	collision_layer = old_collision_layer

extends StaticBody3D
class_name Door

@export var top_mesh: MeshInstance3D
@export var top_collider: CollisionShape3D
@export var bottom_mesh: MeshInstance3D
@export var bottom_collider: CollisionShape3D
@export var slide_time: float = 0.15
@export var open_offset: float = 0.75
@export var open_audio: AudioEvent
@export var close_audio: AudioEvent

@onready var obstacle: NavigationObstacle3D = get_node("NavigationObstacle3D") if has_node("NavigationObstacle3D") else null
var audio_player: AudioPlayer

@export var is_open = false
var old_collision_layer

var top_start_pos: Vector3
var top_start_scale: Vector3
var bottom_start_pos: Vector3
var bottom_start_scale: Vector3

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0b11111111
	old_collision_layer = collision_layer
	
	top_start_pos = top_mesh.position
	top_start_scale = top_mesh.scale
	bottom_start_pos = bottom_mesh.position
	bottom_start_scale = bottom_mesh.scale

	audio_player = AudioPlayer.new()
	add_child(audio_player)

	if is_open:
		_apply_open_instant()

func _apply_open_instant() -> void:
	top_mesh.position = top_start_pos + Vector3(0, open_offset, 0)
	top_mesh.scale = Vector3(top_start_scale.x, 0.0, top_start_scale.z)
	top_collider.disabled = true
	bottom_mesh.position = bottom_start_pos + Vector3(0, -open_offset, 0)
	bottom_mesh.scale = Vector3(bottom_start_scale.x, 0.0, bottom_start_scale.z)
	bottom_collider.disabled = true
	collision_layer = 0

func open() -> void:
	if is_open: return
	is_open = true
	if obstacle: obstacle.avoidance_enabled = false
	audio_player.play_event(open_audio)
	collision_layer = 0
	top_collider.disabled = true
	bottom_collider.disabled = true

	var tween = create_tween().set_parallel(true)
	tween.tween_property(top_mesh, "position",
		top_start_pos + Vector3(0, open_offset, 0), slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(top_mesh, "scale",
		Vector3(top_start_scale.x, 0.0, top_start_scale.z), slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(bottom_mesh, "position",
		bottom_start_pos + Vector3(0, -open_offset, 0), slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(bottom_mesh, "scale",
		Vector3(bottom_start_scale.x, 0.0, bottom_start_scale.z), slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	tween.chain().tween_callback(func():
		top_mesh.visible = false
		bottom_mesh.visible = false
	)


func close() -> void:
	if not is_open: return
	is_open = false
	audio_player.play_event(close_audio)
	
	top_mesh.visible = true
	bottom_mesh.visible = true
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(top_mesh, "position",
		top_start_pos, slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(top_mesh, "scale",
		top_start_scale, slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(bottom_mesh, "position",
		bottom_start_pos, slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(bottom_mesh, "scale",
		bottom_start_scale, slide_time
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.chain().tween_callback(func():
		top_collider.disabled = false
		bottom_collider.disabled = false
		if obstacle: obstacle.avoidance_enabled = true
		collision_layer = old_collision_layer
	)

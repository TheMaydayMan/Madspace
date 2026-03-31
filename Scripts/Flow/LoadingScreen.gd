extends Control
class_name LoadingScreen

@export var acceleration_acceleration: float
@export var top_acceleration: float
@export var top_speed: float
@export var loop_height: int

@export var black_time: float
@export var fade_time: float
var scene_path: String

var speed = 0.0
var acceleration = 0.0
var start_positions = {}
var black_timer = 0.0
var loaded = false

func _ready() -> void:
	get_tree().current_scene.queue_free()
	for c in get_node("CanvasLayer/Text").get_children():
		start_positions[c] = c.position
	black_timer = black_time
	ResourceLoader.load_threaded_request(scene_path)

func _process(delta: float) -> void:
	var status = ResourceLoader.load_threaded_get_status(scene_path)
	if status == ResourceLoader.THREAD_LOAD_LOADED and not loaded:
		loaded = true
		var scene = ResourceLoader.load_threaded_get(scene_path)
		get_tree().change_scene_to_packed(scene)
	
	if not loaded: return
	
	black_timer -= delta
	
	acceleration += delta * acceleration_acceleration
	acceleration = min(top_acceleration, acceleration)
	speed += delta * acceleration
	speed = min(speed, top_speed)
	for c in get_node("CanvasLayer/Text").get_children():
		c.position.y += speed
		while c.position.y - start_positions[c].y >= loop_height:
			c.position.y -= loop_height
	
	if black_timer <= 0:
		black_timer = INF
		fade_out()

func fade_out() -> void:
	var tween = get_tree().create_tween().set_parallel(true)
	for c in get_node("CanvasLayer").get_children():
		tween.tween_property(c, "modulate", Color.TRANSPARENT, fade_time)
	tween.chain().tween_callback(queue_free)

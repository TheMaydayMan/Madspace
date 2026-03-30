extends Area3D

@export var scene_path: String

func _ready() -> void:
	G.start_time()
	body_entered.connect(_on_body_entered)

func _on_body_entered(node: Node3D) -> void:
	if node is PlayerController:
		G.stop_time()
		if get_tree().current_scene.has_node("FadePanel"):
			var t = get_tree().create_tween()
			t.tween_property(get_tree().current_scene.get_node("FadePanel"), "modulate", Color.WHITE, 2)
			await t.finished
		ResourceLoader.load_threaded_request(scene_path)

func _process(_delta: float) -> void:
	var status = ResourceLoader.load_threaded_get_status(scene_path)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var scene = ResourceLoader.load_threaded_get(scene_path)
		get_tree().change_scene_to_packed(scene)

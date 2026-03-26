@tool
extends Node3D
class_name EnemySpawn

@export var enemy_to_spawn: PackedScene
var enemy_dead = false

func spawn_enemy() -> void:
	var enemy = enemy_to_spawn.instantiate()
	enemy.global_transform = global_transform
	get_tree().current_scene.add_child(enemy)
	enemy.died.connect(func(): enemy_dead = true)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		
		DebugDraw3D.draw_sphere(global_position, 0.1, Color.from_hsv(get_parent().get_index()*0.1-0.1, 1, 1))

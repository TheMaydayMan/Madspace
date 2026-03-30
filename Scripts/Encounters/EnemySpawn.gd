@tool
extends Node3D
class_name EnemySpawn

@export var enemy_to_spawn: PackedScene
@export var spawn_properties: Dictionary = {}
@export var portal_scan_range: float = 32.0
var enemy_dead = false
var enemy

func spawn_enemy() -> void:
	enemy = enemy_to_spawn.instantiate()
	enemy.global_transform = global_transform
	get_tree().current_scene.add_child(enemy)
	enemy.portal_scan_range = portal_scan_range
	for key in spawn_properties:
		if key in enemy:
			var value = spawn_properties[key]
			if value is NodePath:
				value = get_node(value)
			enemy.set(key, value)
	enemy.died.connect(func(): enemy_dead = true)
	enemy.base_basis = global_basis
	if enemy is Mobius:
		enemy.phase_over.connect(get_parent().next_wave_triggered.emit)
		enemy.died.connect(get_parent().encounter_over_triggered.emit)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint() and get_parent().get_parent().is_visible_in_tree():
		DebugDraw3D.draw_sphere(global_position, 0.1, Color.from_hsv(get_parent().get_index()*0.1-0.1, 1, 1))

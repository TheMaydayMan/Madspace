extends Node3D
class_name Hand

@export var character: TravellerCharacterBody3D

var held_gun: Gun:
	set(new_gun):
		if held_gun: held_gun.visible = false
		new_gun.visible = true
		held_gun = new_gun

var guns = []
var gun_index = 0

func _ready() -> void:
	for c in get_children():
		if c is Gun:
			guns.append(c)
			c.visible = false
	held_gun = guns[0] if guns.size() > 0 else null

func fire_held_gun(camera: Camera3D) -> void:
	var space_state = get_world_3d().direct_space_state
	var center_of_viewport = get_viewport().get_visible_rect().size / 2.0
	
	var origin = camera.project_ray_origin(center_of_viewport)
	var end = origin + camera.project_ray_normal(center_of_viewport) * 100
	var query = PhysicsRayQueryParameters3D.create(origin, end)
	query.collision_mask = 0b10001111
	query.collide_with_areas = true
	
	var result = space_state.intersect_ray(query)
	if result:
		held_gun.fire(result.position)
	else:
		held_gun.fire(-camera.global_transform.basis.z * 100 + camera.global_position)

func switch_guns() -> void:
	gun_index += 1
	if gun_index == guns.size():
		gun_index = 0
	held_gun = guns[gun_index]

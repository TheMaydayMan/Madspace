extends Node3D
class_name Hand

@export var character: TravellerCharacterBody3D
@export var held_gun: Gun:
	set(new_gun):
		if held_gun: held_gun.visible = false
		new_gun.visible = true
		held_gun = new_gun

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
	

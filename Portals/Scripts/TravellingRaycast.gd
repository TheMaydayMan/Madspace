extends Node
class_name TravellingRaycast

static func cast(space_state, origin, end, mask) -> Dictionary:
	var result = null
	var o = origin
	var e = end
	var transformations = []
	
	while true:
		var query = PhysicsRayQueryParameters3D.create(o, e)
		query.collision_mask = mask
		query.collide_with_areas = true
		
		result = space_state.intersect_ray(query)
		if not result: break
		if result.collider is not Portal: break
		var portal: Portal = result.collider
		
		transformations.append(portal.get_exit_transformation())
		var ray_dir = portal.to_exit_direction((e - o).normalized())
		var remaining = result.position.distance_to(e)
		o = portal.to_exit_position(result.position)
		e = o + ray_dir * remaining
	
	if result:
		result.transformations = transformations
		result.detransformed_position = result.position
		transformations.reverse()
		for t in transformations:
			result.detransformed_position = t.inverse() * result.detransformed_position
	return result

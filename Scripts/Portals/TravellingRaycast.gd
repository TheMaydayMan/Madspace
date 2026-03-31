extends Node
class_name TravellingRaycast

static func cast(space_state, origin, end, mask, exclude = [], hit_from_inside = true, debug_color = null) -> Dictionary:
	var result = null
	var o = origin
	var e = end
	var transformations = []
	
	while true:
		var query = PhysicsRayQueryParameters3D.create(o, e)
		query.collision_mask = mask
		query.collide_with_areas = true
		query.exclude = exclude
		query.hit_from_inside = hit_from_inside
		
		result = space_state.intersect_ray(query)
		if not result: break
		if result.collider is not Portal: break
		var portal: Portal = result.collider
		
		if debug_color:
			DebugDraw3D.draw_line(o, result.position, debug_color)
			debug_color = Color.from_hsv(debug_color.h + 0.1, debug_color.s, debug_color.v)
		if exclude.size() > 0: exclude.pop_back()
		exclude.append(portal.linked_portal)
		
		transformations.append(portal.get_exit_transformation())
		var ray_dir = portal.to_exit_direction((e - o).normalized())
		var remaining = result.position.distance_to(e)
		o = portal.to_exit_position(result.position)
		e = o + ray_dir * remaining
	
	if debug_color:
		if result: DebugDraw3D.draw_arrow(o, result.position, debug_color, 0.5, true)
		else: DebugDraw3D.draw_arrow(o, e, debug_color, 0.5, true)
	
	if result:
		result.transformations = transformations
		result.detransformed_position = result.position
		transformations.reverse()
		for t in transformations:
			result.detransformed_position = t.inverse() * result.detransformed_position
		result.hit = true
	else:
		var detransformed_e = e
		transformations.reverse()
		for t in transformations:
			detransformed_e = t.inverse() * detransformed_e
		result = {"hit": false, "position": e, "detransformed_position": detransformed_e, "transformations": transformations}
	return result

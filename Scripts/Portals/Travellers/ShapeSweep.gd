extends Node3D
class_name ShapeSweep

signal collision
var collisions = []

var shape: Shape3D
var collision_mask: int
var exclude: Array[RID]

var _last_position

func _ready() -> void:
	shape = get_parent().shape
	collision_mask = get_parent().get_parent().collision_mask
	_last_position = global_position

func update_sweep() -> void:
	collisions.clear()
	var space = get_world_3d().direct_space_state
	var params = PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.collision_mask = collision_mask
	params.exclude = exclude.duplicate()
	params.collide_with_areas = true

	# Static overlap at start position first
	params.transform = Transform3D(global_basis, _last_position)
	params.motion = Vector3.ZERO
	for hit in space.intersect_shape(params):
		_register_hit(hit.collider)
		params.exclude.append(hit.rid)

	# Sweep from last to current, already-overlapping things excluded
	var origin = _last_position
	var target = global_position
	const max_iter = 20
	var i = 0
	while true:
		params.transform = Transform3D(global_basis, origin)
		params.motion = target - origin
		var fractions = space.cast_motion(params)
		if fractions[0] >= 1.0:
			break
		params.transform = Transform3D(global_basis, origin + params.motion * fractions[1])
		params.motion = Vector3.ZERO
		var hits = space.intersect_shape(params)
		if hits.is_empty():
			break
		for hit in hits:
			_register_hit(hit.collider)
			params.exclude.append(hit.rid)
		origin = origin + (target - origin) * fractions[1]
		
		i += 1
		if i > max_iter:
			push_warning("Degenerate shapesweep, exiting early after %d iterations to prevent crash" % max_iter)
			break

	#_debug_draw(_last_position, global_position)
	_last_position = global_position

func _register_hit(collider) -> void:
	if collider not in collisions:
		collisions.append(collider)
		collision.emit(collider)


func _debug_draw(from: Vector3, to: Vector3) -> void:
	var hit := collisions.size() > 0
	DebugDraw3D.draw_line(from, to, Color.RED if hit else Color.GREEN)
	DebugDraw3D.draw_sphere(from, 0.05, Color.WHITE)
	DebugDraw3D.draw_sphere(to,   0.05, Color.CYAN)
	for collider in collisions:
		if collider is Node3D:
			DebugDraw3D.draw_sphere(collider.global_position, 0.12, Color.YELLOW)
			DebugDraw3D.draw_line(to, collider.global_position, Color.YELLOW)

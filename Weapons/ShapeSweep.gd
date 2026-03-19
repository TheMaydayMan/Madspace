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

	_last_position = global_position

func _register_hit(collider) -> void:
	if collider not in collisions:
		collisions.append(collider)
		collision.emit(collider)

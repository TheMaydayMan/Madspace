extends Node3D
class_name ShapeSweep

signal collision
var collisions = []

@export var shape: Shape3D
@export_flags_3d_physics var collision_mask: int
@export var exclude: Array[RID]

var last_position
var initialized = false

func _physics_process(_delta: float) -> void:
	if !initialized:
		last_position = global_position
		initialized = true
	
	var space = get_world_3d().direct_space_state
	var params = PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis.IDENTITY, last_position)
	params.motion = global_position - last_position
	params.collision_mask = collision_mask
	params.exclude = exclude
	
	var fractions = space.cast_motion(params) # [Farthest position with no overlap, closest position with overlap]
	if fractions[0] < 1.0:
		params.transform = Transform3D(Basis.IDENTITY, last_position + params.motion * fractions[1]) # Go to 
		params.motion = Vector3.ZERO
		global_transform = params.transform
		for hit in space.intersect_shape(params):
			collisions.append(hit.collider)
			collision.emit(hit.collider)

	last_position = global_position

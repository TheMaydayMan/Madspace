extends RigidBody3D
class_name TravellerRigidBody3D

var gravity_vector = Vector3.DOWN
var gravity_magnitude: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	gravity_scale = 0.0

func _physics_process(_delta: float) -> void:
	apply_central_force(gravity_vector * gravity_magnitude * mass)

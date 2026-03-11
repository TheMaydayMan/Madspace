extends Area3D
class_name TravellerArea3D

var gravity_vector = Vector3.ZERO
var gravity_magnitude: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var velocity = Vector3.ZERO

func _physics_process(delta: float) -> void:
	velocity += gravity_vector * gravity_magnitude * delta
	position += velocity * delta

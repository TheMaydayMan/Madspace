extends Area3D
class_name TravellerArea3D

@export var gravity_scale: float = 1.0 ## How many times faster this area falls than a default rigidbody.

@export var gravity_vector = Vector3.ZERO
var gravity_magnitude: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var velocity = Vector3.ZERO

var duties: TravellerDuties

func _ready() -> void:
	monitoring = false
	
	duties = TravellerDuties.new()
	add_child(duties)

func _physics_process(delta: float) -> void:
	velocity += gravity_vector * gravity_magnitude * gravity_scale * delta
	position += velocity * delta
	
	duties.portal_duties()

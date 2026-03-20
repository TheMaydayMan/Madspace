extends RigidBody3D
class_name TravellerRigidBody3D

@export var travelling_enabled: bool = true

@export var gravity_vector = Vector3.DOWN
var gravity_magnitude: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var duties: TravellerDuties

func _ready() -> void:
	duties = TravellerDuties.new()
	add_child(duties)

func _physics_process(_delta: float) -> void:
	apply_central_force(gravity_vector * gravity_magnitude * mass - Vector3.DOWN * gravity_magnitude * gravity_scale * mass)
	
	duties.send_portal_events = travelling_enabled
	duties.portal_duties()

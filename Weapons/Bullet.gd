extends TravellerArea3D
class_name Bullet

@export var collider: CollisionShape3D

var damage: float
var knockback: float

var knockback_direction: Vector3
var attacker: TravellerCharacterBody3D

func _ready() -> void:
	get_tree().create_timer(1).timeout.connect(queue_free)

func bullet_hit(node: Node) -> void:
	if node is TravellerCharacterBody3D:
		node.damage(damage, (knockback_direction.normalized() if knockback_direction else velocity.normalized()) * knockback)
	queue_free()

var last_position
var initialized = false

func _physics_process(delta: float) -> void:
	if !initialized:
		last_position = global_position
		initialized = true
		return
	
	super(delta)
	
	var space = get_world_3d().direct_space_state
	var params = PhysicsShapeQueryParameters3D.new()
	params.shape = collider.shape
	params.transform = Transform3D(Basis.IDENTITY, last_position)
	params.motion = global_position - last_position
	params.collision_mask = collision_mask
	params.exclude = [self, attacker]
	
	var fractions = space.cast_motion(params) # [Farthest position with no overlap, closest position with overlap]
	if fractions[0] < 1.0:
		params.transform = Transform3D(Basis.IDENTITY, last_position + params.motion * fractions[1]) # Go to 
		params.motion = Vector3.ZERO
		global_transform = params.transform
		for hit in space.intersect_shape(params):
			bullet_hit(hit.collider)

	last_position = global_position

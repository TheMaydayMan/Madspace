extends TravellerArea3D
class_name DamageArea

@export var attacker: TravellerCharacterBody3D
@export var collider: CollisionShape3D
@export var damage: float
@export var knockback: float
@export var knockback_direction: Vector3
@export var lifetime: float = 0.0

var shape_sweep: ShapeSweep

func _ready() -> void:
	monitoring = false
	
	if not is_equal_approx(lifetime, 0.0):
		get_tree().create_timer(lifetime).timeout.connect(queue_free)
	
	shape_sweep = ShapeSweep.new()
	shape_sweep.shape = collider.shape
	shape_sweep.collision_mask = collision_mask
	shape_sweep.exclude = [self]
	if attacker: shape_sweep.exclude.append(attacker.get_rid())
	shape_sweep.collision.connect(sweep_hit)
	add_child(shape_sweep)

func _physics_process(delta: float) -> void:
	shape_sweep.update_sweep()
	super(delta)

func sweep_hit(node: Node) -> void:
	if node is TravellerCharacterBody3D:
		node.damage(damage, (knockback_direction.normalized() if knockback_direction else velocity.normalized()) * knockback)
	queue_free()

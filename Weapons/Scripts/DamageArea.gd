extends TravellerArea3D
class_name DamageArea

@export var attacker: TravellerCharacterBody3D
@export var damage: float
@export var knockback: float
@export var knockback_direction: Vector3
@export var lifetime: float = 0.0

func _ready() -> void:
	super()
	
	if not is_equal_approx(lifetime, 0.0):
		get_tree().create_timer(lifetime).timeout.connect(queue_free)
	
	duties._shape_sweep.collision.connect(sweep_hit)

func sweep_hit(node: Node) -> void:
	if node is Portal or node == attacker: return
	if node is TravellerCharacterBody3D:
		if knockback_direction:
			duties.transformations.reverse()
			for t in duties.transformations:
				knockback_direction = t.inverse() * knockback_direction
		node.damage(damage, (knockback_direction.normalized() if knockback_direction else velocity.normalized()) * knockback)
	queue_free()

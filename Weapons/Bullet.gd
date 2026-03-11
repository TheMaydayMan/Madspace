extends TravellerArea3D
class_name Bullet

@export var damage: float
@export var knockback: float

func _ready() -> void:
	body_entered.connect(bullet_hit)

func bullet_hit(node: Node) -> void:
	if node is TravellerCharacterBody3D:
		node.damage(damage, velocity.normalized() * knockback)
	queue_free()

extends TravellerArea3D
class_name DamageArea
## Deals damage to any entity who talks inside it except the attacker. Can only hurt each target once, which is reset when disabled.

var attacker: TravellerCharacterBody3D
@export var damage: float
@export var knockback: float
@export var knockback_direction: Vector3
@export var lifetime: float = 0.0
@export var persistent: bool = false
@export var enabled: bool = true
@export var do_cooldown: bool = false
@export var cooldown: float = 0.0
@export var audio: AudioEvent

var _cooldown_timer: float = 0.0

var audio_player

func _ready() -> void:
	super()
	
	if not is_equal_approx(lifetime, 0.0):
		get_tree().create_timer(lifetime).timeout.connect(queue_free)
	
	duties._shape_sweep.collision.connect(sweep_hit)
	
	audio_player = AudioPlayer.new()
	add_child(audio_player)
	audio_player.play_event(audio, lifetime)

var already_hit = []

func _physics_process(delta: float) -> void:
	if not enabled: already_hit = []
	if do_cooldown:
		_cooldown_timer -= delta
		if _cooldown_timer <= 0.0:
			enabled = true
	super(delta)

func sweep_hit(node: Node) -> void:
	if not enabled: return
	if node is Portal or node == attacker: return
	
	if node in already_hit: return
	already_hit.append(node)
	
	if node is TravellerCharacterBody3D:
		var kb_dir
		if knockback_direction != null:
			if knockback_direction == Vector3.ZERO:
				kb_dir = global_position.direction_to(node.global_position)
				print("z")
			else:
				kb_dir = (global_basis * knockback_direction).normalized()
		else:
			kb_dir = velocity.normalized()
		node.damage(damage, kb_dir * knockback)
	
	if has_node("Spawnpoint") and node is PlayerController:
		node.global_transform = get_node("Spawnpoint").global_transform
		node.velocity = Vector3.ZERO
		node._tracked_knockback = Vector3.ZERO
		node._tracked_boost = Vector3.ZERO
	
	if node is PlayerController:
		print(name, get_parent().name, get_parent().get_parent().name)
	
	if not persistent:
		audio_player.stop_event(audio)
		audio_player.reparent(get_tree().current_scene)
		queue_free()
	if do_cooldown:
		_cooldown_timer = cooldown
		enabled = false

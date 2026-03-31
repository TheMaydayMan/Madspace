extends Enemy
class_name Mobius

signal phase_over

@export var fly_speed: float = 5.0
@export var charge_speed: float = 15.0
@export var charge_control: float = 100.0
@export var target_distance: float = 10.0
@export var arena_center: Node3D
@export var target_distance_above_center: float = 6.0
@export var stage_health_size: float = 250.0
@export var health_bar: ProgressBar

enum {ATTACK, CHARGE}
var on_arena_top = true
@onready var next_phase_health = max_health - stage_health_size
var charge_direction = Vector3.ZERO
var state = ATTACK
var just_found_player = true

func _ready() -> void:
	health_bar.max_value = max_health
	health_bar.value = health
	health_bar.get_parent().visible = true
	super()

func _process(delta: float) -> void:
	get_node("MeshInstance3D").rotation.y += delta * 2
	super(delta)

func _physics_process(delta: float) -> void:
	health_bar.value = health
	
	if not G.player: return
	if dead or not active:
		look_at_target(G.player.global_position)
		super(delta)
		return
	if just_found_player:
		add_collision_exception_with(G.player)
		just_found_player = false
	
	if state == ATTACK:
		move_speed = fly_speed
		control_multiplier = 1.0
		
		var los_cast = get_line_of_sight_portal_cast()
		if not los_cast.hit:
			world_move_input = Vector3.ZERO
			return
		
		var target_location = los_cast.detransformed_position + (los_cast.detransformed_position.direction_to(global_position) * target_distance)
		if on_arena_top and target_location.y < arena_center.global_position.y + target_distance_above_center:
			target_location.y = arena_center.global_position.y + target_distance_above_center
		if (not on_arena_top) and target_location.y > arena_center.global_position.y - target_distance_above_center:
			target_location.y = arena_center.global_position.y - target_distance_above_center
		world_move_input = global_position.direction_to(target_location)
		
		look_at_target(los_cast.detransformed_position)
		hand.ranged_attack(los_cast.detransformed_position, func(): return get_line_of_sight_portal_cast().detransformed_position)
		
		if health <= next_phase_health and health > 0:
			phase_over.emit()
			state = CHARGE
			charge_direction = global_position.direction_to(los_cast.detransformed_position)
			if charge_direction.y > 0 == on_arena_top:
				charge_direction.y = -1 if on_arena_top else 1
	elif state == CHARGE:
		move_speed = charge_speed
		control_multiplier = charge_control
		
		look_at_target(global_position + charge_direction)
		world_move_input = charge_direction
		
		if (on_arena_top and global_position.y < arena_center.global_position.y - target_distance_above_center) or ((not on_arena_top) and global_position.y > arena_center.global_position.y + target_distance_above_center):
			on_arena_top = not on_arena_top
			state = ATTACK
			next_phase_health -= stage_health_size
	
	super(delta)

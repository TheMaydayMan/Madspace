extends TravellerCharacterBody3D

@export var hand: Hand ## The enemy's hand node.

@onready var nav_agent: NavigationAgent3D = get_node("NavigationAgent3D")

var start_attacking = false

func _ready() -> void:
	super()
	get_tree().create_timer(randf_range(0.0, 3.0)).timeout.connect(func(): start_attacking = true)

func _physics_process(delta: float) -> void:
	if not G.player:
		super(delta)
		return
	
	nav_agent.set_target_position(G.player.global_position)
	nav_agent.get_next_path_position()
	
	var intended_velocity = Vector3.ZERO
	if not nav_agent.is_target_reached():
		var dir = global_position.direction_to(get_nav_target())
		intended_velocity = dir
	nav_agent.set_velocity(intended_velocity)
	
	if nav_agent.is_target_reached():
		look_at_target(G.player.global_position)
	else:
		look_at_target(get_nav_target())
	
	
	if start_attacking and hand.held_weapon:
		if hand.held_weapon.muzzle:
			hand.ranged_attack(G.player.head.global_position)
		elif hand.held_weapon.melee_enabled:
			hand.melee_attack()
	
	super(delta)

# The next path position, which if targeting the end of a link will be the start of that link.
func get_nav_target() -> Vector3:
	var result = nav_agent.get_current_navigation_result()
	var i = nav_agent.get_current_navigation_path_index()
	
	if len(result.path) == 0: return global_position
	if i != 0 and result.path_types[i-1] == 1:
		return result.path[i-1]
	return result.path[i]

func _on_navigation_agent_velocity_computed(safe_velocity: Vector3) -> void:
	world_move_input = safe_velocity

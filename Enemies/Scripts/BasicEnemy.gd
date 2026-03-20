extends TravellerCharacterBody3D

@export var hand: Hand ## The enemy's hand node.

@onready var nav_agent: NavigationAgent3D = get_node("NavigationAgent3D")

func _ready() -> void:
	super()

func _physics_process(delta: float) -> void:
	if not G.player:
		super(delta)
		return
	
	nav_agent.set_target_position(G.player.global_position)
	
	nav_agent.get_next_path_position()
	if nav_agent.is_target_reached():
		world_move_input = Vector3.ZERO
	else:
		var dir = global_position.direction_to(get_nav_target())
		world_move_input = dir
	
	look_at_target(G.player.global_position)
	
	if hand.held_weapon:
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

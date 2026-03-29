extends Enemy

@export var speed: float = 10.0

enum {CHASE, ATTACK}
var state = CHASE

func _physics_process(delta: float) -> void:
	if not G.player: return
	if not active: return
	
	move_speed = speed
	
	nav_agent.set_target_position(G.player.global_position)
	nav_agent.get_next_path_position()
	
	if state == CHASE:
		var intended_velocity = Vector3.ZERO
		var dir = global_position.direction_to(get_nav_target())
		intended_velocity = dir
		nav_agent.set_velocity(intended_velocity * speed)
		#world_move_input = intended_velocity # They don't move without this function
		
		look_at_target(get_nav_target())
		
		if nav_agent.is_target_reached():
			state = ATTACK
	elif state == ATTACK:
		look_at_target(G.player.global_position)
		hand.melee_attack()
		
		if not nav_agent.is_target_reached():
			state = CHASE
	
	super(delta)

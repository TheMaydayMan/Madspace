extends Enemy

@export var fly_speed: float = 5.0
@export var target_distance: float = 5.0

func _physics_process(delta: float) -> void:
	if not G.player: return
	if not active: return
	
	var los_cast = get_line_of_sight_portal_cast()
	if not los_cast.hit:
		world_move_input = Vector3.ZERO
		return
	
	var target_location = los_cast.detransformed_position + (los_cast.detransformed_position.direction_to(global_position) * target_distance)
	world_move_input = global_position.direction_to(target_location)
	
	look_at_target(get_line_of_sight_portal_cast().detransformed_position)
	hand.ranged_attack(get_line_of_sight_portal_cast().detransformed_position, func(): return get_line_of_sight_portal_cast().detransformed_position)
	
	super(delta)

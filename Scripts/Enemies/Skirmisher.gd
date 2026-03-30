extends Enemy

@export var speed: float = 5.0

@export var retreat_distance: float = 10.0
@export var retreat_time: float = 2.5
@export var retreat_variance: float = 0.5

enum {RETREAT, ATTACK}
var state = RETREAT

var retreat_timer

var pathfinding_timer: float = 0.0
const path_delay = 0.1

func _ready() -> void:
	super()
	retreat_timer = randf_range(retreat_time - retreat_variance, retreat_time + retreat_variance)

func _physics_process(delta: float) -> void:
	if not G.player: return
	if dead or not active: return
	if NavigationServer3D.map_get_iteration_id(get_world_3d().get_navigation_map()) == 0: return
	
	if state == RETREAT:
		move_speed = 5.0
		retreat_timer -= delta
		
		# Where do we want to be?
		var pos_away = _find_retreat_target()
		var target_pos = NavigationServer3D.map_get_closest_point(get_world_3d().get_navigation_map(), pos_away.position)
		
		# Go there
		pathfinding_timer -= delta
		if pathfinding_timer <= 0:
			pathfinding_timer = path_delay
			nav_agent.set_target_position(target_pos)
			nav_agent.get_next_path_position()
		nav_agent.set_velocity(global_position.direction_to(get_nav_target()))
		look_at_target(get_nav_target())
		
		# Should we stop retreating?
		var far_enough = global_position.distance_to(G.player.global_position) >= retreat_distance
		var timer_expired = retreat_timer <= 0.0
		var backed_into_wall = pos_away.detransformed_position.distance_to(global_position) < 1
		var cornered = not nav_agent.is_target_reachable()
		if far_enough or timer_expired or backed_into_wall or cornered:
			state = ATTACK
	elif state == ATTACK:
		# Make sure we're not moving
		var intended_velocity = Vector3.ZERO
		nav_agent.set_velocity(intended_velocity)
		
		# Find the player
		var closest_cast = get_line_of_sight_portal_cast()
		look_at_target(closest_cast.detransformed_position)
		
		# If we have line of sight, attempt an attack
		if closest_cast.hit:
			hand.ranged_attack(closest_cast.detransformed_position, func():
				retreat_timer = randf_range(retreat_time-retreat_variance, retreat_time+retreat_variance)
				state = RETREAT
				var cc = get_line_of_sight_portal_cast()
				return cc.detransformed_position
			)
	
	super(delta)


func _find_retreat_target() -> Dictionary:
	var direction_away = G.player.global_position.direction_to(global_position)
	var ideal = G.player.global_position + direction_away * retreat_distance + Vector3(0, 0.1, 0)
	return TravellingRaycast.cast(get_world_3d().direct_space_state, global_position + Vector3(0, 0.1, 0), ideal, 0b10000111, [self])

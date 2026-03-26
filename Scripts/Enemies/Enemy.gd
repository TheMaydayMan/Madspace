extends TravellerCharacterBody3D
class_name Enemy

@export var hand: Hand ## The enemy's hand node.

@onready var nav_agent: NavigationAgent3D = get_node("NavigationAgent3D")

func _ready() -> void:
	if nav_agent: nav_agent.velocity_computed.connect(_on_navigation_agent_velocity_computed)
	super()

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

func get_portals_in_radius(of: Vector3, radius: float) -> Array[Portal]:
	var result: Array[Portal] = []
	for portal in get_tree().get_nodes_in_group("portals"):
		if portal.global_position.distance_to(of) <= radius:
			result.append(portal)
	return result

func get_line_of_sight_portal_cast() -> Dictionary:
	var space_state = get_world_3d().direct_space_state
	var origin = head.global_position
	var player_head_pos = G.player.head.global_position
	
	var portals = get_portals_in_radius(global_position, 32)
	var closest_cast: Dictionary = {"hit": false}
	portals.append(null)
	for portal in portals:
		var target_location = player_head_pos
		if portal: target_location = portal.linked_portal.to_exit_position(target_location)
		var direction_through_portal = head.global_position.direction_to(target_location)
		var end = origin + direction_through_portal * 1000
		
		var portal_cast_result = TravellingRaycast.cast(space_state, origin, end, 0b11010111, [self])
		if portal_cast_result.hit and portal_cast_result.collider is PlayerController:
			if not closest_cast.hit or closest_cast.position.distance_to(origin) > portal_cast_result.position.distance_to(origin):
				closest_cast = portal_cast_result
		elif not closest_cast.hit and portal == null:
			closest_cast = portal_cast_result
	
	return closest_cast

func _physics_process(delta: float) -> void:
	if nav_agent: nav_agent.max_speed = move_speed
	super(delta)

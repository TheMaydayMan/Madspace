extends TravellerCharacterBody3D
class_name Enemy

@export var hand: Hand ## The enemy's hand node.

@onready var nav_agent: NavigationAgent3D = get_node("NavigationAgent3D")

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

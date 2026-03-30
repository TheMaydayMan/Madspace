extends TravellerCharacterBody3D
class_name Enemy

@export var hand: Hand ## The enemy's hand node.
@export var height: float = 2.0
@export var start_height: float = 0.0
@export var spawn_sound: AudioEvent

var nav_agent: NavigationAgent3D

var portal_scan_range: float

const SPAWN_TIME = 0.3
var spawn_timer = SPAWN_TIME
var active = false

const DEATH_TIME = 0.3
var death_timer = DEATH_TIME
var dead = false

const DMG_FLASH_TIME = 0.1
const DMG_FLASH_INTENSITY = 0.7
var dmg_flash_timer = 0.0

var mesh_children = []

var all_portals = []

func _ready() -> void:
	super()
	if has_node("NavigationAgent3D"):
		nav_agent = get_node("NavigationAgent3D")
		nav_agent.velocity_computed.connect(_on_navigation_agent_velocity_computed)
	set_spawn_animation()
	audio_player.play_event(spawn_sound)
	
	for c in find_children("*"):
		if c is MeshInstance3D:
			c.set_instance_shader_parameter("slice_active", true)
			c.set_instance_shader_parameter("slice_point", to_global(Vector3(0, start_height, 0)))
			c.set_instance_shader_parameter("slice_normal", -global_transform.basis.y)
			c.set_instance_shader_parameter("albedo_override", Color(0, 1, 1))
			c.set_instance_shader_parameter("hole_color", Color(0, 1, 1))
			mesh_children.append(c)


func _process(delta: float) -> void:
	all_portals = get_tree().get_nodes_in_group("portals")
	
	if not active:
		duties.slicing_being_overidden = true
		set_spawn_animation()
		
		spawn_timer -= delta
		if spawn_timer <= 0:
			for c in mesh_children:
				c.set_instance_shader_parameter("albedo_override", Color(1, 1, 1, 1))
				c.set_instance_shader_parameter("hole_color", Color(1, 1, 1, 0))
			
			duties.slicing_being_overidden = false
			active = true
	
	if dead:
		duties.slicing_being_overidden = true
		set_death_animation()
		
		death_timer -= delta
		if death_timer <= 0:
			duties.slicing_being_overidden = false
			queue_free()
	
	if dmg_flash_timer >= 0:
		dmg_flash_timer -= delta 
		var n = clamp(remap(dmg_flash_timer, 0, DMG_FLASH_TIME/DMG_FLASH_INTENSITY, 1, 0), 0, 1)
		for c in mesh_children:
			if (dead and remap(death_timer, 0, SPAWN_TIME, 0, 1) > n) or not dead:
				c.set_instance_shader_parameter("albedo_override", Color(1, n, n))

func set_spawn_animation() -> void:
	for c in mesh_children:
		c.set_instance_shader_parameter("slice_active", true)
		c.set_instance_shader_parameter("slice_point", to_global(Vector3(0, remap(spawn_timer, 0, SPAWN_TIME, height, start_height), 0)))
		c.set_instance_shader_parameter("slice_normal", -global_transform.basis.y)
		var n = remap(spawn_timer, 0, SPAWN_TIME, 1, 0)
		c.set_instance_shader_parameter("albedo_override", Color(n, 1, 1))
		c.set_instance_shader_parameter("hole_color", Color(n, 1, 1))

func set_death_animation() -> void:
	for c in mesh_children:
		c.set_instance_shader_parameter("slice_active", true)
		c.set_instance_shader_parameter("slice_point", to_global(Vector3(0, remap(death_timer, 0, SPAWN_TIME, height, start_height), 0)))
		c.set_instance_shader_parameter("slice_normal", global_transform.basis.y)
		var n = remap(death_timer, 0, SPAWN_TIME, 1, 0)
		c.set_instance_shader_parameter("albedo_override", Color(1, 1-n, 1-n))
		c.set_instance_shader_parameter("hole_color", Color(1, 1-n, 1-n))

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
	
	var portals = get_portals_in_radius(global_position, portal_scan_range)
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

func damage(amount: float, kb: Vector3) -> void:
	dmg_flash_timer = DMG_FLASH_TIME
	super(amount, kb)

func die() -> void:
	dead = true
	died.emit()
	play_death_sound()

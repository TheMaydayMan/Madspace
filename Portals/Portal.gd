extends Area3D
class_name Portal

var subviewport: SubViewport
var subcamera: Camera3D
var screen: MeshInstance3D

@export var linked_portal: Portal ## The portal linked to this one. Must be set on both portals both ways.

var player_camera
var collider: CollisionShape3D

var is_portal_visible = false
var red_texture

func _ready() -> void:
	# Assertions
	player_camera = get_viewport().get_camera_3d()
	
	assert(player_camera != null, "Portal %s could not find a player_camera" % name)
	assert(linked_portal != null, "Portal %s needs a linked_portal" % name)
	
	collider = get_children().filter(func(c): return c is CollisionShape3D).front()
	assert(collider != null, "Portal %s needs a CollisionShape3D child" % name)
	
	# Create the subvieport and subcamera
	subviewport = SubViewport.new()
	subviewport.size = get_viewport().size
	subviewport.use_hdr_2d = false
	subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	
	subcamera = Camera3D.new()
	subcamera.fov = get_viewport().get_camera_3d().fov
	add_child(subviewport)
	subviewport.add_child(subcamera)
	
	# Fix double tonemapping
	var env = get_world_3d().environment.duplicate()
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	subcamera.environment = env
	
	# Create the mesh
	screen = MeshInstance3D.new()
	var mesh = PortalBoxMesh.new()
	mesh.size.x = collider.shape.size.x - 0.0001
	mesh.size.y = collider.shape.size.y - 0.0001
	mesh.size.z = 1
	screen.mesh = mesh
	screen.cast_shadow = MeshInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://Portals/Portal.gdshader")
	mat.set_shader_parameter("albedo_texture", subviewport.get_texture())
	screen.material_override = mat
	
	# Make portals invisible to portal cameras
	screen.layers = 1<<16
	subcamera.cull_mask &= ~(1<<16)
	
	# Create the red debug texture
	var img = Image.create(1, 1, false, Image.FORMAT_RGB8)
	img.fill(Color.RED)
	red_texture = ImageTexture.create_from_image(img)
	
	# Connect area functions
	body_entered.connect(add_traveller)
	body_exited.connect(remove_traveller)

func _process(_delta: float) -> void:
	if is_mesh_visible_to_camera(player_camera, screen):
		is_portal_visible = true
		subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		screen.material_override.set_shader_parameter("albedo_texture", subviewport.get_texture())
		
		subviewport.size = get_viewport().size
		subcamera.global_transform = to_exit_transform(player_camera.global_transform)
		subcamera.fov = player_camera.fov
		
		protect_screen_from_clipping()
		subcamera.near = calculate_near_plane()
	else:
		is_portal_visible = false
		subviewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		screen.material_override.set_shader_parameter("albedo_texture", red_texture)
	
	for traveller in traveller_meshes.keys():
		for mesh in traveller_meshes[traveller]:
			update_slicing(mesh)

func protect_screen_from_clipping() -> float:
	var half_height = player_camera.near * tan(deg_to_rad(player_camera.fov * 0.5))
	var half_width = half_height * get_viewport().size.aspect()
	var near_diagonal = Vector3(half_width, half_height, player_camera.near).length()
	
	var in_front = sign(global_transform.basis.z.dot(player_camera.global_position - global_position))
	var thickness = near_diagonal if get_traveller_root(player_camera) != null else 0.001
	screen.scale.z = thickness * in_front
	return near_diagonal

func calculate_near_plane() -> float:
	var cam_forward = -subcamera.global_transform.basis.z
	var half_x = linked_portal.collider.shape.size.x / 2.0
	var half_y = linked_portal.collider.shape.size.y / 2.0
	
	var corners = [
		linked_portal.to_global(Vector3(-half_x,  half_y, 0)),
		linked_portal.to_global(Vector3( half_x,  half_y, 0)),
		linked_portal.to_global(Vector3( half_x, -half_y, 0)),
		linked_portal.to_global(Vector3(-half_x, -half_y, 0)),
	]
	
	var min_dist = INF
	for corner in corners:
		var d = (corner - subcamera.global_position).dot(cam_forward)
		min_dist = minf(min_dist, d)
	
	return maxf(0.01, min_dist)

func update_slicing(mesh: MeshInstance3D, inverted: int = 1, linked: bool = false) -> void:
	var p = linked_portal if linked else self
	var offset_from_portal = mesh.global_position - p.global_position
	var portal_side = sign(offset_from_portal.dot(p.global_transform.basis.z))
	mesh.set_instance_shader_parameter("slice_active", true)
	mesh.set_instance_shader_parameter("slice_point", p.global_transform.origin)
	mesh.set_instance_shader_parameter("slice_normal", p.global_transform.basis.z * portal_side * inverted)
	
	if mesh in mirror_meshes and not linked:
		mirror_meshes[mesh].global_transform = to_exit_transform(mesh.global_transform)
		update_slicing(mirror_meshes[mesh], -1, true)

func is_mesh_visible_to_camera(camera: Camera3D, mesh: MeshInstance3D) -> bool:
	var aabb = mesh.get_aabb()
	var corners: Array[Vector3] = []
	for x in [aabb.position.x, aabb.end.x]:
		for y in [aabb.position.y, aabb.end.y]:
			for z in [aabb.position.z, aabb.end.z]:
				corners.append(mesh.global_transform * Vector3(x, y, z))
	
	for plane in camera.get_frustum():
		var all_outside = true
		for corner in corners:
			if not plane.is_point_over(corner):
				all_outside = false
				break
		if all_outside:
			return false
	
	return true


var traveller_offsets = {}
var traveller_meshes = {}
var mirror_meshes = {}

func add_traveller(traveller: Node3D):
	if traveller not in traveller_offsets:
		traveller_offsets[traveller] = traveller.global_position - global_position
		
		if traveller not in traveller_meshes.keys():
			traveller_meshes[traveller] = []
		for c in traveller.get_children():
			if c is MeshInstance3D and c not in traveller_meshes[traveller]:
				traveller_meshes[traveller].append(c)
				mirror_meshes[c] = c.duplicate()
				add_child(mirror_meshes[c])
		
		for mesh in traveller_meshes[traveller]:
			update_slicing(mesh)

func remove_traveller(traveller: Node3D):
	if traveller in traveller_offsets:
		traveller_offsets.erase(traveller)
		
		if traveller in traveller_meshes:
			for mesh in traveller_meshes[traveller]:
				if is_instance_valid(mesh):
					mesh.set_instance_shader_parameter("slice_active", false)
				
				if mesh in mirror_meshes and is_instance_valid(mirror_meshes[mesh]):
					mirror_meshes[mesh].queue_free()
				mirror_meshes.erase(mesh)
			
			traveller_meshes.erase(traveller)


func _physics_process(_delta: float) -> void:
	var to_teleport = []
	
	for traveller in traveller_offsets:
		var offset_from_portal = traveller.global_position - global_position
		var portal_side = sign(offset_from_portal.dot(global_transform.basis.z))
		var last_portal_side = sign(traveller_offsets[traveller].dot(global_transform.basis.z))
		
		traveller_offsets[traveller] = offset_from_portal
		
		if portal_side != last_portal_side:
			to_teleport.append(traveller)
	
	for traveller in to_teleport:
		var m = to_exit_transform(traveller.global_transform)
		traveller.global_position = m.origin
		traveller.rotation = m.basis.get_euler()
		
		if traveller is CharacterBody3D:
			traveller.velocity = to_exit_direction(traveller.velocity)
		elif traveller is RigidBody3D:
			traveller.linear_velocity = to_exit_direction(traveller.linear_velocity)
			traveller.angular_velocity = to_exit_direction(traveller.angular_velocity)
			if traveller is TravellerRigidBody3D:
				traveller.gravity_vector = to_exit_direction(traveller.gravity_vector)
		
		# Transfer to linked portal's watchlist so it doesn't immediately teleport back
		remove_traveller(traveller)
		linked_portal.add_traveller(traveller)


func to_exit_transform(t: Transform3D) -> Transform3D:
	return linked_portal.global_transform * global_transform.inverse() * t

func to_exit_direction(v: Vector3) -> Vector3:
	return (linked_portal.global_transform * global_transform.inverse()).basis * v

func get_traveller_root(node: Node) -> Node:
	var n = node
	while n != null:
		if n in traveller_offsets:
			return n
		n = n.get_parent()
	return null

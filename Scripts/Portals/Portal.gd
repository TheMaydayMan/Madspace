extends Area3D
class_name Portal

var subviewport: SubViewport
var subcamera: Camera3D
var screen: MeshInstance3D

@export var linked_portal: Portal ## The portal linked to this one. Must be set on both portals both ways.
@export var navigation_region: NavigationRegion3D

var player_camera: Camera3D
var collider: CollisionShape3D
var player: PlayerController

var is_portal_visible = false
var red_texture

func _ready() -> void:
	add_to_group("portals")
	
	# Assertions
	player_camera = get_viewport().get_camera_3d()
	
	assert(player_camera != null, "Portal %s could not find a player_camera" % name)
	assert(linked_portal != null, "Portal %s needs a linked_portal" % name)
	#if navigation_region == null: push_warning("Portal %s needs a reference to the navigation region to work for pathfinding" % name)
	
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
	var env = G.portal_tonemap_env if G.portal_tonemap_env else get_world_3d().environment.duplicate()
	if not G.portal_tonemap_env: G.portal_tonemap_env = env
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
	mat.shader = preload("res://Portals/Shaders/Portal.gdshader")
	mat.set_shader_parameter("albedo_texture", subviewport.get_texture())
	screen.material_override = mat
	
	# Make portals invisible to portal cameras
	screen.layers = 1<<16
	subcamera.cull_mask &= ~(1<<16)
	
	# Create the red debug texture
	var img = Image.create(1, 1, false, Image.FORMAT_RGB8)
	img.fill(Color.RED)
	red_texture = ImageTexture.create_from_image(img)
	
	# Edit the navigation region
	if navigation_region:
		cut_navmesh_at_portal(navigation_region, Plane(global_transform.basis.z, global_position))
		make_link.call_deferred(-1, 0.5)
		make_link.call_deferred(-0.5, 0.5)
		make_link.call_deferred(0, 0.5)
		make_link.call_deferred(0.5, 0.5)
		make_link.call_deferred(1, 0.5)
	
	# Get the player
	player = get_player_from_camera()
	
	# Always run lasti'm
	process_physics_priority = 100
	
	subviewport.use_hdr_2d = false
	subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	subviewport.disable_3d = false

	# Turn off all lighting/shadow processing
	subviewport.positional_shadow_atlas_size = 0

const SEAM_GAP = 0.1
const PLANE_EPSILON = 0.0001

func cut_navmesh_at_portal(region: NavigationRegion3D, portal_plane: Plane) -> void:
	var local_plane = region.global_transform.inverse() * portal_plane
	var portal_origin = region.to_local(global_position)
	var portal_right  = region.global_transform.inverse().basis * global_transform.basis.x
	var portal_up     = region.global_transform.inverse().basis * global_transform.basis.y
	var half_w = collider.shape.size.x / 2.0
	var half_h = collider.shape.size.y / 2.0

	var mesh = region.navigation_mesh.duplicate()
	var verts: PackedVector3Array = mesh.get_vertices()
	var new_verts: PackedVector3Array = verts.duplicate()
	var polys: Array = []
	var nudge = local_plane.normal * (SEAM_GAP * 0.5)  # computed once

	for i in mesh.get_polygon_count():
		var poly: PackedInt32Array = mesh.get_polygon(i)

		if not _poly_crosses_portal(poly, new_verts, local_plane, portal_origin, portal_right, portal_up, half_w, half_h):
			polys.append(poly)
			continue

		var side_pos: Array[int] = []
		var side_neg: Array[int] = []

		for j in poly.size():
			var ci = poly[j]
			var ni = poly[(j + 1) % poly.size()]
			var cp = new_verts[ci]
			var np = new_verts[ni]
			var dc = local_plane.distance_to(cp)
			var dn = local_plane.distance_to(np)

			# On-plane vertices go to positive side only — never shared across the seam
			if dc >= 0.0:
				side_pos.append(ci)
			else:
				side_neg.append(ci)

			if (dc > PLANE_EPSILON and dn < -PLANE_EPSILON) or (dc < -PLANE_EPSILON and dn > PLANE_EPSILON):
				var t = dc / (dc - dn)
				var hit = cp + t * (np - cp)

				var pos_i = new_verts.size()
				new_verts.append(hit + nudge)
				side_pos.append(pos_i)

				var neg_i = new_verts.size()
				new_verts.append(hit - nudge)
				side_neg.append(neg_i)

		if side_pos.size() >= 3:
			var p = PackedInt32Array()
			p.append_array(side_pos)
			polys.append(p)
		if side_neg.size() >= 3:
			var p = PackedInt32Array()
			p.append_array(side_neg)
			polys.append(p)

	var new_mesh = NavigationMesh.new()
	new_mesh.set_vertices(new_verts)
	for poly in polys:
		new_mesh.add_polygon(poly)
	region.navigation_mesh = new_mesh

func _poly_crosses_portal(poly: PackedInt32Array, verts: PackedVector3Array, local_plane: Plane, portal_origin: Vector3, portal_right: Vector3, portal_up: Vector3, half_w: float, half_h: float) -> bool:
	for j in poly.size():
		var a = verts[poly[j]]
		var b = verts[poly[(j + 1) % poly.size()]]
		var da = local_plane.distance_to(a)
		var db = local_plane.distance_to(b)
		if not ((da > PLANE_EPSILON and db < -PLANE_EPSILON) or (da < -PLANE_EPSILON and db > PLANE_EPSILON)):
			continue
		var t = da / (da - db)
		var hit = a + t * (b - a)
		var offset = hit - portal_origin
		if abs(offset.dot(portal_right)) <= half_w and abs(offset.dot(portal_up)) <= half_h:
			return true
	return false

func make_link(horizontal_offset: float = 0.0, safe_margin: float = 0.5, debug_links: bool = false) -> void:
	var link_rid = NavigationServer3D.link_create()
	
	var link_owner_id: int = get_instance_id()
	var link_enter_cost: float = 0.0
	var link_travel_cost: float = 0.0
	var link_navigation_layers: int = 1
	var link_bidirectional: bool = true
	
	var offset = horizontal_offset * (collider.shape.size.x * 0.5 - safe_margin)
	var link_start_position: Vector3 = to_global(Vector3(offset, -collider.shape.size.y / 2.0, SEAM_GAP * 0.5))
	
	var linked_offset = horizontal_offset * (linked_portal.collider.shape.size.x * 0.5 - safe_margin)
	var link_end_position: Vector3 = linked_portal.to_global(Vector3(linked_offset, -linked_portal.collider.shape.size.y / 2.0, -SEAM_GAP * 0.5))
	
	NavigationServer3D.link_set_owner_id(link_rid, link_owner_id)
	NavigationServer3D.link_set_enter_cost(link_rid, link_enter_cost)
	NavigationServer3D.link_set_travel_cost(link_rid, link_travel_cost)
	NavigationServer3D.link_set_navigation_layers(link_rid, link_navigation_layers)
	NavigationServer3D.link_set_bidirectional(link_rid, link_bidirectional)
	NavigationServer3D.link_set_enabled(link_rid, true)
	NavigationServer3D.link_set_map(link_rid, get_world_3d().get_navigation_map())
	NavigationServer3D.link_set_start_position(link_rid, link_start_position)
	NavigationServer3D.link_set_end_position(link_rid, link_end_position)
	
	if debug_links:
		DebugDraw3D.draw_line(link_start_position, link_end_position, Color.YELLOW, 9999.0)
		DebugDraw3D.draw_sphere(link_start_position, 0.1, Color.GREEN, 9999.0)
		DebugDraw3D.draw_sphere(link_end_position, 0.1, Color.RED, 9999.0)

func get_player_from_camera() -> PlayerController:
	var node := player_camera as Node
	while node != null:
		if node is PlayerController:
			return node
		node = node.get_parent()
	return null


func _process(_delta: float) -> void:
	if not is_instance_valid(player): return
	var real_camera_transformation = player.duties.subnode_nominal_to_real(player_camera)
	player_camera.global_transform = real_camera_transformation * player_camera.global_transform
	if is_mesh_visible_to_camera(player_camera, screen):
		is_portal_visible = true
		subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		screen.material_override.set_shader_parameter("albedo_texture", subviewport.get_texture())
		
		subviewport.size = get_viewport().size
		subcamera.global_transform = to_exit_transform(player_camera.global_transform)
		subcamera.fov = player_camera.fov
		
		protect_screen_from_clipping()
		#apply_near_plane()
		apply_oblique_projection()
	else:
		is_portal_visible = false
		subviewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		screen.material_override.set_shader_parameter("albedo_texture", red_texture)
	player_camera.global_transform = real_camera_transformation.inverse() * player_camera.global_transform

func protect_screen_from_clipping() -> float:
	var half_height = player_camera.near * tan(deg_to_rad(player_camera.fov * 0.5))
	var half_width = half_height * get_viewport().size.aspect()
	var near_diagonal = Vector3(half_width, half_height, player_camera.near).length()
	
	var in_front = sign(global_transform.basis.z.dot(player_camera.global_position - global_position))
	var thickness = near_diagonal if get_traveller_root(player_camera) != null else 0.001
	screen.scale.z = thickness * in_front
	return near_diagonal

func apply_near_plane() -> void:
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
	
	subcamera.near = maxf(0.01, min_dist)

func apply_oblique_projection() -> void:
	var clip_plane = linked_portal.global_transform
	var forward = -clip_plane.basis.z
	var dot = sign(forward.dot(clip_plane.origin - subcamera.global_position))
	
	var cam_inv = subcamera.global_transform.inverse()
	var point_cam = cam_inv * linked_portal.global_position
	var normal_cam = cam_inv.basis * forward * dot
	var clip_plane_camera_space = Vector4(normal_cam.x, normal_cam.y, normal_cam.z, -normal_cam.dot(point_cam))
	
	var proj = subcamera.get_camera_projection()
	var c = clip_plane_camera_space
	
	var q = Vector4(
		(sign(c.x) + proj.z.x) / proj.x.x,
		(sign(c.y) + proj.z.y) / proj.y.y,
		-1.0,
		(1.0 + proj.z.z) / proj.w.z
	)
	
	c *= 2.0 / c.dot(q)
	
	proj.x.z = c.x
	proj.y.z = c.y
	proj.z.z = c.z + 1.0
	proj.w.z = c.w
	
	RenderingServer.camera_set_projections(subcamera.get_camera_rid(), [proj])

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


## Add and remove traveller collision events are the responsibility of travellers to call. This file also calls them for instant transitions.

var traveller_last_offsets = {}

func add_traveller(traveller: Node3D, last_position: Vector3 = traveller.global_position):
	if traveller not in traveller_last_offsets:
		traveller_last_offsets[traveller] = last_position - global_position

func remove_traveller(traveller: Node3D):
	if traveller in traveller_last_offsets:
		traveller_last_offsets.erase(traveller)

func _physics_process(_delta: float) -> void:
	var to_teleport = []
	var invalid = []
	
	for traveller in traveller_last_offsets:
		if not is_instance_valid(traveller):
			invalid.append(traveller)
			continue
		
		var offset_from_portal = traveller.global_position - global_position
		var portal_side = sign(offset_from_portal.dot(global_transform.basis.z))
		if portal_side == 0: portal_side = 1
		var last_portal_side = sign(traveller_last_offsets[traveller].dot(global_transform.basis.z))
		if last_portal_side == 0: last_portal_side = 1
		
		if portal_side != last_portal_side:
			to_teleport.append(traveller)
	
	for t in invalid:
		traveller_last_offsets.erase(t)
	
	for traveller in to_teleport:
		var m = to_exit_transform(traveller.global_transform)
		traveller.global_position = m.origin
		traveller.rotation = m.basis.get_euler()
		
		if traveller is TravellerCharacterBody3D:
			traveller.velocity = to_exit_direction(traveller.velocity)
			traveller._tracked_knockback = to_exit_direction(traveller._tracked_knockback)
			traveller._tracked_boost = to_exit_direction(traveller._tracked_boost)
			traveller.base_basis = get_exit_transformation().basis * traveller.base_basis
		elif traveller is TravellerArea3D:
			traveller.velocity = to_exit_direction(traveller.velocity)
			traveller.gravity_vector = to_exit_direction(traveller.gravity_vector)
		if traveller is TravellerRigidBody3D:
			traveller.linear_velocity = to_exit_direction(traveller.linear_velocity)
			traveller.angular_velocity = to_exit_direction(traveller.angular_velocity)
		
		# Transfer to linked portal's watchlist immediately
		remove_traveller(traveller)
		linked_portal.add_traveller(traveller)
		
		traveller.duties.teleported(self, linked_portal, get_exit_transformation())
	
	for traveller in traveller_last_offsets:
		var offset_from_portal = traveller.global_position - global_position
		traveller_last_offsets[traveller] = offset_from_portal


func to_exit_transform(t: Transform3D) -> Transform3D:
	return linked_portal.global_transform * global_transform.inverse() * t

func to_exit_position(p: Vector3) -> Vector3:
	return (linked_portal.global_transform * global_transform.inverse()) * p

func to_exit_direction(v: Vector3) -> Vector3:
	return (linked_portal.global_transform * global_transform.inverse()).basis * v

func get_exit_transformation() -> Transform3D:
	return linked_portal.global_transform * global_transform.inverse()

func on_opposite_sides(a: Vector3, b: Vector3) -> bool:
	var portal_side_a = sign((a - global_position).dot(global_transform.basis.z))
	var portal_side_b = sign((b - global_position).dot(global_transform.basis.z))
	return portal_side_a != portal_side_b

func get_traveller_root(node: Node) -> Node:
	var n = node
	while n != null:
		if n in traveller_last_offsets:
			return n
		n = n.get_parent()
	return null

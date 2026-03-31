extends Node3D
class_name PortalRenderingPool

const POOL_SIZE = 100
const MAX_DEPTH = 3
const OBLIQUE_OFFSET = -0.01

var player_camera: Camera3D
var _slots: Array

func _ready() -> void:
	process_priority = 101

	await get_tree().process_frame

	player_camera = get_viewport().get_camera_3d()
	assert(player_camera != null)
	
	player_camera.cull_mask = player_camera.cull_mask & ~(1<<17)

	for i in POOL_SIZE:
		var vp = SubViewport.new()
		vp.name = "PoolViewport_%d" % i
		vp.use_hdr_2d = false
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.disable_3d = false
		vp.positional_shadow_atlas_size = 0

		var cam = Camera3D.new()
		cam.name = "PoolCamera_%d" % i

		var env = G.portal_tonemap_env if G.portal_tonemap_env \
				else get_world_3d().environment.duplicate()
		if not G.portal_tonemap_env:
			G.portal_tonemap_env = env
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		cam.environment = env

		vp.add_child(cam)
		add_child(vp)

		_slots.append({"viewport": vp, "camera": cam})


func _process(_delta: float) -> void:
	if not is_instance_valid(player_camera): return

	var real_t: Transform3D = Transform3D.IDENTITY
	if G.player:
		real_t = G.player.duties.subnode_nominal_to_real(player_camera)
	var effective_cam := real_t * player_camera.global_transform

	for slot in _slots:
		slot.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for portal in get_tree().get_nodes_in_group("portals"):
		portal.clear_viewport()

	var jobs := _collect_jobs(effective_cam)

	var by_depth: Dictionary = {}
	for job in jobs:
		if not by_depth.has(job.depth):
			by_depth[job.depth] = []
		by_depth[job.depth].append(job)

	var depths = by_depth.keys()
	depths.sort()
	depths.reverse()

	var vp_size = get_viewport().size
	var slot_index := 0
	var slot_index_b := 0

	for depth in depths:
		for job in by_depth[depth]:
			if slot_index >= POOL_SIZE: break
			var slot = _slots[slot_index]
			var cam: Camera3D = slot.camera
			var vp: SubViewport = slot.viewport

			vp.size = vp_size
			cam.global_transform = job.cam_transform
			cam.fov = player_camera.fov
			cam.near = player_camera.near
			cam.far = player_camera.far
			job.portal.apply_oblique_projection(cam, OBLIQUE_OFFSET)
			
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			slot_index += 1

		RenderingServer.force_draw(false)
		
		for job in by_depth[depth]:
			if slot_index_b >= POOL_SIZE: break
			var slot = _slots[slot_index_b]
			job.portal.assign_viewport(slot.viewport.get_texture(), slot.camera)
			slot_index_b += 1


class PortalJob:
	var portal: Portal
	var cam_transform: Transform3D
	var depth: int


func _collect_jobs(effective_cam: Transform3D) -> Array:
	var all_portals: Array = get_tree().get_nodes_in_group("portals")
	var jobs: Array = []

	var queue: Array = []

	for portal in all_portals:
		if portal.is_mesh_visible_to_camera_transform(effective_cam, player_camera.fov, portal.screen):
			var vt = portal.to_exit_transform(effective_cam)
			queue.append([portal, vt, 1])

	while not queue.is_empty():
		if jobs.size() >= POOL_SIZE:
			break
		var entry = queue.pop_front()
		var portal: Portal = entry[0]
		var cam_t: Transform3D = entry[1]
		var depth: int = entry[2]

		var job := PortalJob.new()
		job.portal = portal
		job.cam_transform = cam_t
		job.depth = depth
		jobs.append(job)

		if depth < MAX_DEPTH and jobs.size() < POOL_SIZE:
			for next_portal in all_portals:
				if jobs.size() + queue.size() >= POOL_SIZE:
					break
				if next_portal == portal.linked_portal:
					continue
				if portal.is_mesh_visible_to_camera_transform(cam_t, player_camera.fov, next_portal.screen):
					var next_t = next_portal.to_exit_transform(cam_t)
					queue.append([next_portal, next_t, depth + 1])

	jobs.sort_custom(func(a, b): return a.depth > b.depth)
	return jobs

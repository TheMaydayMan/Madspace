extends Node
class_name TravellerDuties
## Performs the duties of a portal traveller. Must call portal_duties at the end of _physics_process. The highest CollisionShape3D node is given the shapesweep.

var _shape_sweep: ShapeSweep
var transformations = []

var send_portal_events = true
var send_portal_events_this_frame = false

func _ready() -> void:
	for c in get_parent().get_children():
		if c is not CollisionShape3D: continue
		_shape_sweep = ShapeSweep.new()
		_shape_sweep.exclude.append(get_parent().get_rid())
		c.add_child(_shape_sweep)
		break
	
	for c in get_parent().find_children("*"):
		if c is Node3D and not c.has_meta("ghost"):
			node_transformations[c] = {}  # Dictionary: Portal -> bool (keyed by portal identity, not transform value)
	
	var before := ProcessBookend.new()
	before.process_priority = -9999
	before.process_physics_priority = -9999
	before.on_process.connect(deteleport_subnodes)
	before.on_physics_process.connect(deteleport_subnodes)
	add_child(before)

	var after := ProcessBookend.new()
	after.process_priority = 9999
	after.process_physics_priority = 9999
	after.on_process.connect(teleport_subnodes)
	after.on_physics_process.connect(teleport_subnodes)
	add_child(after)

var portals_inside = []
# node_transformations: Dictionary[Node3D, Dictionary[Portal, bool]]
# Keyed by portal node identity rather than Transform3D value.
# This avoids the float-equality bug where get_exit_transformation() recomputes
# slightly different matrices each frame, causing find() to always return -1
# and the old Array to grow unboundedly.
var node_transformations = {}

func deteleport_subnodes(_delta: float) -> void:
	send_portal_events_this_frame = send_portal_events
	if not send_portal_events_this_frame: return
	
	for c in node_transformations.keys():
		if not is_instance_valid(c): continue
		# Unapply in reverse order
		var active_portals = node_transformations[c].keys()
		for i in range(active_portals.size() - 1, -1, -1):
			var exit_t = active_portals[i].get_exit_transformation()
			set_transform_without_changing_children(c, exit_t.inverse() * c.global_transform)

func portal_duties() -> void:
	var last_position = _shape_sweep._last_position
	_shape_sweep.update_sweep()
	
	for c in _shape_sweep.collisions:
		if c is not Portal: continue
		if c in portals_inside: continue
		
		if send_portal_events_this_frame: c.add_traveller(get_parent(), last_position)
		portals_inside.append(c)
	
	var to_remove = []
	for p in portals_inside:
		var still_in = false
		for c in _shape_sweep.collisions:
			if p == c:
				still_in = true
				break
		if not still_in:
			to_remove.append(p)
	
	for r in to_remove:
		# Remove this portal from every node's active-portal dict
		for c in node_transformations.keys():
			node_transformations[c].erase(r)
		if send_portal_events_this_frame: r.remove_traveller(get_parent())
		if portals_inside.find(r) == -1: push_warning("Would have corrupted at portal removal in Duties")
		portals_inside.remove_at(portals_inside.find(r))

var slicing_being_overidden = false

func teleport_subnodes(_delta: float) -> void:
	if not send_portal_events_this_frame: return
	
	var invalid_cs = []
	for portal: Portal in portals_inside:
		for c in node_transformations.keys():
			if not is_instance_valid(c):
				invalid_cs.append(c)
				continue
			if portal.on_opposite_sides(c.global_position, get_parent().global_position):
				# Mark this portal as active for this node (idempotent — no float comparison)
				node_transformations[c][portal] = true
			else:
				node_transformations[c].erase(portal)
	for c in invalid_cs:
		node_transformations.erase(c)
	
	for c in node_transformations.keys():
		if not is_instance_valid(c): continue
		for portal in node_transformations[c]:
			set_transform_without_changing_children(c, portal.get_exit_transformation() * c.global_transform)
	
	for c in node_transformations.keys():
		if not is_instance_valid(c): continue
		if c is MeshInstance3D:
			if len(portals_inside) == 0:
				if not slicing_being_overidden: c.set_instance_shader_parameter("slice_active", false)
				for child in c.get_children():
					if child is MeshInstance3D:
						if child.has_meta("ghost"):
							child.queue_free()
			else:
				var ghost = null
				for child in c.get_children():
					if child is MeshInstance3D:
						if child.has_meta("ghost"):
							ghost = child
							break
				
				if not ghost:
					ghost = MeshInstance3D.new()
					
					ghost.mesh = c.mesh
					for i in c.get_surface_override_material_count():
						ghost.set_surface_override_material(i, c.get_surface_override_material(i))
					ghost.material_override = c.material_override
					
					ghost.set_meta("ghost", true)
					c.add_child(ghost)
				
				var f = node_transformations[c].has(portals_inside[0])
				var p = portals_inside[0].linked_portal if f else portals_inside[0]
				
				ghost.global_transform = p.to_exit_transform(c.global_transform)
				if not slicing_being_overidden:
					update_slicing_for_mesh(c, p, 1)
					update_slicing_for_mesh(ghost, p.linked_portal, -1)

func update_slicing_for_mesh(mesh: MeshInstance3D, portal: Portal, invert: int = 1) -> void:
	var offset_from_portal = mesh.global_position - portal.global_position
	var portal_side = sign(offset_from_portal.dot(portal.global_transform.basis.z))
	mesh.set_instance_shader_parameter("slice_active", true)
	mesh.set_instance_shader_parameter("slice_point", portal.global_transform.origin)
	mesh.set_instance_shader_parameter("slice_normal", portal.global_transform.basis.z * portal_side * invert)

func set_transform_without_changing_children(node: Node3D, t: Transform3D) -> void:
	var saved := {}
	var visited := {}
	var queue := node.get_children()
	while queue.size() > 0:
		var next = queue.pop_front()
		if next in visited: continue
		visited[next] = true
		if next is Node3D:
			saved[next] = next.global_transform
			queue.append_array(next.get_children())
	node.global_transform = t
	for desc in saved:
		desc.global_transform = saved[desc]

func subnode_nominal_to_real(node: Node3D) -> Transform3D:
	if not node in node_transformations: return Transform3D.IDENTITY
	var real_transform = Transform3D.IDENTITY
	for portal in node_transformations[node]:
		real_transform = portal.get_exit_transformation() * real_transform
	return real_transform

func teleported(from: Portal, to: Portal, transformation: Transform3D) -> void:
	print("tpd")
	
	portals_inside.erase(from)
	# Remove the exited portal from every node's active-portal dict
	for c in node_transformations.keys():
		node_transformations[c].erase(from)
	
	if to not in portals_inside:
		portals_inside.append(to)
	
	_shape_sweep._last_position = _shape_sweep.global_position
	transformations.append(transformation) # for use by other classes, like changing knockback direction through portals
	
	# Also reset any nested travellers that were physically dragged with this teleport
	for nested: TravellerDuties in get_parent().find_children("*", "TravellerDuties", true, false):
		print(nested.name)
		if nested == self: continue
		print("isn't self")
		if nested._shape_sweep:
			nested._shape_sweep._last_position = nested._shape_sweep.global_position
			print(nested._shape_sweep.global_position)
			await get_tree().physics_frame
			print(nested._shape_sweep.global_position)

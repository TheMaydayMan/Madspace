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
		if c is Node3D:
			node_transformations[c] = []
	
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
var node_transformations = {}

func deteleport_subnodes(_delta: float) -> void:
	send_portal_events_this_frame = send_portal_events
	if not send_portal_events_this_frame: return
	
	for c in node_transformations.keys():
		for i in range(len(node_transformations[c]), 0, -1):
			set_transform_without_changing_children(c, node_transformations[c][i-1].inverse() * c.global_transform)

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
		for c in node_transformations.keys():
			var f = node_transformations[c].find(r.get_exit_transformation())
			if f != -1: node_transformations[c].remove_at(f)
		if send_portal_events_this_frame: r.remove_traveller(get_parent())
		portals_inside.remove_at(portals_inside.find(r))

func teleport_subnodes(_delta: float) -> void:
	if not send_portal_events_this_frame: return
	
	for portal: Portal in portals_inside:
		for c in node_transformations.keys():
			var f = node_transformations[c].find(portal.get_exit_transformation())
			if portal.on_opposite_sides(c.global_position, get_parent().global_position):
				if f == -1:
					node_transformations[c].append(portal.get_exit_transformation())
			else:
				if f != -1:
					node_transformations[c].remove_at(f)
	
	for c in node_transformations.keys():
		for t in node_transformations[c]:
			set_transform_without_changing_children(c, t * c.global_transform)

func set_transform_without_changing_children(node: Node3D, t: Transform3D) -> void:
	var saved := {}
	var queue := node.get_children()
	while queue.size() > 0:
		var next = queue.pop_front()
		if next is Node3D:
			saved[next] = next.global_transform
			queue.append_array(next.get_children())
	node.global_transform = t
	for desc in saved:
		desc.global_transform = saved[desc]

func subnode_nominal_to_real(node: Node3D) -> Transform3D:
	var real_transform = Transform3D.IDENTITY
	for t in node_transformations[node]:
		real_transform = t * real_transform
	return real_transform

func teleported(from: Portal, to: Portal, transformation: Transform3D) -> void:
	portals_inside.erase(from)
	for c in node_transformations.keys():
		var f = node_transformations[c].find(from.get_exit_transformation())
		if f != -1: node_transformations[c].remove_at(f)
	
	if to not in portals_inside:
		portals_inside.append(to)
	
	_shape_sweep._last_position = _shape_sweep.global_position
	transformations.append(transformation) # for use by other classes, like changing knockback direction through portals

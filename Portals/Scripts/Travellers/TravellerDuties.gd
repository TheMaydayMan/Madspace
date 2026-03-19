extends Node
class_name TravellerDuties

var _shape_sweep: ShapeSweep
var transformations = []

func _ready() -> void:
	for c in get_parent().get_children():
		if c is not CollisionShape3D: continue
		_shape_sweep = ShapeSweep.new()
		_shape_sweep.exclude.append(get_parent().get_rid())
		c.add_child(_shape_sweep)

var portals_inside = []
func portal_duties() -> void:
	var last_position = _shape_sweep._last_position
	_shape_sweep.update_sweep()
	
	for c in _shape_sweep.collisions:
		if c is not Portal: continue
		if c in portals_inside: continue
		
		c.add_traveller(get_parent(), last_position)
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
		r.remove_traveller(get_parent())
		portals_inside.remove_at(portals_inside.find(r))

func teleported(to: Portal, transformation: Transform3D) -> void:
	portals_inside.erase(self)
	if to not in portals_inside:
		portals_inside.append(to)
	_shape_sweep._last_position = _shape_sweep.global_position
	transformations.append(transformation)

extends Node3D
class_name Hand

func fire_primary() -> void:
	get_child(0).fire()

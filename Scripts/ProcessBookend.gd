extends Node
class_name ProcessBookend

signal on_process(delta)
signal on_physics_process(delta)

func _process(delta):
	on_process.emit(delta)

func _physics_process(delta):
	on_physics_process.emit(delta)

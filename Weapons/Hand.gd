extends Node3D
class_name Hand

@export var character: TravellerCharacterBody3D

func fire_primary() -> void:
	get_child(0).fire()

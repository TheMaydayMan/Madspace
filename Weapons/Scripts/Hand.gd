extends Node3D
class_name Hand

@export var attacker: Node3D

var held_gun: Gun:
	set(new_gun):
		if held_gun: held_gun.visible = false
		new_gun.visible = true
		held_gun = new_gun

var guns = []
var gun_index = 0

func _ready() -> void:
	for c in get_children():
		if c is Gun:
			guns.append(c)
			c.visible = false
	held_gun = guns[0] if guns.size() > 0 else null

func fire_held_gun(at: Vector3) -> void:
	held_gun.fire(at)

func melee() -> void:
	held_gun.melee_attack()

func switch_guns() -> void:
	gun_index += 1
	if gun_index == guns.size():
		gun_index = 0
	held_gun = guns[gun_index]

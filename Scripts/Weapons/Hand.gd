extends Node3D
class_name Hand

@export var attacker: Node3D

var held_weapon: Weapon:
	set(new_weapon):
		if held_weapon: held_weapon.visible = false
		if not new_weapon: return
		new_weapon.visible = true
		held_weapon = new_weapon

var weapons: Array = []
var weapon_index: int = 0

func _ready() -> void:
	for c in get_children():
		if c is Weapon:
			weapons.append(c)
			c.visible = false
	held_weapon = weapons[0] if weapons.size() > 0 else null

func ranged_attack(at: Vector3, cooldown_callback: Callable = Callable()) -> void:
	if not held_weapon: return
	held_weapon.ranged_attack(at, cooldown_callback)

func melee_attack() -> void:
	if not held_weapon: return
	held_weapon.melee_attack()

func reload() -> void:
	if not held_weapon: return
	held_weapon.reload()

func switch_weapons() -> void:
	if weapons.size() == 0: return
	weapon_index = (weapon_index + 1) % weapons.size()
	held_weapon = weapons[weapon_index]

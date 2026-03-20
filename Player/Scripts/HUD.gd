extends Control

@export var ammo_label: Label
@export var health_label: Label

func _process(_delta: float) -> void:
	if not G.player:
		health_label.text = "0 HP"
		return
	
	ammo_label.text = "%d/%d" % [G.player.hand.held_weapon.ammo_remaining, G.player.hand.held_weapon.max_ammo]
	health_label.text = "%d HP" % G.player.health

extends Control

@export var ammo_label: Label
@export var health_label: Label

func _process(_delta: float) -> void:
	if "ammo" in G.misc:
		ammo_label.text = "%d/%d" % [G.misc["ammo"], G.misc["max_ammo"]]
		health_label.text = "%d HP" % G.misc["hp"]

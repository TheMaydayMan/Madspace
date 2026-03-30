extends Control

@export var ammo_label: Label
@export var health_bar: ProgressBar
@export var health_label: Label
@export var healing_label: RichTextLabel

var last_heals = -1
func _process(_delta: float) -> void:
	if not G.player:
		health_label.text = "NaN"
		return
	
	ammo_label.text = "%d/%d" % [G.player.hand.held_weapon.ammo_remaining, G.player.hand.held_weapon.max_ammo]
	health_label.text = "%d" % G.player.health
	health_bar.value = G.player.health
	
	if G.player.available_heals != last_heals:
		healing_label.text = "[font_size=72][color=%s]☩[color=%s]☩[color=%s]☩" % [
			"green" if G.player.available_heals>0 else "black",
			"green" if G.player.available_heals>1 else "black",
			"green" if G.player.available_heals>2 else "black"
		]
		last_heals = G.player.available_heals

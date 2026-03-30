extends Control

@export var except_fade: Array[Control]
const TYPE_SPEED = 0.05
const GAP_TIME = 0.2

@export var time_text: Label
@export var dmg_text: Label
@export var heal_text: Label
@export var rate_text: Label

var done = false

func _ready() -> void:
	time_text.text = seconds_to_mmss(G.timer)
	dmg_text.text = str(G.damage_taken)
	heal_text.text = str(G.heals_used)
	rate_text.text = "★".repeat(G.calculate_rating())
	if rate_text.text == "": rate_text.text = "😂"
	
	var children = find_children("*")
	for c in children: if c is Label:
		c.modulate.a = 0
	for c in children: if c is Label:
		var label_text = c.text
		c.text = ""
		c.modulate.a = 1
		var i = 0
		while label_text != c.text:
			await get_tree().create_timer(TYPE_SPEED).timeout
			c.text += label_text[i]
			i += 1
		await get_tree().create_timer(GAP_TIME).timeout
	done = true

func seconds_to_mmss(seconds: float) -> String:
	@warning_ignore("integer_division")
	var minutes := int(seconds) / 60
	var secs := int(seconds) % 60
	var millis := int(fmod(seconds, 1.0) * 1000)
	return "%02d:%02d.%03d" % [minutes, secs, millis]

func _unhandled_input(_event: InputEvent) -> void:
	if not done: return
	var loader = preload("res://LoadingScreen.tscn").instantiate()
	loader.black_time = 0.5
	loader.fade_time = 2
	loader.scene_path = "res://Menu.tscn"
	get_tree().root.add_child(loader)

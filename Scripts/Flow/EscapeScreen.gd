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
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	time_text.text = G.time_string()
	dmg_text.text = str(G.damage_taken)
	heal_text.text = str(G.heals_used)
	rate_text.text = "★".repeat(G.calculate_rating())
	if rate_text.text == "": rate_text.text = "-"
	
	var golds = SaveLoad.submit_run()
	for i in range(len(golds)):
		[time_text, dmg_text, heal_text, rate_text][i].label_settings.font_color = Color.DARK_GOLDENROD if golds[i] else Color.BLACK
	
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



func _unhandled_input(_event: InputEvent) -> void:
	if not done: return
	MusicPlayer.apply_tension(1)
	var loader = preload("res://LoadingScreen.tscn").instantiate()
	loader.black_time = 0.5
	loader.fade_time = 2
	loader.scene_path = "res://Menu.tscn"
	get_tree().root.add_child(loader)

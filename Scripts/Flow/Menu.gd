extends Node3D

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_node("CanvasLayer/Control/MainButtons/StartButton").pressed.connect(_start_pressed)
	get_node("CanvasLayer/Control/MainButtons/AchievementsButton").pressed.connect(_achievements_pressed)
	get_node("CanvasLayer/Control/MainButtons/OptionsButton").pressed.connect(_options_pressed)
	get_node("CanvasLayer/Control/MainButtons/QuitButton").pressed.connect(_quit_pressed)
	get_node("CanvasLayer/Control/Stats/HBoxContainer/Titles/Button").pressed.connect(_exit_achievements)
	get_node("CanvasLayer/Control/Options/Titles/Button").pressed.connect(_exit_options)
	connect_options()

func _start_pressed() -> void:
	var loader = preload("res://LoadingScreen.tscn").instantiate()
	loader.scene_path = "res://Level1.tscn"
	get_tree().root.add_child(loader)

var movement = false

func _achievements_pressed() -> void:
	if movement: return
	get_node("CanvasLayer/Control/Stats").visible = true
	set_scores()
	movement = true
	var tween = get_tree().create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(get_node("CanvasLayer/Control/MainButtons"), "position", Vector2(1600, 0), 1)
	tween.tween_property(get_node("CanvasLayer/Control/Stats"), "position", Vector2(0, 0), 1)
	await tween.finished
	movement = false

func _exit_achievements() -> void:
	if movement: return
	movement = true
	var tween = get_tree().create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(get_node("CanvasLayer/Control/MainButtons"), "position", Vector2(0, 0), 1)
	tween.tween_property(get_node("CanvasLayer/Control/Stats"), "position", Vector2(-1600, 0), 1)
	await tween.finished
	get_node("CanvasLayer/Control/Stats").visible = false
	movement = false

func set_scores() -> void:
	var keys = [
		["", "",                  "",                     "",                   ""],
		["", "fastest_time",      "healthiest_time",      "leastheals_time",    "stars_time"],
		["", "fastest_damage",    "healthiest_damage",    "leastheals_damage",  "stars_damage"],
		["", "fastest_heals",     "healthiest_heals",     "leastheals_heals",   "stars_heals"],
		["", "fastest_stars",     "healthiest_stars",     "leastheals_stars",   "stars_stars"],
		["", "",                  "",                     "",                   ""],
	]

	var data = SaveLoad.save_data.data
	var i = 0
	for col in get_node("CanvasLayer/Control/Stats/HBoxContainer").get_children():
		var j = 0
		for label in col.get_children():
			var key = keys[j][i]
			if key != "":
				var val = data.get(key, -1)
				if val < 0:
					label.text = "--"
				elif key.ends_with("_time"):
					label.text = format_time(val)
				elif key.ends_with("_stars"):
					label.text = "★".repeat(val)
					if label.text == "": label.text = "-"
				else:
					label.text = str(int(val))
			j += 1
		i += 1

func format_time(t: float) -> String:
	@warning_ignore("integer_division")
	var minutes = int(t) / 60
	var seconds = int(t) % 60
	var millis = int(fmod(t, 1.0) * 100)
	return "%d:%02d.%02d" % [minutes, seconds, millis]


func _options_pressed() -> void:
	if movement: return
	get_node("CanvasLayer/Control/Options").visible = true
	movement = true
	var tween = get_tree().create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(get_node("CanvasLayer/Control/MainButtons"), "position", Vector2(1600, 0), 1)
	tween.tween_property(get_node("CanvasLayer/Control/Options"), "position", Vector2(0, 0), 1)
	await tween.finished
	movement = false

func _exit_options() -> void:
	if movement: return
	movement = true
	SaveLoad._save()
	var tween = get_tree().create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(get_node("CanvasLayer/Control/MainButtons"), "position", Vector2(0, 0), 1)
	tween.tween_property(get_node("CanvasLayer/Control/Options"), "position", Vector2(-1600, 0), 1)
	await tween.finished
	get_node("CanvasLayer/Control/Options").visible = false
	movement = false

func connect_options() -> void:
	var music_slider = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer/MusicVolumeSlider") as HSlider
	var music_box = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer/MusicVolumeBox") as SpinBox
	var sfx_slider = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer4/SFXVolumeSlider") as HSlider
	var sfx_box = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer4/SFXVolumeBox") as SpinBox
	var pool_slider = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer5/PoolSlider") as HSlider
	var pool_box = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer5/PoolBox") as SpinBox
	var prompts_button = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer6/ButtonPromptsButton") as Button
	var timer_button = get_node("CanvasLayer/Control/Options/Titles/HBoxContainer7/SpeedrunTimerButton") as Button

	var d = SaveLoad.save_data.data

	# Initialize from save
	music_slider.value = d.get("music_volume", 100)
	music_box.value = d.get("music_volume", 100)
	sfx_slider.value = d.get("sound_volume", 100)
	sfx_box.value = d.get("sound_volume", 100)
	pool_slider.value = d.get("portal_pool_limit", 100)
	pool_box.value = d.get("portal_pool_limit", 100)
	prompts_button.get_child(0).text = "X" if d.get("button_prompts", true) else ""
	timer_button.get_child(0).text = "X" if d.get("speedrun_timer", true) else ""

	# Music sync
	music_slider.value_changed.connect(func(val):
		music_box.value = val
		SaveLoad.save_data.data["music_volume"] = val)
	music_box.value_changed.connect(func(val):
		music_slider.value = val
		SaveLoad.save_data.data["music_volume"] = val)

	# SFX sync
	sfx_slider.value_changed.connect(func(val):
		sfx_box.value = val
		SaveLoad.save_data.data["sound_volume"] = val)
	sfx_box.value_changed.connect(func(val):
		sfx_slider.value = val
		SaveLoad.save_data.data["sound_volume"] = val)

	# Portal pool sync
	pool_slider.value_changed.connect(func(val):
		pool_box.value = val
		SaveLoad.save_data.data["portal_pool_limit"] = int(val))
	pool_box.value_changed.connect(func(val):
		pool_slider.value = val
		SaveLoad.save_data.data["portal_pool_limit"] = int(val))

	# Button prompts toggle
	prompts_button.pressed.connect(func():
		var enabled = not SaveLoad.save_data.data.get("button_prompts", true)
		SaveLoad.save_data.data["button_prompts"] = enabled
		prompts_button.get_child(0).text = "X" if enabled else "")
	
	# Speedrun timer toggle
	timer_button.pressed.connect(func():
		var enabled = not SaveLoad.save_data.data.get("speedrun_timer", true)
		SaveLoad.save_data.data["speedrun_timer"] = enabled
		timer_button.get_child(0).text = "X" if enabled else "")


func _quit_pressed() -> void:
	get_tree().quit()

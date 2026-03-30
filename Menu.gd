extends Node3D

func _ready() -> void:
	get_node("CanvasLayer/Control/StartButton").pressed.connect(_start_pressed)
	get_node("CanvasLayer/Control/TutorialButton").pressed.connect(_tutorial_pressed)
	get_node("CanvasLayer/Control/AchievementsButton").pressed.connect(_achievements_pressed)
	get_node("CanvasLayer/Control/OptionsButton").pressed.connect(_options_pressed)
	get_node("CanvasLayer/Control/QuitButton").pressed.connect(_quit_pressed)

func _start_pressed() -> void:
	var loader = preload("res://LoadingScreen.tscn").instantiate()
	loader.scene_path = "res://Level1.tscn"
	get_tree().root.add_child(loader)

func _tutorial_pressed() -> void:
	pass

func _achievements_pressed() -> void:
	pass

func _options_pressed() -> void:
	pass

func _quit_pressed() -> void:
	get_tree().quit()

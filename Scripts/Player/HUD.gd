extends Control

@export var ammo_label: Label
@export var health_bar: ProgressBar
@export var health_label: Label
@export var healing_label: RichTextLabel
@export var button_prompts: Array[Control]
@export var move_prompt: RichTextLabel
@export var time_text: RichTextLabel
@export var damage_gradient: GradientTexture2D
@export var damage_texture: TextureRect
@export var healed_gradient: GradientTexture2D
@export var healed_texture: TextureRect
@export var pause_panel: Control

const RTL_PREFIX = "[font_size=40][color=white]"
var _timer_active := false
var _timer_chars := 0
const TIMER_LENGTH := 9
var _last_heals := -1

var _hurt_tween: Tween
var _heal_tween: Tween
var dying = false
var _paused := false
var _quitting := false
var can_pause = false

func _ready() -> void:
	while not G.player:
		await get_tree().process_frame
	
	damage_texture.modulate = Color.TRANSPARENT
	damage_gradient.gradient.set_offset(0, 1.0)
	damage_gradient.gradient.set_color(0, Color(1, 0, 0, 0))
	damage_gradient.gradient.set_color(1, Color(1, 0, 0, 1))
	
	G.player.hurt.connect(func(amt: float) -> void:
		if dying: return
		if _hurt_tween:
			_hurt_tween.kill()
		var start_offset := 1.0 - (0.01 * amt)
		damage_texture.modulate = Color.WHITE
		_hurt_tween = get_tree().create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_parallel(true)
		_hurt_tween.tween_method(
			func(v: float) -> void: damage_gradient.gradient.set_offset(0, v),
			start_offset, 1.0, 0.5
		)
		_hurt_tween.tween_property(damage_texture, "modulate", Color.TRANSPARENT, 0.25).set_delay(0.25)
	)
	
	G.player.healed.connect(func() -> void:
		if dying: return
		if _heal_tween:
			_heal_tween.kill()
		var start_offset := 0.85
		healed_texture.modulate = Color.WHITE
		_heal_tween = get_tree().create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).set_parallel(true)
		_heal_tween.tween_method(
			func(v: float) -> void: healed_gradient.gradient.set_offset(0, v),
			start_offset, 1.0, 0.5
		)
		_heal_tween.tween_property(healed_texture, "modulate", Color.TRANSPARENT, 0.25).set_delay(0.25)
	)
	
	G.player.died.connect(func() -> void:
		if dying: return
		dying = true
		if _hurt_tween:
			_hurt_tween.kill()
		damage_texture.modulate = Color.WHITE
		_hurt_tween = get_tree().create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).set_parallel(true)
		_hurt_tween.tween_method(
			func(v: float) -> void: damage_gradient.gradient.set_offset(0, v),
			1.0, 0.0, 3
		)
		_hurt_tween.tween_method(
			func(v: float) -> void: damage_gradient.gradient.set_color(0, Color(1-v, 0, 0, v)),
			0.0, 1.0, 2
		).set_delay(1)
		_hurt_tween.tween_method(
			func(v: float) -> void: damage_gradient.gradient.set_color(1, Color(v, 0, 0, 1)),
			1.0, 0.0, 3
		)
	)
	
	pause_panel.visible = false
	time_text.visible = false
	var prompts_enabled: bool = SaveLoad.save_data.data.get("button_prompts", true)
	for p in button_prompts:
		p.visible = prompts_enabled
	move_prompt.visible = false

	await get_tree().create_timer(5.3).timeout
	G.start_time()
	can_pause = true

	if prompts_enabled:
		await _typewrite(move_prompt)
		await get_tree().create_timer(9.0).timeout
		await get_tree().create_tween().tween_property(move_prompt, "self_modulate", Color.TRANSPARENT, 3.0).finished
	
	time_text.text = ""
	time_text.visible = true
	for i in range(TIMER_LENGTH):
		_timer_chars = i + 1
		await get_tree().create_timer(0.05).timeout
	_timer_active = true

func _typewrite(label: RichTextLabel) -> void:
	var full_text: String = label.text
	label.text = RTL_PREFIX
	label.visible = true
	for i in range(len(RTL_PREFIX), len(full_text)):
		await get_tree().create_timer(0.05).timeout
		label.text += full_text[i]

func _input(event: InputEvent) -> void:
	if dying:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if not _paused and can_pause:
			if event.keycode == KEY_ESCAPE:
				_set_paused(true)
				get_viewport().set_input_as_handled()
		elif _paused:
			if _quitting:
				get_viewport().set_input_as_handled()
				return
			if event.keycode == KEY_Q:
				_quitting = true
				get_viewport().set_input_as_handled()
				_quit_from_pause()
			else:
				_set_paused(false)
				get_viewport().set_input_as_handled()

func _set_paused(paused: bool) -> void:
	_paused = paused
	get_tree().paused = paused
	pause_panel.visible = paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _quit_from_pause() -> void:
	MusicPlayer.apply_tension(1)
	var loader = preload("res://LoadingScreen.tscn").instantiate()
	loader.black_time = 0.5
	loader.fade_time = 2
	loader.scene_path = "res://Menu.tscn"
	get_tree().root.add_child(loader)
	get_tree().paused = false

func _process(_delta: float) -> void:
	if not G.player:
		health_label.text = "NaN"
		return

	ammo_label.text = "%d/%d" % [G.player.hand.held_weapon.ammo_remaining, G.player.hand.held_weapon.max_ammo]
	health_label.text = "%d" % G.player.health
	health_bar.value = G.player.health

	if G.player.available_heals != _last_heals:
		_last_heals = G.player.available_heals
		healing_label.text = "[font_size=72]" + _heal_cross_text(_last_heals)

	if not SaveLoad.save_data.data.get("speedrun_timer", true):
		return
	var full = G.time_string()
	if _timer_active:
		time_text.text = RTL_PREFIX + full
	else:
		time_text.text = RTL_PREFIX + full.left(_timer_chars)


func _heal_cross_text(heals: int) -> String:
	var result := ""
	for i in range(3):
		result += "[color=%s]☩" % ("green" if heals > i else "black")
	return result

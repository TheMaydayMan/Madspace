extends Node

var player: PlayerController

var timer_running = false
var timer = 0.0
var damage_taken = 0
var heals_used = 0

var portal_tonemap_env: Environment = null

func _process(delta: float) -> void:
	if timer_running: timer += delta

func start_time() -> void:
	timer = 0.0
	timer_running = true

func stop_time() -> void:
	timer_running = false

func calculate_rating() -> int:
	var stars = 0
	if timer < 15*60: stars += 1
	if timer < 5*60: stars += 1
	if damage_taken <= 100: stars += 1
	if damage_taken == 0: stars += 1
	if heals_used < 4: stars += 1
	if heals_used == 0: stars += 1
	return stars

func time_string() -> String:
	@warning_ignore("integer_division")
	var minutes := int(timer) / 60
	var secs := int(timer) % 60
	var millis := int(fmod(timer, 1.0) * 1000)
	return "%02d:%02d.%03d" % [minutes, secs, millis]

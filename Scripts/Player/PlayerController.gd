extends TravellerCharacterBody3D
class_name PlayerController

@export var walk_speed = 5.0 ## How many units per second to move at top speed when not sprinting.
@export var sprint_speed = 8.0 ## How many units per second to move at top speed when not sprinting.
@export var sprint_control = 1.2 ## Acceleration and friction multiplier while sprinting. Does not affect falloffs.

@export var crouch_speed = 3.0 ## How many units per second to move at top speed when crouched.
@export var crouch_control = 2.0 ## Acceleration and friction multiplier while crouched. Does not affect falloffs.
@export var crouch_animation_speed = 8.0 ## How many times faster than normal to play the crouch animation.

@export var slide_deceleration = 1.0 ## How much speed naturally decreases by per second when sliding.
@export var crawl_speed = 1.0 ## The slowest a slide can slow down to so the player doesn't get stuck.
@export var slide_control = 0.3 ## Acceleration and friction multiplier while sliding. Does not affect falloffs.
@export var slide_jump_forward_boost = 15.0 ## Boost to add after jumping out of a slide.
@export var slide_animation_speed = 8.0 ## How many times faster than normal to play the slide animation.

@export var jump_velocity = 8.0 ## How much vertical velocity to apply when jumping.
@export var jump_buffer_duration = 0.2 ## Seconds before landing that a jump input is remembered.
@export var slide_jump_buffer_duration = 0.15 ## Seconds after a slide ends that a jump still gets the slide boost.
@export var shoot_buffer_duration = 0.15 ## Seconds before the weapon is ready that a shoot input is remembered.
@export var reload_buffer_duration = 0.15 ## Seconds before the weapon is ready that a reload input is remembered.

@export var sensitivity = 0.003 ## Mouse sensitivity for rotating the camera.
@export var base_fov = 100.0 ## FOV while the player is idle or not sprinting.
@export var sprint_fov = 110.0 ## Defines the top of the FOV range from zero to sprint_speed while sprinting. If the player is moving faster than sprint_speed, FOV will increase even further.
@export_range(0, 180, 0.1, "radians_as_degrees") var sprint_tilt = deg_to_rad(1.0) ## The maximum sideways tilt of the camera while sprinting.
@export var slide_fov = 120.0 ## Defines the top of the FOV range from zero to sprint_speed while sliding. If the player is moving faster than sprint_speed, FOV will increase even further.
@export_range(0, 180, 0.1, "radians_as_degrees") var slide_tilt = deg_to_rad(3.0) ## The maximum sideways tilt of the camera while sliding.
@export var camera_effect_lerp_factor = 8.0 ## The factor multiplied by delta inside all lerp functions to do with the camera.

@export var headbob_frequency: float = 2.0
@export var headbob_height: float = 0.02
@export var headbob_width: float = 0.02
@export var step_sound: AudioEvent
@export var jump_sound: AudioEvent
@export var land_sound: AudioEvent
@export var hard_land_sound: AudioEvent
@export var slide_sound: AudioEvent
@export var heal_sound: AudioEvent
@export var force_heal_sound: AudioEvent

var headbob_time = 0.0

@export var camera: Camera3D ## The player's camera node.
@export var hand: Hand ## The player's hand node.
@export var animation_player: AnimationPlayer ## The player's AnimationPlayer. Must define "crouch" and "slide" animations.
@export var crouch_raycast: RayCast3D ## The raycast that blocks uncrouching when hitting anything.

@onready var gravity_strength = ProjectSettings.get_setting("physics/3d/default_gravity")

enum {walking, crouching, sliding, dead}

var movement_state = walking
var sprinting = true

var jump_buffer = 0.0
var slide_jump_buffer = 0.0
var shoot_buffer = 0.0
var reload_buffer = 0.0

var available_heals = 0
signal healed

func _ready():
	G.player = self
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	super()

func _unhandled_input(event):
	if event is InputEventMouseMotion and movement_state != dead:
		rotate_camera(event.relative)
	
	# Capture the mouse
	if event is InputEventMouseButton :
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and movement_state != dead:
			shoot_buffer = shoot_buffer_duration
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and movement_state != dead:
			pass # hand.melee_attack()  Not useful so would detract from the experience to include
		elif (event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP) and event.pressed and movement_state != dead:
			hand.switch_weapons()

func attack() -> void:
	var space_state = get_world_3d().direct_space_state
	var center_of_viewport = get_viewport().get_visible_rect().size / 2.0
	var origin = camera.project_ray_origin(center_of_viewport)
	var end = origin + camera.project_ray_normal(center_of_viewport) * 100
	
	var result = TravellingRaycast.cast(space_state, origin, end, 0b11010111, [], false)
	hand.ranged_attack(duties.subnode_nominal_to_real(hand.held_weapon.muzzle) * result.detransformed_position)

func rotate_camera(amount: Vector2) -> void:
	# Rotate around the character's actual world-space up vector
	yaw -= amount.x * sensitivity
	pitch -= amount.y * sensitivity


var was_on_floor = true

func _physics_process(delta):
	if available_heals > 3:
		available_heals = 3
	
	if movement_state != dead:
		if Input.is_action_just_pressed("heal"):
			if available_heals > 0 and health != 100:
				available_heals -= 1
				health = 100
				G.heals_used += 1
				audio_player.play_event(heal_sound)
				healed.emit()
		
		if Input.is_action_just_pressed("reload"):
			reload_buffer = reload_buffer_duration

	jump_buffer = max(jump_buffer - delta, 0.0)
	slide_jump_buffer = max(slide_jump_buffer - delta, 0.0)
	shoot_buffer = max(shoot_buffer - delta, 0.0)
	reload_buffer = max(reload_buffer - delta, 0.0)

	if Input.is_action_just_pressed("jump") and movement_state != dead:
		jump_buffer = jump_buffer_duration

	move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if Input.is_action_just_pressed("sprint"): sprinting = not sprinting
	
	
	if is_on_floor() and not was_on_floor:
		if vert_vel.dot(-up_direction) > 25:
			audio_player.play_event(hard_land_sound)
		elif vert_vel.dot(-up_direction) > 1:
			audio_player.play_event(land_sound)
	was_on_floor = is_on_floor()
	
	if movement_state == walking:
		audio_player.stop_event(slide_sound, 0.05)
		move_speed = sprint_speed if sprinting else walk_speed
		control_multiplier = sprint_control if sprinting else 1.0
		
		var target_camera_z = -(transform.inverse().basis * horiz_velocity).x * sprint_tilt / sprint_speed if sprinting else 0.0
		camera.rotation.z = lerp(camera.rotation.z, target_camera_z, camera_effect_lerp_factor * delta)
		var target_fov = base_fov
		if sprinting:
			target_fov = remap(horiz_speed, 0, move_speed, base_fov, sprint_fov)
			if target_fov < sprint_fov and move_input != Vector2.ZERO: target_fov = sprint_fov
		camera.fov = lerp(camera.fov, target_fov, camera_effect_lerp_factor * delta)
		
		if Input.is_action_just_pressed("crouch") and is_on_floor():
			if sprinting and move_input.y < -0.7:
				movement_state = sliding
				animation_player.play("slide", -1, slide_animation_speed)
				audio_player.play_event(slide_sound)
			else:
				movement_state = crouching
				animation_player.play("crouch", -1, crouch_animation_speed)
	elif movement_state == crouching:
		audio_player.stop_event(slide_sound, 0.05)
		move_speed = crouch_speed
		control_multiplier = crouch_control
		
		camera.rotation.z = lerp(camera.rotation.z, 0.0, camera_effect_lerp_factor * delta)
		
		if ((not Input.is_action_pressed("crouch"))) and not crouch_raycast.get_collider():
			movement_state = walking
			animation_player.play("crouch", -1, -crouch_animation_speed, true)
	elif movement_state == sliding:
		var floor_normal = get_floor_normal()
		var gravity_vec = -up_direction * _gravity_strength * gravity_scale
		velocity += (gravity_vec - floor_normal * gravity_vec.dot(floor_normal)) * delta
		
		move_speed = max(horiz_speed - slide_deceleration * delta, crawl_speed)
		control_multiplier = slide_control
		
		if move_speed - 0.1 > crawl_speed and move_input.y > -0.7:
			move_input = Vector2.ZERO
		
		var target_camera_z = -(transform.inverse().basis * horiz_velocity).x * slide_tilt / sprint_speed if sprinting else 0.0
		camera.rotation.z = lerp(camera.rotation.z, target_camera_z, camera_effect_lerp_factor * delta)
		var target_fov = clamp(remap(horiz_speed, 0, sprint_speed, base_fov, slide_fov), base_fov, slide_fov)
		camera.fov = lerp(camera.fov, target_fov, camera_effect_lerp_factor * delta)
		
		audio_player.set_event_volume(slide_sound, clamp(remap(move_speed, crawl_speed, sprint_speed, 0.1, 1), 0, 1))
		
		if ((not Input.is_action_pressed("crouch")) or jump_buffer > 0 or not sprinting or move_input.y > -0.7) and not crouch_raycast.get_collider():
			movement_state = walking
			animation_player.play("slide", -1, -slide_animation_speed, true)
			slide_jump_buffer = slide_jump_buffer_duration
	elif movement_state == dead:
		audio_player.stop_event(slide_sound, 0.05)
		move_input = Vector2.ZERO

		var target_camera_z = 0.0
		camera.rotation.z = lerp(camera.rotation.z, target_camera_z, camera_effect_lerp_factor * delta)
		var target_fov = base_fov
		camera.fov = lerp(camera.fov, target_fov, camera_effect_lerp_factor * delta)
	
	if shoot_buffer > 0 and movement_state != dead and hand.held_weapon and hand.held_weapon.state == Weapon.State.IDLE:
		attack()
		shoot_buffer = 0.0

	if reload_buffer > 0 and movement_state != dead and hand.held_weapon:
		hand.reload()
		if hand.held_weapon.state == Weapon.State.RELOADING:
			reload_buffer = 0.0

	if jump_buffer > 0 and movement_state != dead:
		if jump(jump_velocity):
			audio_player.play_event(jump_sound)
			if slide_jump_buffer > 0:
				var direction = (transform.basis * Vector3(move_input.x, 0, move_input.y)).normalized()
				boost(direction * min(slide_jump_forward_boost * (horiz_speed / sprint_speed), slide_jump_forward_boost))
				slide_jump_buffer = 0.0
			jump_buffer = 0.0

	super(delta)
	do_headbob(delta)

var last_y = 0.0
func do_headbob(delta: float) -> void:
	var should_headbob = horiz_speed > 0 and is_on_floor() and (movement_state == walking or movement_state == crouching)
	headbob_time += delta * headbob_frequency * horiz_speed * float(is_on_floor()) * float(should_headbob)
	if headbob_time > headbob_frequency * 4 * PI:
		headbob_time -= (headbob_frequency * 4 * PI)
	
	if not should_headbob:
		var nearest_neutral = round(headbob_time / (2 * PI)) * (2 * PI) + PI
		headbob_time = lerp(headbob_time, nearest_neutral, camera_effect_lerp_factor * delta)
	
	var headbob_position = Vector3.ZERO
	headbob_position.y = sin(headbob_time) * headbob_height
	headbob_position.x = cos(headbob_time / 2) * headbob_width
	
	var offset_headbob_y = sin(headbob_time) * headbob_height
	
	if last_y >= 0 and offset_headbob_y < 0 and should_headbob:
		audio_player.play_event(step_sound)
	
	hand.transform.origin = headbob_position
	last_y = offset_headbob_y

func damage(amount: float, kb: Vector3) -> void:
	G.damage_taken += amount
	if health - amount <= 0 and available_heals > 0:
		available_heals -= 1
		health = 1
		G.heals_used += 1
		audio_player.play_event(force_heal_sound)
		healed.emit()
		hurt.emit(amount)
		super(0, kb)
		return

	super(amount, kb)

func die() -> void:
	if movement_state == dead: return
	audio_player.play_event(death_audio)
	movement_state = dead
	died.emit()
	get_tree().create_timer(3).timeout.connect(func():
		MusicPlayer.apply_tension(1)
		var loader = preload("res://LoadingScreen.tscn").instantiate()
		loader.scene_path = "res://Level1.tscn"
		get_tree().root.add_child(loader)
	)

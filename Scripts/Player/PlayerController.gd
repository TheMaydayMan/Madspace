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

@export var sensitivity = 0.003 ## Mouse sensitivity for rotating the camera.
@export var base_fov = 100.0 ## FOV while the player is idle or not sprinting.
@export var sprint_fov = 110.0 ## Defines the top of the FOV range from zero to sprint_speed while sprinting. If the player is moving faster than sprint_speed, FOV will increase even further.
@export_range(0, 180, 0.1, "radians_as_degrees") var sprint_tilt = deg_to_rad(1.0) ## The maximum sideways tilt of the camera while sprinting.
@export var slide_fov = 120.0 ## Defines the top of the FOV range from zero to sprint_speed while sliding. If the player is moving faster than sprint_speed, FOV will increase even further.
@export_range(0, 180, 0.1, "radians_as_degrees") var slide_tilt = deg_to_rad(3.0) ## The maximum sideways tilt of the camera while sliding.
@export var camera_effect_lerp_factor = 8.0 ## The factor multiplied by delta inside all lerp functions to do with the camera.

@export var camera: Camera3D ## The player's camera node.
@export var hand: Hand ## The player's hand node.
@export var animation_player: AnimationPlayer ## The player's AnimationPlayer. Must define "crouch" and "slide" animations.
@export var crouch_raycast: RayCast3D ## The raycast that blocks uncrouching when hitting anything.

@onready var gravity_strength = ProjectSettings.get_setting("physics/3d/default_gravity")

enum {walking, crouching, sliding, dead}

var movement_state = walking
var sprinting = true

var available_heals = 0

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
			attack()
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and movement_state != dead:
			hand.melee_attack()
		elif (event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP) and event.pressed and movement_state != dead:
			hand.switch_weapons()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			get_tree().paused = not get_tree().paused
	
	# Escape the mouse
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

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

func _physics_process(delta):
	if available_heals > 3:
		available_heals = 3
	
	if Input.is_action_just_pressed("heal"):
		if available_heals > 0:
			available_heals -= 1
			health = 100
	
	move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if Input.is_action_just_pressed("sprint"): sprinting = not sprinting
	
	if Input.is_action_just_pressed("jump") and movement_state != dead:
		jump(jump_velocity)
	
	if movement_state == walking:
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
			else:
				movement_state = crouching
				animation_player.play("crouch", -1, crouch_animation_speed)
	elif movement_state == crouching:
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
		
		if ((not Input.is_action_pressed("crouch")) or Input.is_action_just_pressed("jump") or not sprinting or move_input.y > -0.7) and not crouch_raycast.get_collider():
			movement_state = walking
			animation_player.play("slide", -1, -slide_animation_speed, true)
			
			if Input.is_action_just_pressed("jump") and is_on_floor():
				var direction = (transform.basis * Vector3(move_input.x, 0, move_input.y)).normalized()
				boost(direction * min(slide_jump_forward_boost * (horiz_speed / sprint_speed), slide_jump_forward_boost))
	elif movement_state == dead:
		move_input = Vector2.ZERO
		
		var target_camera_z = 0.0
		camera.rotation.z = lerp(camera.rotation.z, target_camera_z, camera_effect_lerp_factor * delta)
		var target_fov = base_fov
		camera.fov = lerp(camera.fov, target_fov, camera_effect_lerp_factor * delta)
		
		get_tree().create_timer(3).timeout.connect(func():
			MusicPlayer.apply_tension(1)
			get_tree().reload_current_scene()
		)
	
	super(delta)

func die() -> void:
	audio_player.play_event(death_audio)
	movement_state = dead

extends TravellerCharacterBody3D

@export var walk_speed = 5.0
@export var sprint_speed = 8.0
@export var sprint_control = 1.0 ## Acceleration and friction multiplier while sprinting.

@export var crouch_speed = 8.0
@export var crouch_control = 1.0 ## Acceleration and friction multiplier while crouched.
@export var crouch_animation_speed = 5.0

@export var slide_deceleration = 1.0 # How much speed naturally decreases by per second.
@export var slide_control = 0.3
@export var slide_jump_forward_boost = 5.0
@export var slide_animation_speed = 5.0

@export var jump_velocity = 4.5

@export var sensitivity = 0.003
@export var base_fov = 100.0
@export var sprint_fov = 105.0
@export_range(0, 180, 0.1, "radians_as_degrees") var sprint_tilt = 0.0
@export var slide_fov = 110.0
@export_range(0, 180, 0.1, "radians_as_degrees") var slide_tilt = 0.0
@export var camera_effect_lerp_factor = 8.0

@export var head: Node3D
@export var camera: Camera3D
@export var hand: Hand
@export var animation_player: AnimationPlayer

@onready var gravity_strength = ProjectSettings.get_setting("physics/3d/default_gravity")

enum {walking, crouching, sliding}

var movement_state = walking
var sprinting = true

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		rotate_camera(event.relative)
	
	# Capture the mouse
	if event is InputEventMouseButton:
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			hand.fire_primary()
	
	# Escape the mouse
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func rotate_camera(amount: Vector2) -> void:
	# Rotate around the character's actual world-space up vector
	global_rotate(global_transform.basis.y, -amount.x * sensitivity)
	head.rotation.x = clamp(head.rotation.x - amount.y * sensitivity, deg_to_rad(-90), deg_to_rad(90))


func _physics_process(delta):
	move_input = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if Input.is_action_just_pressed("sprint"): sprinting = not sprinting
	
	if Input.is_action_just_pressed("jump"):
		jump(jump_velocity)
	
	if movement_state == walking:
		move_speed = sprint_speed if sprinting else walk_speed
		control_multiplier = sprint_control if sprinting else 1.0
		
		var target_camera_z = -(transform.inverse().basis * horiz_velocity).x * sprint_tilt / sprint_speed if sprinting else 0.0
		camera.rotation.z = lerp(camera.rotation.z, target_camera_z, camera_effect_lerp_factor * delta)
		var target_fov = sprint_fov if sprinting else base_fov
		camera.fov = lerp(camera.fov, target_fov, camera_effect_lerp_factor * delta)
		
		if Input.is_action_just_pressed("crouch") and is_on_floor():
			if sprinting:
				movement_state = sliding
				animation_player.play("slide", -1, slide_animation_speed)
			else:
				movement_state = crouching
				animation_player.play("crouch", -1, crouch_animation_speed)
	elif movement_state == crouching:
		move_speed = crouch_speed
		control_multiplier = crouch_control
		
		camera.rotation.z = lerp(camera.rotation.z, 0.0, camera_effect_lerp_factor * delta)
		
		if Input.is_action_just_released("crouch") or sprinting:
			movement_state = walking
			animation_player.play("crouch", -1, -crouch_animation_speed, true)
	elif movement_state == sliding:
		var floor_normal = get_floor_normal()
		var gravity_vec = -up_direction * _gravity_strength * gravity_scale
		velocity += (gravity_vec - floor_normal * gravity_vec.dot(floor_normal)) * delta
		
		move_speed = max(horiz_speed - slide_deceleration * delta, 0)
		control_multiplier = slide_control
		
		var target_camera_z = -(transform.inverse().basis * horiz_velocity).x * slide_tilt / sprint_speed if sprinting else 0.0
		camera.rotation.z = lerp(camera.rotation.z, target_camera_z, camera_effect_lerp_factor * delta)
		var target_fov = clamp(remap(horiz_speed, 0, sprint_speed, base_fov, slide_fov), base_fov, slide_fov)
		camera.fov = lerp(camera.fov, target_fov, camera_effect_lerp_factor * delta)
		
		if Input.is_action_just_released("crouch") or Input.is_action_just_pressed("jump") or \
				not sprinting or move_input.y > -0.7:
			movement_state = walking
			animation_player.play("slide", -1, -slide_animation_speed, true)
			
			if Input.is_action_just_pressed("jump") and is_on_floor():
				var direction = (transform.basis * Vector3(move_input.x, 0, move_input.y)).normalized()
				boost(direction * min(slide_jump_forward_boost * (horiz_speed / sprint_speed), slide_jump_forward_boost))
	
	super(delta)

func die() -> void:
	camera.reparent(get_parent())
	queue_free()

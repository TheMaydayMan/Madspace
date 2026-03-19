extends MeshInstance3D
class_name Gun

# Hand knows character, gun knows hand, damage areas are told character for exclusion
@export var muzzle: Node3D
@export var projectile: PackedScene
@export var animation_player: AnimationPlayer

@export var damage: float = 10.0
@export var knockback: float = 5.0
@export var projectile_speed: float = 25.0
@export var projectile_quantity: int = 1
@export var projectile_spread: float = 0.0
@export var projectile_lifetime: float = 1.0

@export var cooldown_time: float = 0.0
@export var max_ammo: int = 0 ## Use 0 for infinite ammo.
@export var reload_time: float = 0.0
@export var melee_time: float = 0.0

## Connect to update HUD.
## Emits on fire, reload complete, and ready.
signal ammo_changed(current: int, maximum: int)

@onready var hand: Hand = get_parent()

enum State { IDLE, COOLDOWN, RELOADING, MELEE }
var state: State = State.IDLE
var ammo_remaining: int

var _velocity := Vector3.ZERO
var _last_pos := Vector3.ZERO
var _cooldown_timer: Timer
var _reload_timer: Timer
var _melee_timer: Timer

func _ready() -> void:
	assert(hand != null, "Gun must be a child of a Hand node.")
	ammo_remaining = max_ammo
	_cooldown_timer = _make_timer(_on_cooldown_timeout)
	_reload_timer = _make_timer(_on_reload_timeout)
	_melee_timer = _make_timer(_on_melee_timeout)
	ammo_changed.emit(ammo_remaining, max_ammo)

func _make_timer(callback: Callable) -> Timer:
	var t := Timer.new()
	t.one_shot = true
	add_child(t)
	t.timeout.connect(callback)
	return t

func _physics_process(delta: float) -> void:
	_velocity = (global_position - _last_pos) / delta
	_last_pos = global_position

func _enter_state(new_state: State) -> void:
	state = new_state
	match state:
		State.COOLDOWN:
			if cooldown_time <= 0.0:
				_on_cooldown_timeout()
				return
			_cooldown_timer.start(cooldown_time)
			animation_player.play("cooldown", -1, 1.0 / cooldown_time)
		State.RELOADING:
			if reload_time <= 0.0:
				_on_reload_timeout()
				return
			_reload_timer.start(reload_time)
			animation_player.play("reloading", -1, 1.0 / reload_time)
		State.MELEE:
			if melee_time <= 0.0:
				_on_melee_timeout()
				return
			_melee_timer.start(melee_time)
			animation_player.play("melee", -1, 1.0 / melee_time)
		State.IDLE:
			animation_player.play("RESET")

func _on_cooldown_timeout() -> void:
	if max_ammo > 0 and ammo_remaining == 0:
		_enter_state(State.RELOADING)
	else:
		_enter_state(State.IDLE)

func _on_reload_timeout() -> void:
	ammo_remaining = max_ammo
	ammo_changed.emit(ammo_remaining, max_ammo)
	_enter_state(State.IDLE)

func _on_melee_timeout() -> void:
	_enter_state(State.IDLE)

func fire(towards: Vector3) -> void:
	if state != State.IDLE: return
	if max_ammo > 0 and ammo_remaining <= 0: return
	if max_ammo > 0:
		ammo_remaining -= 1
		ammo_changed.emit(ammo_remaining, max_ammo)

	var shot_vector := (towards - muzzle.global_position).normalized()
	for i in range(projectile_quantity):
		var dir := get_spread_vector(shot_vector, projectile_spread)
		_spawn_bullet(dir * projectile_speed + _velocity)

	_enter_state(State.COOLDOWN)

func melee_attack() -> void:
	if state != State.IDLE: return
	_enter_state(State.MELEE)


func _spawn_bullet(vel: Vector3) -> void:
	var p: DamageArea = projectile.instantiate()
	p.global_transform = muzzle.global_transform
	p.velocity = vel
	p.gravity_vector = -hand.global_transform.basis.y
	p.attacker = hand.attacker
	p.damage = damage
	p.knockback = knockback
	p.knockback_direction = Vector3.FORWARD
	p.lifetime = projectile_lifetime
	get_tree().current_scene.add_child(p)

static func get_spread_vector(forward: Vector3, max_angle_deg: float) -> Vector3:
	var arbitrary := Vector3.UP if abs(forward.dot(Vector3.FORWARD)) > 0.99 else Vector3.FORWARD
	var perp := forward.cross(arbitrary).normalized()
	var random_perp := perp.rotated(forward, randf() * TAU)
	var spread_angle := acos(randf_range(cos(deg_to_rad(max_angle_deg)), 1.0))
	return forward.rotated(random_perp, spread_angle)

extends MeshInstance3D
class_name Weapon

# Hand knows character, weapon knows hand, damage areas are told character for exclusion
@export var animation_player: AnimationPlayer
@export var shot_audio: AudioEvent
@export var reload_audio: AudioEvent
@export var charge_audio: AudioEvent
@export var melee_audio: AudioEvent
@export var idle_audio: AudioEvent
@export var initial_state: State = State.IDLE
@export var idle_animation: String = "RESET"
@export var idle_animation_speed: float = 1.0

@export_group("Ranged")
@export var muzzle: Node3D
@export var projectile: PackedScene
@export var ranged_damage: float = 10.0
@export var ranged_knockback: float = 5.0
@export var projectile_speed: float = 25.0
@export var projectile_quantity: int = 1
@export var projectile_spread: float = 0.0
@export var projectile_lifetime: float = 1.0
@export var projectile_scale: float = 1.0
@export var charge_time: float = 0.0
@export var cooldown_time: float = 0.0
@export var max_ammo: int = 0
@export var reload_time: float = 0.0
@export var ranged_hits_player: bool = false
@export var ranged_hits_enemies: bool = false
@export var ranged_hits_projectiles: bool = false
@export var ranged_hits_melee: bool = false

@export_group("Melee")
@export var melee_enabled: bool = false
@export var melee_time: float = 0.5
@export var melee_cooldown_time: float = 0.3
@export var melee_areas: Array[DamageArea] = []
@export var melee_hits_player: bool = false
@export var melee_hits_enemies: bool = false
@export var melee_hits_projectiles: bool = false
@export var melee_hits_melee: bool = false

@onready var hand: Hand = get_parent()

enum State { IDLE, CHARGING, COOLDOWN, RELOADING, MELEE, MELEE_COOLDOWN }
var state: State = State.IDLE
var ammo_remaining: int

signal ammo_changed(current: int, maximum: int)

var _velocity := Vector3.ZERO
var _last_pos := Vector3.ZERO
var _charge_timer: Timer
var _cooldown_timer: Timer
var _reload_timer: Timer
var _melee_timer: Timer
var _melee_cooldown_timer: Timer
var _charge_towards_callback: Callable

var audio_player: AudioPlayer

var can_ranged: bool:
	get: return muzzle != null and projectile != null
var can_melee: bool:
	get: return melee_enabled

func _ready() -> void:
	assert(hand != null, "Weapon must be a child of a Hand node.")
	ammo_remaining = max_ammo
	_charge_timer         = _make_timer(_on_charge_timeout)
	_cooldown_timer       = _make_timer(_on_cooldown_timeout)
	_reload_timer         = _make_timer(_on_reload_timeout)
	_melee_timer          = _make_timer(_on_melee_timeout)
	_melee_cooldown_timer = _make_timer(_on_melee_cooldown_timeout)
	for area in melee_areas:
		area.attacker = hand.attacker
		area.collision_mask = _melee_mask()
	audio_player = AudioPlayer.new()
	add_child(audio_player)
	audio_player.play_event(idle_audio)
	_enter_state(initial_state)
	
	mesh = mesh.duplicate(true)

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
		State.CHARGING:
			if charge_time <= 0.0:
				_on_charge_timeout()
				return
			_charge_timer.start(charge_time)
			_play_animation("charging", 1.0 / charge_time)
			audio_player.stop_event(idle_audio)
			audio_player.play_event(charge_audio, charge_time)
		State.COOLDOWN:
			if cooldown_time <= 0.0:
				_on_cooldown_timeout()
				return
			_cooldown_timer.start(cooldown_time)
			_play_animation("cooldown", 1.0 / cooldown_time)
		State.RELOADING:
			if reload_time <= 0.0:
				_on_reload_timeout()
				return
			_reload_timer.start(reload_time)
			_play_animation("reloading", 1.0 / reload_time)
		State.MELEE:
			if melee_time <= 0.0:
				_on_melee_timeout()
				return
			_melee_timer.start(melee_time)
			_play_animation("melee", 1.0 / melee_time)
		State.MELEE_COOLDOWN:
			if melee_cooldown_time <= 0.0:
				_on_melee_cooldown_timeout()
				return
			_melee_cooldown_timer.start(melee_cooldown_time)
			_play_animation("melee_cooldown", 1.0 / melee_cooldown_time)
		State.IDLE:
			if animation_player and animation_player.has_animation(idle_animation):
				animation_player.get_animation(idle_animation).loop_mode = Animation.LOOP_LINEAR
			_play_animation(idle_animation, idle_animation_speed)

func _play_animation(anim_name: String, speed: float = 1.0) -> void:
	if animation_player and animation_player.has_animation(anim_name):
		animation_player.play(anim_name, -1, speed)

func _on_charge_timeout() -> void:
	audio_player.stop_event(charge_audio)
	var towards: Vector3
	if _charge_towards_callback.is_valid():
		towards = _charge_towards_callback.call()
	else:
		towards = muzzle.global_position + (-muzzle.global_transform.basis.z * 1000)
	_fire(towards)
	_enter_state(State.COOLDOWN)

func _on_cooldown_timeout() -> void:
	if max_ammo > 0 and ammo_remaining == 0:
		audio_player.play_event(reload_audio, reload_time)
		_enter_state(State.RELOADING)
	else:
		audio_player.play_event(idle_audio)
		_enter_state(State.IDLE)

func _on_reload_timeout() -> void:
	ammo_remaining = max_ammo
	audio_player.play_event(idle_audio)
	audio_player.stop_event(reload_audio)
	_enter_state(State.IDLE)

func _on_melee_timeout() -> void:
	audio_player.stop_event(melee_audio)
	_enter_state(State.MELEE_COOLDOWN)

func _on_melee_cooldown_timeout() -> void:
	audio_player.play_event(idle_audio)
	_enter_state(State.IDLE)

func ranged_attack(towards: Vector3, towards_callback: Callable = Callable()) -> void:
	if not can_ranged: return
	if state != State.IDLE: return
	if max_ammo > 0 and ammo_remaining <= 0: return
	audio_player.stop_event(idle_audio)
	if charge_time <= 0.0:
		_fire(towards)
		_enter_state(State.COOLDOWN)
	else:
		_charge_towards_callback = towards_callback
		_enter_state(State.CHARGING)

func _fire(towards: Vector3) -> void:
	if max_ammo > 0:
		ammo_remaining -= 1
		ammo_changed.emit(ammo_remaining, max_ammo)
	var shot_vector := (towards - muzzle.global_position).normalized()
	for i in range(projectile_quantity):
		var dir := get_spread_vector(shot_vector, projectile_spread)
		_spawn_projectile(dir * projectile_speed + _velocity)
	audio_player.play_event(shot_audio)

func melee_attack() -> void:
	if not can_melee: return
	if state != State.IDLE: return
	audio_player.stop_event(idle_audio)
	audio_player.play_event(melee_audio, melee_time)
	_enter_state(State.MELEE)

func reload() -> void:
	if state == State.RELOADING: return
	if max_ammo <= 0: return
	if ammo_remaining == max_ammo: return
	_charge_timer.stop()
	_cooldown_timer.stop()
	audio_player.stop_event(idle_audio)
	audio_player.stop_event(charge_audio)
	audio_player.play_event(reload_audio, reload_time)
	_enter_state(State.RELOADING)

func _build_mask(player: bool, enemies: bool, projectiles: bool, melee: bool) -> int:
	return (
		(1 << 0) |
		(1 << 1) * int(player) |
		(1 << 2) * int(enemies) |
		(1 << 3) * int(projectiles) |
		(1 << 4) |
		(1 << 5) * int(melee) |
		(1 << 6) |
		(1 << 7)
	)

func _ranged_mask() -> int:
	return _build_mask(ranged_hits_player, ranged_hits_enemies, ranged_hits_projectiles, ranged_hits_melee)

func _melee_mask() -> int:
	return _build_mask(melee_hits_player, melee_hits_enemies, melee_hits_projectiles, melee_hits_melee)

func _spawn_projectile(vel: Vector3) -> void:
	var p: DamageArea = projectile.instantiate()
	p.global_transform = muzzle.global_transform
	p.velocity = vel
	p.gravity_vector = -hand.global_transform.basis.y
	p.attacker = hand.attacker
	p.damage = ranged_damage
	p.knockback = ranged_knockback
	p.knockback_direction = Vector3.FORWARD
	p.lifetime = projectile_lifetime
	p.collision_mask = _ranged_mask()
	p.scale = Vector3.ONE * projectile_scale
	get_tree().current_scene.add_child(p)

static func get_spread_vector(forward: Vector3, max_angle_deg: float) -> Vector3:
	var arbitrary := Vector3.UP if abs(forward.dot(Vector3.FORWARD)) > 0.99 else Vector3.FORWARD
	var perp := forward.cross(arbitrary).normalized()
	var random_perp := perp.rotated(forward, randf() * TAU)
	var spread_angle := acos(randf_range(cos(deg_to_rad(max_angle_deg)), 1.0))
	return forward.rotated(random_perp, spread_angle)

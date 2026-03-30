extends Area3D
class_name EncounterArea

@export var prerequisites: Array[EncounterArea]
@export var wait_for_music_loop_for_doors: bool = false
@export var is_boss_fight: bool = false ## When enabled, wave 0 is the boss. It must emit next_wave_triggered and encounter_over_triggered signals to advance waves and end the encounter.

@export_category("Start")
@export var open_on_start: Array[Door]
@export var close_on_start: Array[Door]
@export var start_audio: AudioEvent

@export_category("End")
@export var open_on_end: Array[Door]
@export var close_on_end: Array[Door]
@export var end_door_delay: float
@export var end_audio: AudioEvent
@export var end_timewarp: float = 0.5
@export var end_timewarp_duration: float = 1.0
@export_flags("Bass", "Drums", "Guitar", "HiHat") var end_tension: int = 0
@export var award_heal: bool = false

var waves: Array[EncounterWave] = []
var encounter_index = -1
var audio_player: AudioPlayer
var done = false

func _ready() -> void:
	body_entered.connect(_body_entered)
	audio_player = AudioPlayer.new()
	add_child(audio_player)

func _body_entered(body: Node3D) -> void:
	if body is PlayerController and encounter_index == -1:
		for c in get_children():
			if c is EncounterWave:
				waves.append(c)

		# In boss fight mode, wire up the boss wave (wave 0) signals before
		# starting anything, so no signals are missed.
		if is_boss_fight and waves.size() > 0:
			_connect_boss_signals(waves[0])

		next_wave()

		if wait_for_music_loop_for_doors: await MusicPlayer.music_restarted

		for door in open_on_start:
			door.open()
		for door in close_on_start:
			door.close()
		audio_player.play_event(start_audio)

# ---------------------------------------------------------------------------
# Boss signal wiring
# ---------------------------------------------------------------------------

func _connect_boss_signals(boss_wave: EncounterWave) -> void:
	# EncounterWave must declare:
	#   signal next_wave_triggered
	#   signal encounter_over_triggered
	if boss_wave.has_signal("next_wave_triggered"):
		boss_wave.next_wave_triggered.connect(_on_boss_next_wave)
	else:
		push_warning("EncounterArea: is_boss_fight is true but wave 0 has no 'next_wave_triggered' signal.")

	if boss_wave.has_signal("encounter_over_triggered"):
		boss_wave.encounter_over_triggered.connect(_on_boss_encounter_over)
	else:
		push_warning("EncounterArea: is_boss_fight is true but wave 0 has no 'encounter_over_triggered' signal.")

func _on_boss_next_wave() -> void:
	# Ignore if encounter is already finished or all waves already started.
	if done: return
	if encounter_index >= len(waves) - 1: return
	next_wave()

func _on_boss_encounter_over() -> void:
	if done: return
	for prereq in prerequisites:
		if not prereq.done: return
	end_encounter()

# ---------------------------------------------------------------------------
# Wave progression
# ---------------------------------------------------------------------------

func next_wave() -> void:
	encounter_index += 1
	if encounter_index == len(waves):
		# Reached the end of the wave list.
		# In boss fight mode the encounter is ended exclusively via
		# encounter_over_triggered, so do nothing here.
		if is_boss_fight: return

		for prereq in prerequisites:
			if not prereq.done: return
		end_encounter()
	else:
		waves[encounter_index].start()

func end_encounter() -> void:
	done = true
	
	if award_heal:
		G.player.available_heals += 1

	audio_player.play_event(end_audio)
	audio_player.reparent(get_tree().current_scene)

	var tween = get_tree().create_tween()
	tween.tween_method(func(v): Engine.time_scale = v, end_timewarp, 1.0, end_timewarp_duration)

	MusicPlayer.apply_tension(end_tension)

	if is_boss_fight:
		for w in waves:
			for e in w.get_children(): if e is EnemySpawn:
				if not e.enemy_dead: e.enemy.damage(10000, Vector3.ZERO)

	get_tree().create_timer(end_door_delay).timeout.connect(func():
		for door in open_on_end:
			door.open()
		for door in close_on_end:
			door.close()
	)

func _process(_delta: float) -> void:
	if done: return
	if encounter_index == -1: return
	if encounter_index == len(waves): return

	# In boss fight mode all progression is signal-driven; never auto-advance.
	if is_boss_fight: return

	if waves[encounter_index].done():
		next_wave()

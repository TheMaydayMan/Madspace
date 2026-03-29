extends Node
class_name EncounterWave

@warning_ignore("unused_signal")
signal next_wave_triggered
@warning_ignore("unused_signal")
signal encounter_over_triggered

@export var wait_for_music_loop: bool = false
@export var delay_before_start: float = 0.0
@export var spawn_delay: float = 0.1
@export var start_audio: AudioEvent
@export_flags("Bass", "Drums", "Guitar", "HiHat") var tension: int = 0

func start() -> void:
	MusicPlayer.apply_tension(tension)
	if wait_for_music_loop: await MusicPlayer.music_restarted
	await get_tree().create_timer(delay_before_start).timeout
	get_parent().audio_player.play_event(start_audio)
	for c in get_children():
		if c is EnemySpawn:
			c.spawn_enemy()
			await get_tree().create_timer(spawn_delay).timeout

func done() -> bool:
	for c in get_children():
		if c is EnemySpawn:
			if not c.enemy_dead:
				return false
	return true

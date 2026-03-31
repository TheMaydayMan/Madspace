extends Node
const SAVE_LOCATION = "user://MADSPACE_Save.json"
const KEY = "notafraudclone"
var save_data: SaveData = SaveData.new()

func _ready() -> void:
	_load()
	_save()

func _save() -> void:
	var file = FileAccess.open_encrypted_with_pass(SAVE_LOCATION, FileAccess.WRITE, KEY)
	if not file: return
	file.store_string(JSON.stringify(save_data.data))
	file.close()

func _load() -> void:
	save_data = SaveData.new()
	if FileAccess.file_exists(SAVE_LOCATION):
		var file = FileAccess.open_encrypted_with_pass(SAVE_LOCATION, FileAccess.READ, KEY)
		var parsed = JSON.parse_string(file.get_as_text())
		if parsed != null:
			save_data.data = parsed
		file.close()

func submit_run() -> Array:
	var golds = [false, false, false, false]
	var time = G.timer
	var dmg = G.damage_taken
	var heals = G.heals_used
	var stars = G.calculate_rating()

	# Fastest time (primary: time — no tie possible)
	if time < save_data.data.fastest_time or save_data.data.fastest_time < 0:
		save_data.data.fastest_time = time
		save_data.data.fastest_damage = dmg
		save_data.data.fastest_heals = heals
		save_data.data.fastest_stars = stars
		golds[0] = true

	# Least damage taken; tie-break by time
	if dmg < save_data.data.healthiest_damage or save_data.data.healthiest_damage < 0:
		save_data.data.healthiest_time = time
		save_data.data.healthiest_damage = dmg
		save_data.data.healthiest_heals = heals
		save_data.data.healthiest_stars = stars
		golds[1] = true
	elif dmg == save_data.data.healthiest_damage:
		if time < save_data.data.healthiest_time or save_data.data.healthiest_time < 0:
			save_data.data.healthiest_time = time
			save_data.data.healthiest_damage = dmg
			save_data.data.healthiest_heals = heals
			save_data.data.healthiest_stars = stars
			golds[1] = true

	# Least heals used; tie-break by time
	if heals < save_data.data.leastheals_heals or save_data.data.leastheals_heals < 0:
		save_data.data.leastheals_time = time
		save_data.data.leastheals_damage = dmg
		save_data.data.leastheals_heals = heals
		save_data.data.leastheals_stars = stars
		golds[2] = true
	elif heals == save_data.data.leastheals_heals:
		if time < save_data.data.leastheals_time or save_data.data.leastheals_time < 0:
			save_data.data.leastheals_time = time
			save_data.data.leastheals_damage = dmg
			save_data.data.leastheals_heals = heals
			save_data.data.leastheals_stars = stars
			golds[2] = true

	# Best rating; tie-break by time
	if stars > save_data.data.stars_stars:
		save_data.data.stars_time = time
		save_data.data.stars_damage = dmg
		save_data.data.stars_heals = heals
		save_data.data.stars_stars = stars
		golds[3] = true
	elif stars == save_data.data.stars_stars:
		if time < save_data.data.stars_time or save_data.data.stars_time < 0:
			save_data.data.stars_time = time
			save_data.data.stars_damage = dmg
			save_data.data.stars_heals = heals
			save_data.data.stars_stars = stars
			golds[3] = true
	
	if dmg == 0:
		golds[1] = true
	if heals == 0:
		golds[2] = true
	if stars == 6:
		golds[3] = true

	_save()
	return golds

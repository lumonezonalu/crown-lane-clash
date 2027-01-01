class_name SaveManager
extends RefCounted

## Persistent local profile storage for Crown Lane Clash.
## Defaults to user://crown_lane_clash_save.json; can be overridden via
## SaveManager.save_path or SaveManager.new(custom_path) for isolated tests.

static var save_path: String = "user://crown_lane_clash_save.json"


func _init(custom_path: String = "") -> void:
	if not custom_path.is_empty():
		save_path = custom_path


static func get_default_data() -> Dictionary:
	return {
		"best_crowns": 0,
		"wins": 0,
		"losses": 0,
		"draws": 0,
		"win_streak": 0,
		"best_streak": 0,
		"games_played": 0,
		"muted": false,
	}


static func load_data() -> Dictionary:
	var result: Dictionary = get_default_data()
	if not FileAccess.file_exists(save_path):
		return result

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return result

	var raw_text: String = file.get_as_text()
	file.close()
	if raw_text.strip_edges().is_empty():
		return result

	var json: JSON = JSON.new()
	if json.parse(raw_text) != OK:
		return result
	if not (json.data is Dictionary):
		return result

	var parsed: Dictionary = json.data
	result["best_crowns"] = clampi(int(parsed.get("best_crowns", 0)), 0, 3)
	result["wins"] = maxi(0, int(parsed.get("wins", 0)))
	result["losses"] = maxi(0, int(parsed.get("losses", 0)))
	result["draws"] = maxi(0, int(parsed.get("draws", 0)))
	result["win_streak"] = maxi(0, int(parsed.get("win_streak", 0)))
	result["best_streak"] = maxi(0, int(parsed.get("best_streak", 0)))
	result["games_played"] = maxi(0, int(parsed.get("games_played", 0)))
	result["muted"] = bool(parsed.get("muted", false))
	return result


static func save_data(data: Dictionary) -> bool:
	var clean: Dictionary = get_default_data()
	clean["best_crowns"] = clampi(int(data.get("best_crowns", 0)), 0, 3)
	clean["wins"] = maxi(0, int(data.get("wins", 0)))
	clean["losses"] = maxi(0, int(data.get("losses", 0)))
	clean["draws"] = maxi(0, int(data.get("draws", 0)))
	clean["win_streak"] = maxi(0, int(data.get("win_streak", 0)))
	clean["best_streak"] = maxi(0, int(data.get("best_streak", 0)))
	clean["games_played"] = maxi(0, int(data.get("games_played", 0)))
	clean["muted"] = bool(data.get("muted", false))

	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(clean, "\t"))
	file.close()
	return true


static func record_match(won: bool, draw: bool, player_crowns: int) -> Dictionary:
	var data: Dictionary = load_data()
	var crowns: int = clampi(player_crowns, 0, 3)
	data["games_played"] = int(data["games_played"]) + 1

	if draw:
		data["draws"] = int(data["draws"]) + 1
		data["win_streak"] = 0
	elif won:
		data["wins"] = int(data["wins"]) + 1
		var new_streak: int = int(data["win_streak"]) + 1
		data["win_streak"] = new_streak
		if new_streak > int(data["best_streak"]):
			data["best_streak"] = new_streak
	else:
		data["losses"] = int(data["losses"]) + 1
		data["win_streak"] = 0

	if crowns > int(data["best_crowns"]):
		data["best_crowns"] = crowns

	save_data(data)
	return data


static func set_muted(is_muted_val: bool) -> void:
	var data: Dictionary = load_data()
	data["muted"] = is_muted_val
	save_data(data)


static func is_muted() -> bool:
	return bool(load_data().get("muted", false))


static func reset_data() -> Dictionary:
	var defaults: Dictionary = get_default_data()
	save_data(defaults)
	return defaults

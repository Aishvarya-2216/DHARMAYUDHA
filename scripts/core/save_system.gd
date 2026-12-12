extends Node
## SAVE & PROGRESSION (autoload "SaveSystem") — local user:// JSON, no account/DB.
const PATH := "user://dharmayudha_save.json"
var data: Dictionary = {}

func _ready() -> void:
	load_game()

func defaults() -> Dictionary:
	return {
		"version": 1,
		"campaign": {"current_chapter": 1, "completed_chapters": [], "objective": 0},
		"unlocked": ["rama", "ravana"],
		"stats": {"matches": 0, "wins": 0, "losses": 0, "kos": 0, "max_survival_waves": 0, "arcade_wins": 0},
		"history": [],
		"settings": {},
	}

func load_game() -> void:
	data = defaults()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				for k in parsed.keys():
					data[k] = parsed[k]
				if not data.has("campaign"):
					data["campaign"] = defaults()["campaign"]
				if not data.has("stats"):
					data["stats"] = defaults()["stats"]

func save_game() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))

func record_match(winner_name: String, loser_name: String, mode: String, p1_won: bool) -> void:
	var s: Dictionary = data.get("stats", {})
	s["matches"] = int(s.get("matches", 0)) + 1
	if p1_won:
		s["wins"] = int(s.get("wins", 0)) + 1
	else:
		s["losses"] = int(s.get("losses", 0)) + 1
	s["kos"] = int(s.get("kos", 0)) + 1
	data["stats"] = s
	var h: Array = data.get("history", [])
	h.append({"winner": winner_name, "loser": loser_name, "mode": mode})
	if h.size() > 50:
		h = h.slice(h.size() - 50)
	data["history"] = h
	save_game()

func set_checkpoint(chapter: int, objective: int) -> void:
	data["campaign"] = {"current_chapter": chapter, "completed_chapters": data.get("campaign", {}).get("completed_chapters", []), "objective": objective}
	save_game()

func complete_chapter(chapter: int) -> void:
	var c: Dictionary = data.get("campaign", {"completed_chapters": []})
	var done: Array = c.get("completed_chapters", [])
	if not done.has(chapter):
		done.append(chapter)
	c["completed_chapters"] = done
	c["current_chapter"] = mini(chapter + 1, 10)
	c["objective"] = 0
	data["campaign"] = c
	save_game()

func get_chapter() -> int:
	return int(data.get("campaign", {}).get("current_chapter", 1))

func get_objective() -> int:
	return int(data.get("campaign", {}).get("objective", 0))

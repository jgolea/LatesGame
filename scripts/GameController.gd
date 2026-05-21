extends Node

# =========================================================
# GLOBAL GAME DATA
# =========================================================

var anxiety: float = 0.0
var target_anxiety: float = 0.0

var current_level: int = 1
var player = null


# =========================================================
# ANXIETY SYSTEM
# =========================================================

func add_anxiety(amount: float) -> void:
	target_anxiety = clamp(
		target_anxiety + amount,
		-1.0,
		1.0
	)


func reduce_anxiety(amount: float) -> void:
	target_anxiety = clamp(
		target_anxiety - amount,
		-1.0,
		1.0
	)

func reset_anxiety() -> void:
	anxiety = 0.0
	target_anxiety = 0.0

func is_anxiety_maxed() -> bool:
	return target_anxiety >= 1.0


func is_anxiety_cleared() -> bool:
	return target_anxiety <= -1.0


# =========================================================
# SAVE SYSTEM
# =========================================================

func save_progress() -> void:
	if player == null:
		return

	var data = {
		"scene": get_tree().current_scene.scene_file_path,

		"player_position": {
			"x": player.global_position.x,
			"y": player.global_position.y
		},

		"anxiety": anxiety,
		"target_anxiety": target_anxiety,
		"level": current_level
	}

	SaveManager.save_game(data)


func load_progress() -> bool:
	var data := SaveManager.load_game()

	if data.is_empty():
		return false

	anxiety = float(data.get("anxiety", 0.0))
	target_anxiety = float(data.get("target_anxiety", 0.0))
	current_level = int(data.get("level", 1))

	return true

class_name Act1
extends Node

const INTRO_SCENE := "res://scenes/act1/intro/intro_cutscene.tscn"
const GAMEPLAY_SCENE := "res://scenes/act1/gameplay/minigame1.tscn"

@onready var scene_container = $Current_Scene

var current_scene: Node = null
var intro_played := false

func _ready():
	# If continuing from a save that already passed intro, skip it
	var save_data = GameData.loaded_save
	if save_data.get("intro_done", false):
		intro_played = true
		_load_scene(GAMEPLAY_SCENE)
	else:
		_load_scene(INTRO_SCENE)

func _load_scene(scene_path: String) -> void:
	if current_scene:
		current_scene.queue_free()
		current_scene = null

	var packed: PackedScene = load(scene_path)
	if packed == null:
		push_error("Act1: Failed to load scene: " + scene_path)
		return

	current_scene = packed.instantiate()
	scene_container.add_child(current_scene)

	if scene_path == INTRO_SCENE:
		if current_scene.has_signal("cutscene_finished"):
			current_scene.cutscene_finished.connect(_on_intro_finished)
		else:
			push_warning("Act1: intro_cutscene.tscn has no 'cutscene_finished' signal.")

func _on_intro_finished() -> void:
	intro_played = true

	# Save progress so Continue skips intro
	var updated_save := {
		"scene": "res://scenes/act1/act1.tscn",
		"intro_done": true
	}
	SaveManager.save_game(updated_save)
	GameData.loaded_save = updated_save

	_load_scene(GAMEPLAY_SCENE)

extends CanvasLayer

@onready var dialogue_label = $Dialogue/VBoxContainer/ColorRect/RichTextLabel
@onready var panel_container = $PanelContainer
@onready var progress_bar = $Dialogue/VBoxContainer/ColorRect/ProgressBar

var is_transitioning := false
var text_queue: Array = []
var waiting_for_enter := false
var accept_cooldown := false


func _ready():
	dialogue_label.bbcode_enabled = true
	panel_container.hide()
	progress_bar.hide()  # hide bar during narration
	_set_player_movement(false)  # freeze player on start
	start_scene()


func start_scene():
	show()
	start_narration([
		["Narration", "...Huh?"],
		["Narration", "Mia's not here?"],
		["Narration", "She's usually waiting for me..."],
	])

func start_narration(lines: Array):
	text_queue = lines
	waiting_for_enter = true
	_next_line()

func _process(_delta):
	if is_transitioning:
		return
	if waiting_for_enter and not accept_cooldown and Input.is_action_just_pressed("ui_accept"):
		_next_line()


func _next_line():
	if is_transitioning:
		return

	if text_queue.is_empty():
		waiting_for_enter = false
		_on_narration_finished()
		return

	var line = text_queue.pop_front()
	is_transitioning = true
	update_dialogue(line[0], line[1])
	await get_tree().create_timer(1.6).timeout
	is_transitioning = false


func _on_narration_finished():
	hide()
	progress_bar.show()  # show bar only when gameplay starts
	_set_player_movement(true)  # unfreeze player only after narration ends
	# TODO: Start gameplay — randomly place Mia, start search timer


func on_player_found_mia():
	_set_player_movement(false)
	progress_bar.hide()
	# TODO: stop search timer
	start_narration([
		["Narration", "There she is..."],
		["Narration", "She looks relieved to see a familiar face."],
	])
	# TODO: after narration, transition to next scene or cutscene


func on_search_failed():
	_set_player_movement(false)
	progress_bar.hide()
	# TODO: GlobalAnxiety.add_anxiety(0.20) — add this once global anxiety script exists
	start_narration([
		["Narration", "I couldn't find her in time..."],
		["Narration", "She's been alone this whole time. I should have looked harder."],
	])
	# TODO: after narration, transition to failure outcome or continue scene with consequence


func _set_player_movement(enabled: bool):
	var players = get_tree().get_nodes_in_group("player")
	for player in players:
		player.set_process_input(enabled)
		player.set_physics_process(enabled)


func update_dialogue(character_name: String, text: String):
	if character_name == "Narration":
		dialogue_label.parse_bbcode("[color=gray]" + text + "[/color]")
	else:
		var color = "white"
		match character_name:
			"Alex": color = "cyan"
			"Mia":  color = "pink"
		dialogue_label.parse_bbcode("[color=" + color + "]" + character_name + ":[/color] " + text)

	dialogue_label.visible_ratio = 0.0
	var tween = create_tween()
	tween.tween_property(dialogue_label, "visible_ratio", 1.0, 1.5)

extends CanvasLayer

signal narration_finished

const CHAR_READ_RATE = 0.0009
const NEXT_SCENE := "res://scenes/act1/gameplay/phelan_walking.tscn"

@onready var fade_rect = $Fade
@onready var textbox_container = $TextboxContainer
@onready var start_symbol = $TextboxContainer/MarginContainer/HBoxContainer/Start
@onready var end_symbol = $TextboxContainer/MarginContainer/HBoxContainer/End
@onready var label = $TextboxContainer/MarginContainer/HBoxContainer/Label

@onready var game = get_tree().current_scene.get_node("Game")

@onready var bg1 = game.get_node("BG_1")
@onready var bg2 = game.get_node("BG_2")
@onready var bg3 = game.get_node("BG_3")
@onready var bg4 = game.get_node("BG_4")

enum State { READY, READING, FINISHED }

var current_state = State.READY
var text_queue: Array[String] = []
var tween
var current_text = ""
var line_index := 0

var bg_map = [
	0, 0,
	1, 1,
	2, 2, 2,
	3
]

func _ready():
	fade_rect.modulate.a = 1.0

	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.8)

	hide_textbox()
	_fill_narration()

	update_background(0)

func _fill_narration():
	queue_text("The room is quiet. Morning light slowly fills Alex’s room through the window.")
	queue_text("An alarm has already gone off. Another school day begins.")
	queue_text("Alex is already dressed and ready.")
	queue_text("She checks her bag carefully. Everything is in place.")
	queue_text("Her phone lights up. A message from Mia.")
	queue_text("She reads it, then sets it aside.")
	queue_text("The morning feels calm... almost too calm.")
	queue_text("Alex takes one last look around her room, then leaves.")


func queue_text(t: String):
	text_queue.append(t)

func _process(_delta):
	match current_state:

		State.READY:
			if text_queue.size() > 0:
				display_text()

		State.READING:
			if Input.is_action_just_pressed("ui_accept"):
				if tween:
					tween.kill()

				label.text = current_text
				end_symbol.text = "v"
				current_state = State.FINISHED

		State.FINISHED:
			if Input.is_action_just_pressed("ui_accept"):

				line_index += 1

				if line_index < bg_map.size():
					update_background(bg_map[line_index])

				if text_queue.is_empty():
					hide_textbox()
					go_to_next_scene()
				else:
					current_state = State.READY
					hide_textbox()

func display_text():
	var next_text = text_queue.pop_front()
	current_text = next_text

	label.text = ""
	start_symbol.text = "*"
	end_symbol.text = ""

	current_state = State.READING
	show_textbox()

	if tween:
		tween.kill()

	tween = create_tween()

	for i in range(next_text.length()):
		tween.tween_callback(func():
			label.text = next_text.substr(0, i + 1)
		).set_delay(i * CHAR_READ_RATE)

	tween.finished.connect(_on_tween_finished, CONNECT_ONE_SHOT)


func _on_tween_finished():
	end_symbol.text = "v"
	current_state = State.FINISHED

func update_background(index: int):
	bg1.visible = false
	bg2.visible = false
	bg3.visible = false
	bg4.visible = false

	match index:
		0:
			bg1.visible = true
		1:
			bg2.visible = true
		2:
			bg3.visible = true
		3:
			bg4.visible = true

func go_to_next_scene():
	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "modulate:a", 1.0, 0.8)

	fade_tween.tween_callback(func():
		get_tree().change_scene_to_file(NEXT_SCENE)
	)

func show_textbox():
	textbox_container.show()

func hide_textbox():
	start_symbol.text = ""
	end_symbol.text = ""
	label.text = ""
	textbox_container.hide()

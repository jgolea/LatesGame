extends CanvasLayer

signal narration_finished

const CHAR_READ_RATE = 0.0009
const NEXT_SCENE := "res://scenes/act1/gameplay/Main.tscn"

@onready var fade_rect = $Fade
@onready var textbox_container = $TextboxContainer
@onready var start_symbol = $TextboxContainer/MarginContainer/HBoxContainer/Start
@onready var end_symbol = $TextboxContainer/MarginContainer/HBoxContainer/End
@onready var label = $TextboxContainer/MarginContainer/HBoxContainer/Label

@onready var game = get_tree().current_scene.get_node("Game")

@onready var bg1 = game.get_node("BG_1")
@onready var bg2 = game.get_node("BG_2")
@onready var bg3 = game.get_node("BG_3")

enum State { READY, READING, FINISHED }

var current_state = State.READY
var text_queue: Array[String] = []
var tween
var current_text = ""
var line_index := 0

# Maps each line index to a background state
# Lines 0-1 use BG_1, Lines 2-3 use BG_2, Lines 4-6 use BG_3, Line 7 uses BG_4
var bg_map = [
	0, 0,
	1, 1,
	2, 2, 2, 2,
]

func _ready():
	fade_rect.modulate.a = 1.0

	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.8)

	hide_textbox()
	_fill_narration()

	update_background(0)

func _fill_narration():
	# --- BG_1: Mia recovering from panic attack ---
	queue_text("Mia is now slowly but surely recovering, her breathing settling down after the intense panic attack.")
	queue_text("Alex's calm, steady guidance had been exactly what she needed to pull through the worst of it.")
	
	# --- BG_2: Moving to the peaceful location ---
	queue_text("Remembering a quiet spot nearby where Mia might feel more comfortable, Alex turns to her with a reassuring smile.")
	queue_text("She asks Mia to follow her, promising a peaceful, uncrowded space where she can finally relax.")
	
	# --- BG_3 & BG_4: Placeholder lines for remaining background transitions ---
	queue_text("They begin walking together, leaving the heavy atmosphere behind them.")
	queue_text("The noise of the campus fades away into a gentle breeze.")
	queue_text("Step by step, the tension begins to lift.")
	queue_text("Ahead, the quiet sanctuary comes into view.")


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
	
	match index:
		0:
			bg1.visible = true
		1:
			bg2.visible = true
		2:
			bg3.visible = true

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

extends CanvasLayer

signal narration_finished

const CHAR_READ_RATE = 0.0009
const NEXT_SCENE := "res://scenes/act1/gameplay/phelan&dolan_findingmia.tscn"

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
@onready var bg5 = game.get_node("BG_5")
@onready var bg6 = game.get_node("BG_6")
@onready var bg7 = game.get_node("BG_7")


enum State { READY, READING, FINISHED }

var current_state = State.READY
var text_queue: Array[String] = []
var tween
var current_text = ""
var line_index := 0

var bg_map = [
	0, 0, 0, 
	1,       
	2,       
	3, 3, 3, 
	4,       
	5,       
	6, 6, 6, 6 
]

func _ready():
	fade_rect.modulate.a = 1.0

	var fade_tween = create_tween()
	fade_tween.tween_property(fade_rect, "modulate:a", 0.0, 0.8)

	hide_textbox()
	_fill_narration()

	update_background(0)

func _fill_narration():
	queue_text("Alex continued with the next class of the day, quietly listening as the professor discussed the lesson in front of the room.")
	queue_text("The classroom felt normal and peaceful. Students listened carefully while pages of notebooks slowly filled with notes.")
	queue_text("Alex stayed focused on the discussion, trying her best to keep up with everything being taught.")
	
	queue_text("As the discussion continued, Alex became more active in class. She answered some of the professor’s questions and participated in the activities together with her classmates.")
	queue_text("For a moment, everything felt like part of her usual routine. Just another ordinary day at school.")
	
	queue_text("Meanwhile, Mia continued struggling with her surroundings. The pressure from the things happening around her slowly weighed on her mind.")
	queue_text("She tried to stay focused in class, but the stress and overwhelming thoughts in her head made it difficult for her to stay calm.")
	queue_text("Even so, Mia kept trying to push herself through the day without letting her feelings get through her.")
	
	queue_text("The school bell suddenly rang, signaling the start of lunchtime.")
	queue_text("Students quickly began leaving their classrooms as conversations filled the hallways.")
	queue_text("Mia quietly stood from her seat, planning to meet Alex outside her classroom like usual.")
	queue_text("But before she could reach Alex’s room, the overwhelming feeling in her chest became too much for her to handle.")
	queue_text("She stopped somewhere along the building’s hallway, trying to steady her breathing while avoiding attention from the other students passing by.")
	queue_text("Mia stayed there silently for a moment, doing her best to calm herself down before anyone could notice the anxiety slowly taking over her.")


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
	bg5.visible = false
	bg6.visible = false
	bg7.visible = false

	match index:
		0:
			bg1.visible = true
		1:
			bg2.visible = true
		2:
			bg3.visible = true
		3:
			bg4.visible = true
		4:
			bg5.visible = true
		5:
			bg6.visible = true
		6:
			bg7.visible = true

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

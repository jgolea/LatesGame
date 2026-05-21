class_name MainMenu
extends Control

@onready var title_text = $TitleScreen
@onready var buttons = $MarginContainer/HBoxContainer/VBoxContainer

@onready var start_button = $MarginContainer/HBoxContainer/VBoxContainer/Start as TextureButton
@onready var settings_button = $MarginContainer/HBoxContainer/VBoxContainer/Settings as TextureButton
@onready var continue_button = $MarginContainer/HBoxContainer/VBoxContainer/Continue as TextureButton

@onready var settings_overlay = $Settings
@onready var back_button = $Settings/BackButton as TextureButton

@onready var quit_button = $MarginContainer/HBoxContainer/VBoxContainer/Quit as TextureButton
@onready var quit_overlay = $Quit
@onready var quit_yes = $Quit/MarginContainer/VBoxContainer/CenterContainer/HBoxContainer/Yes_Button as Button
@onready var quit_no = $Quit/MarginContainer/VBoxContainer/CenterContainer/HBoxContainer/No_Button as Button

const ACT1_SCENE := "res://scenes/act1/intro/intro_scene.tscn"
var fade_started = false

func _ready():
	get_tree().paused = false
	update_continue_state()
	
	settings_overlay.visible = false
	quit_overlay.visible = false

	settings_overlay.modulate.a = 0	
	title_text.modulate.a = 0
	buttons.modulate.a = 0
	quit_overlay.modulate.a = 0
	
	set_menu_buttons_enabled(false)

	handle_connecting_signals()	
	
	await get_tree().create_timer(1.0).timeout
	_fade_in_ui()

func update_continue_state():
	continue_button.disabled = not SaveManager.save_exists()

func _fade_in_ui():
	if fade_started:
		return
		
	fade_started = true
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	tween.tween_property(title_text,"modulate:a",1.0,0.6)
	tween.tween_interval(0.2)
	tween.tween_property(buttons,"modulate:a",1.0,0.6)
	
	tween.tween_callback(func():
		set_menu_buttons_enabled(true)
	)
	
func on_start_pressed() -> void:
	set_menu_buttons_enabled(false)

	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	tween.tween_property(title_text, "modulate:a", 0.0, 1.2)
	tween.parallel().tween_property(buttons, "modulate:a", 0.0, 1.2)

	tween.tween_callback(func():
		start_button.disabled = true
	)

	tween.tween_callback(func():
		var initial_save := {
			"scene": ACT1_SCENE
		}
		SaveManager.save_game(initial_save)
		GameData.loaded_save = initial_save
	)

	tween.tween_callback(func():
		get_tree().change_scene_to_file(ACT1_SCENE)
	)

func on_continue_pressed() -> void:
	var save_data = SaveManager.load_game()  # FIX: load once, reuse

	if save_data.is_empty():
		push_error("Save file missing or corrupted.")
		return

	GameData.loaded_save = save_data  # FIX: was calling load_game() a second time

	var target_scene = save_data.get("scene", ACT1_SCENE)
	get_tree().change_scene_to_file(target_scene)
	
func on_settings_pressed() -> void:
	set_menu_buttons_enabled(false)
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	tween.tween_property(title_text, "modulate:a", 0.0, 0.3)
	tween.parallel().tween_property(buttons, "modulate:a", 0.0, 0.3)
	
	tween.tween_callback(func():
		title_text.visible = false
		buttons.visible = false
		settings_overlay.visible = true
	)
	
	tween.tween_property(settings_overlay, "modulate:a", 1.0, 0.4)
	
func on_quit_pressed() -> void:
	set_menu_buttons_enabled(false)
	title_text.visible = false
	buttons.visible = false
	
	quit_overlay.visible = true
	quit_overlay.modulate.a = 0
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(quit_overlay, "modulate:a", 1.0, 0.25)

func on_quit_yes() -> void:
	print(ProjectSettings.globalize_path("user://"))
	get_tree().quit()
	
func on_quit_no() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	tween.tween_property(quit_overlay, "modulate:a", 0.0, 0.2)
	
	tween.tween_callback(func():	
		quit_overlay.visible = false
		title_text.visible = true
		buttons.visible = true
		set_menu_buttons_enabled(true)
	)
	
	tween.tween_property(title_text, "modulate:a", 1.0, 0.3)
	tween.parallel().tween_property(buttons, "modulate:a", 1.0, 0.3)
	
func on_back_pressed() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	tween.tween_property(settings_overlay, "modulate:a", 0.0, 0.3)

	tween.tween_callback(func():
		settings_overlay.visible = false

		title_text.visible = true
		buttons.visible = true
	)

	tween.tween_property(title_text, "modulate:a", 1.0, 0.4)
	tween.parallel().tween_property(buttons, "modulate:a", 1.0, 0.4)

	tween.tween_callback(func():
		set_menu_buttons_enabled(true)
	)
	
func handle_connecting_signals() -> void:
	start_button.button_down.connect(on_start_pressed)
	continue_button.button_down.connect(on_continue_pressed)
	settings_button.button_down.connect(on_settings_pressed)
	quit_button.button_down.connect(on_quit_pressed)
	back_button.button_down.connect(on_back_pressed)
	quit_yes.button_down.connect(on_quit_yes)
	quit_no.button_down.connect(on_quit_no)

func set_menu_buttons_enabled(enabled: bool) -> void:
	start_button.disabled = not enabled
	settings_button.disabled = not enabled
	quit_button.disabled = not enabled
	# FIX: continue_button must respect both the enabled state AND save existence
	continue_button.disabled = not enabled or not SaveManager.save_exists()

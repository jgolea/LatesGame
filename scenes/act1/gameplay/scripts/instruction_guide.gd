extends CanvasLayer

@onready var objectives_label = $GameObj/MarginContainer/RichTextLabel
@onready var panel = $GameObj

var can_close := false
var is_closing := false
var fade_speed := 2.5

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame

	if objectives_label == null:
		push_error("RichTextLabel not found — check node path!")
		return

	panel.modulate = Color(1, 1, 1, 1)

	objectives_label.parse_bbcode("""[ul]
Help your friend Mia survive the school day by managing her anxiety.
Keep Mia calm and prevent her from becoming overwhelmed.
Complete minigames to help her relax and reduce her anxiety.
Choose supportive dialogue options that comfort Mia and avoid making her anxiety worse.
Guide Mia through the entire school day without her anxiety reaching a critical level.
[/ul]""")

	get_tree().paused = true
	can_close = true

func _unhandled_key_input(event):
	if can_close and event.pressed and event.keycode == KEY_ENTER:
		can_close = false
		is_closing = true
		get_viewport().set_input_as_handled()

func _process(delta):
	if is_closing:
		panel.modulate.a -= fade_speed * delta
		if panel.modulate.a <= 0:
			get_tree().paused = false
			queue_free()

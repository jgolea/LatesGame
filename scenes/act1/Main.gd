extends Node2D
 
# ── Constants ──────────────────────────────────────────────────────────────
const SCREEN_W      := 2400
const SCREEN_H      := 1350
const BPM_MIN       := 40.0
const BPM_MAX       := 180.0
const SAFE_MIN      := 60.0
const SAFE_MAX      := 100.0
const BALL_X        := 320.0
const BALL_RADIUS   := 48.0
const DANGER_LIMIT  := 2.2
const BREATHE_CD    := 0.6
const WIN_DURATION  := 20.0
const MAX_LEVELS    := 3
 
# Points awarded for surviving each level
const LEVEL_POINTS      := [10, 30, 60]
# Points deducted for failing each level (index 0 = Level 1, etc.)
const LEVEL_FAIL_DEDUCT := [0, 10, 40]
# Low Score Assistance threshold and bonus
const LSA_THRESHOLD     := 20
const LSA_BONUS         := 10
 
# Base speed per level: fast -> really fast -> super fast (but survivable)
const LEVEL_BASE_SPEED : Array[float] = [5.5, 8.5, 12.0]
# Random speed variance added on top per stressor
const LEVEL_SPEED_VAR  : Array[float] = [1.0, 1.5,  2.0]
 
# BPM hits raised so recovery takes longer after getting struck
const STRESSOR_TYPES := [
	{ "label": "Deadline",     "color": Color(0.886, 0.294, 0.290), "bpm_hit": 20.0, "w": 270.0, "h": 105.0 },
	{ "label": "Notification", "color": Color(0.937, 0.624, 0.153), "bpm_hit": 12.0, "w": 338.0, "h": 105.0 },
	{ "label": "Conflict",     "color": Color(0.831, 0.325, 0.494), "bpm_hit": 24.0, "w": 248.0, "h": 105.0 },
	{ "label": "News",         "color": Color(0.878, 0.478, 0.251), "bpm_hit": 10.0, "w": 203.0, "h": 105.0 },
	{ "label": "Overwhelm",    "color": Color(0.604, 0.247, 0.812), "bpm_hit": 30.0, "w": 315.0, "h": 105.0 },
]
 
# ── Game state ─────────────────────────────────────────────────────────────
enum State { IDLE, PLAYING, GAME_OVER }
var state : State = State.IDLE
 
var bpm         := 72.0
var score       := 0          # accumulated total score
var lives       := 3
var level       := 1
var elapsed     := 0.0
var danger_time := 0.0
var level_timer := 0.0
var spawn_timer := 0.0
var click_cd    := 0.0
var ball_y      := 0.0
var ball_vy     := 0.0
 
# Which level the player just failed (set in _end_game, read in fading_text)
var failed_level := 0
 
# Tracks which levels have been completed (for accumulated display)
var levels_completed : Array = [false, false, false]
 
# Fade-to-black state
var fade_alpha  := 0.0
var fading_out  := false
# Text hold + fade-out phase
var text_hold   := 0.0
var text_alpha  := 1.0
var fading_text := false
 
var stressors        : Array = []
var particles        : Array = []
var breath_particles : Array = []
 
# ── HUD nodes ──────────────────────────────────────────────────────────────
var lbl_bpm   : Label
var lbl_score : Label
var lbl_lives : Label
var lbl_level : Label
var lbl_msg   : Label
var lbl_pts_breakdown : Label   # shows accumulated points per level
var overlay   : ColorRect
var lbl_title : Label
var lbl_sub   : Label
var btn_start : Button
 
# ── Colors ─────────────────────────────────────────────────────────────────
const C_BG     := Color(0.04,  0.04,  0.08,  1.0)
const C_PANEL  := Color(0.06,  0.06,  0.10,  0.97)
const C_SAFE   := Color(0.114, 0.620, 0.459)
const C_DANGER := Color(0.886, 0.294, 0.290)
const C_CALM   := Color(0.216, 0.541, 0.867)
const C_BREATH := Color(0.365, 0.792, 0.647)
const C_DIM    := Color(0.55,  0.55,  0.65,  1.0)
const C_WHITE  := Color(1.0,   1.0,   1.0,   1.0)
const C_GOLD   := Color(1.0,   0.84,  0.0,   1.0)
 
# ── _ready ─────────────────────────────────────────────────────────────────
func _ready() -> void:
	ball_y = bpm_to_y(72.0)
 
	var hud := CanvasLayer.new()
	add_child(hud)
 
	# Top panel
	var panel_h := 165
	var panel := ColorRect.new()
	panel.color    = C_PANEL
	panel.size     = Vector2(SCREEN_W, panel_h)
	panel.position = Vector2(0, 0)
	hud.add_child(panel)
 
	var sep := ColorRect.new()
	sep.color    = Color(1, 1, 1, 0.07)
	sep.size     = Vector2(SCREEN_W, 2)
	sep.position = Vector2(0, panel_h - 1)
	panel.add_child(sep)
 
	var hbox := HBoxContainer.new()
	hbox.position = Vector2(30, 10)
	hbox.size     = Vector2(SCREEN_W - 60, panel_h - 20)
	hbox.add_theme_constant_override("separation", 80)
	panel.add_child(hbox)
 
	lbl_bpm   = _make_stat(hbox, "BPM",   "72",  Color(0.95, 0.95, 1.0))
	lbl_score = _make_stat(hbox, "SCORE", "0",   Color(0.95, 0.95, 1.0))
	lbl_lives = _make_stat(hbox, "LIVES", "♥♥♥", C_DANGER)
	lbl_level = _make_stat(hbox, "LEVEL", "1",   Color(0.95, 0.95, 1.0))
 
	# Points breakdown label — shows accumulated level scores in the HUD
	lbl_pts_breakdown = Label.new()
	lbl_pts_breakdown.text = ""
	lbl_pts_breakdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_pts_breakdown.add_theme_font_size_override("font_size", 26)
	lbl_pts_breakdown.add_theme_color_override("font_color", C_GOLD)
	lbl_pts_breakdown.position = Vector2(30, panel_h + 8)
	lbl_pts_breakdown.size     = Vector2(SCREEN_W - 60, 48)
	hud.add_child(lbl_pts_breakdown)
 
	# Bottom hint
	lbl_msg = Label.new()
	lbl_msg.text = "Press Start to play"
	lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_msg.position = Vector2(0, SCREEN_H - 64)
	lbl_msg.size     = Vector2(SCREEN_W, 56)
	lbl_msg.add_theme_font_size_override("font_size", 36)
	lbl_msg.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	hud.add_child(lbl_msg)
 
	# Overlay (start / game-over screen)
	overlay = ColorRect.new()
	overlay.color    = Color(0, 0, 0, 0.72)
	overlay.position = Vector2(0, 0)
	overlay.size     = Vector2(SCREEN_W, SCREEN_H)
	hud.add_child(overlay)
 
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.position  = Vector2(0, SCREEN_H * 0.5 - 260)
	vbox.size      = Vector2(SCREEN_W, 520)
	vbox.add_theme_constant_override("separation", 30)
	overlay.add_child(vbox)
 
	lbl_title = Label.new()
	lbl_title.text = "Heart Rate Manager"
	lbl_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_title.add_theme_font_size_override("font_size", 90)
	lbl_title.add_theme_color_override("font_color", C_WHITE)
	vbox.add_child(lbl_title)
 
	lbl_sub = Label.new()
	lbl_sub.text = "Dodge stressors  •  Click to breathe  •  Stay in the safe zone"
	lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sub.add_theme_font_size_override("font_size", 42)
	lbl_sub.add_theme_color_override("font_color", Color(0.65, 0.65, 0.75))
	vbox.add_child(lbl_sub)
 
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(spacer)
 
	btn_start = Button.new()
	btn_start.text = "Start Game"
	btn_start.custom_minimum_size = Vector2(500, 120)
	btn_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_start.add_theme_font_size_override("font_size", 52)
	btn_start.pressed.connect(_on_start_pressed)
	vbox.add_child(btn_start)
 
	queue_redraw()
 
func _make_stat(parent: Control, caption: String, value: String, val_color: Color) -> Label:
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(260, 0)
	parent.add_child(vb)
 
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 28)
	cap.add_theme_color_override("font_color", C_DIM)
	vb.add_child(cap)
 
	var val := Label.new()
	val.text = value
	val.add_theme_font_size_override("font_size", 68)
	val.add_theme_color_override("font_color", val_color)
	vb.add_child(val)
 
	return val
 
# ── Input ──────────────────────────────────────────────────────────────────
func _input(event: InputEvent) -> void:
	if state != State.PLAYING:
		return
	if event is InputEventMouseButton:
		var mbe := event as InputEventMouseButton
		if mbe.pressed and mbe.button_index == MOUSE_BUTTON_LEFT:
			_do_breathe(mbe.position)
	elif event is InputEventScreenTouch:
		var ste := event as InputEventScreenTouch
		if ste.pressed:
			_do_breathe(ste.position)
 
# ── Process ────────────────────────────────────────────────────────────────
func _process(delta: float) -> void:
	# Phase 1 — fade game to black
	if fading_out:
		fade_alpha = minf(fade_alpha + delta * 0.35, 1.0)
		queue_redraw()
		if fade_alpha >= 1.0:
			fading_out  = false
			fading_text = true
			text_hold   = 0.0
			text_alpha  = 1.0
			overlay.color     = Color(0, 0, 0, 1.0)
			overlay.visible   = true
			btn_start.visible = false
 
			# Apply failure deduction for the current level
			var deduct : int = LEVEL_FAIL_DEDUCT[level - 1]
			score = maxi(0, score - deduct)
 
			var deduct_text := ""
			if deduct > 0:
				deduct_text = "\n−%d pts (Level %d failure)" % [deduct, level]
 
			if level == 1:
				# ── Level 1 fail: Mia is fully overwhelmed — hard game over ──
				# TODO: GameController.target_anxiety = clamp(GameController.target_anxiety + 1.0, -1.0, 1.0)
				# (Anxiety meter maxed — Mia completely overwhelmed)
				lbl_title.text = "Mia is overwhelmed."
				lbl_sub.text   = (
					"Her heart couldn't handle the stress.\n\n%s\n\nFinal Score: %d"
					% [deduct_text, score]
				)
				lbl_title.add_theme_color_override("font_color", C_DANGER)
				lbl_sub.add_theme_color_override("font_color",   Color(0.65, 0.65, 0.75, 1.0))
 
			elif level == 2:
				# ── Level 2 fail: Mia struggled but game continues into Level 3 ──
				# TODO: GameController.target_anxiety = clamp(GameController.target_anxiety + 0.5, -1.0, 1.0)
				# (Anxiety meter increases significantly — Mia is struggling)
				lbl_title.text = "Mia struggled..."
				lbl_sub.text   = (
					"She's holding on, but barely.\n\n%s\n\nScore so far: %d\n\nKeep going — Level 3 awaits."
					% [deduct_text, score]
				)
				lbl_title.add_theme_color_override("font_color", Color(0.937, 0.624, 0.153))
				lbl_sub.add_theme_color_override("font_color",   Color(0.65, 0.65, 0.75, 1.0))
 
			elif level == 3:
				# ── Level 3 fail: Mia is uneasy but makes it through — game ends normally ──
				# TODO: GameController.target_anxiety = clamp(GameController.target_anxiety + 0.25, -1.0, 1.0)
				# (Anxiety meter increases slightly — Mia is uneasy but okay)
				var lsa_applied := false
				if score < LSA_THRESHOLD:
					score      += LSA_BONUS
					lsa_applied = true
				var lsa_text := ""
				if lsa_applied:
					lsa_text = "\n+%d pts (Low Score Assistance)" % LSA_BONUS
				lbl_title.text = "Mia is... okay."
				lbl_sub.text   = (
					"Not her best, but she made it through.\n\n%s%s%s\n\nFinal Score: %d"
					% [_build_score_breakdown(), deduct_text, lsa_text, score]
				)
				lbl_title.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
				lbl_sub.add_theme_color_override("font_color",   Color(0.65, 0.65, 0.75, 1.0))
		return
 
	# Phase 2 — hold text for 3 s, then fade it out to pure black
	if fading_text:
		text_hold += delta
		if text_hold >= 3.0:
			text_alpha = maxf(0.0, text_alpha - delta * 0.4)
			lbl_title.add_theme_color_override("font_color", Color(1, 1, 1, text_alpha))
			lbl_sub.add_theme_color_override("font_color",   Color(0.65, 0.65, 0.75, text_alpha))
			if text_alpha <= 0.0:
				fading_text     = false
				overlay.visible = false
				if failed_level == 2:
					# Level 2 fail: Mia struggled but continues — skip to Level 3
					failed_level = 0
					level        = 3
					elapsed      = 0.0
					level_timer  = 0.0
					spawn_timer  = 0.0
					bpm          = 72.0
					stressors.clear()
					state        = State.PLAYING
				else:
					# Level 1 or Level 3 fail: exit to next scene
					get_tree().change_scene_to_file("res://scenes/act1/gameplay/BatCut.tscn")
		return
 
	if state != State.PLAYING:
		return
 
	elapsed     += delta
	click_cd     = maxf(0.0, click_cd - delta)
	level_timer += delta
	spawn_timer += delta
 
	# Level win check — survived WIN_DURATION seconds
	if level_timer >= WIN_DURATION:
		level_timer = 0.0
		# Award points for surviving this level
		var pts : int = LEVEL_POINTS[level - 1]
		score += pts
		levels_completed[level - 1] = true
 
		if level >= MAX_LEVELS:
			_win_game()
			return
		else:
			level += 1
			elapsed = 0.0
			stressors.clear()
			bpm = 72.0
			_show_level_transition(pts)
			return
 
	var spawn_rate := maxf(0.35, 1.6 - level * 0.35)
	if spawn_timer >= spawn_rate:
		spawn_timer = 0.0
		_spawn_stressor()
 
	bpm += (75.0 - bpm) * 0.28 * delta
	bpm += sin(elapsed * 3.1) * 0.4 * delta
 
	var target_y := bpm_to_y(bpm)
	ball_vy += (target_y - ball_y) * 12.0 * delta
	ball_vy  *= 0.88
	ball_y   += ball_vy * delta * 60.0
 
	for s in stressors:
		s["x"] += s["vx"]
		if s["flash"] > 0.0:
			s["flash"] -= delta * 3.0
		if not s["hit"]:
			var dx := absf(BALL_X - float(s["x"]))
			var dy := absf(ball_y - float(s["y"]))
			if dx < float(s["w"]) * 0.5 + BALL_RADIUS and dy < float(s["h"]) * 0.5 + BALL_RADIUS:
				s["hit"]   = true
				s["flash"] = 1.0
				bpm       += float(s["bpm_hit"])
				_spawn_particles(Vector2(BALL_X, ball_y), s["color"] as Color, 14)
 
	var new_stressors : Array = []
	for s in stressors:
		if float(s["x"]) > -float(s["w"]) - 10.0:
			new_stressors.append(s)
	stressors = new_stressors
 
	var new_particles : Array = []
	for p in particles:
		p["pos"]  = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta * 60.0
		p["vel"]  = Vector2((p["vel"] as Vector2).x, (p["vel"] as Vector2).y + 0.08)
		p["life"] = float(p["life"]) - delta * 1.8
		if float(p["life"]) > 0.0:
			new_particles.append(p)
	particles = new_particles
 
	var new_breath : Array = []
	for p in breath_particles:
		p["pos"]  = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta * 60.0
		p["life"] = float(p["life"]) - delta * 2.2
		if float(p["life"]) > 0.0:
			new_breath.append(p)
	breath_particles = new_breath
 
	var in_danger := bpm > SAFE_MAX or bpm < SAFE_MIN
	if in_danger:
		danger_time += delta
		if danger_time >= DANGER_LIMIT:
			lives      -= 1
			danger_time = 0.0
			bpm         = 75.0
			if lives <= 0:
				_end_game()
				return
	else:
		danger_time = maxf(0.0, danger_time - delta * 0.8)
 
	bpm = clampf(bpm, BPM_MIN, BPM_MAX)
	_update_hud()
	queue_redraw()
 
# ── Scoring helpers ────────────────────────────────────────────────────────
 
# Returns a human-readable breakdown of points earned per completed level.
# e.g. "Lv1: +10  Lv2: +30  Total: 40"
func _build_score_breakdown() -> String:
	var parts : Array = []
	for i in range(MAX_LEVELS):
		if levels_completed[i]:
			parts.append("Lv%d: +%d" % [i + 1, LEVEL_POINTS[i]])
	if parts.is_empty():
		return "No levels completed yet"
	return "  ".join(parts)
 
# Updates the small breakdown line shown just below the top panel during play.
func _update_pts_breakdown() -> void:
	var parts : Array = []
	for i in range(MAX_LEVELS):
		if levels_completed[i]:
			parts.append("Lv%d +%d" % [i + 1, LEVEL_POINTS[i]])
	if parts.is_empty():
		lbl_pts_breakdown.text = ""
	else:
		lbl_pts_breakdown.text = "Points earned:  " + "  →  ".join(parts) + "  |  Total: %d" % score
 
# ── Draw ───────────────────────────────────────────────────────────────────
func _draw() -> void:
	match state:
		State.IDLE:
			_draw_bg()
		State.PLAYING:
			_draw_playing()
			if fading_out and fade_alpha > 0.0:
				draw_rect(Rect2(0, 0, SCREEN_W, SCREEN_H), Color(0, 0, 0, fade_alpha))
		State.GAME_OVER:
			_draw_bg()
 
func _draw_bg() -> void:
	draw_rect(Rect2(0, 0, SCREEN_W, SCREEN_H), C_BG)
 
func _draw_playing() -> void:
	draw_rect(Rect2(0, 0, SCREEN_W, SCREEN_H), C_BG)
 
	var safe_top := bpm_to_y(SAFE_MAX)
	var safe_bot := bpm_to_y(SAFE_MIN)
	var play_top := 220.0
	var play_bot := float(SCREEN_H) - 100.0
 
	draw_rect(Rect2(0, play_top, SCREEN_W - 60, safe_top - play_top),
			Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, 0.10))
	draw_rect(Rect2(0, safe_bot, SCREEN_W - 60, play_bot - safe_bot),
			Color(C_CALM.r, C_CALM.g, C_CALM.b, 0.08))
 
	for i in range(8):
		var gy := play_top + float(i) * (play_bot - play_top) / 7.0
		draw_line(Vector2(0, gy), Vector2(SCREEN_W - 60, gy), Color(1, 1, 1, 0.04), 2.0)
 
	var font := ThemeDB.fallback_font
	for b : int in [50, 60, 70, 80, 90, 100, 110, 120, 130]:
		var ly  := bpm_to_y(float(b))
		var s   := str(b)
		var sw  := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		draw_string(font, Vector2(SCREEN_W - 20 - sw, ly + 14), s,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1, 1, 1, 0.25))
 
	draw_rect(Rect2(0, safe_top, SCREEN_W - 60, safe_bot - safe_top),
			Color(C_SAFE.r, C_SAFE.g, C_SAFE.b, 0.12))
	_draw_dashes(Vector2(0, safe_top), Vector2(SCREEN_W - 60, safe_top),
			Color(C_SAFE.r, C_SAFE.g, C_SAFE.b, 0.55), 3.0, 24.0)
	_draw_dashes(Vector2(0, safe_bot), Vector2(SCREEN_W - 60, safe_bot),
			Color(C_SAFE.r, C_SAFE.g, C_SAFE.b, 0.55), 3.0, 24.0)
	draw_string(font, Vector2(24, safe_top - 16), "safe zone  60-100 bpm",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(C_SAFE.r, C_SAFE.g, C_SAFE.b, 0.7))
 
	draw_string(font, Vector2(24, play_top + 48), "↑ HIGH BPM  danger zone",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, 0.55))
	draw_string(font, Vector2(24, play_bot - 20), "↓ LOW BPM  danger zone",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color(C_CALM.r, C_CALM.g, C_CALM.b, 0.50))
 
	if (bpm > SAFE_MAX or bpm < SAFE_MIN) and danger_time > 0.0:
		var a := sin(elapsed * 8.0) * 0.07 * minf(danger_time / 1.5, 1.0)
		if a > 0.0:
			draw_rect(Rect2(0, 0, SCREEN_W, SCREEN_H),
					Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, a))
 
	var wave_color := C_SAFE
	if   bpm > SAFE_MAX: wave_color = C_DANGER
	elif bpm < SAFE_MIN: wave_color = C_CALM
	wave_color.a = 0.6
 
	var prev := Vector2.ZERO
	for xi in range(SCREEN_W - 60):
		var t     := float(xi) / float(SCREEN_W) * 6.0 + elapsed * 1.8
		var spike := exp(-pow((fmod(t, 2.0) - 1.0) * 5.0, 2.0)) * 100.0
		var wave  := sin(t * PI * 2.0) * 22.0
		var cur   := Vector2(float(xi), bpm_to_y(bpm) - spike - wave)
		if xi > 0:
			draw_line(prev, cur, wave_color, 4.0)
		prev = cur
 
	for s in stressors:
		var sx  : float = float(s["x"])
		var sy  : float = float(s["y"])
		var sw  : float = float(s["w"])
		var sh  : float = float(s["h"])
		var sc  : Color = s["color"] as Color
		sc.a = 1.0 if float(s["flash"]) > 0.0 else 0.88
		draw_rect(Rect2(sx - sw * 0.5, sy - sh * 0.5, sw, sh), sc)
		draw_rect(Rect2(sx - sw * 0.5 + 4, sy - sh * 0.5 + 4, sw - 8, sh * 0.35),
				Color(1, 1, 1, 0.08 * sc.a))
		var lbl : String = s["label"] as String
		var lw  := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		draw_string(font, Vector2(sx - lw * 0.5, sy + 16), lbl,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1, 1, 1, sc.a))
 
	for p in breath_particles:
		var lf : float = float(p["life"])
		draw_circle(p["pos"] as Vector2, 10.0 * lf,
				Color(C_BREATH.r, C_BREATH.g, C_BREATH.b, lf * 0.5))
 
	for p in particles:
		var pc : Color = p["color"] as Color
		var lf : float = float(p["life"])
		pc.a = lf * 0.8
		draw_circle(p["pos"] as Vector2, 10.0 * lf, pc)
 
	var hc := C_SAFE
	if   bpm > SAFE_MAX: hc = C_DANGER
	elif bpm < SAFE_MIN: hc = C_CALM
 
	var glow := BALL_RADIUS + 14.0 + sin(elapsed * bpm / 30.0) * 10.0
	draw_circle(Vector2(BALL_X, ball_y), glow + 14.0, Color(hc.r, hc.g, hc.b, 0.10))
	draw_circle(Vector2(BALL_X, ball_y), glow,         Color(hc.r, hc.g, hc.b, 0.18))
	draw_circle(Vector2(BALL_X, ball_y), BALL_RADIUS,  hc)
 
	var cs := 18.0
	draw_line(Vector2(BALL_X - cs, ball_y), Vector2(BALL_X + cs, ball_y),
			Color(1, 1, 1, 0.6), 4.0)
	draw_line(Vector2(BALL_X, ball_y - cs), Vector2(BALL_X, ball_y + cs),
			Color(1, 1, 1, 0.6), 4.0)
 
	if click_cd > 0.0:
		var prog := 1.0 - click_cd / BREATHE_CD
		draw_arc(Vector2(BALL_X, ball_y), BALL_RADIUS + 36,
				-PI * 0.5, -PI * 0.5 + TAU * prog, 48,
				Color(C_BREATH.r, C_BREATH.g, C_BREATH.b, 0.5), 8.0)
 
	if (bpm > SAFE_MAX or bpm < SAFE_MIN) and danger_time > 0.0:
		var prog := minf(danger_time / DANGER_LIMIT, 1.0)
		draw_rect(Rect2(30, SCREEN_H - 52, SCREEN_W - 90, 20), Color(1, 1, 1, 0.08))
		draw_rect(Rect2(30, SCREEN_H - 52, (SCREEN_W - 90) * prog, 20), C_DANGER)
 
	if bpm > SAFE_MAX:
		_draw_centered("Too high — click to breathe and calm down",
				SCREEN_W * 0.5, play_top + 100.0, Color(1, 1, 1, 0.65), 48)
	elif bpm < SAFE_MIN:
		_draw_centered("Too low — dodge stressors to stay engaged",
				SCREEN_W * 0.5, play_bot - 60.0, Color(1, 1, 1, 0.65), 48)
 
	# Per-level countdown + points preview for current level
	var time_left := maxf(0.0, WIN_DURATION - level_timer)
	var timer_color := Color(1, 1, 1, 0.7)
	if time_left <= 5.0:
		timer_color = Color(C_DANGER.r, C_DANGER.g, C_DANGER.b, 0.9)
	_draw_centered(
		"Level %d  —  %d s  |  Complete for +%d pts" % [level, int(ceil(time_left)), LEVEL_POINTS[level - 1]],
		SCREEN_W * 0.5, 90.0, timer_color, 52)
 
# ── Draw helpers ───────────────────────────────────────────────────────────
func _draw_centered(text: String, cx: float, cy: float, color: Color, size: int) -> void:
	var font := ThemeDB.fallback_font
	var sw   := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(cx - sw * 0.5, cy), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
 
func _draw_dashes(from: Vector2, to: Vector2, color: Color, width: float, dash: float) -> void:
	var total := from.distance_to(to)
	var dir   := (to - from).normalized()
	var d     := 0.0
	var on    := true
	while d < total:
		var seg := minf(dash, total - d)
		if on:
			draw_line(from + dir * d, from + dir * (d + seg), color, width)
		d  += seg
		on  = not on
 
# ── Gameplay helpers ───────────────────────────────────────────────────────
func bpm_to_y(b: float) -> float:
	var play_top := 220.0
	var play_bot := float(SCREEN_H) - 100.0
	var center_y := (play_top + play_bot) * 0.5
	var half_span := (play_bot - play_top) * 0.5
	var t := (b - 80.0) / 70.0
	return center_y - t * half_span
 
func _do_breathe(pos: Vector2) -> void:
	if click_cd > 0.0:
		return
	bpm      -= 6.0 + randf() * 2.5
	bpm       = maxf(BPM_MIN + 2.0, bpm)
	click_cd  = BREATHE_CD
	for i in range(18):
		var angle := randf() * TAU
		var spd   := 3.0 + randf() * 6.0
		breath_particles.append({
			"pos":  pos,
			"vel":  Vector2(cos(angle) * spd, sin(angle) * spd),
			"life": 1.0
		})
 
func _spawn_stressor() -> void:
	var idx := randi() % STRESSOR_TYPES.size()
	var t   : Dictionary = STRESSOR_TYPES[idx]
	var spd := LEVEL_BASE_SPEED[level - 1] + randf() * LEVEL_SPEED_VAR[level - 1]
 
	var safe_top := bpm_to_y(SAFE_MAX)
	var safe_bot := bpm_to_y(SAFE_MIN)
 
	stressors.append({
		"x":       float(SCREEN_W) + float(t["w"]),
		"y":       safe_top + randf() * (safe_bot - safe_top),
		"vx":      -spd,
		"label":   t["label"],
		"color":   t["color"],
		"bpm_hit": t["bpm_hit"],
		"w":       t["w"],
		"h":       t["h"],
		"hit":     false,
		"flash":   0.0,
	})
 
func _spawn_particles(pos: Vector2, color: Color, n: int) -> void:
	for i in range(n):
		var angle := TAU * float(i) / float(n) + randf() * 0.5
		var spd   := 4.0 + randf() * 6.0
		particles.append({
			"pos":   pos,
			"vel":   Vector2(cos(angle) * spd, sin(angle) * spd),
			"life":  1.0,
			"color": color,
		})
 
func _reset() -> void:
	bpm              = 72.0
	ball_y           = bpm_to_y(72.0)
	ball_vy          = 0.0
	score            = 0
	lives            = 3
	level            = 1
	elapsed          = 0.0
	danger_time      = 0.0
	level_timer      = 0.0
	spawn_timer      = 0.0
	click_cd         = 0.0
	fade_alpha       = 0.0
	fading_out       = false
	fading_text      = false
	text_hold        = 0.0
	text_alpha       = 1.0
	levels_completed = [false, false, false]
	failed_level     = 0
	stressors.clear()
	particles.clear()
	breath_particles.clear()
	lbl_pts_breakdown.text = ""
	_update_hud()
 
func _update_hud() -> void:
	lbl_bpm.text   = str(int(bpm))
	lbl_score.text = str(score)
	lbl_lives.text = "♥".repeat(lives)
	lbl_level.text = str(level)
	_update_pts_breakdown()
 
func _on_start_pressed() -> void:
	_reset()
	state             = State.PLAYING
	overlay.visible   = false
	btn_start.visible = true
	lbl_msg.text      = "Click / tap to breathe — keep the heart in the green zone"
	queue_redraw()
 
func _end_game() -> void:
	failed_level = level  # remember which level caused the fail
	state        = State.GAME_OVER
	fading_out   = true
	fade_alpha   = 0.0
	overlay.visible = false
 
func _win_game() -> void:
	# Apply Low Score Assistance if final score is below threshold
	var lsa_applied := false
	if score < LSA_THRESHOLD:
		score      += LSA_BONUS
		lsa_applied = true
 
	var lsa_text := ""
	if lsa_applied:
		lsa_text = "\n+%d pts (Low Score Assistance)" % LSA_BONUS
 
	state             = State.GAME_OVER
	overlay.visible   = true
	btn_start.visible = false
	lbl_title.text    = "Mia is calm."
	lbl_sub.text      = (
		"You helped her breathe through it.\n\n%s%s\n\nFinal Score: %d"
		% [_build_score_breakdown(), lsa_text, score]
	)
	lbl_title.add_theme_color_override("font_color", Color(0.114, 0.620, 0.459))
	lbl_sub.add_theme_color_override("font_color",   Color(0.65, 0.65, 0.75, 1.0))
	await get_tree().create_timer(3.0).timeout
	get_tree().change_scene_to_file("res://scenes/act1/gameplay/BatCut.tscn")
 
func _show_level_transition(pts_earned: int) -> void:
	state             = State.GAME_OVER
	overlay.visible   = true
	btn_start.visible = false
	lbl_title.text    = "Level %d Complete!" % (level - 1)
	lbl_sub.text      = (
		"+%d pts earned!\n\n%s\nTotal: %d\n\nMia is still struggling — keep going!"
		% [pts_earned, _build_score_breakdown(), score]
	)
	lbl_title.add_theme_color_override("font_color", Color(0.95, 0.95, 1.0))
	lbl_sub.add_theme_color_override("font_color",   Color(0.65, 0.65, 0.75, 1.0))
	await get_tree().create_timer(2.5).timeout
	overlay.visible = false
	state           = State.PLAYING

extends CanvasLayer
class_name Hud

signal retry_pressed
signal title_pressed

var pause_layer: Control
var result_layer: Control
var pause_btn: Button
var bomb_btn: Button
var score_label: Label
var combo_label: Label
var hp_bar: ProgressBar
var weapon_pips: Array[ColorRect] = []
var life_icons: Array[TextureRect] = []
var boss_box: Control
var boss_label: Label
var boss_bar: ProgressBar
var banner_box: Control
var banner_title: Label
var banner_sub: Label
var hint_label: Label
var flash_rect: ColorRect
var vig_mat: ShaderMaterial
var banner_tw: Tween
var locked := false
var result_title: Label
var result_rank: Label
var result_stats: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	add_to_group("hud")
	_build()
	Game.score_changed.connect(_on_score)
	Game.combo_milestone.connect(func(n: int) -> void:
		toast("连击 ×%d" % n)
	)
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_signal("loadout_changed"):
		player.loadout_changed.connect(refresh_player)
	refresh_player()
	_on_score(Game.score, Game.combo)


func _input(event: InputEvent) -> void:
	if locked:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func blocks(screen_pos: Vector2) -> bool:
	if pause_layer.visible or result_layer.visible:
		return true
	if pause_btn.get_global_rect().grow(10).has_point(screen_pos):
		return true
	if bomb_btn.get_global_rect().grow(12).has_point(screen_pos):
		return true
	return false


func flash(color: Color) -> void:
	flash_rect.color = color
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.32)


func banner(title: String, sub: String = "") -> void:
	banner_title.text = title
	banner_sub.text = sub
	banner_box.visible = true
	banner_box.modulate.a = 0.0
	if banner_tw:
		banner_tw.kill()
	banner_tw = create_tween()
	banner_tw.tween_property(banner_box, "modulate:a", 1.0, 0.18)
	banner_tw.tween_interval(1.35)
	banner_tw.tween_property(banner_box, "modulate:a", 0.0, 0.35)


func toast(text: String) -> void:
	banner(text, "")


func hint(text: String) -> void:
	hint_label.text = text
	hint_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(hint_label, "modulate:a", 0.0, 0.6)


func set_boss(boss_name: String, ratio: float, phase: int) -> void:
	boss_box.visible = true
	boss_label.text = "%s   相位 %s" % [boss_name, _roman(phase)]
	boss_bar.value = ratio * 100.0


func hide_boss() -> void:
	boss_box.visible = false


func refresh_player() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	hp_bar.max_value = player.max_hp
	hp_bar.value = player.hp
	bomb_btn.text = "烬核\n×%d" % player.bombs
	for i in weapon_pips.size():
		weapon_pips[i].color = Color(1.0, 0.55, 0.22) if i < player.weapon_level else Color(0.75, 0.85, 0.95, 0.45)
	for i in life_icons.size():
		life_icons[i].modulate = Color(1, 1, 1, 1) if i < player.lives else Color(1, 1, 1, 0.28)
	var ratio := float(player.hp) / float(player.max_hp)
	var danger := 0.0 if ratio > 0.42 else clampf((0.42 - ratio) / 0.42, 0.0, 1.0)
	if vig_mat:
		vig_mat.set_shader_parameter("danger", danger)


func show_result(data: Dictionary) -> void:
	locked = true
	pause_layer.visible = false
	result_layer.visible = true
	var victory := bool(data.get("victory", false))
	result_title.text = "航线肃清" if victory else "机体损毁"
	result_rank.text = str(data.get("rank", "C"))
	var rank_color := Color(1.0, 0.82, 0.35) if str(data.get("rank")) in ["S", "A"] else Color(0.75, 0.88, 1.0)
	result_rank.add_theme_color_override("font_color", rank_color)
	result_stats.text = "关卡  %s\n分数  %d\n最佳  %d\n连击  %d\n击坠  %d\n时间  %s" % [
		str(data.get("stage", "")),
		int(data.get("score", 0)),
		int(data.get("best", 0)),
		int(data.get("combo", 0)),
		int(data.get("kills", 0)),
		_clock(float(data.get("time", 0.0))),
	]


func _on_score(score: int, combo: int) -> void:
	score_label.text = "分数  %d" % score
	if combo >= 2:
		combo_label.text = "连击  ×%d" % combo
		combo_label.modulate = Color(1.0, 0.78, 0.35) if combo < 20 else Color(1.0, 0.45, 0.28)
	else:
		combo_label.text = "连击  —"


func _set_paused(v: bool) -> void:
	if locked:
		return
	get_tree().paused = v
	pause_layer.visible = v
	Audio.ui()


func _build() -> void:
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.color = Color(0, 0, 0, 1)
	vig_mat = ShaderMaterial.new()
	vig_mat.shader = load("res://shaders/vignette.gdshader")
	vig.material = vig_mat
	add_child(vig)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	add_child(flash_rect)

	score_label = UiKit.label("分数  0", 26, Color(1.0, 0.93, 0.75))
	score_label.position = Vector2(22, 18)
	add_child(score_label)
	combo_label = UiKit.label("连击  —", 20, Color(0.8, 0.92, 1.0))
	combo_label.position = Vector2(22, 54)
	add_child(combo_label)

	var hp_caption := UiKit.label("装甲", 16, Color(0.7, 0.9, 1.0))
	hp_caption.position = Vector2(22, 92)
	add_child(hp_caption)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(78, 98)
	hp_bar.custom_minimum_size = Vector2(210, 14)
	hp_bar.size = Vector2(210, 14)
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("background", UiKit.style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.05), 6, 0))
	var fill := UiKit.style(Color(0.35, 0.9, 1.0, 0.95), Color(0.6, 1, 1, 0.2), 6, 0)
	hp_bar.add_theme_stylebox_override("fill", fill)
	add_child(hp_bar)

	var pip_row := HBoxContainer.new()
	pip_row.position = Vector2(22, 126)
	pip_row.add_theme_constant_override("separation", 6)
	add_child(pip_row)
	var pip_name := UiKit.label("武装", 16, Color(1.0, 0.72, 0.4))
	pip_row.add_child(pip_name)
	for i in 6:
		var r := ColorRect.new()
		r.custom_minimum_size = Vector2(18, 10)
		r.color = Color(1, 1, 1, 0.16)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip_row.add_child(r)
		weapon_pips.append(r)

	var life_row := HBoxContainer.new()
	life_row.anchor_left = 1.0
	life_row.anchor_right = 1.0
	life_row.offset_left = -210
	life_row.offset_right = -88
	life_row.offset_top = 22
	life_row.offset_bottom = 58
	life_row.add_theme_constant_override("separation", 4)
	add_child(life_row)
	var ship_tex := Art.tex("res://assets/sprites/player.png")
	for i in 5:
		var icon := TextureRect.new()
		icon.texture = ship_tex
		icon.custom_minimum_size = Vector2(28, 34)
		icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		life_row.add_child(icon)
		life_icons.append(icon)

	pause_btn = UiKit.button("II", Color(0.05, 0.08, 0.14, 0.8), Color(0.45, 0.85, 1.0, 0.7), Vector2(64, 64))
	pause_btn.anchor_left = 1.0
	pause_btn.anchor_right = 1.0
	pause_btn.offset_left = -84
	pause_btn.offset_top = 18
	pause_btn.offset_right = -18
	pause_btn.offset_bottom = 82
	pause_btn.pressed.connect(func() -> void: _set_paused(true))
	add_child(pause_btn)

	bomb_btn = UiKit.button("烬核\n×2", Color(0.45, 0.14, 0.06, 0.92), Color(1.0, 0.62, 0.28, 0.95), Vector2(112, 112))
	bomb_btn.anchor_left = 1.0
	bomb_btn.anchor_top = 1.0
	bomb_btn.anchor_right = 1.0
	bomb_btn.anchor_bottom = 1.0
	bomb_btn.offset_left = -136
	bomb_btn.offset_top = -168
	bomb_btn.offset_right = -20
	bomb_btn.offset_bottom = -48
	bomb_btn.add_theme_font_size_override("font_size", 24)
	bomb_btn.pressed.connect(func() -> void:
		var player := get_tree().get_first_node_in_group("player")
		if player and player.has_method("try_bomb"):
			player.try_bomb()
			refresh_player()
	)
	add_child(bomb_btn)

	boss_box = Control.new()
	boss_box.visible = false
	boss_box.anchor_left = 0.5
	boss_box.anchor_right = 0.5
	boss_box.offset_left = -250
	boss_box.offset_right = 250
	boss_box.offset_top = 156
	boss_box.offset_bottom = 210
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_box)
	boss_label = UiKit.label("", 18, Color(1.0, 0.7, 0.55))
	boss_label.position = Vector2(0, 0)
	boss_box.add_child(boss_label)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(0, 30)
	boss_bar.size = Vector2(500, 16)
	boss_bar.max_value = 100
	boss_bar.value = 100
	boss_bar.show_percentage = false
	boss_bar.add_theme_stylebox_override("background", UiKit.style(Color(0.2, 0.02, 0.03, 0.7), Color(0, 0, 0, 0), 6, 0))
	boss_bar.add_theme_stylebox_override("fill", UiKit.style(Color(1.0, 0.28, 0.22, 0.95), Color(1, 0.6, 0.3, 0.4), 6, 0))
	boss_box.add_child(boss_bar)

	banner_box = PanelContainer.new()
	banner_box.visible = false
	banner_box.anchor_left = 0.5
	banner_box.anchor_right = 0.5
	banner_box.anchor_top = 0.5
	banner_box.anchor_bottom = 0.5
	banner_box.offset_left = -230
	banner_box.offset_right = 230
	banner_box.offset_top = -250
	banner_box.offset_bottom = -150
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_box.add_theme_stylebox_override("panel", UiKit.style(Color(0.12, 0.02, 0.03, 0.2), Color(1, 0.4, 0.3, 0), 8, 8))
	var bb := VBoxContainer.new()
	bb.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_box.add_child(bb)
	banner_title = UiKit.label("", 40, Color(1.0, 0.85, 0.55))
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bb.add_child(banner_title)
	banner_sub = UiKit.label("", 20, Color(0.85, 0.92, 1.0))
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bb.add_child(banner_sub)
	add_child(banner_box)

	hint_label = UiKit.label("", 20, Color(0.8, 0.92, 1.0))
	hint_label.anchor_left = 0.5
	hint_label.anchor_right = 0.5
	hint_label.offset_left = -240
	hint_label.offset_right = 240
	hint_label.offset_top = 250
	hint_label.offset_bottom = 300
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_label)

	pause_layer = _menu_layer()
	pause_layer.visible = false
	var pause_box := _center_panel(pause_layer)
	var pt := UiKit.label("暂停", 40, Color(0.8, 0.95, 1))
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_box.add_child(pt)
	var resume := UiKit.button("继续任务", Color(0.08, 0.16, 0.24, 0.95), Color(0.4, 0.85, 1, 0.8), Vector2(360, 64))
	resume.pressed.connect(func() -> void: _set_paused(false))
	pause_box.add_child(resume)
	var again := UiKit.button("重新开始", Color(0.16, 0.1, 0.06, 0.95), Color(1, 0.6, 0.3, 0.7), Vector2(360, 64))
	again.pressed.connect(func() -> void:
		get_tree().paused = false
		Engine.time_scale = 1.0
		retry_pressed.emit()
	)
	pause_box.add_child(again)
	var back := UiKit.button("返回基地", Color(0.08, 0.09, 0.12, 0.95), Color(0.7, 0.75, 0.85, 0.5), Vector2(360, 64))
	back.pressed.connect(func() -> void:
		get_tree().paused = false
		Engine.time_scale = 1.0
		title_pressed.emit()
	)
	pause_box.add_child(back)
	var music_b := UiKit.button("音乐：开", Color(0.06, 0.08, 0.1, 0.9), Color(0.4, 0.7, 0.8, 0.4), Vector2(360, 54))
	var sfx_b := UiKit.button("音效：开", Color(0.06, 0.08, 0.1, 0.9), Color(0.4, 0.7, 0.8, 0.4), Vector2(360, 54))
	music_b.pressed.connect(func() -> void:
		Game.music_on = not Game.music_on
		Audio.apply_mix()
		Game._save()
		music_b.text = "音乐：开" if Game.music_on else "音乐：关"
		Audio.ui()
	)
	sfx_b.pressed.connect(func() -> void:
		Game.sfx_on = not Game.sfx_on
		Audio.apply_mix()
		Game._save()
		sfx_b.text = "音效：开" if Game.sfx_on else "音效：关"
	)
	music_b.text = "音乐：开" if Game.music_on else "音乐：关"
	sfx_b.text = "音效：开" if Game.sfx_on else "音效：关"
	pause_box.add_child(music_b)
	pause_box.add_child(sfx_b)
	add_child(pause_layer)

	result_layer = _menu_layer()
	result_layer.visible = false
	var result_box := _center_panel(result_layer)
	result_title = UiKit.label("航线肃清", 36, Color(1, 0.86, 0.55))
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_box.add_child(result_title)
	result_rank = UiKit.label("S", 84, Color(1, 0.82, 0.35))
	result_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_box.add_child(result_rank)
	result_stats = UiKit.label("", 22, Color(0.9, 0.95, 1))
	result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_box.add_child(result_stats)
	var retry := UiKit.button("再来一次", Color(0.1, 0.18, 0.26, 0.95), Color(0.45, 0.9, 1, 0.85), Vector2(360, 64))
	retry.pressed.connect(func() -> void:
		get_tree().paused = false
		Engine.time_scale = 1.0
		retry_pressed.emit()
	)
	result_box.add_child(retry)
	var home := UiKit.button("返回基地", Color(0.08, 0.09, 0.12, 0.95), Color(0.7, 0.75, 0.85, 0.5), Vector2(360, 64))
	home.pressed.connect(func() -> void:
		get_tree().paused = false
		Engine.time_scale = 1.0
		title_pressed.emit()
	)
	result_box.add_child(home)
	add_child(result_layer)


func _menu_layer() -> Control:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.05, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	return dim


func _center_panel(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -230
	panel.offset_right = 230
	panel.offset_top = -340
	panel.offset_bottom = 340
	panel.add_theme_stylebox_override("panel", UiKit.style(Color(0.04, 0.07, 0.12, 0.94), Color(0.45, 0.85, 1.0, 0.75), 18, 18))
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	return box


func _roman(n: int) -> String:
	match n:
		2:
			return "II"
		3:
			return "III"
		_:
			return "I"


func _clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]

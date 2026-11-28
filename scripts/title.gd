extends Node2D

var ship: Sprite2D
var drones: Array[Node2D] = []
var t := 0.0
var help: Control
var view := Vector2(720, 1280)


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if "--smoke" in OS.get_cmdline_user_args():
		Game.pending_stage = "cloud"
		call_deferred("_smoke_go")
		return
	Audio.music("bgm_title")
	_build()


func _smoke_go() -> void:
	get_tree().change_scene_to_file("res://scenes/stage.tscn")


func _process(delta: float) -> void:
	t += delta
	view = get_viewport_rect().size
	if ship:
		ship.position = Vector2(view.x * 0.5, view.y * 0.4 + sin(t * 1.3) * 14.0)
		ship.rotation = sin(t * 0.8) * 0.06
	for i in drones.size():
		var ph := t * 1.4 + float(i) * PI
		drones[i].position = ship.position + Vector2(cos(ph), sin(ph) * 0.65) * 90.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if help and help.visible:
			help.visible = false
		else:
			get_tree().quit()


func _build() -> void:
	view = get_viewport_rect().size
	var sky_layer := CanvasLayer.new()
	sky_layer.layer = -20
	add_child(sky_layer)
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/sky.gdshader")
	sky.material = mat
	sky_layer.add_child(sky)

	var world := Node2D.new()
	add_child(world)
	for i in 4:
		var cloud := Sprite2D.new()
		cloud.texture = Art.tex("res://assets/sprites/cloud_%s.png" % ["a", "b", "c", "a"][i])
		cloud.modulate.a = 0.28
		cloud.scale = Vector2(1.2, 1.2)
		cloud.position = Vector2(120 + i * 160, 300 + i * 180)
		world.add_child(cloud)
	ship = Sprite2D.new()
	ship.texture = Art.tex("res://assets/sprites/player.png")
	ship.scale = Vector2.ONE * (150.0 / float(ship.texture.get_width()))
	world.add_child(ship)
	for i in 2:
		var d := Sprite2D.new()
		d.texture = Art.tex("res://assets/sprites/drone.png")
		d.scale = Vector2.ONE * (40.0 / float(d.texture.get_width()))
		world.add_child(d)
		drones.append(d)

	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	var logo := TextureRect.new()
	logo.texture = Art.tex("res://assets/sprites/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.anchor_left = 0.5
	logo.anchor_right = 0.5
	logo.offset_left = -300
	logo.offset_right = 300
	logo.offset_top = 70
	logo.offset_bottom = 250
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)

	var pitch := UiKit.label("澄湾轨道被暮蚀舰队封锁。驾驶试验机 XF-7，撕开云海。", 18, Color(0.78, 0.9, 1.0))
	pitch.anchor_left = 0.5
	pitch.anchor_right = 0.5
	pitch.offset_left = -280
	pitch.offset_right = 280
	pitch.offset_top = 250
	pitch.offset_bottom = 320
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pitch)

	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -200
	box.offset_right = 200
	box.offset_top = -520
	box.offset_bottom = -80
	box.add_theme_constant_override("separation", 16)
	root.add_child(box)

	var b1 := UiKit.button("出击 · 云海航道", Color(0.1, 0.2, 0.32, 0.94), Color(0.45, 0.9, 1.0, 0.9), Vector2(400, 72))
	b1.pressed.connect(func() -> void: _go("cloud"))
	box.add_child(b1)
	var b2 := UiKit.button("突入 · 星屑带", Color(0.12, 0.1, 0.22, 0.94), Color(0.7, 0.55, 1.0, 0.85), Vector2(400, 72))
	b2.pressed.connect(func() -> void: _go("debris"))
	box.add_child(b2)
	var b3 := UiKit.button("操作说明", Color(0.08, 0.09, 0.12, 0.9), Color(0.7, 0.78, 0.88, 0.45), Vector2(400, 64))
	b3.pressed.connect(func() -> void:
		Audio.ui()
		help.visible = true
	)
	box.add_child(b3)

	var best := UiKit.label(
		"最高纪录   云海 %d    星屑 %d" % [int(Game.best["cloud"]), int(Game.best["debris"])],
		16,
		Color(0.75, 0.82, 0.9, 0.85)
	)
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(best)

	var foot := UiKit.label("XF-7 烬翼  ·  澄湾防卫队", 16, Color(1, 0.72, 0.45, 0.8))
	foot.anchor_left = 0.5
	foot.anchor_right = 0.5
	foot.anchor_top = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = -200
	foot.offset_right = 200
	foot.offset_top = -56
	foot.offset_bottom = -20
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(foot)

	help = ColorRect.new()
	help.visible = false
	help.set_anchors_preset(Control.PRESET_FULL_RECT)
	help.color = Color(0.02, 0.03, 0.06, 0.78)
	ui.add_child(help)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -250
	panel.offset_right = 250
	panel.offset_top = -360
	panel.offset_bottom = 360
	panel.add_theme_stylebox_override("panel", UiKit.style(Color(0.04, 0.07, 0.12, 0.96), Color(0.45, 0.85, 1, 0.8), 18, 18))
	help.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var ht := UiKit.label("操作说明", 32, Color(1, 0.86, 0.55))
	ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ht)
	var body := UiKit.label(
		"拖动屏幕任意位置移动，机体位于指尖上方，不会被手指挡住。\n\n主炮自动射击，无需按住开火。\n\n收集「武装核心」提升弹道。满级后解锁追踪导弹、双僚机与贯星激光。\n\n右下角「烬核」或空格键释放全屏轰炸，清空敌弹并重创敌机。\n\n「光幕」短暂无敌。装甲归零会损失一条命，并降一级武装。\n\n键盘：WASD / 方向键移动，空格轰炸，Esc 暂停。鼠标拖拽同样有效。",
		18,
		Color(0.9, 0.95, 1)
	)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(440, 0)
	v.add_child(body)
	var close := UiKit.button("知道了", Color(0.1, 0.18, 0.26, 0.95), Color(0.45, 0.9, 1, 0.8), Vector2(400, 60))
	close.pressed.connect(func() -> void:
		Audio.ui()
		help.visible = false
	)
	v.add_child(close)


func _go(id: String) -> void:
	Audio.ui()
	Game.pending_stage = id
	get_tree().change_scene_to_file("res://scenes/stage.tscn")

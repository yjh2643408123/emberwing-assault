extends Node2D

var meta := {}
var state := "combat"
var events: Array = []
var event_i := 0
var time := 0.0
var filler_cd := 3.0
var trauma := 0.0
var scroll := 0.0
var result_shown := false
var cam: Camera2D
var sky_mat: ShaderMaterial
var actors: Node2D
var bullets: Node2D
var fx: Node2D
var player: Player
var hud: Hud
var pool: Array[Bullet] = []
var smoke := false
var smoke_t := 0.0
var smoke_step := 0


func _ready() -> void:
	add_to_group("stage")
	Engine.time_scale = 1.0
	get_tree().paused = false
	smoke = "--smoke" in OS.get_cmdline_user_args()
	var stage_id := str(Game.pending_stage)
	meta = Waves.meta(stage_id)
	events = Waves.timeline(stage_id)
	Game.reset_run()
	_camera()
	_environment()
	_sky()
	_backdrop()
	actors = Node2D.new()
	actors.z_index = 5
	add_child(actors)
	bullets = Node2D.new()
	bullets.z_index = 8
	bullets.add_to_group("bullets")
	add_child(bullets)
	fx = Node2D.new()
	fx.z_index = 20
	fx.add_to_group("fx")
	add_child(fx)
	_embers()
	var view := get_viewport_rect().size
	player = Player.new()
	player.position = Vector2(view.x * 0.5, view.y * 0.78)
	actors.add_child(player)
	player.died.connect(_on_player_died)
	hud = Hud.new()
	add_child(hud)
	hud.retry_pressed.connect(_retry)
	hud.title_pressed.connect(_to_title)
	Audio.music(str(meta["music"]))
	if hud.has_method("banner"):
		hud.banner(str(meta["name"]), str(meta["sub"]))
	if hud.has_method("hint"):
		hud.hint("拖动任意位置，战机在指尖上方")
	if smoke:
		state = "combat"


func _process(delta: float) -> void:
	if smoke:
		_smoke(delta)
	trauma = max(trauma - delta * 1.55, 0.0)
	var mag := trauma * trauma * 18.0
	if cam:
		cam.position = get_viewport_rect().size * 0.5
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * mag
	scroll += delta
	if sky_mat:
		sky_mat.set_shader_parameter("scroll", scroll * 18.0)
	if state == "combat":
		time += delta
		while event_i < events.size() and float(events[event_i]["t"]) <= time:
			spawn_event(events[event_i])
			event_i += 1
		filler_cd -= delta
		if filler_cd <= 0.0 and time > 14.0 and event_i < events.size() and _small_enemy_count() < 2:
			filler_cd = randf_range(1.8, 3.0)
			spawn_event({"k": "scout", "n": 1, "form": "random"})


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F8 and state == "combat":
		begin_warning()
	elif event.keycode == KEY_F6 and player and player.alive:
		player.weapon_level = mini(6, player.weapon_level + 1)
		player.sync_drones()
		player.loadout_changed.emit()
	elif event.keycode == KEY_F7 and player and player.alive:
		player.bombs = mini(6, player.bombs + 1)
		player.loadout_changed.emit()


func add_trauma(amount: float) -> void:
	trauma = min(trauma + amount, 1.0)


func spawn_event(ev: Dictionary) -> void:
	var k := str(ev.get("k", ""))
	var view := get_viewport_rect().size
	if k == "boss":
		begin_warning()
		return
	if k == "pickup":
		var x := float(ev.get("x", 0.5)) * view.x
		spawn_pickup(str(ev.get("pickup", "score")), Vector2(x, -40))
		return
	if k == "flanker":
		var side := str(ev.get("form", "left"))
		var at := Vector2(-50, 190) if side != "right" else Vector2(view.x + 50, 210)
		_spawn_enemy("flanker", at, {"from": side})
		return
	var n := int(ev.get("n", 1))
	var form := str(ev.get("form", "line"))
	var xs := _formation(form, n, view.x)
	for i in xs.size():
		var y := -50.0 - float(i % 4) * 26.0
		if form == "v":
			var mid := (xs.size() - 1) * 0.5
			y -= abs(float(i) - mid) * 28.0
		_spawn_enemy(k, Vector2(xs[i], y), {})


func _spawn_enemy(kind: String, at: Vector2, extra: Dictionary) -> void:
	var e := Enemy.new()
	e.prepare(kind, _difficulty(), extra)
	e.position = at
	actors.add_child(e)


func spawn_pickup(kind: String, at: Vector2) -> void:
	var p := Pickup.new()
	p.setup(kind)
	p.position = at
	actors.add_child(p)


func spawn_player_bullet(pos: Vector2, vel: Vector2, dmg: int, kind: String = "bolt", homing: float = 0.0) -> void:
	var b := _bullet()
	b.activate({
		"from_player": true,
		"pos": pos,
		"velocity": vel,
		"damage": dmg,
		"radius": 6.0 if kind == "bolt" else 8.0,
		"kind": kind,
		"homing": homing,
		"life": 2.4 if kind != "missile" else 3.4,
		"color": Color(0.5, 0.9, 1.0),
	})


func spawn_enemy_bullet(pos: Vector2, vel: Vector2, dmg: int, radius: float, color: Color) -> void:
	if _active_enemy_bullets() > 210:
		return
	var b := _bullet()
	b.activate({
		"from_player": false,
		"pos": pos,
		"velocity": vel,
		"damage": dmg,
		"radius": radius,
		"kind": "orb",
		"life": 5.0,
		"color": color,
	})


func spawn_laser(pos: Vector2) -> void:
	var beam := Area2D.new()
	beam.set_script(load("res://scripts/laser_beam.gd"))
	beam.position = pos
	bullets.add_child(beam)


func recycle_bullet(b: Bullet) -> void:
	if b in pool:
		return
	pool.append(b)


func detonate_bomb(origin: Vector2) -> void:
	Audio.play("bomb")
	Vfx.flash(Color(1.0, 0.82, 0.55, 0.55))
	add_trauma(0.9)
	Vfx.explode(fx, origin, true)
	Vfx.explode(fx, origin + Vector2(-80, -120), true)
	Vfx.explode(fx, origin + Vector2(90, -200), false)
	for node in bullets.get_children():
		if node is Bullet and node.active and not node.from_player:
			node.consume()
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not e.has_method("hurt"):
			continue
		if e.is_in_group("boss"):
			e.hurt(860)
		else:
			e.hurt(8000)


func begin_warning() -> void:
	if state != "combat":
		return
	state = "warning"
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e.has_method("silent_die") and not e.is_in_group("boss"):
			e.silent_die()
	if hud and hud.has_method("banner"):
		hud.banner("警告", "旗舰接近")
	Audio.play("warning")
	add_trauma(0.65)
	Vfx.flash(Color(1, 0.2, 0.15, 0.35))
	get_tree().create_timer(2.0).timeout.connect(func() -> void:
		if state == "warning":
			_spawn_boss()
	)


func _spawn_boss() -> void:
	state = "boss"
	var b := Boss.new()
	b.prepare(str(meta["boss_kind"]), str(meta["boss_name"]))
	actors.add_child(b)
	b.defeated.connect(_on_boss_defeated)
	add_trauma(0.45)


func _on_boss_defeated() -> void:
	if state == "defeat":
		return
	state = "victory"
	if hud and hud.has_method("hide_boss"):
		hud.hide_boss()
	Engine.time_scale = 0.35
	get_tree().create_timer(0.55, true, true).timeout.connect(func() -> void:
		Engine.time_scale = 1.0
	)
	for i in 6:
		var delay := 0.12 * float(i)
		get_tree().create_timer(delay, true, true).timeout.connect(func() -> void:
			if is_instance_valid(fx):
				var view := get_viewport_rect().size
				Vfx.explode(fx, Vector2(randf_range(80, view.x - 80), randf_range(80, 420)), true)
		)
	_finish_later(true, 2.4)


func _on_player_died() -> void:
	state = "defeat"
	_finish_later(false, 1.25)


func _finish_later(victory: bool, delay: float) -> void:
	get_tree().create_timer(delay, true, true).timeout.connect(func() -> void:
		_show_result(victory)
	)


func _show_result(victory: bool) -> void:
	if result_shown:
		return
	result_shown = true
	var best := Game.commit_best(str(meta["id"]))
	var elapsed := float(Time.get_ticks_msec() - Game.run_started_msec) / 1000.0
	if hud and hud.has_method("show_result"):
		hud.show_result({
			"victory": victory,
			"score": Game.score,
			"best": best,
			"combo": Game.max_combo,
			"kills": Game.kills,
			"time": elapsed,
			"rank": _rank(victory),
			"stage": str(meta["name"]),
		})
	get_tree().paused = true


func _rank(victory: bool) -> String:
	if not victory:
		return "D" if Game.score < 25000 else "C"
	if player and player.lives >= 3 and Game.score >= 90000:
		return "S"
	if player and player.lives >= 2:
		return "A"
	return "B"


func _retry() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()


func _to_title() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/title.tscn")


func _difficulty() -> float:
	return 1.0 + min(time, 120.0) / 170.0


func _small_enemy_count() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if not e.is_in_group("boss"):
			n += 1
	return n


func _formation(form: String, n: int, width: float) -> Array:
	var margin := 70.0
	var xs: Array = []
	match form:
		"center":
			xs.append(width * 0.5)
		"left":
			xs.append(width * 0.3)
		"right":
			xs.append(width * 0.7)
		"sides":
			xs.append(width * 0.28)
			if n > 1:
				xs.append(width * 0.72)
		"random":
			for i in max(n, 1):
				xs.append(randf_range(margin, width - margin))
		"gap":
			var half: int = maxi(n, 2)
			if half % 2 == 1:
				half += 1
			var per_side: int = maxi(half / 2, 1)
			for i in half:
				var left: bool = i < per_side
				var slot: int = i if left else i - per_side
				var denom: float = max(float(per_side - 1), 1.0)
				var u: float = float(slot) / denom
				var x: float = lerp(margin, width * 0.36, u) if left else lerp(width * 0.64, width - margin, u)
				xs.append(x)
		_:
			if n <= 1:
				xs.append(width * 0.5)
			else:
				for i in n:
					xs.append(lerp(margin, width - margin, float(i) / float(n - 1)))
	return xs


func _bullet() -> Bullet:
	while pool.size() > 0:
		var b: Bullet = pool.pop_back()
		if is_instance_valid(b):
			return b
	var created := Bullet.new()
	bullets.add_child(created)
	return created


func _active_enemy_bullets() -> int:
	var n := 0
	for node in bullets.get_children():
		if node is Bullet and node.active and not node.from_player:
			n += 1
	return n


func _camera() -> void:
	cam = Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	cam.position = get_viewport_rect().size * 0.5
	add_child(cam)
	cam.make_current()


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_strength = 1.15
	env.glow_bloom = 0.18
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 0.8
	env.glow_hdr_scale = 2.2
	env.glow_hdr_luminance_cap = 16.0
	env.set("glow_levels/1", 0.0)
	env.set("glow_levels/2", 0.4)
	env.set("glow_levels/3", 0.7)
	env.set("glow_levels/4", 0.45)
	env.set("glow_levels/5", 0.2)
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -20
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("space_mix", float(meta.get("space", 0.0)))
	if float(meta.get("space", 0.0)) > 0.5:
		sky_mat.set_shader_parameter("zenith", Color(0.01, 0.015, 0.05))
		sky_mat.set_shader_parameter("horizon", Color(0.05, 0.08, 0.18))
		sky_mat.set_shader_parameter("glow_col", Color(0.25, 0.45, 0.9))
		sky_mat.set_shader_parameter("aurora", Color(0.45, 0.35, 0.9))
	rect.material = sky_mat
	layer.add_child(rect)


func _backdrop() -> void:
	var space := float(meta.get("space", 0.0))
	if space < 0.5:
		_drift("res://assets/sprites/city_lights.png", 22.0, 0.95, 1.0, true)
		_scatter("res://assets/sprites/cloud_a.png", 42.0, 0.28, 1.45, 4)
		_scatter("res://assets/sprites/cloud_b.png", 78.0, 0.42, 1.15, 4)
		_scatter("res://assets/sprites/cloud_c.png", 120.0, 0.24, 0.9, 5)
	else:
		_scatter("res://assets/sprites/debris_a.png", 55.0, 0.9, 0.85, 3)
		_scatter("res://assets/sprites/debris_b.png", 90.0, 0.85, 0.7, 3)
		_scatter("res://assets/sprites/debris_c.png", 140.0, 0.8, 0.6, 4)


func _drift(path: String, speed: float, alpha: float, scale: float, city: bool) -> void:
	var layer := Node2D.new()
	layer.set_script(load("res://scripts/drift_layer.gd"))
	layer.speed = speed
	layer.z_index = 0
	var tex := Art.tex(path)
	for i in 3:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.scale = Vector2(scale, scale)
		s.modulate = Color(1, 1, 1, alpha)
		s.position = Vector2(0, -i * tex.get_height())
		layer.add_child(s)
	add_child(layer)


func _scatter(path: String, speed: float, alpha: float, scale: float, count: int) -> void:
	var layer := Node2D.new()
	layer.set_script(load("res://scripts/drift_layer.gd"))
	layer.speed = speed
	layer.z_index = 1
	var tex := Art.tex(path)
	var view := get_viewport_rect().size
	for i in count:
		var s := Sprite2D.new()
		s.texture = tex
		s.scale = Vector2(scale, scale)
		s.modulate = Color(1, 1, 1, alpha)
		s.position = Vector2(randf_range(20, view.x - 20), randf_range(-view.y, view.y))
		layer.add_child(s)
	add_child(layer)


func _embers() -> void:
	var p := GPUParticles2D.new()
	p.texture = SoftTex.glow()
	p.amount = 42
	p.lifetime = 7.0
	p.preprocess = 2.0
	p.local_coords = false
	p.visibility_rect = Rect2(-200, -200, 1400, 1800)
	var view := get_viewport_rect().size
	p.position = view * 0.5
	p.z_index = 2
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(view.x * 0.55, view.y * 0.55, 1)
	proc.direction = Vector3(0, 1, 0)
	proc.spread = 18.0
	proc.initial_velocity_min = 16.0
	proc.initial_velocity_max = 70.0
	proc.gravity = Vector3(0, 12, 0)
	proc.scale_min = 0.15
	proc.scale_max = 0.45
	var space := float(meta.get("space", 0.0))
	proc.color = Color(1.0, 0.55, 0.25, 0.8) if space < 0.5 else Color(0.55, 0.75, 1.0, 0.75)
	p.process_material = proc
	p.emitting = true
	add_child(p)


func _smoke(delta: float) -> void:
	smoke_t += delta
	if smoke_step == 0 and smoke_t > 0.35:
		smoke_step = 1
		spawn_event({"k": "scout", "n": 2, "form": "center"})
		spawn_pickup("weapon", Vector2(360, 400))
		if player:
			player.weapon_level = 6
			player.sync_drones()
			player.try_bomb()
	if smoke_step == 1 and smoke_t > 1.1:
		smoke_step = 2
		_spawn_boss()
		for e in get_tree().get_nodes_in_group("boss"):
			if e.has_method("hurt"):
				e.hurt(500)
	if smoke_t > 2.6:
		var live := 0
		for node in bullets.get_children():
			if node is Bullet and node.active:
				live += 1
		var bosses := get_tree().get_nodes_in_group("boss").size()
		print("SMOKE_OK score=", Game.score, " hp=", player.hp if player else -1, " bullets=", live, " bosses=", bosses)
		get_tree().quit(0)


func _exit_tree() -> void:
	Engine.time_scale = 1.0

extends Area2D
class_name Boss

signal defeated

var kind := "eclipse"
var boss_name := "晦明 · 蚀冠"
var hp := 7600
var max_hp := 7600
var phase := 1
var dead := false
var vulnerable := false
var entering := true
var enter_t := 0.0
var t := 0.0
var flash := 0.0
var charging := false
var charge_mode := 0
var charge_t := 0.0
var aim_cd := 0.5
var side_cd := 0.3
var spiral_cd := 0.2
var spiral_a := 0.0
var ring_cd := 1.2
var ring_rot := 0.0
var special_cd := 5.0
var summon_cd := 6.0
var lane_t := -1.0
var lane_y := 480.0
var lane_hit := false
var home_y := 220.0
var color := Color(1.0, 0.32, 0.38)
var mat: ShaderMaterial
var lane: Polygon2D
var danger: Line2D
var stage: Node


func prepare(boss_kind: String, display_name: String) -> void:
	kind = boss_kind
	boss_name = display_name


func is_targetable() -> bool:
	return vulnerable and not dead


func _ready() -> void:
	stage = get_tree().get_first_node_in_group("stage")
	input_pickable = false
	collision_layer = Game.L_ENEMY
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("enemy")
	add_to_group("boss")
	z_index = 9
	if kind == "wreck":
		max_hp = 7000
		color = Color(0.45, 0.78, 1.0)
		home_y = 210.0
	else:
		max_hp = 7800
		color = Color(1.0, 0.34, 0.32)
	hp = max_hp
	var tex_name := "boss_wreck" if kind == "wreck" else "boss_eclipse"
	var target_w := 450.0 if kind == "wreck" else 490.0
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("res://assets/sprites/%s.png" % tex_name)
	var sc := target_w / float(sprite.texture.get_width())
	sprite.scale = Vector2(sc, sc)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sprite_glow.gdshader")
	mat.set_shader_parameter("emit_boost", 1.7)
	sprite.material = mat
	add_child(sprite)
	var core := Sprite2D.new()
	core.texture = SoftTex.glow()
	core.scale = Vector2(1.5, 1.5)
	core.modulate = Color(color.r * 1.4, color.g * 1.3, color.b * 1.3, 0.9)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	core.material = add
	core.position = Vector2(0, 10)
	add_child(core)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(target_w * 0.72, target_w * 0.34)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, 8)
	add_child(col)
	_make_lane()
	_engines()
	var view := get_viewport_rect().size
	global_position = Vector2(view.x * 0.5, -220)


func _engines() -> void:
	var p := GPUParticles2D.new()
	p.texture = SoftTex.glow()
	p.amount = 28
	p.lifetime = 0.45
	p.local_coords = false
	p.visibility_rect = Rect2(-800, -800, 1600, 1600)
	p.position = Vector2(0, -70)
	var mat_c := CanvasItemMaterial.new()
	mat_c.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat_c
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0, -1, 0)
	proc.spread = 22.0
	proc.initial_velocity_min = 40.0
	proc.initial_velocity_max = 120.0
	proc.gravity = Vector3(0, -10, 0)
	proc.scale_min = 0.4
	proc.scale_max = 1.1
	proc.color = color
	p.process_material = proc
	p.emitting = true
	add_child(p)


func _make_lane() -> void:
	var view := get_viewport_rect().size
	lane = Polygon2D.new()
	lane.polygon = PackedVector2Array([
		Vector2(0, -20), Vector2(view.x, -20), Vector2(view.x, 20), Vector2(0, 20)
	])
	lane.color = Color(1, 0.35, 0.25, 0.0)
	lane.z_index = 15
	lane.visible = false
	get_parent().add_child(lane)
	danger = Line2D.new()
	danger.width = 3.0
	danger.default_color = Color(1, 0.3, 0.25, 0.0)
	danger.z_index = 15
	get_parent().add_child(danger)


func _process(delta: float) -> void:
	if dead:
		return
	t += delta
	flash = move_toward(flash, 0.0, delta * 3.5)
	if mat:
		mat.set_shader_parameter("flash", flash if charge_mode != 1 else 0.85)
	var view := get_viewport_rect().size
	if entering:
		enter_t += delta
		var k := clampf(enter_t / 1.55, 0.0, 1.0)
		k = 1.0 - pow(1.0 - k, 3.0)
		global_position = Vector2(view.x * 0.5, lerp(-240.0, home_y, k))
		if enter_t >= 1.55:
			entering = false
			vulnerable = true
		_push_hud()
		return
	_move(delta, view)
	_guns(delta)
	_specials(delta, view)
	_lane(delta)
	_push_hud()


func _move(delta: float, view: Vector2) -> void:
	var cx := view.x * 0.5
	var speed_k := 1.15 if kind == "wreck" else 1.0
	if charge_mode == 2:
		global_position.y += 1040.0 * delta
		if global_position.y > view.y * 0.64:
			charge_mode = 3
			charging = false
		return
	if charge_mode == 3:
		global_position.y = move_toward(global_position.y, home_y, 460.0 * delta)
		global_position.x = move_toward(global_position.x, cx, 200.0 * delta)
		if abs(global_position.y - home_y) < 8.0:
			charge_mode = 0
		return
	if charge_mode == 1:
		global_position.x = move_toward(global_position.x, global_position.x, 0)
		return
	var tt := t * speed_k
	if phase == 1:
		global_position.x = cx + sin(tt * 0.9) * view.x * 0.22
		global_position.y = home_y + sin(tt * 1.6) * 14.0
	elif phase == 2:
		global_position.x = cx + sin(tt * 1.15) * view.x * 0.28
		global_position.y = home_y + sin(tt * 2.3) * 42.0
	else:
		global_position.x = cx + sin(tt * 1.5) * view.x * 0.14
		global_position.y = home_y - 6.0


func _guns(delta: float) -> void:
	aim_cd -= delta
	side_cd -= delta
	spiral_cd -= delta
	spiral_a += delta * (1.5 + float(phase) * 0.55) * (1.2 if kind == "wreck" else 1.0)
	if aim_cd <= 0.0:
		aim_cd = 0.92 - float(phase) * 0.14
		var count := 3 if phase == 1 else 5
		var spread := 26.0 if phase < 3 else 18.0
		var sp := 240.0 + float(phase) * 32.0 + (20.0 if kind == "wreck" else 0.0)
		var aim := _player() - global_position
		for v in Patterns.fan(aim, count, spread, sp):
			_shot(global_position + Vector2(0, 36), v, 14 + phase * 3, 8.0)
	if phase == 1 and side_cd <= 0.0:
		side_cd = 0.46
		var sp2 := 270.0
		_shot(global_position + Vector2(-160, 10), Vector2(0, sp2), 14, 7.0)
		_shot(global_position + Vector2(160, 10), Vector2(0, sp2), 14, 7.0)
	var spiral_on := phase >= 2 or kind == "wreck"
	if spiral_on and spiral_cd <= 0.0:
		spiral_cd = 0.1 if phase < 3 else 0.08
		var arms := 2 if kind == "eclipse" else 3
		var sp3 := 200.0 + float(phase) * 18.0
		for i in arms:
			var a := spiral_a + TAU * float(i) / float(arms)
			_shot(global_position, Vector2.from_angle(a) * sp3, 12, 7.0)
	if phase >= 3:
		ring_cd -= delta
		if ring_cd <= 0.0:
			ring_cd = 1.05 if kind == "eclipse" else 0.86
			ring_rot += 0.55
			_ring(18, 205.0, ring_rot, 0.5 if kind == "eclipse" else 0.34, kind == "eclipse")


func _specials(delta: float, view: Vector2) -> void:
	special_cd -= delta
	summon_cd -= delta
	if charge_mode == 1:
		charge_t += delta
		_show_danger(true)
		if charge_t > 0.62:
			charge_mode = 2
			charging = true
			_show_danger(false)
	if special_cd <= 0.0 and charge_mode == 0 and lane_t < 0.0:
		if phase >= 3 and randf() < 0.5:
			charge_mode = 1
			charge_t = 0.0
			charging = false
			special_cd = 8.0
			Audio.play("laser", 0.7)
		elif phase >= 2 and kind == "eclipse":
			lane_y = clampf(_player().y, 240.0, view.y - 200.0)
			lane_t = 0.0
			lane_hit = false
			special_cd = 6.4
		else:
			special_cd = 1.6
	if kind == "eclipse" and phase == 2 and summon_cd <= 0.0 and stage:
		summon_cd = 9.0
		if stage.has_method("spawn_event"):
			stage.spawn_event({"k": "scout", "n": 2, "form": "sides"})


func _lane(delta: float) -> void:
	if lane == null or lane_t < 0.0:
		return
	lane_t += delta
	lane.visible = true
	lane.position = Vector2(0, lane_y)
	if lane_t < 0.52:
		lane.color = Color(1, 0.25, 0.2, 0.28)
		lane.scale = Vector2(1, 0.45)
	else:
		lane.color = Color(1, 0.75, 0.4, 0.8)
		lane.scale = Vector2(1, 1.15)
		if not lane_hit:
			var p := get_tree().get_first_node_in_group("player")
			if p and p.get("alive") != false and abs(p.global_position.y - lane_y) < 26.0:
				lane_hit = true
				if p.has_method("hurt"):
					p.hurt(30)
	if lane_t > 0.74:
		lane.visible = false
		lane_t = -1.0


func _show_danger(on: bool) -> void:
	if danger == null:
		return
	var view := get_viewport_rect().size
	danger.points = PackedVector2Array([
		Vector2(global_position.x, 0),
		Vector2(global_position.x, view.y),
	])
	danger.default_color = Color(1, 0.25, 0.2, 0.65 if on else 0.0)
	danger.visible = on


func _ring(count: int, speed: float, rot: float, gap_w: float, double_gap: bool) -> void:
	for i in count:
		var a := rot + TAU * float(i) / float(count)
		var d1: float = absf(wrapf(a - rot, -PI, PI))
		if d1 < gap_w:
			continue
		if double_gap and abs(wrapf(a - rot - PI, -PI, PI)) < gap_w:
			continue
		_shot(global_position, Vector2.from_angle(a) * speed, 15, 8.0)


func _shot(pos: Vector2, vel: Vector2, dmg: int, rad: float) -> void:
	if stage and stage.has_method("spawn_enemy_bullet"):
		stage.spawn_enemy_bullet(pos, vel, dmg, rad, color)


func hurt(amount: int) -> void:
	if dead or not vulnerable:
		return
	hp -= amount
	flash = 1.0
	var ratio := float(hp) / float(max_hp)
	if phase == 1 and ratio <= 0.68:
		_advance(2)
	elif phase == 2 and ratio <= 0.34:
		_advance(3)
	if hp <= 0:
		_die()
	else:
		_push_hud()


func _advance(next: int) -> void:
	phase = next
	Vfx.shake(0.5)
	Vfx.explode(_fx(), global_position, false)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("banner"):
		hud.banner("相位 %s" % _roman(phase), "弹幕升级")
	_push_hud()


func _die() -> void:
	if dead:
		return
	dead = true
	vulnerable = false
	charging = false
	var fx := _fx()
	var gained := Game.note_kill(26000)
	Vfx.popup(fx, global_position, "+%d" % gained, Color(1, 0.85, 0.4))
	Vfx.explode(fx, global_position, true)
	Vfx.shake(1.0)
	if lane:
		lane.queue_free()
	if danger:
		danger.queue_free()
	defeated.emit()
	call_deferred("queue_free")


func _push_hud() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_boss"):
		hud.set_boss(boss_name, clampf(float(hp) / float(max_hp), 0.0, 1.0), phase)


func _player() -> Vector2:
	var p := get_tree().get_first_node_in_group("player")
	if p and p.get("alive") != false:
		return p.global_position
	var s := get_viewport_rect().size
	return Vector2(s.x * 0.5, s.y * 0.75)


func _fx() -> Node:
	return get_tree().get_first_node_in_group("fx")


func _roman(n: int) -> String:
	match n:
		2:
			return "II"
		3:
			return "III"
		_:
			return "I"

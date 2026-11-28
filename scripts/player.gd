extends Area2D
class_name Player

signal loadout_changed
signal died

const OFFSET := Vector2(0, -150)
const MAX_WEAPON := 6

var weapon_level := 1
var hp := 100
var max_hp := 100
var lives := 3
var bombs := 2
var shield_t := 0.0
var iframe := 1.5
var alive := true
var flash := 0.0
var tracking := false
var locked := false
var finger := -1
var target := Vector2.ZERO
var prev_x := 0.0
var fire_cd := 0.0
var missile_cd := 0.35
var laser_cd := 0.8
var bomb_cd := 0.0
var clock := 0.0
var shot_serial := 0
var stage: Node
var mat: ShaderMaterial
var shield: Sprite2D
var muzzle_l: Sprite2D
var muzzle_r: Sprite2D
var drones: Array[Node2D] = []


func _ready() -> void:
	stage = get_tree().get_first_node_in_group("stage")
	add_to_group("player")
	input_pickable = false
	collision_layer = Game.L_PLAYER
	collision_mask = Game.L_ENEMY | Game.L_PICKUP
	monitoring = true
	monitorable = true
	z_index = 12
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("res://assets/sprites/player.png")
	var sc := 118.0 / float(sprite.texture.get_width())
	sprite.scale = Vector2(sc, sc)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sprite_glow.gdshader")
	sprite.material = mat
	add_child(sprite)
	var shape := CircleShape2D.new()
	shape.radius = 13.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	shield = Sprite2D.new()
	shield.texture = SoftTex.quad()
	shield.scale = Vector2(3.6, 3.6)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shield.gdshader")
	shield.material = sm
	shield.visible = false
	shield.z_index = 2
	add_child(shield)
	muzzle_l = _muzzle()
	muzzle_r = _muzzle()
	add_child(muzzle_l)
	add_child(muzzle_r)
	_engine()
	area_entered.connect(_on_area)
	prev_x = global_position.x
	sync_drones()
	loadout_changed.emit()


func _muzzle() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = SoftTex.glow()
	s.scale = Vector2(0.35, 0.55)
	s.modulate = Color(0.6, 1.4, 2.0, 0.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.z_index = 3
	return s


func _engine() -> void:
	var p := GPUParticles2D.new()
	p.texture = SoftTex.glow()
	p.amount = 36
	p.lifetime = 0.32
	p.local_coords = false
	p.visibility_rect = Rect2(-600, -800, 1200, 1600)
	p.position = Vector2(0, 42)
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = cm
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0, 1, 0)
	proc.spread = 14.0
	proc.initial_velocity_min = 40.0
	proc.initial_velocity_max = 150.0
	proc.gravity = Vector3(0, 40, 0)
	proc.scale_min = 0.2
	proc.scale_max = 0.55
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.75, 0.35, 1))
	grad.set_color(1, Color(1.0, 0.25, 0.05, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	proc.color_ramp = ramp
	p.process_material = proc
	p.emitting = true
	add_child(p)
	if hp < max_hp:
		pass


func _input(event: InputEvent) -> void:
	if not alive:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _blocked(event.position):
				return
			if finger == -1:
				finger = event.index
				tracking = true
				locked = false
				target = _world(event.position) + OFFSET
		elif event.index == finger:
			finger = -1
			tracking = false
	elif event is InputEventScreenDrag and event.index == finger:
		target = _world(event.position) + OFFSET


func _process(delta: float) -> void:
	if not alive:
		return
	clock += delta
	iframe = max(iframe - delta, 0.0)
	shield_t = max(shield_t - delta, 0.0)
	bomb_cd = max(bomb_cd - delta, 0.0)
	flash = move_toward(flash, 0.0, delta * 6.0)
	if mat:
		mat.set_shader_parameter("flash", flash)
	shield.visible = shield_t > 0.0
	if shield.visible:
		shield.scale = Vector2.ONE * (3.35 + sin(clock * 9.0) * 0.12)
	if iframe > 0.0 and shield_t <= 0.0:
		modulate.a = 0.28 if fmod(iframe, 0.12) < 0.06 else 1.0
	else:
		modulate.a = 1.0
	if tracking:
		if not locked:
			global_position = global_position.move_toward(target, 2800.0 * delta)
			if global_position.distance_to(target) <= 8.0:
				locked = true
		else:
			global_position = target
	else:
		var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir != Vector2.ZERO:
			global_position += dir * 640.0 * delta
	_clamp()
	var dx := global_position.x - prev_x
	rotation = lerp(rotation, clampf(-dx * 0.015, -0.32, 0.32), 1.0 - exp(-8.0 * delta))
	prev_x = global_position.x
	_weapons(delta)
	_drones(delta)
	_fade_muzzle(delta)
	if Input.is_action_just_pressed("bomb"):
		try_bomb()


func try_bomb() -> void:
	if not alive or bombs <= 0 or bomb_cd > 0.0:
		Audio.ui()
		return
	bombs -= 1
	bomb_cd = 0.4
	iframe = max(iframe, 0.75)
	loadout_changed.emit()
	if stage and stage.has_method("detonate_bomb"):
		stage.detonate_bomb(global_position)
	Input.vibrate_handheld(50)


func apply_pickup(kind: String) -> void:
	match kind:
		"weapon":
			if weapon_level < MAX_WEAPON:
				weapon_level += 1
				sync_drones()
			else:
				Game.add_score(2000)
		"shield":
			shield_t = 5.2
			iframe = max(iframe, 0.2)
		"bomb":
			if bombs < 6:
				bombs += 1
			else:
				Game.add_score(1500)
		"life":
			if lives < 5:
				lives += 1
			else:
				Game.add_score(3000)
		_:
			Game.add_score(800)
	loadout_changed.emit()


func hurt(amount: int) -> void:
	if not alive or iframe > 0.0 or shield_t > 0.0:
		return
	hp -= amount
	iframe = 1.15
	flash = 1.0
	Game.break_combo()
	Audio.play("hit", randf_range(0.92, 1.05))
	Vfx.shake(0.42)
	Vfx.flash(Color(1, 0.4, 0.35, 0.28))
	Input.vibrate_handheld(35)
	loadout_changed.emit()
	if hp <= 0:
		_down()


func _down() -> void:
	lives -= 1
	var fx := get_tree().get_first_node_in_group("fx")
	Vfx.explode(fx, global_position, true)
	Audio.play("die")
	if lives <= 0:
		alive = false
		visible = false
		monitoring = false
		died.emit()
		return
	hp = max_hp
	weapon_level = maxi(1, weapon_level - 1)
	sync_drones()
	iframe = 2.3
	var s := get_viewport_rect().size
	global_position = Vector2(s.x * 0.5, s.y * 0.74)
	prev_x = global_position.x
	loadout_changed.emit()


func sync_drones() -> void:
	var want := 2 if weapon_level >= 5 else 0
	while drones.size() < want:
		var n := Node2D.new()
		var sp := Sprite2D.new()
		sp.texture = Art.tex("res://assets/sprites/drone.png")
		sp.scale = Vector2.ONE * (36.0 / float(sp.texture.get_width()))
		n.add_child(sp)
		n.set_meta("phase", float(drones.size()) * PI)
		n.set_meta("cd", 0.15)
		add_child(n)
		drones.append(n)
	while drones.size() > want:
		var extra: Node2D = drones.pop_back()
		extra.queue_free()


func _weapons(delta: float) -> void:
	fire_cd -= delta
	missile_cd -= delta
	laser_cd -= delta
	var interval := 0.125 - float(mini(weapon_level, 6)) * 0.008
	if fire_cd <= 0.0:
		fire_cd = interval
		_primary()
	if weapon_level >= 5 and missile_cd <= 0.0:
		missile_cd = 0.48
		_missile(Vector2(-28, 6), Vector2(-80, -520))
		_missile(Vector2(28, 6), Vector2(80, -520))
	if weapon_level >= 6 and laser_cd <= 0.0:
		laser_cd = 1.15
		if stage and stage.has_method("spawn_laser"):
			stage.spawn_laser(global_position + Vector2(0, -48).rotated(rotation))
		Audio.play("laser", randf_range(0.95, 1.05))


func _primary() -> void:
	var dmg := 8 + weapon_level
	var speed := 1120.0
	if weapon_level == 1:
		_shot(Vector2(-14, -36), Vector2(0, -speed), dmg)
		_shot(Vector2(14, -36), Vector2(0, -speed), dmg)
	elif weapon_level == 2:
		_shot(Vector2(0, -42), Vector2(0, -speed), dmg)
		_shot(Vector2(-18, -30), Vector2(-0.16, -1).normalized() * speed, dmg)
		_shot(Vector2(18, -30), Vector2(0.16, -1).normalized() * speed, dmg)
	else:
		var count := 5
		var spread := 8.0 if weapon_level < 6 else 6.5
		for i in count:
			var ang := deg_to_rad((float(i) - 2.0) * spread)
			var dir := Vector2(sin(ang), -cos(ang))
			_shot(Vector2((float(i) - 2.0) * 11.0, -34), dir * speed, dmg)
		if weapon_level >= 4:
			_shot(Vector2(-42, 0), Vector2(-0.42, -0.91).normalized() * speed, dmg - 1)
			_shot(Vector2(42, 0), Vector2(0.42, -0.91).normalized() * speed, dmg - 1)
	shot_serial += 1
	if shot_serial % 2 == 0:
		Audio.play("shoot", randf_range(0.96, 1.06))
	muzzle_l.position = Vector2(-14, -36)
	muzzle_r.position = Vector2(14, -36)
	muzzle_l.modulate.a = 1.0
	muzzle_r.modulate.a = 1.0
	muzzle_l.scale = Vector2(0.7, 0.9)
	muzzle_r.scale = Vector2(0.7, 0.9)


func _shot(local_off: Vector2, vel: Vector2, dmg: int) -> void:
	if stage and stage.has_method("spawn_player_bullet"):
		var pos := global_position + local_off.rotated(rotation)
		stage.spawn_player_bullet(pos, vel.rotated(rotation), dmg, "bolt", 0.0)


func _missile(local_off: Vector2, vel: Vector2) -> void:
	if stage and stage.has_method("spawn_player_bullet"):
		var pos := global_position + local_off.rotated(rotation)
		stage.spawn_player_bullet(pos, vel.rotated(rotation), 30, "missile", 980.0)
	Audio.play("missile", randf_range(0.94, 1.04))


func _drones(delta: float) -> void:
	for d in drones:
		var ph := float(d.get_meta("phase")) + clock * 2.5
		d.position = Vector2(cos(ph), sin(ph) * 0.72) * 64.0 + Vector2(0, 6)
		var cd := float(d.get_meta("cd")) - delta
		if cd <= 0.0:
			cd = 0.22
			if stage and stage.has_method("spawn_player_bullet"):
				var aim := Vector2(0, -1000)
				if weapon_level >= 6:
					var target := Game.nearest_enemy(d.global_position)
					if target:
						aim = (target.global_position - d.global_position).normalized() * 1000.0
				stage.spawn_player_bullet(d.global_position, aim, 8, "bolt", 0.0)
		d.set_meta("cd", cd)


func _fade_muzzle(delta: float) -> void:
	for m in [muzzle_l, muzzle_r]:
		m.modulate.a = move_toward(m.modulate.a, 0.0, delta * 8.0)
		m.scale = m.scale.move_toward(Vector2(0.3, 0.4), delta * 3.0)


func _clamp() -> void:
	var s := get_viewport_rect().size
	global_position.x = clampf(global_position.x, 32.0, s.x - 32.0)
	global_position.y = clampf(global_position.y, 70.0, s.y - 78.0)


func _world(screen: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen


func _blocked(screen: Vector2) -> bool:
	var hud := get_tree().get_first_node_in_group("hud")
	return hud != null and hud.has_method("blocks") and bool(hud.blocks(screen))


func _on_area(area: Area2D) -> void:
	if not alive:
		return
	if area.is_in_group("pickup") and area.has_method("collect"):
		area.collect(self)
	elif area.is_in_group("enemy"):
		var ram := 46 if area.is_in_group("boss") and bool(area.get("charging")) else 32
		hurt(ram)
		if area.has_method("hurt") and not area.is_in_group("boss"):
			area.hurt(70)
		elif area.is_in_group("boss") and area.has_method("hurt"):
			area.hurt(40)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 3.0, Color(1, 1, 1, 0.95))
	draw_arc(Vector2.ZERO, 8.0, 0, TAU, 18, Color(0.5, 0.95, 1, 0.8), 1.5, true)

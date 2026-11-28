extends Area2D
class_name Enemy

const SPECS := {
	"scout": {"hp": 42, "score": 120, "w": 54, "tex": "scout", "radius": 18},
	"dart": {"hp": 30, "score": 150, "w": 92, "tex": "dart", "radius": 22},
	"gunship": {"hp": 280, "score": 420, "w": 108, "tex": "gunship", "radius": 38},
	"flanker": {"hp": 90, "score": 240, "w": 86, "tex": "dart", "radius": 24},
	"turret": {"hp": 170, "score": 340, "w": 70, "tex": "turret", "radius": 28},
	"sting": {"hp": 22, "score": 160, "w": 40, "tex": "sting", "radius": 14},
	"elite": {"hp": 1500, "score": 2800, "w": 176, "tex": "elite", "radius": 62},
}

var kind := "scout"
var diff := 1.0
var from_side := ""
var hp := 10
var score := 100
var dead := false
var t := 0.0
var origin := Vector2.ZERO
var flash := 0.0
var cd := 0.8
var cd2 := 1.6
var shot_once := false
var mat: ShaderMaterial
var base_mod := Color.WHITE


func prepare(k: String, difficulty: float, extra: Dictionary) -> void:
	kind = k
	diff = difficulty
	from_side = str(extra.get("from", ""))


func _ready() -> void:
	input_pickable = false
	collision_layer = Game.L_ENEMY
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("enemy")
	z_index = 8
	var spec: Dictionary = SPECS.get(kind, SPECS["scout"])
	hp = int(float(spec["hp"]) * (0.82 + diff * 0.28))
	score = int(spec["score"])
	origin = position
	var sprite := Sprite2D.new()
	sprite.texture = Art.tex("res://assets/sprites/%s.png" % str(spec["tex"]))
	var sc := float(spec["w"]) / float(sprite.texture.get_width())
	sprite.scale = Vector2(sc, sc)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sprite_glow.gdshader")
	sprite.material = mat
	add_child(sprite)
	if kind == "flanker":
		sprite.modulate = Color(1.0, 0.72, 0.72)
		base_mod = sprite.modulate
	var shadow := Sprite2D.new()
	shadow.texture = SoftTex.glow()
	shadow.modulate = Color(0, 0, 0, 0.35)
	shadow.scale = Vector2(sc * 1.4, sc * 0.55)
	shadow.position = Vector2(0, float(spec["radius"]) * 0.85)
	shadow.z_index = -1
	add_child(shadow)
	var shape := CircleShape2D.new()
	shape.radius = float(spec["radius"])
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	if kind == "elite":
		var tag := UiKit.label("精英", 18, Color(1.0, 0.86, 0.45))
		tag.position = Vector2(-22, -float(spec["w"]) * 0.62)
		add_child(tag)


func _process(delta: float) -> void:
	if dead:
		return
	t += delta
	flash = move_toward(flash, 0.0, delta * 5.0)
	if mat:
		mat.set_shader_parameter("flash", flash)
	cd -= delta
	cd2 -= delta
	var view := get_viewport_rect().size
	match kind:
		"scout":
			position.y += (150.0 + diff * 28.0) * delta
			position.x += sin(t * 1.5 + origin.x * 0.01) * 30.0 * delta
			_try_aimed(1, 0.0, 220.0 + diff * 20.0, 1.4, 12)
		"dart":
			position.y += 255.0 * delta
			position.x = origin.x + sin(t * 2.5) * 120.0
			if not shot_once and global_position.y > 240.0:
				shot_once = true
				_fan(Vector2.DOWN, 3, 32.0, 250.0, 14, _color())
		"gunship":
			if global_position.y < 210.0:
				position.y += 120.0 * delta
			else:
				var px := _player().x
				position.x = move_toward(position.x, px, 48.0 * delta)
			if t > 11.0:
				position.y += 150.0 * delta
			_try_aimed(3, 24.0, 290.0 + diff * 16.0, 1.05, 18)
		"flanker":
			var dir := 1.0 if from_side != "right" else -1.0
			position.x += dir * 250.0 * delta
			position.y += (36.0 + sin(t * 3.0) * 50.0) * delta
			if cd <= 0.0 and global_position.y > 40.0:
				cd = 0.62
				_fan(Vector2.DOWN, 3, 18.0, 300.0, 14, _color())
		"turret":
			position.y += 46.0 * delta
			if cd <= 0.0 and global_position.y > 30.0:
				cd = 0.16
				var a := t * (1.7 + diff * 0.25)
				var sp := 190.0 + diff * 24.0
				for k in 2:
					_emit(Vector2.from_angle(a + PI * k) * sp, 14, 7.5, _color())
		"sting":
			position.y += (320.0 + diff * 30.0) * delta
			position.x = origin.x + sin(t * 3.4) * 140.0
		"elite":
			if global_position.y < 250.0:
				position.y += 100.0 * delta
			else:
				position.x += sin(t * 0.7) * 36.0 * delta
			if cd <= 0.0:
				cd = 0.78
				_try_aimed(5, 40.0, 300.0 + diff * 20.0, 0.0, 18, true)
			if cd2 <= 0.0:
				cd2 = 2.15
				for v in Patterns.ring(14, 185.0 + diff * 12.0, t * 0.6):
					_emit(v, 16, 8.0, Color(1.0, 0.9, 0.55))
	if global_position.y > view.y + 90.0 or global_position.x < -160.0 or global_position.x > view.x + 160.0:
		if t > 0.45:
			queue_free()


func hurt(amount: int) -> void:
	if dead:
		return
	hp -= amount
	flash = 1.0
	if hp <= 0:
		die()


func die() -> void:
	if dead:
		return
	dead = true
	var gained := Game.note_kill(score)
	var fx := _fx()
	var col := Color(1.0, 0.86, 0.45) if kind == "elite" else Color(0.85, 0.95, 1.0)
	Vfx.popup(fx, global_position, "+%d" % gained, col)
	Vfx.explode(fx, global_position, kind == "elite")
	_drop()
	if kind == "elite":
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and hud.has_method("toast"):
			hud.toast("精英击坠")
	call_deferred("queue_free")


func silent_die() -> void:
	if dead:
		return
	dead = true
	Vfx.explode(_fx(), global_position, false)
	queue_free()


func _drop() -> void:
	var stage := get_tree().get_first_node_in_group("stage")
	if stage == null or not stage.has_method("spawn_pickup"):
		return
	if kind == "elite":
		stage.call_deferred("spawn_pickup", "weapon", global_position + Vector2(-16, 0))
		stage.call_deferred("spawn_pickup", "score", global_position + Vector2(22, 8))
		return
	var roll := randf()
	var drop := ""
	if roll < 0.075:
		drop = "weapon"
	elif roll < 0.115:
		drop = "shield"
	elif roll < 0.15:
		drop = "bomb"
	elif roll < 0.34:
		drop = "score"
	if drop != "":
		stage.call_deferred("spawn_pickup", drop, global_position)


func _try_aimed(count: int, spread: float, speed: float, every: float, dmg: int, force: bool = false) -> void:
	if global_position.y < 16.0:
		return
	if not force:
		if every > 0.0 and cd > 0.0:
			return
		if every > 0.0:
			cd = every
	var aim := _player() - global_position
	_fan(aim, count, spread, speed, dmg, _color())


func _fan(dir: Vector2, count: int, spread: float, speed: float, dmg: int, color: Color) -> void:
	for v in Patterns.fan(dir, count, spread, speed):
		_emit(v, dmg, 8.0, color)


func _emit(vel: Vector2, dmg: int, rad: float, color: Color) -> void:
	var stage := get_tree().get_first_node_in_group("stage")
	if stage and stage.has_method("spawn_enemy_bullet"):
		stage.spawn_enemy_bullet(global_position + Vector2(0, 16), vel, dmg, rad, color)


func _color() -> Color:
	match kind:
		"scout":
			return Color(1.0, 0.38, 0.62)
		"dart", "flanker":
			return Color(1.0, 0.48, 0.28)
		"gunship":
			return Color(1.0, 0.78, 0.32)
		"turret":
			return Color(0.7, 0.45, 1.0)
		"elite":
			return Color(1.0, 0.92, 0.55)
		_:
			return Color(1.0, 0.4, 0.45)


func _player() -> Vector2:
	var p := get_tree().get_first_node_in_group("player")
	if p and p.get("alive") != false:
		return p.global_position
	var s := get_viewport_rect().size
	return Vector2(s.x * 0.5, s.y * 0.78)


func _fx() -> Node:
	return get_tree().get_first_node_in_group("fx")

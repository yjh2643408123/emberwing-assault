extends Area2D
class_name Bullet

var velocity := Vector2.ZERO
var damage := 10
var from_player := false
var radius := 8.0
var life := 3.5
var homing := 0.0
var speed := 700.0
var active := false
var kind := "orb"
var flash_color := Color.WHITE
var _shape: CircleShape2D
var _sprite: Sprite2D
var _age := 0.0


func _ready() -> void:
	input_pickable = false
	monitoring = false
	monitorable = false
	_shape = CircleShape2D.new()
	var col := CollisionShape2D.new()
	col.shape = _shape
	add_child(col)
	_sprite = Sprite2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sprite.material = mat
	add_child(_sprite)
	area_entered.connect(_on_area)
	visible = false


func activate(data: Dictionary) -> void:
	from_player = bool(data.get("from_player", false))
	velocity = data.get("velocity", Vector2.UP * 800)
	damage = int(data.get("damage", 10))
	radius = float(data.get("radius", 8.0))
	life = float(data.get("life", 3.2))
	homing = float(data.get("homing", 0.0))
	speed = velocity.length()
	kind = str(data.get("kind", "orb" if not from_player else "bolt"))
	flash_color = data.get("color", Color(1, 0.35, 0.5))
	global_position = data.get("pos", Vector2.ZERO)
	active = true
	visible = true
	_age = 0.0
	_shape.radius = radius
	collision_layer = Game.L_PBULLET if from_player else Game.L_EBULLET
	collision_mask = Game.L_ENEMY if from_player else Game.L_PLAYER
	monitoring = true
	monitorable = false
	z_index = 14 if from_player else 16
	if kind == "bolt":
		_sprite.texture = Art.tex("res://assets/sprites/bolt.png")
		_sprite.scale = Vector2(0.55, 0.7)
		_sprite.modulate = Color(0.55, 1.5, 2.3, 1)
	elif kind == "missile":
		_sprite.texture = Art.tex("res://assets/sprites/pickup_bomb.png")
		_sprite.scale = Vector2(0.28, 0.28)
		_sprite.modulate = Color(1.4, 0.7, 0.3, 1)
	else:
		_sprite.texture = Art.tex("res://assets/sprites/orb.png")
		var s: float = maxf(radius / 14.0, 0.45)
		_sprite.scale = Vector2(s, s)
		_sprite.modulate = Color(flash_color.r * 1.5, flash_color.g * 1.4, flash_color.b * 1.4, 1)
	rotation = velocity.angle() + PI * 0.5


func _physics_process(delta: float) -> void:
	if not active:
		return
	_age += delta
	life -= delta
	if life <= 0.0:
		consume()
		return
	if homing > 0.0:
		var target: Node2D = Game.nearest_enemy(global_position)
		if target:
			var desired: Vector2 = (target.global_position - global_position).normalized() * maxf(speed, 520.0)
			velocity = velocity.move_toward(desired, homing * delta)
			speed = velocity.length()
	global_position += velocity * delta
	rotation = velocity.angle() + PI * 0.5
	var view := get_viewport_rect().size
	if global_position.x < -80 or global_position.y < -100 or global_position.x > view.x + 80 or global_position.y > view.y + 100:
		consume()


func _on_area(area: Area2D) -> void:
	if not active:
		return
	if from_player and area.is_in_group("enemy"):
		if area.has_method("is_targetable") and not bool(area.is_targetable()):
			return
		if area.has_method("hurt"):
			area.hurt(damage)
		consume()
	elif (not from_player) and area.is_in_group("player"):
		if area.has_method("hurt"):
			area.hurt(damage)
		consume()


func consume() -> void:
	if not active:
		return
	active = false
	visible = false
	call_deferred("_park")
	var stage := get_tree().get_first_node_in_group("stage")
	if stage and stage.has_method("recycle_bullet"):
		stage.recycle_bullet(self)
	else:
		queue_free()


func _park() -> void:
	if active:
		return
	monitoring = false
	global_position = Vector2(-4000, -4000)

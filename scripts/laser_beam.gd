extends Area2D

var life := 0.18
var tick := 0.0


func _ready() -> void:
	input_pickable = false
	collision_layer = Game.L_PBULLET
	collision_mask = Game.L_ENEMY
	monitoring = true
	monitorable = false
	z_index = 18
	var length: float = maxf(global_position.y + 40.0, 80.0)
	var width := 16.0
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, length)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position = Vector2(0, -length * 0.5)
	add_child(col)
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-width * 0.5, 0),
		Vector2(width * 0.5, 0),
		Vector2(width * 0.5, -length),
		Vector2(-width * 0.5, -length),
	])
	poly.uv = PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/laser.gdshader")
	poly.material = mat
	add_child(poly)


func _physics_process(delta: float) -> void:
	life -= delta
	tick -= delta
	if tick <= 0.0:
		tick = 0.05
		for area in get_overlapping_areas():
			if area.is_in_group("enemy") and area.has_method("hurt"):
				if area.has_method("is_targetable") and not bool(area.is_targetable()):
					continue
				area.hurt(22)
	if life <= 0.0:
		queue_free()

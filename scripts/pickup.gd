extends Area2D
class_name Pickup

var kind := "score"
var bob := 0.0
var taken := false


func _ready() -> void:
	input_pickable = false
	collision_layer = Game.L_PICKUP
	collision_mask = 0
	monitoring = false
	monitorable = true
	add_to_group("pickup")
	var shape := CircleShape2D.new()
	shape.radius = 22
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	var sprite := Sprite2D.new()
	var path := "res://assets/sprites/pickup_%s.png" % kind
	if not ResourceLoader.exists(path):
		path = "res://assets/sprites/pickup_score.png"
	sprite.texture = Art.tex(path)
	sprite.scale = Vector2(0.62, 0.62)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	# Keep the icon readable: mix a normal sprite under a soft glow.
	sprite.material = null
	add_child(sprite)
	var glow := Sprite2D.new()
	glow.texture = SoftTex.glow()
	glow.scale = Vector2(1.6, 1.6)
	glow.modulate = Color(0.5, 0.9, 1.0, 0.45)
	glow.material = mat
	glow.z_index = -1
	add_child(glow)
	z_index = 6


func setup(k: String) -> void:
	kind = k


func _process(delta: float) -> void:
	if taken:
		return
	bob += delta
	var player := get_tree().get_first_node_in_group("player")
	if player and global_position.distance_to(player.global_position) < 168.0:
		global_position = global_position.move_toward(player.global_position, 560.0 * delta)
	else:
		position.y += 78.0 * delta
		position.x += sin(bob * 2.4) * 18.0 * delta
	rotation = sin(bob * 2.2) * 0.18
	scale = Vector2.ONE * (1.0 + sin(bob * 5.0) * 0.06)
	var view := get_viewport_rect().size
	if global_position.y > view.y + 50:
		queue_free()


func collect(player: Node) -> void:
	if taken:
		return
	taken = true
	if player.has_method("apply_pickup"):
		player.apply_pickup(kind)
	Audio.play("pickup", randf_range(0.96, 1.06))
	call_deferred("queue_free")

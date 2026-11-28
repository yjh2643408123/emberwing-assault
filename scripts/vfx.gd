extends RefCounted
class_name Vfx


static func shake(amount: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var stage := tree.get_first_node_in_group("stage")
	if stage and stage.has_method("add_trauma"):
		stage.add_trauma(amount)


static func flash(color: Color) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var hud := tree.get_first_node_in_group("hud")
	if hud and hud.has_method("flash"):
		hud.flash(color)


static func explode(parent: Node, pos: Vector2, big: bool) -> void:
	if parent == null:
		return
	var root := Node2D.new()
	root.position = pos
	root.z_index = 30
	parent.add_child(root)
	var core := Sprite2D.new()
	core.texture = SoftTex.glow()
	core.scale = Vector2(0.4, 0.4) if not big else Vector2(0.9, 0.9)
	core.modulate = Color(1.6, 1.2, 0.7, 1)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	core.material = add
	root.add_child(core)
	var ring := Sprite2D.new()
	ring.texture = SoftTex.quad()
	ring.scale = Vector2(2.2, 2.2)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shockwave.gdshader")
	sm.set_shader_parameter("progress", 0.0)
	ring.material = sm
	root.add_child(ring)
	_burst(root, Color(1.0, 0.62, 0.28), 26 if big else 14, 0.5 if big else 0.34, 280 if big else 180)
	_burst(root, Color(0.55, 0.85, 1.0), 10 if big else 6, 0.4, 140)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", core.scale * (4.2 if big else 2.6), 0.28)
	tw.tween_property(core, "modulate:a", 0.0, 0.32)
	tw.tween_method(func(v): sm.set_shader_parameter("progress", v), 0.0, 1.0, 0.48)
	tw.chain().tween_callback(root.queue_free)
	shake(0.55 if big else 0.18)
	Audio.play("explosion_big" if big else "explosion", randf_range(0.9, 1.08))


static func popup(parent: Node, pos: Vector2, text: String, color: Color) -> void:
	if parent == null:
		return
	var l := UiKit.label(text, 22, color)
	l.position = pos + Vector2(-30, -20)
	l.z_index = 40
	parent.add_child(l)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 48, 0.55)
	tw.tween_property(l, "modulate:a", 0.0, 0.55).set_delay(0.15)
	tw.chain().tween_callback(l.queue_free)


static func _burst(parent: Node, color: Color, amount: int, life: float, speed: float) -> void:
	var p := GPUParticles2D.new()
	p.texture = SoftTex.glow()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.92
	p.local_coords = true
	p.visibility_rect = Rect2(-400, -400, 800, 800)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0, -1, 0)
	proc.spread = 180.0
	proc.initial_velocity_min = speed * 0.35
	proc.initial_velocity_max = speed
	proc.gravity = Vector3(0, 30, 0)
	proc.damping_min = 60.0
	proc.damping_max = 140.0
	proc.scale_min = 0.25
	proc.scale_max = 0.85
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color.r, color.g, color.b, 0))
	var ramp := GradientTexture1D.new()
	ramp.gradient = grad
	proc.color_ramp = ramp
	p.process_material = proc
	parent.add_child(p)
	p.emitting = true

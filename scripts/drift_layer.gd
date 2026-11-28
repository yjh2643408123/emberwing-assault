extends Node2D

var speed := 80.0
var margin := 320.0


func _process(delta: float) -> void:
	var h := get_viewport_rect().size.y
	for c in get_children():
		c.position.y += speed * delta
		if c.position.y > h + margin:
			c.position.y -= h + margin * 2.0

extends RefCounted
class_name Patterns


static func fan(dir: Vector2, count: int, spread_deg: float, speed: float) -> Array:
	var out: Array = []
	var base := Vector2.DOWN if dir.length() < 0.001 else dir.normalized()
	if count <= 1:
		out.append(base * speed)
		return out
	var mid := base.angle()
	var spread := deg_to_rad(spread_deg)
	for i in count:
		var t := float(i) / float(count - 1)
		var a := mid - spread * 0.5 + spread * t
		out.append(Vector2.from_angle(a) * speed)
	return out


static func ring(count: int, speed: float, rot: float, gap: float = -1.0, gap_width: float = 0.45) -> Array:
	var out: Array = []
	for i in count:
		var a := rot + TAU * float(i) / float(count)
		if gap >= 0.0:
			var d: float = absf(wrapf(a - gap, -PI, PI))
			var d2: float = absf(wrapf(a - gap - PI, -PI, PI))
			if d < gap_width or d2 < gap_width:
				continue
		out.append(Vector2.from_angle(a) * speed)
	return out

extends RefCounted
class_name SoftTex

static var _glow: Texture2D
static var _quad: Texture2D


static func glow() -> Texture2D:
	if _glow != null:
		return _glow
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(31.5, 31.5)
	for y in n:
		for x in n:
			var d := Vector2(x, y).distance_to(c) / 31.5
			var a := 0.0
			if d < 1.0:
				a = pow(1.0 - d, 1.7)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_glow = ImageTexture.create_from_image(img)
	return _glow


static func quad() -> Texture2D:
	if _quad != null:
		return _quad
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	_quad = ImageTexture.create_from_image(img)
	return _quad

extends RefCounted
class_name UiKit

static var _font: Font


static func font() -> Font:
	if _font != null:
		return _font
	var latin: FontFile = load("res://assets/fonts/NotoSans-Bold.ttf")
	var cjk: FontFile = load("res://assets/fonts/DroidSansFallbackFull.ttf")
	var main := latin.duplicate() as FontFile
	if main:
		main.fallbacks = [cjk]
		_font = main
	else:
		latin.fallbacks = [cjk]
		_font = latin
	return _font


static func style(bg: Color, border: Color, radius: int = 14, margin: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin - 2
	s.content_margin_bottom = margin - 2
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 10
	s.shadow_offset = Vector2(0, 4)
	return s


static func button(text: String, fill: Color, border: Color, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_color_override("font_pressed_color", Color(1, 0.92, 0.8))
	b.add_theme_stylebox_override("normal", style(fill, border, 16, 16))
	b.add_theme_stylebox_override("hover", style(fill.lightened(0.12), border.lightened(0.2), 16, 16))
	b.add_theme_stylebox_override("pressed", style(fill.darkened(0.15), border, 16, 16))
	b.add_theme_stylebox_override("focus", style(fill, border, 16, 16))
	return b


static func label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	return l

shader_type canvas_item;

uniform vec4 color_a : source_color = vec4(0.45, 0.05, 0.06, 1.0);
uniform vec4 color_b : source_color = vec4(0.08, 0.01, 0.02, 1.0);

void fragment() {
	float s = step(0.5, fract(UV.x * 16.0 + UV.y * 1.5 - TIME * 0.8));
	vec3 col = mix(color_b.rgb, color_a.rgb, s);
	float edge = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	COLOR = vec4(col, 0.94 * edge);
}

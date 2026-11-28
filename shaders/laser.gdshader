shader_type canvas_item;
render_mode blend_add;

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float core = smoothstep(0.28, 0.0, x);
	float glow = smoothstep(1.0, 0.0, x);
	float scroll = 0.7 + 0.3 * sin(UV.y * 48.0 - TIME * 36.0);
	vec3 col = mix(vec3(0.25, 0.75, 1.0), vec3(1.0), core);
	COLOR = vec4(col * (1.2 + core), (glow * 0.35 + core) * scroll);
}

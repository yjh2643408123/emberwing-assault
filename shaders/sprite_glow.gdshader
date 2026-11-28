shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float emit_boost = 1.45;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 col = tex.rgb;
	float peak = max(col.r, max(col.g, col.b));
	float emit = smoothstep(0.58, 0.95, peak);
	col *= mix(1.0, emit_boost, emit);
	col = mix(col, vec3(1.0, 0.98, 0.96), flash);
	COLOR = vec4(col, tex.a);
}

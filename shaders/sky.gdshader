shader_type canvas_item;

uniform vec4 zenith : source_color = vec4(0.015, 0.02, 0.05, 1.0);
uniform vec4 mid_col : source_color = vec4(0.08, 0.05, 0.12, 1.0);
uniform vec4 horizon : source_color = vec4(0.28, 0.09, 0.08, 1.0);
uniform vec4 glow_col : source_color = vec4(1.0, 0.42, 0.18, 1.0);
uniform vec4 aurora : source_color = vec4(0.25, 0.75, 0.85, 1.0);
uniform float scroll = 0.0;
uniform float space_mix = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float y = uv.y;
	vec3 col = mix(horizon.rgb, mid_col.rgb, smoothstep(0.0, 0.42, y));
	col = mix(col, zenith.rgb, smoothstep(0.28, 0.92, y));
	col += glow_col.rgb * exp(-y * 4.2) * (0.55 * (1.0 - space_mix));

	vec2 suv = uv * vec2(120.0, 210.0);
	suv.y += scroll * (0.12 + space_mix * 0.2);
	vec2 cell = floor(suv);
	float h = hash(cell);
	float tw = 0.45 + 0.55 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
	float star = step(0.988 - space_mix * 0.01, h) * tw;
	float cross = smoothstep(0.08, 0.0, abs(fract(suv.x) - 0.5)) * smoothstep(0.22, 0.0, abs(fract(suv.y) - 0.5));
	col += vec3(0.75, 0.85, 1.0) * star * (0.35 + space_mix * 0.9) * (0.65 + cross);

	float wave = sin(uv.x * 5.5 + TIME * 0.18 + scroll * 0.01) * 0.045;
	float band = smoothstep(0.16, 0.0, abs(uv.y - 0.38 - wave));
	col += aurora.rgb * band * 0.38 * (1.0 - space_mix * 0.45);
	float wave2 = sin(uv.x * 8.0 - TIME * 0.12 + 1.7) * 0.03;
	float band2 = smoothstep(0.07, 0.0, abs(uv.y - 0.5 - wave2));
	col += vec3(1.0, 0.45, 0.22) * band2 * 0.22 * (1.0 - space_mix);

	// Nebula wash for the debris stage.
	float neb = sin(uv.x * 3.0 + TIME * 0.05) * sin(uv.y * 2.2 - scroll * 0.02);
	col += vec3(0.25, 0.15, 0.45) * smoothstep(0.2, 0.9, neb) * space_mix * 0.45;
	col += vec3(0.05, 0.12, 0.28) * (1.0 - y) * space_mix * 0.35;

	COLOR = vec4(col, 1.0);
}

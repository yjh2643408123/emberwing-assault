shader_type canvas_item;
render_mode blend_add;

uniform float progress = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring_r = mix(0.12, 0.96, progress);
	float ring = smoothstep(0.08, 0.0, abs(r - ring_r));
	float a = ring * (1.0 - progress);
	vec3 col = mix(vec3(1.0, 0.78, 0.45), vec3(0.55, 0.9, 1.0), progress);
	COLOR = vec4(col * 1.4, a);
}

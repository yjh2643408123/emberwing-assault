shader_type canvas_item;

uniform float danger = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(0.82, 1.0));
	float v = smoothstep(0.55, 1.35, r);
	float pulse = 0.65 + 0.35 * sin(TIME * 5.5);
	vec3 red = vec3(0.55, 0.02, 0.05);
	float a = v * 0.62 + danger * pulse * smoothstep(0.15, 1.15, r) * 0.55;
	vec3 col = mix(vec3(0.0), red, clamp(danger, 0.0, 1.0));
	COLOR = vec4(col, a);
}

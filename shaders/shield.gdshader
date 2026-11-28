shader_type canvas_item;
render_mode blend_add;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ring = smoothstep(0.72, 0.9, r) * smoothstep(1.05, 0.88, r);
	float inner = smoothstep(0.95, 0.15, r) * 0.1;
	float scan = 0.55 + 0.45 * sin(p.y * 16.0 - TIME * 7.0);
	float ang = atan(p.y, p.x);
	float hex = abs(fract(ang * 2.6 + TIME * 0.15) - 0.5);
	float hexline = smoothstep(0.07, 0.0, hex) * smoothstep(0.95, 0.4, r);
	vec3 col = mix(vec3(0.35, 0.85, 1.0), vec3(0.85, 1.0, 1.0), ring);
	float pulse = 0.82 + 0.18 * sin(TIME * 6.0);
	float a = (ring * scan + inner + hexline * 0.45) * pulse;
	a *= smoothstep(1.08, 0.86, r);
	COLOR = vec4(col * 1.35, a);
}

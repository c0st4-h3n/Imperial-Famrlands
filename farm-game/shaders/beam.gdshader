shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float power = 1.0;
varying float hy;
void vertex() { hy = VERTEX.y; }
void fragment() {
	float rings = 0.55 + 0.45 * sin(hy * 9.0 + TIME * 9.0);
	float fr = pow(1.0 - abs(dot(NORMAL, VIEW)), 0.6);
	ALBEDO = vec3(0.45, 1.0, 0.55) * rings * (0.35 + fr * 0.4) * power;
}

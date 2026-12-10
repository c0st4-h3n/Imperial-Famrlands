shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 rnd2(vec2 p) { return vec2(hash2(p), hash2(p + 17.3)); }
// Voronoi animado: linhas de caustica estilo desenho animado
float cells(vec2 x, float t) {
	vec2 n = floor(x);
	vec2 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = 0.5 + 0.4 * sin(t + 6.2831 * rnd2(n + g));
			float d = length(g + o - f);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	return d2 - d1;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(TIME * 1.6 + wp.x * 1.1 + wp.z * 0.8) * 0.035;
}

void fragment() {
	float c = cells(wp.xz * 1.7, TIME * 0.9);
	float line = 1.0 - smoothstep(0.02, 0.06, c);
	vec3 deep = vec3(0.02, 0.22, 0.55);
	vec3 shallow = vec3(0.05, 0.5, 0.7);
	vec3 col = mix(deep, shallow, smoothstep(0.0, 0.6, c));
	col = mix(col, vec3(0.92, 1.0, 1.0), line * 0.7);
	ALBEDO = col;
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
	EMISSION = col * 0.12;
}

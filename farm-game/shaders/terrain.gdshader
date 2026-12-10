shader_type spatial;
// Hexagonos da ilha: topo colorido por vertice, laterais de terra em camadas.
varying vec3 wpos;
varying vec3 onrm;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
float noise(vec3 x) {
	float fy = floor(x.y);
	float t = x.y - fy;
	t = t * t * (3.0 - 2.0 * t);
	vec2 uv = (x.xz + 0.5) / 64.0;
	float a = texture(noise_tex, uv + fy * vec2(0.171875, 0.453125)).r;
	float b = texture(noise_tex, uv + (fy + 1.0) * vec2(0.171875, 0.453125)).r;
	return mix(a, b, t);
}

void vertex() {
	wpos = VERTEX;
	onrm = NORMAL;
}

void fragment() {
	vec3 col;
	vec3 vc = pow(COLOR.rgb, vec3(2.2));
	if (UV.x > 0.5) {
		// topo: UV.y = 1 terra arada, 2 = areia, 0 = grama
		float n = noise(wpos * 1.3) * 0.6 + noise(wpos * 5.0) * 0.4;
		col = vc * mix(0.86, 1.1, n);
		if (UV.y > 0.5 && UV.y < 1.5) {
			float f = sin(wpos.x * 7.5 + sin(wpos.z * 2.0) * 0.3) * 0.5 + 0.5;
			col *= mix(0.68, 1.08, smoothstep(0.15, 0.85, f));
		} else if (UV.y > 2.5) {
			// grama em grid: xadrez sutil que mostra as celulas, como no Clash
			vec2 cell = floor(wpos.xz);
			col *= mix(0.93, 1.04, mod(cell.x + cell.y, 2.0));
			float blades = smoothstep(0.72, 0.8, noise(wpos * vec3(9.0, 1.0, 9.0)));
			col *= 1.0 - blades * 0.1;
		} else if (UV.y < 0.5) {
			float blades = smoothstep(0.72, 0.8, noise(wpos * vec3(9.0, 1.0, 9.0)));
			col *= 1.0 - blades * 0.12;
		}
	} else {
		float y = wpos.y;
		float edge = -0.38 + noise(vec3(wpos.x * 2.5, 0.0, wpos.z * 2.5)) * 0.3;
		vec3 dirt1 = vec3(0.22, 0.08, 0.03);
		vec3 dirt2 = vec3(0.11, 0.04, 0.02);
		vec3 rock = vec3(0.17, 0.09, 0.06);
		float strata = noise(vec3(wpos.x * 0.6, y * 3.5, wpos.z * 0.6));
		col = mix(dirt2, dirt1, smoothstep(0.35, 0.6, strata));
		col = mix(col, rock, smoothstep(-2.2, -5.0, y + strata));
		float stones = smoothstep(0.80, 0.84, noise(wpos * 2.6 + 9.0));
		col = mix(col, vec3(0.35, 0.3, 0.28), stones * 0.8);
		if (y > edge) { col = vc * 0.78; }
		col *= mix(0.6, 1.0, smoothstep(-12.0, -0.5, y));
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float d = smoothstep(-0.12, 0.22, ndl) * 0.8 + smoothstep(0.5, 0.72, ndl) * 0.2;
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
}

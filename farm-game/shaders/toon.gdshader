shader_type spatial;
// Shader "massinha": luz em faixas suaves, brilho de borda e texturas procedurais.

#ifdef MAQUETE
// Maquete (ilha vizinha inteira numa malha so, lib.gd): cada vertice traz o proprio material.
// COLOR = albedo + grad, CUSTOM2 = albedo2 + padrao, CUSTOM3 = escala do padrao, brilho, borda, emissao
varying vec3 albedo;
varying vec3 albedo2;
varying flat int pattern;
varying float pscale;
varying float gloss;
varying float rim;
varying float emit;
varying float grad;
const float wind = 0.0;
const float flag = 0.0;
const float foff = 0.0;
const float baked = 1.0;
#else
uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 albedo2 : source_color = vec3(0.5);
uniform int pattern = 0;
uniform float pscale = 1.0;
uniform float wind = 0.0;
uniform float flag = 0.0;
uniform float foff = 0.0;
uniform float gloss = 0.0;
uniform float rim = 0.3;
uniform float emit = 0.0;
uniform float grad = 0.22;
uniform float baked = 0.0;   // 1 = malha fundida: posicao e normal originais vem em CUSTOM0/1
#endif

// Destaque por objeto (selecao, movendo, em obra): nao quebra o compartilhamento de malha
instance uniform vec3 hl_color : source_color = vec3(1.0, 0.82, 0.1);
instance uniform float hl = 0.0;

varying vec3 opos;
varying vec3 onrm;

float hash1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
// Ruido de valor lido de uma textura pequena (2 leituras) em vez de calculado por pixel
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
#ifdef MAQUETE
	albedo = COLOR.rgb;
	grad = COLOR.a;
	albedo2 = CUSTOM2.rgb;
	pattern = int(CUSTOM2.a + 0.5);
	pscale = CUSTOM3.x;
	gloss = CUSTOM3.y;
	rim = CUSTOM3.z;
	emit = CUSTOM3.w;
#endif
	opos = mix(VERTEX, CUSTOM0.xyz, baked);
	onrm = mix(NORMAL, CUSTOM1.xyz, baked);
	if (wind > 0.0) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h = max(VERTEX.y, 0.0);
		float s = sin(TIME * 1.8 + wp.x * 0.7 + wp.z * 0.5) + 0.5 * sin(TIME * 3.7 + wp.x * 1.3);
		VERTEX.x += s * wind * h;
		VERTEX.z += cos(TIME * 1.4 + wp.z * 0.6) * wind * h * 0.6;
	}
	if (flag > 0.0) {
		float k = VERTEX.x + foff;
		VERTEX.z += sin(TIME * 6.0 - k * 5.0) * flag * k;
		VERTEX.y += cos(TIME * 4.0 - k * 3.0) * flag * k * 0.4;
	}
}

void fragment() {
	vec3 p = opos * pscale;
	vec3 an = abs(onrm);
	vec2 q;
	if (an.y > an.x && an.y > an.z) { q = p.xz; }
	else if (an.x > an.z) { q = p.zy; }
	else { q = p.xy; }
	vec3 col = albedo;
	if (pattern == 1) { // tabuas
		float u = q.x * 3.0;
		float id = floor(u);
		float f = fract(u);
		float groove = smoothstep(0.0, 0.07, f) * smoothstep(1.0, 0.93, f);
		float tint = hash1(id) * 0.2 - 0.1;
		float grain = noise(vec3(q.x * 40.0, q.y * 1.5, id)) * 0.08;
		col = mix(albedo2, albedo * (1.0 + tint - grain), groove);
	} else if (pattern == 2) { // manchas de vaca
		float n = noise(p * 1.7 + 3.7) + 0.35 * noise(p * 4.1);
		col = mix(albedo, albedo2, smoothstep(0.74, 0.78, n));
	} else if (pattern == 3) { // telhas
		if (an.y > an.x && an.y > an.z) { q = vec2(p.z, -abs(p.x)); }
		float v = q.y * 3.2;
		float row = floor(v);
		float u = q.x * 2.6 + 0.5 * mod(row, 2.0);
		float fu = fract(u);
		float fv = fract(v);
		float edge = smoothstep(0.0, 0.09, fu) * smoothstep(1.0, 0.91, fu) * smoothstep(0.0, 0.12, fv);
		float tint = hash1(floor(u) + row * 17.0) * 0.22 - 0.11;
		col = mix(albedo2, albedo * mix(0.82, 1.08, fv) * (1.0 + tint), edge);
	} else if (pattern == 4) { // listras
		col = mix(albedo, albedo2, smoothstep(0.47, 0.53, abs(fract(p.y * 2.0) - 0.5) * 2.0));
	} else if (pattern == 5) { // mosqueado
		col = mix(albedo, albedo2, noise(p * 2.0) * 0.6 + noise(p * 7.0) * 0.3);
	} else if (pattern == 6) { // tijolos / pedras
		float v = q.y * 3.0;
		float row = floor(v);
		float u = q.x * 1.7 + 0.5 * mod(row, 2.0);
		float fu = fract(u);
		float fv = fract(v);
		float m = smoothstep(0.0, 0.07, fu) * smoothstep(1.0, 0.93, fu) * smoothstep(0.0, 0.1, fv) * smoothstep(1.0, 0.9, fv);
		float tint = hash1(floor(u) * 3.1 + row * 13.0) * 0.26 - 0.13;
		col = mix(albedo2, albedo * (1.0 + tint), m);
	} else if (pattern == 7) { // palha
		float n = noise(vec3(q.x * 26.0, q.y * 2.0, 1.0));
		col = mix(albedo, albedo2, n * 0.75);
	} else if (pattern == 8) { // gomos (abobora)
		float a = atan(p.z, p.x);
		col = mix(albedo2, albedo, smoothstep(0.0, 0.4, abs(sin(a * 5.0))));
	} else if (pattern == 9) { // bolinhas
		vec3 g = fract(p * 2.2) - 0.5;
		col = mix(albedo2, albedo, smoothstep(0.24, 0.29, length(g)));
	}
	col *= 1.0 - grad * (0.5 - 0.5 * onrm.y);
	col = mix(col, hl_color, hl * 0.45);
	ALBEDO = col;
	ROUGHNESS = 1.0 - gloss * 0.75;
	SPECULAR = 0.05 + 0.4 * gloss;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = col * (fr * rim + emit) + hl_color * hl * (0.35 + fr * 0.9);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float d = smoothstep(-0.12, 0.22, ndl) * 0.8 + smoothstep(0.5, 0.72, ndl) * 0.2;
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	if (gloss > 0.0) {
		vec3 hv = normalize(LIGHT + VIEW);
		float s = smoothstep(0.975, 0.985, dot(NORMAL, hv));
		SPECULAR_LIGHT += s * gloss * ATTENUATION * LIGHT_COLOR * 0.4;
	}
}

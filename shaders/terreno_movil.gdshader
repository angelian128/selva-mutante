shader_type spatial;
// Terreno para celular: la altura sale de una imagen y se usan menos texturas
uniform sampler2D alturas : filter_nearest, repeat_disable;
uniform sampler2D tinta : filter_linear, repeat_disable;
uniform sampler2D hojas : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D pasto : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D arena : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D roca : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
global uniform float lluvia;
varying vec3 wn; varying vec3 w; varying vec4 tin;
float al(ivec2 p) { return texelFetch(alturas, clamp(p, ivec2(0), ivec2(512)), 0).r; }
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; ivec2 p = ivec2(floor((o.xz + VERTEX.xz + 512.0) * 0.5 + 0.5));
	VERTEX.y += al(p); w = o + VERTEX; tin = texelFetch(tinta, p, 0);
	NORMAL = normalize(vec3(al(p - ivec2(1, 0)) - al(p + ivec2(1, 0)), 4.0, al(p - ivec2(0, 1)) - al(p + ivec2(0, 1)))); wn = NORMAL;
}
void fragment() {
	vec2 u = w.xz * 0.28; float n = texture(ruido, w.xz * 0.021).r; float n2 = texture(ruido, w.xz * 0.13).r;
	vec3 ho = texture(hojas, u * 1.25).rgb * vec3(0.86, 0.86, 0.78); vec3 pa = texture(pasto, u * 0.8).rgb * mix(vec3(0.24, 0.33, 0.15), vec3(0.32, 0.35, 0.17), n);
	vec3 base = mix(ho, pa, smoothstep(0.30, 0.56, n * 0.7 + n2 * 0.3 + (pa.g - ho.g) * 0.8));
	// donde ya no se dibuja el pasto, el suelo toma su color a manchas para no verse pelón
	float verde = smoothstep(8.0, 20.0, length(VERTEX)); float mata = smoothstep(0.34, 0.62, n2 * 0.55 + texture(ruido, w.xz * 0.047 + 0.3).r * 0.45);
	vec3 mt = mix(vec3(0.050, 0.082, 0.024), vec3(0.112, 0.172, 0.046), mata) * (0.65 + pa.g * 3.5);
	base = mix(base, mt, verde * 0.8);
	// arena y piedra solo se leen donde de verdad hay: son 5 de las 12 lecturas de cada punto, y el suelo llena media pantalla.
	// Dentro de un if el tamaño de la foto se da a mano (dx, dy)
	vec3 dx = dFdx(w); vec3 dy = dFdy(w);
	float k_barro = smoothstep(0.35, 0.65, tin.g + (n2 - 0.5) * 0.6); float k_arena = smoothstep(0.35, 0.65, tin.r + (n2 - 0.5) * 0.5); float k_roca = smoothstep(0.35, 0.6, tin.b + (n2 - 0.5) * 0.4);
	if (k_barro + k_arena > 0.0) {
		vec3 ar = textureGrad(arena, u, dx.xz * 0.28, dy.xz * 0.28).rgb;
		base = mix(mix(base, ar * vec3(0.40, 0.325, 0.235), k_barro), ar * vec3(0.82, 0.74, 0.6), k_arena);
	}
	if (k_roca > 0.0) {
		vec3 q = pow(abs(normalize(wn)), vec3(5.0)); q /= q.x + q.y + q.z; vec3 rc = vec3(0.0);
		if (q.x > 0.02) { rc += textureGrad(roca, w.zy * 0.16, dx.zy * 0.16, dy.zy * 0.16).rgb * q.x; }
		if (q.y > 0.02) { rc += textureGrad(roca, w.xz * 0.16, dx.xz * 0.16, dy.xz * 0.16).rgb * q.y; }
		if (q.z > 0.02) { rc += textureGrad(roca, w.xy * 0.16, dx.xy * 0.16, dy.xy * 0.16).rgb * q.z; }
		rc = mix(vec3(rc.g), rc, 0.7) * vec3(0.60, 0.55, 0.48) * (0.7 + 0.6 * textureLod(ruido, vec2(w.y * 0.09 + n * 0.3, n), 1.0).r); rc = mix(rc, pa * 0.9, smoothstep(0.55, 0.8, wn.y + (n2 - 0.5) * 0.7 + (n - 0.5) * 0.5) * 0.85);
		rc = mix(rc * 0.82, mt, smoothstep(0.42, 0.60, mata * 0.45 + wn.y * 0.38 + (n - 0.5) * 0.5) * 0.85); // el monte trepa por los cerros
		base = mix(base, rc, k_roca);
	}
	float c = tin.a; float veta = smoothstep(0.47, 0.5, n2) * (1.0 - smoothstep(0.5, 0.53, n2)) * c;
	base = mix(base, base * vec3(0.62, 0.45, 0.72), c * 0.55);
	float mojado = max(1.0 - smoothstep(0.1, 1.1, w.y), lluvia * 0.7);
	if (w.y < 0.0) { float ca = 1.0 - abs(texture(ruido, w.xz * 0.21 + TIME * vec2(0.021, 0.013)).r + n2 - 1.0) * 7.0; base *= 1.0 + max(ca, 0.0) * 1.2 * smoothstep(-3.0, -0.2, w.y); }
	ALBEDO = base * (0.75 + n * 0.45) * mix(1.0, 0.55, mojado); ROUGHNESS = mix(0.95, 0.5, mojado); SPECULAR = 0.25;
	EMISSION = vec3(0.35, 0.06, 0.6) * veta * 0.35;
}

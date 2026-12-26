shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Agua para celular: la profundidad sale del mapa de alturas y el reflejo del cielo es un color
uniform sampler2D alturas : filter_linear, repeat_disable;
uniform sampler2D olas : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 mancha = vec3(230.0, 170.0, 250.0);
uniform sampler2D nubes : filter_linear, repeat_enable; // la misma foto del cielo, para el reflejo
uniform float gris = 0.0; // con lluvia ya no hay nubes que reflejar
uniform float dia = 1.0;
uniform vec3 cielo : source_color = vec3(0.55, 0.68, 0.78);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 a = texture(olas, w.xz * 0.055 + TIME * vec2(0.022, 0.014)).rgb; vec3 b = texture(olas, w.xz * 0.019 - TIME * vec2(0.008, 0.013)).rgb;
	vec3 m = mix(a, b, 0.5); NORMAL_MAP = m; NORMAL_MAP_DEPTH = 0.8;
	float d = -texture(alturas, (w.xz + 512.0) / 1024.0 * (512.0 / 513.0) + 0.5 / 513.0).r;
	float c = 1.0 - smoothstep(mancha.z * 0.62, mancha.z, distance(w.xz, mancha.xy));
	vec3 hondo = mix(vec3(0.016, 0.060, 0.040), vec3(0.10, 0.025, 0.16), c) * (0.12 + 0.88 * dia);
	// espuma: rayitas que llegan y se van, solo en lo más bajito; en el agua enferma salen moradas
	float esp = texture(ruido, w.xz * 0.23 + (m.xy - 0.5) * 0.25 + TIME * 0.012).r;
	float orilla = (1.0 - smoothstep(0.02, 0.20, d)) * smoothstep(0.35, 0.95, 0.5 + 0.5 * sin(d * 42.0 + TIME * 0.9 + esp * 14.0)) * smoothstep(0.30, 0.62, esp);
	orilla *= 1.0 - smoothstep(45.0, 110.0, length(VERTEX)); // de lejos solo parpadeaba
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); float fr = 0.04 + 0.96 * pow(1.0 - clamp(v.y + (m.x - 0.5) * 0.35, 0.0, 1.0), 4.0);
	// reflejo: nubes hacia arriba y la sombra de la selva cerca del horizonte
	vec3 re = reflect(-v, normalize(vec3((m.x - 0.5) * 0.42, 1.0, (m.y - 0.5) * 0.42))); re.y = abs(re.y);
	vec2 f = textureLod(nubes, vec2(atan(re.x, re.z) / TAU + 0.5 + TIME * 0.00018, 1.0 - asin(clamp(re.y, 0.0, 1.0)) / (PI * 0.5)), 0.0).rg;
	vec3 refl = mix(cielo * mix(1.0, 0.55, re.y), mix(cielo, vec3(1.0), 0.75) * (0.45 + 0.75 * f.g) * dia, f.r * (1.0 - gris) * dia);
	refl *= mix(vec3(0.30, 0.36, 0.28), vec3(1.0), smoothstep(0.03, 0.20, re.y + (m.x - 0.5) * 0.25));
	ALBEDO = mix(hondo, mix(vec3(0.75), vec3(0.50, 0.36, 0.60), c) * dia, orilla * 0.55);
	// el brillo morado va en velos sin orilla, torcidos por las olas, y se apaga y se enciende despacio
	float velo = texture(ruido, w.xz * 0.031 + (m.xy - 0.5) * 0.22 + TIME * vec2(0.006, -0.0045)).r * 0.68 + esp * 0.32;
	float brillo = c * pow(smoothstep(0.34, 0.80, velo), 1.6) * (0.85 + 0.15 * sin(TIME * 0.7 + w.x * 0.05));
	EMISSION = refl * (0.03 + fr) * 0.95 + vec3(0.42, 0.08, 0.75) * brillo * 0.55 + vec3(0.010, 0.020, 0.036) * (1.0 - dia) * (0.35 + fr * 2.0);
	ALPHA = clamp(1.0 - exp(-max(d, 0.0) * mix(1.1, 1.8, c)) + fr * 0.6 + orilla * 0.5, 0.0, 1.0);
	ROUGHNESS = 0.12; SPECULAR = 0.3;
}

shader_type sky;
uniform vec3 arriba : source_color; uniform vec3 horizonte : source_color; uniform vec3 sol_color : source_color; uniform vec3 sol_dir; uniform float dia = 1.0; uniform float nubes = 0.5;
uniform sampler2D foto : filter_linear, repeat_enable;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.98, 78.23, 37.7))) * 43758.5); }
void sky() {
	float y = max(EYEDIR.y, 0.0); vec3 c = mix(horizonte, arriba, pow(y, 0.45)); float s = max(dot(EYEDIR, sol_dir), 0.0);
	c += sol_color * (pow(s, 6.0) * 0.16 + pow(s, 60.0) * 0.35) * (0.15 + dia);
	if (EYEDIR.y > 0.0) {
		// las nubes salen de una foto: cuánta nube hay y qué tan iluminada está; giran despacio alrededor del valle
		vec2 u = vec2(atan(EYEDIR.x, EYEDIR.z) / TAU + 0.5 + TIME * 0.00018, 1.0 - asin(clamp(EYEDIR.y, 0.0, 1.0)) / (PI * 0.5));
		vec2 f = texture(foto, u).rg; float gris = smoothstep(0.62, 1.0, nubes);
		float g = gris > 0.0 ? texture(ruido, EYEDIR.xz / (EYEDIR.y + 0.25) * 0.11 + TIME * 0.0009).r : 0.5; // con lluvia se cierra
		float a = max(f.r * 0.94, gris * smoothstep(0.0, 0.12, y)); float lu = mix(0.25 + 0.75 * f.g, 0.25 + g * 0.5, gris);
		vec3 nb = mix(mix(horizonte, arriba, 0.35) * 0.78, mix(vec3(1.0), sol_color, 0.35) * 1.12, lu * lu * (3.0 - 2.0 * lu)) * mix(1.0, 0.45, gris) * (0.04 + 0.96 * dia) + sol_color * pow(s, 9.0) * 0.45 * dia * (1.0 - gris);
		nb = max(nb, c * mix(0.75, 1.9, lu) * (1.0 - dia)); // de noche la luna apenas las dibuja
		c = mix(c, nb, a * smoothstep(0.0, 0.10, EYEDIR.y));
		vec3 q = floor(EYEDIR * 210.0); c += step(0.9975, h(q)) * h(q + 3.0) * (1.0 - a) * (1.0 - smoothstep(0.0, 0.35, dia)); }
	if (!AT_CUBEMAP_PASS) { c += sol_color * smoothstep(0.99965, 0.9998, s) * mix(1.2, 9.0, dia); }
	COLOR = mix(c, horizonte * 0.35, smoothstep(0.0, -0.25, EYEDIR.y));
}

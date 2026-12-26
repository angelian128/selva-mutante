shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
// Agua que corre por una cinta: UV.y avanza con la corriente, UV.x va de orilla a orilla. COLOR.r = espuma, COLOR.a = cuánto se ve
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float dia = 1.0;
void fragment() {
	float a = texture(ruido, vec2(UV.x * 1.1, UV.y * 0.10 - TIME * 0.42)).r;
	float b = texture(ruido, vec2(UV.x * 2.3 + 0.37, UV.y * 0.05 - TIME * 0.27)).r;
	float hilo = smoothstep(0.50, 0.74, a * 0.72 + b * 0.42);
	float orilla = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	float blanco = clamp(hilo * COLOR.r * 1.15 + COLOR.r * 0.12, 0.0, 1.0);
	ALBEDO = mix(vec3(0.05, 0.13, 0.12), vec3(0.80, 0.88, 0.90), blanco);
	EMISSION = vec3(0.10, 0.13, 0.14) * blanco * dia;
	ALPHA = clamp((0.42 + blanco * 0.6) * orilla * COLOR.a, 0.0, 1.0);
	ROUGHNESS = 0.18; SPECULAR = 0.35;
}

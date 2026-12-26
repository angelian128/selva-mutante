extends SceneTree
# Peso de cada lugar en el celular: triángulos y dibujos de un cuadro completo (con sombras), mirando a los cuatro lados.
# Siempre los mismos lugares, a la misma hora y sin animales, para poder comparar versiones. Falla el que pase del tope.
# Se corre con peso.sh. La tabla por versión está en PESO.md
const TOPES := [[180000, 185], [275000, 190]]  # triángulos y dibujos, en Fluido y en Detallado
var E; var g
func cuadros(n): for i in n: await process_frame
func _initialize():
	E = root.get_node("Estado"); E.probando = true; root.mode = Window.MODE_WINDOWED; root.size = Vector2i(852, 393)
	await process_frame; E.nueva()  # Estado lee su configuración guardada en el primer cuadro
	E.config.perfil = int(OS.get_environment("PERFIL")); E.config.auto = false; E.config.escala = 100; E.config.sombras = 1; E.config.calidad = 0; E.config.vegetacion = 1  # lo que trae el celular
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://juego.tscn"); await cuadros(2); g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = false; g.hud._abre_ojo = 1.0; g.hud._frase = ["", 0.0]; g.hud.visible = false; g.tactil.visible = false
	g.manadas.process_mode = Node.PROCESS_MODE_DISABLED; g.fauna.process_mode = Node.PROCESS_MODE_DISABLED
	for a in g.animales.duplicate(): a.visible = false
	var s = g.mundo.sitios; var j = g.jugador
	var cu = load("res://scripts/cueva.gd").SITIO; var ru = load("res://scripts/ruinas.gd").SITIO; var pa = load("res://scripts/pantano.gd").SITIO
	var lugares := {"campamento": s.campamento, "mirador": s.mirador, "cueva": Vector3(cu.x, 0, cu.y), "ruinas": Vector3(ru.x, 0, ru.y), "pantano": Vector3(pa.x, 0, pa.y), "claro final": s.arena}
	var tope: Array = TOPES[int(E.config.perfil)]
	for n in lugares:
		var p: Vector3 = lugares[n]; var tri := 0; var dib := 0
		for k in 4:
			j.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.05, 0); j.velocity = Vector3.ZERO
			j.mirar_a(j.global_position + Vector3(sin(k * PI / 2.0), 0.08, cos(k * PI / 2.0)) * 20.0); j.cuerpo.rotation.y = j.giro
			g.hora = 0.36; g.lluvia = 0.0; g._llueve_meta = 0.0; g._t_clima = 9999
			for a in g.animales: a.visible = false
			await cuadros(8); RenderingServer.render_loop_enabled = true; await cuadros(3)
			var t: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME); var d: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			if OS.get_environment("FOTO") != "": root.get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_environment("FOTO"), n.replace(" ", "_"), k])
			RenderingServer.render_loop_enabled = false; tri = maxi(tri, t); dib = maxi(dib, d)
			if OS.get_environment("DETALLE") != "": print("lado ", n, " ", k, " ", t, " ", d)
		print("%s peso de %s: %d triángulos (tope %d), %d dibujos (tope %d)" % ["BIEN" if tri <= tope[0] and dib <= tope[1] else "FALLA", n, tri, tope[0], dib, tope[1]])
	quit()

extends "res://modelos/fuente/pruebas/prueba6.gd"
# todas: --movil --tactil --iphone = 31
# Mover los botones y el modo zurdo, solo con toques: se arrastran, no se enciman, se guardan y responden en su lugar nuevo
var T
func arrastra_a(b: String, p: Vector2): await arrastra(T.lugar(b, g.mover._lug.get(b, Vector2.ZERO)), p, 0.1); await espera(0.1)
func en_mover(id: String):
	for z in g.mover.zonas:
		if z[1] == id: await toque(z[0].get_center() * g.mover._esc); await espera(0.4); return
	print("FALLA no está al mover ", id)
func abre_mover(): g.panel.abrir("CONTROLES"); await espera(0.4); await en_panel("mover"); await espera(0.3)
func encimados() -> String:
	var l: Array = T.BOTONES.keys() + ["palanca"]; var s := ""; var t := Rect2(Vector2.ZERO, T.size)
	for i in l.size():
		var p: Vector2 = T._donde(l[i]); var r: float = T.radio(l[i]) * T._u
		if not t.encloses(Rect2(p - Vector2(r, r), Vector2(r, r) * 2)): s += " fuera:" + l[i]
		for k in i:
			if p.distance_to(T._donde(l[k])) < r + T.radio(l[k]) * T._u: s += " %s-%s" % [l[i], l[k]]
	return s
func _initialize():
	E = root.get_node("Estado"); E.probando = true; root.size = Vector2i(1280, 592); E.nueva(); change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	T = g.tactil; root.size = Vector2i(1280, 592); g.hud._linea = -1; g.jugador.libre = true; g.hud._abre_ojo = 1.0; g._t_clima = 9999; g.hud._dialogo = []; g.jugador._sin_dano = 9999; E.partida.inv.vendas = 2; E.partida.inv.flechas = 12; g.guia._pausa = 9999.0; await espera(0.5)
	var base: Vector2 = T._donde("agacharse"); await abre_mover(); ok(g.mover.visible and paused and not g.panel.visible, "se abre desde Controles")
	var nuevo: Vector2 = base - Vector2(4, 62) * T._u; await arrastra_a("agacharse", nuevo); ok(g.mover._lug.has("agacharse") and T.lugar("agacharse", g.mover._lug.agacharse).distance_to(nuevo) < 2.0, "arrastra un botón")
	var antes: Dictionary = g.mover._lug.duplicate()
	await arrastra_a("saltar", T._donde("fuego")); ok(g.mover._lug == antes, "encima de otro no se queda")
	await arrastra_a("curar", T.size / 2); ok(g.mover._lug == antes, "ni en medio, donde salen las frases")
	await arrastra_a("curar", Vector2(T.size.x - 20, 20)); ok(g.mover._lug == antes, "ni sobre los menús de arriba")
	await arrastra_a("palanca", Vector2(5, T.size.y - 5)); ok(g.mover._lug == antes, "ni fuera de la pantalla")
	await en_mover("listo"); ok(g.panel.visible and not g.mover.visible and E.config.lugares.has("agacharse"), "Listo guarda y regresa a Controles")
	E.config.lugares = JSON.parse_string(JSON.stringify(E.config.lugares)); T._medir(); ok(T._donde("agacharse").distance_to(nuevo) < 2.0, "sigue ahí al volver a abrir el juego")
	g.panel.cerrar(); await espera(0.3); await toque(T._donde("agacharse")); ok(g.jugador.agachado, "responde en su lugar nuevo"); await toque(base); ok(g.jugador.agachado, "y ya no en el viejo"); await toque(T._donde("agacharse")); ok(not g.jugador.agachado, "otra vez")
	E.config.lugares = {"fuego": [-900, 0], "saltar": "x", "nada": [1, 2]}; T._medir(); ok(T._lugares.is_empty(), "un lugar imposible no rompe nada: van donde siempre")
	E.config.lugares = {"agacharse": [-4, -62]}; T._medir(); await abre_mover(); await en_mover("reiniciar"); await en_mover("listo"); ok(E.config.lugares.is_empty() and T._donde("agacharse").distance_to(base) < 1.0, "Dejar como estaba")
	# modo zurdo
	await en_panel("a_zurdo"); ok(E.config.zurdo, "se prende el modo zurdo"); g.panel.cerrar(); await espera(0.3)
	ok(T._donde("fuego").x < T.size.x * 0.4 and T._donde("palanca").x > T.size.x * 0.6, "botones a la izquierda, palanca a la derecha")
	await toque(T._donde("agacharse")); ok(g.jugador.agachado, "zurdo: se agacha"); await toque(T._donde("agacharse"))
	await toque(T._donde("cambiar")); await espera(0.3); ok(g.jugador.arma != 1, "zurdo: cambia de arma"); await toque(T._donde("cambiar")); await espera(0.5)
	await toque(T._donde("fuego"), 1.0); await espera(0.4); ok(E.partida.inv.flechas < 12, "zurdo: dispara")
	var c: Vector2 = T._donde("palanca"); var p0: Vector3 = g.jugador.global_position; await arrastra(c, c + Vector2(0, -90), 1.0); ok(g.jugador.global_position.distance_to(p0) > 1.5, "zurdo: camina con la palanca de la derecha")
	var g0: float = g.jugador.giro; await arrastra(Vector2(T.size.x * 0.45, T.size.y * 0.45), Vector2(T.size.x * 0.3, T.size.y * 0.45), 0.1); ok(absf(g.jugador.giro - g0) > 0.1, "zurdo: mira arrastrando a la izquierda")
	await abre_mover(); nuevo = T._donde("saltar") + Vector2(0, -6) * T._u; await arrastra_a("saltar", nuevo); await en_mover("listo"); g.panel.cerrar(); await espera(0.2); ok(T._donde("saltar").distance_to(nuevo) < 2.0, "zurdo: también se mueven")
	E.config.lugares = {}
	for z in [false, true]:
		for k in [80, 90, 100, 110, 120]:
			E.config.zurdo = z; E.config.botones = k; T._medir(); var s := encimados(); var h: Vector2 = T.hueco()
			ok(s == "" and h.y - h.x > 150 * T._u, "%s al %d: nada encimado, quedan %d puntos para las frases%s" % ["zurdo" if z else "diestro", k, (h.y - h.x) / T._u, s])
	quit()

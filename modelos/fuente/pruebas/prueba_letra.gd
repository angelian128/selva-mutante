extends "res://modelos/fuente/pruebas/prueba6.gd"
# todas: --movil --tactil --iphone = 8
# Con letra grande nada se corta ni se encima: todas las misiones con todos los encargos, frases largas y todas las notas
func _initialize():
	await process_frame; await process_frame; E = root.get_node("Estado"); E.probando = true; root.size = Vector2i(1280, 592); E.nueva(); change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.size = Vector2i(1280, 592); g.hud._linea = -1; g.jugador.libre = false; g.hud._abre_ojo = 1.0; g._t_clima = 9999; g.hud._dialogo = []; g.jugador._sin_dano = 99999.0; g.guia._pausa = 9999.0; g.historia.set_process(false); await espera(0.3)
	var H = g.hud; var T = g.tactil; var h = g.historia
	g.panel.abrir("GENERAL"); await espera(0.4); await revisa("ajustes con letra"); await en_panel("a_letra"); ok(E.config.letra and H.letra(32) == 40, "se prende en Ajustes, General"); g.panel.cerrar(); await espera(0.2)
	for z in [false, true]:
		E.config.zurdo = z; T._medir(); var peor := 0.0; var cual := ""; var tope: float = T._donde("palanca").y - T.radio("palanca") * T._u
		for p in h.PASOS.size():
			for id in h.ENCARGOS:
				E.partida.paso = p; E.partida.encargos = {id: []}; E.partida.sigue = id; H._avisos = []; await espera(0.07)
				if H.caja_mision.end.y > peor: peor = H.caja_mision.end.y; cual = "%s, %s" % [h.tarea()[0], id]
		ok(peor > 0 and peor < tope, "%s: la misión más larga acaba a %d puntos y la palanca empieza a %d (%s)" % ["zurdo" if z else "diestro", peor / T._u, tope / T._u, cual])
	E.config.zurdo = false; T._medir(); E.partida.sigue = ""; E.partida.paso = 1; H._avisos = []
	# la frase más larga de la historia, y una con aviso encima
	var larga := ""; var re := RegEx.create_from_string("\\[\"[^\"]*\", \"([^\"]{20,})\"\\]"); var dec := RegEx.create_from_string("decir\\(\"([^\"]+)\"")
	for ruta in ["historia", "juego", "pelea", "cueva", "ruinas", "pantano", "manadas"]:
		var s := FileAccess.get_file_as_string("res://scripts/%s.gd" % ruta)
		
		for x in re.search_all(s) + dec.search_all(s):
			var es_nota := false
			for n in h.NOTAS.values(): es_nota = es_nota or n[1] == x.get_string(1).c_unescape()
			if not es_nota and x.get_string(1).length() > larga.length(): larga = x.get_string(1)
	for k in [80, 100, 120]:
		E.config.botones = k; T._medir(); H._dialogo = []; H._frase = [larga, 9.0, "Inés"]; H.aviso_corto("La última partida se dañó. Sigues desde la anterior"); await espera(0.2)
		var hu: Vector2 = T.hueco(); var arriba := 1e9; var libre := true
		for r in H.ocupa: arriba = minf(arriba, r.position.y); libre = libre and r.end.y < T.size.y
		ok(H.ocupa.size() == 2 and libre and not H.ocupa[0].intersects(H.ocupa[1]) and arriba > T.size.y * 0.2, "botones al %d: la frase más larga (%d letras) cabe; empieza al %d%% de la pantalla" % [k, larga.length(), 100 * arriba / T.size.y])
	E.config.botones = 100; T._medir(); H._frase[1] = 0.0
	var mal := []; var chica := 99
	for id in h.NOTAS:
		var s: String = h.NOTAS[id][1]; var t: int = H.que_quepa(s, "barlow-500", 880, 440, H.letra(30)); chica = mini(chica, t)
		if H.fuente("barlow-500").get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 880, t).y > 440: mal.append(id)
	ok(mal.is_empty() and chica >= 30, "las %d notas caben; la más chica queda en %d y lo normal es 30 %s" % [h.NOTAS.size(), chica, mal])
	quit()

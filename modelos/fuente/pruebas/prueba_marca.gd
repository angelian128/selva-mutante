extends "res://modelos/fuente/pruebas/prueba6.gd"
# todas: --movil --tactil --iphone = 9
# La marca propia del mapa: se pone con un toque, la brújula lleva hasta ella y se quita sola al llegar
func toca_mapa(x: float, z: float): await toque(g.panel._en_mapa(Vector3(x, 0, z)) * g.panel._esc); await espera(0.2)
func _initialize():
	E = root.get_node("Estado"); E.probando = true; root.size = Vector2i(1280, 592); E.nueva(); change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.size = Vector2i(1280, 592); g.hud._linea = -1; g.jugador.libre = true; g.hud._abre_ojo = 1.0; g._t_clima = 9999; g.hud._dialogo = []; g.jugador._sin_dano = 99999.0; g.guia._pausa = 9999.0
	for a in g.manadas.seres.duplicate(): if a.nodo != null: g.quitar_animal(a.nodo)
	g.manadas.seres.clear(); var h = g.historia; var s = g.mundo.sitios; ir(s.mirador); E.partida.paso = 7; await espera(0.4)
	ok(h.rumbo_mio() == null, "sin marca no hay nada en la brújula"); g.panel.abrir("MAPA"); await espera(0.4)
	var meta: Vector3 = g.mundo.seco(s.mirador.x + 70, s.mirador.z + 20); await toca_mapa(meta.x, meta.z); var m = h.marca_mia()
	ok(m != null and Vector2(m.x - meta.x, m.z - meta.z).length() < 6.0, "un toque pone la marca donde tocas"); ok(g.panel.visible, "y el mapa sigue abierto")
	await toca_mapa(m.x, m.z); ok(h.marca_mia() == null, "tocarla la quita")
	var hondo := Vector3.ZERO
	for k in 4000:
		var p := Vector3(-480 + (k * 37) % 960, 0, -480 + (k * 91) % 960)
		if g.mundo.altura(p.x, p.z) < -4.0: hondo = p; break
	await toca_mapa(hondo.x, hondo.z); m = h.marca_mia(); ok(m != null and m.y > -1.0, "en el agua honda queda en tierra (%.1f m de alto)" % m.y)
	await toca_mapa(meta.x, meta.z); var copia = JSON.parse_string(JSON.stringify(E.partida)); E.partida.mia = copia.mia; m = h.marca_mia(); ok(m != null and Vector2(m.x - meta.x, m.z - meta.z).length() < 6.0, "cambia de lugar y se guarda con la partida")
	await en_panel("atras"); await espera(0.3); var t := 0.0; Input.action_press("adelante"); Input.action_press("correr")
	while t < 60.0 and h.rumbo_mio() != null: g.jugador.mirar_a(h.rumbo_mio()[0] + Vector3(0, 1.5, 0)); g.jugador.energia = 100.0; await espera(0.2); t += 0.2
	Input.action_release("adelante"); Input.action_release("correr"); var d := Vector2(g.jugador.global_position.x - m.x, g.jugador.global_position.z - m.z).length()
	ok(d < 10.0 and h.marca_mia() == null, "siguiendo la brújula llega en %d s y se quita sola (a %d m)" % [t, d]); ok(g.hud._corto[0] == "Llegaste a tu marca", "y avisa")
	# las fogatas siguen sirviendo para viajar
	var c: Dictionary = h.campamentos().norte; if not c.fuego: c.fuego = g.fogata(c.pos)
	g.panel.abrir("MAPA"); await espera(0.4)
	await toca_mapa(c.pos.x, c.pos.z); ok(not g.panel.visible and h.marca_mia() == null, "tocar una fogata viaja, no pone marca")
	quit()

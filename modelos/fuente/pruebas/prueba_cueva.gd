extends SceneTree
# La cueva tras la cascada: entrar caminando, equivocarse, acertar, premio, y que siga hecha al volver
var E
var g
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func usar(txt: String) -> bool:
	g._buscar_cerca()
	if g.cerca != null and g.cerca.get("texto", "") == txt: g.cerca.usar.call(); return true
	print("   cerca: ", g.cerca.get("texto", "?") if g.cerca else "nada"); return false
func andar(meta: Vector3, s: float) -> float:
	# camina de verdad, con choques, hasta la meta
	var t := 0.0; Input.action_press("adelante")
	while t < s and Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length() > 0.7: g.jugador.mirar_a(meta + Vector3(0, 1, 0)); await espera(0.1); t += 0.1
	Input.action_release("adelante"); await espera(0.3); return Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length()
func entrar():
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	while g.hud._linea >= 0: g.hud._t_linea = 99.0; await process_frame
	await espera(0.3); g.jugador._sin_dano = 9999.0
func _initialize():
	E = root.get_node("Estado"); E.nueva(); await entrar(); E.partida.paso = 6
	var c = g.historia._cueva; var T: Transform3D = c.global_transform
	var lejos := 1e9
	for h in g.historia._huellas: lejos = minf(lejos, h.global_position.distance_to(T.origin))
	ok(lejos > 8.0 and lejos < 45.0, "el rastro del capítulo 1 pasa a %d m, sin cruzarla" % lejos)
	g.jugador.global_position = g.mundo.suelo((T * Vector3(1, 0, -17)).x, (T * Vector3(1, 0, -17)).z) + Vector3(0, 0.3, 0); await espera(0.5)
	var d: float = await andar(T * Vector3(0, 0, -11), 8); d = await andar(T * Vector3(0, 0, -3), 8)
	ok(d < 1.0, "se entra caminando por la boca (%.1f)" % d); ok(E.partida.encargos.has("cueva"), "se descubre el encargo")
	for k in 10: await espera(0.5)
	g.hud._dialogo = []; ok(absf(g.jugador.global_position.y - T.origin.y) < 1.0, "pisa firme")
	await andar(T * Vector3(2.3, 0, -2.3), 6); ok(usar("Mirar la pintura"), "pintura"); await espera(0.7); g.hud._nota = []; g.jugador.libre = true; ok("cueva" in E.partida.notas, "queda en las notas")
	# mal: primero el jaguar
	d = await andar(T * Vector3(-1.0, 0, 1.6), 8); ok(usar("Encender el fuego: el jaguar"), "enciende el jaguar (%.1f)" % d); await espera(1.6)
	ok(c._fuegos == [null, null, null] and not "mano" in E.partida.equipo, "fuera de turno se apagan"); ok(c._fallos == 1 and c.PISTAS.size() == 3 and c.PISTAS[2].find("venado") < c.PISTAS[2].find("serpiente") and c.PISTAS[2].find("serpiente") < c.PISTAS[2].find("jaguar"), "cada error da una pista más clara")
	E.partida.paso = 7; var r = g.historia.rumbo(); E.partida.paso = 6; ok(r[0].distance_to(c.boca()) < 0.1 and not c.adentro(r[0]), "adentro, la brújula lleva a la salida"); g.usar_instinto(); var antes: float = g.instinto_max
	# bien
	for q in [[Vector3(2.3, 0, 0.3), "el venado"], [Vector3(-2.3, 0, 0.0), "la serpiente"], [Vector3(-1.0, 0, 1.6), "el jaguar"]]:
		d = await andar(T * q[0], 8); ok(usar("Encender el fuego: " + q[1]), "enciende %s (%.1f)" % [q[1], d]); await espera(0.4)
	await espera(1.5); ok("cueva" in E.partida.encargos_hechos and E.lleva("mano") and c._mural.visible, "aparece el mural y da el premio")
	g._enf_instinto = 0.0; g.usar_instinto(); ok(g.instinto_max > antes * 1.4, "instinto de %.0f a %.0f s" % [antes, g.instinto_max])
	d = await andar(T * Vector3(0, 0, -4), 8); d = await andar(T * Vector3(0, 0, -11), 8); ok(d < 1.0, "se sale caminando (%.1f)" % d)
	# ningún animal adentro
	var dentro := 0
	for s in g.manadas.seres: if Vector2(s.pos.x - T.origin.x, s.pos.z - T.origin.z).length() < 6.0: dentro += 1
	ok(dentro == 0, "sin animales adentro (%d)" % dentro)
	g.guardar(); change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; E.nueva(); E.cargar(); await entrar(); c = g.historia._cueva
	ok(c.hecho and c._mural.visible and c._fuegos[0] != null, "sigue encendida al volver"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://partida.json")); quit()

extends SceneTree
# todas: --movil = 19
# Las ruinas hundidas: subir caminando, leer la piedra, girar las cabezas, bajar con el piso, tomar la concha, salir, y que siga hecho al volver
var E
var g
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func usar(txt: String) -> bool:
	g._buscar_cerca()
	if g.cerca != null and g.cerca.get("texto", "") == txt: g.cerca.usar.call(); return true
	print("   cerca: ", g.cerca.get("texto", "?") if g.cerca else "nada", " en ", g.jugador.global_position - g.historia._ruinas.global_position); return false
func andar(meta: Vector3, s: float) -> float:
	# camina de verdad, con choques, hasta la meta
	var t := 0.0; Input.action_press("adelante")
	while t < s and Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length() > 0.5: g.jugador.mirar_a(meta + Vector3(0, 1, 0)); await espera(0.1); t += 0.1
	Input.action_release("adelante"); await espera(0.3); return Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length()
func callar(): g.hud._dialogo = []; g.hud._nota = []; g.jugador.libre = true; g.jugador.vida = 100.0
func entrar():
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	while g.hud._linea >= 0: g.hud._t_linea = 99.0; await process_frame
	await espera(0.3); g.jugador._sin_dano = 9999.0
func _initialize():
	E = root.get_node("Estado"); E.nueva(); await entrar(); E.partida.paso = 6
	var r = g.historia._ruinas; var o: Vector3 = r.global_position
	g.jugador.global_position = g.mundo.suelo(o.x - 1, o.z + 15) + Vector3(0, 0.3, 0); await espera(0.5)
	ok(E.partida.encargos.has("ruinas"), "se descubre el encargo"); await espera(0.5); callar()
	await andar(o + Vector3(2.9, 0, 11.0), 6); ok(usar("Leer la piedra"), "la piedra"); await espera(0.3); callar(); ok("ruinas" in E.partida.notas, "queda en las notas")
	await andar(o + Vector3(0, 0, 11), 6); var d: float = await andar(o + Vector3(0, 0, 4.2), 8); ok(d < 0.6 and absf(g.jugador.global_position.y - 1.9) < 0.2, "sube la escalera caminando (alto %.2f)" % g.jugador.global_position.y)
	# el estanque lleno se cruza a pie y se sale por el escalón
	await andar(o + Vector3(1.0, 0, 0), 6); ok(absf(g.jugador.global_position.y - 1.5) < 0.15 and not g.jugador.nadando, "piso firme en el estanque (%.2f)" % g.jugador.global_position.y)
	d = await andar(o + Vector3(-3.9, 0, 0), 6); ok(d < 0.6 and g.jugador.global_position.y > 1.75, "sale del estanque caminando")
	# quien lleva muchas vueltas recibe la respuesta de una cabeza
	r._mira = [2, 0, 1]; r._giros = 13; g.hud._frase = ["", 0.0, ""]; r._girar(0); await espera(1.0); ok("El venado debe mirar al este." in str(g.hud._frase[0]) + str(g.hud._dialogo), "tras muchas vueltas dice hacia dónde va una"); r._mira = [2, 0, 1]; r._nodos[0].rotation.y += PI / 2; r._giros = 0; callar()
	# un giro no basta; con las tres bien, se abre
	await andar(o + Vector3(-3.6, 0, -2.9), 6); var v := 0
	for q in [["el jaguar", Vector3(-3.6, 0, -2.9), 3], ["la serpiente", Vector3(3.6, 0, 2.9), 1], ["el venado", Vector3(3.6, 0, -2.9), 3]]:
		if v == 1: await andar(o + Vector3(-3.7, 0, 3.3), 6)
		await andar(o + q[1], 9)
		for k in q[2]: ok(usar("Girar " + q[0]), "gira %s" % q[0]); await espera(1.0); ok(r.abierto == (v == 2 and k == 2), "abierto: %s" % r.abierto)
		v += 1
		if v == 2: g.jugador.global_position = o + Vector3(3.8, 2.0, 0)
	await espera(5.5)
	g.jugador.global_position = o + Vector3(-3.9, 2.1, 0); await espera(0.3); d = await andar(o + Vector3(1.4, 0, 0), 8); ok(d < 0.6 and g.jugador.global_position.y < 0.95 and g.jugador.global_position.y > 0.3, "baja por los escalones (%.2f)" % g.jugador.global_position.y)
	ok(usar("Tomar la concha"), "la concha"); await espera(0.5); callar(); ok("ruinas" in E.partida.encargos_hechos and E.lleva("concha"), "da el premio")
	d = await andar(o + Vector3(-3.9, 0, 0), 8); ok(d < 0.6 and g.jugador.global_position.y > 1.75, "sube de vuelta caminando (%.2f)" % g.jugador.global_position.y)
	# parado encima mientras el piso baja
	r._nivel(0.0); g.jugador.global_position = o + Vector3(1.5, 1.6, 1.0); await espera(0.4); r._abrir(); await espera(5.6); r._toma.activo = false; ok(g.jugador.global_position.y > 0.35 and g.jugador.global_position.y < 0.9, "el piso lo baja sin tirarlo (%.2f)" % g.jugador.global_position.y)
	# nadar con y sin la concha
	var vel := []
	for con in [false, true]:
		E.partida.equipo = ["concha"] if con else []; g.jugador.global_position = Vector3(-318, -1.0, 262); g.jugador.velocity = Vector3.ZERO; await espera(1.0)
		g.jugador.mirar_a(Vector3(-300, 0, 230)); var a: Vector3 = g.jugador.global_position; Input.action_press("adelante"); await espera(1.0); a = g.jugador.global_position; await espera(2.0); Input.action_release("adelante"); vel.append(a.distance_to(g.jugador.global_position) / 2.0)
	ok(vel[1] > vel[0] * 1.35, "nada de %.1f a %.1f m por segundo" % vel)
	E.partida.equipo = ["concha"]; g.guardar(); change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; E.nueva(); E.cargar(); await entrar(); r = g.historia._ruinas
	ok(r.hecho and not r._agua.visible and not r._concha.visible and r._usos.all(func(u): return not u.activo), "sigue abierto al volver"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://partida.json")); quit()

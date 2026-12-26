extends SceneTree
# todas: --movil = 26
# El pantano de cristal: entrar caminando, la hoja, la cinta, equivocarse, contestar la canción entera, el premio, el agua morada sin daño, y que siga hecho al volver
var E
var g
var p
var o: Vector3
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func usar(txt: String) -> bool:
	g._buscar_cerca()
	if g.cerca != null and g.cerca.get("texto", "") == txt: g.cerca.usar.call(); return true
	print("   cerca: ", g.cerca.get("texto", "?") if g.cerca else "nada", " en ", g.jugador.global_position - o); return false
func andar(meta: Vector3, s: float) -> float:
	var t := 0.0; Input.action_press("adelante")
	while t < s and Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length() > 0.4: g.jugador.mirar_a(meta + Vector3(0, 1, 0)); await espera(0.1); t += 0.1
	Input.action_release("adelante"); await espera(0.3); return Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length()
func callar(): g.hud._dialogo = []; g.hud._nota = []; g.jugador.libre = true; g.jugador.vida = 100.0
func quieto(s: float) -> bool:
	# espera a que los cristales dejen de sonar
	await espera(0.1); var t := 0.0
	while p.sonando and t < s: await espera(0.1); t += 0.1
	return not p.sonando
func ante(i: int):
	# frente al cristal i, caminando por las tablas
	await andar(o + p._lugar(i) * 2.3, 4)
func entrar():
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	while g.hud._linea >= 0: g.hud._t_linea = 99.0; await process_frame
	await espera(0.3); g.jugador._sin_dano = 9999.0; g.fauna.set_process(false); g.manadas.set_process(false); p = g.historia._pantano; o = p.global_position
func _initialize():
	E = root.get_node("Estado"); E.nueva(); await entrar(); E.partida.paso = 6
	# la brújula lleva a la entrada, sin meterse al agua
	g.jugador.global_position = g.mundo.suelo(o.x + 70, o.z - 30) + Vector3(0, 0.3, 0); await espera(0.5); E.partida.sigue = "pantano"; g.historia.empezar_encargo("pantano"); await espera(0.4); callar()
	var t := 0.0
	while t < 40 and g.jugador.global_position.distance_to(p.entrada()) > 2.5:
		var m = g.historia.rumbo(true); g.jugador.mirar_a(m[0] + Vector3(0, 1, 0)); Input.action_press("adelante"); await espera(0.1); t += 0.1
	Input.action_release("adelante"); ok(t < 40 and not g.jugador.nadando, "la brújula llega a la pasarela en %d s" % t)
	var d: float = await andar(o + Vector3(12, 0, 0), 8); ok(d < 0.6 and absf(g.jugador.global_position.y - 0.6) < 0.12, "sube a las tablas caminando %s" % (g.jugador.global_position - o))
	d = await andar(o, 9); ok(d < 0.6 and absf(g.jugador.global_position.y - 0.6) < 0.12, "llega a la plataforma (alto %.2f)" % g.jugador.global_position.y)
	await andar(o + Vector3(1.2, 0, -1.2), 4); ok(usar("Leer la hoja"), "la hoja"); await espera(0.3); callar(); ok("pantano" in E.partida.notas, "queda en las notas")
	# antes de la cinta se pueden tocar, pero no cuenta
	await ante(2); ok(usar("Tocar el cristal") and p._voy == 0, "suena sin contar"); await espera(0.3)
	var mal := []
	for i in 5:
		await ante(i); g._buscar_cerca()
		if g.cerca == null or not is_same(g.cerca, p._usos[i]): mal.append(i)
	ok(mal.is_empty(), "los cinco se alcanzan desde las tablas %s" % [mal])
	await andar(o, 4); await andar(o + Vector3(1.0, 0, 1.0), 4); ok(usar("Oír la cinta"), "la cinta"); ok(p.sonando and not p._usos[0].activo, "mientras suena no se toca"); await espera(1.15); ok(p._mats[2].emission_energy_multiplier > 4.0 * p._mats[0].emission_energy_multiplier and p._halos[2].visible and p._mats[0].albedo_color.v < 0.5 * p._colores[0].v and not g.jugador.cam.current, "brilla el que canta y los demás se apagan"); ok(await quieto(8) and g.jugador.cam.current and g.jugador.libre, "termina y devuelve la cámara")
	await ante(0); usar("Tocar el cristal"); await espera(0.1); ok(p.sonando and p._frase == 0, "se equivoca y la cinta repite"); await espera(2.0); ok(await quieto(9) and p._oyo, "y deja intentarlo otra vez")
	p._fallos = 3; await espera(0.6); ok(p._mats[p.CANTO[0]].emission_energy_multiplier > 2.5 * p._mats[1].emission_energy_multiplier, "tras tres errores el que sigue se enciende solo"); p._fallos = 0
	for f in 3:
		var bien := true
		for k in p.FRASES[f]: await ante(p.CANTO[k]); bien = usar("Tocar el cristal") and bien; await espera(0.2)
		ok(bien and p._frase == f + 1, "contesta la parte %d" % (f + 1))
		if f < 2: await espera(2.2); await quieto(9)
	await espera(1.5); await quieto(9); ok(p.abierto and p._toma.activo and p._claro.visible, "se abre el cristal de en medio")
	await ante(2); ok(usar("Tomar el cristal claro"), "lo toma"); await espera(0.5); callar(); ok("pantano" in E.partida.encargos_hechos and E.lleva("claro"), "da el premio"); ok(usar("Tocar el cristal"), "el cristal sigue cantando")
	# nadar en el agua morada con y sin el cristal
	var vidas := []
	for con in [false, true]:
		E.partida.equipo = ["claro"] if con else []; g.jugador.global_position = Vector3(240, -1.0, 170); g.jugador.velocity = Vector3.ZERO; g.jugador.vida = 90.0; await espera(3.0); vidas.append(g.jugador.vida)
	ok(vidas[0] < 86.0 and vidas[1] >= 89.0, "tres segundos nadando: %.0f sin él, %.0f con él" % vidas)
	# quien cae al agua junto a la plataforma puede salir
	g.jugador.global_position = o + Vector3(-1, -0.5, 6.5); await espera(0.5); await andar(o + Vector3(8, 0, 9), 12); d = await andar(o + Vector3(21, 0, 5), 14); ok(d < 0.8 and not g.jugador.nadando, "del agua se sale caminando a la orilla")
	var atora := []
	for k in 8:
		# desde el agua, por los ocho lados, derecho a la plataforma
		var v := Vector3(cos(TAU * k / 8 + 0.2), 0, sin(TAU * k / 8 + 0.2))
		g.jugador.global_position = o + v * 7.0 + Vector3(0, -0.6, 0); g.jugador.velocity = Vector3.ZERO; g.jugador.vida = 100.0; await espera(0.3); await andar(o, 6)
		if g.jugador.global_position.y < 0.45: atora.append([k, (g.jugador.global_position - o).snapped(Vector3.ONE * 0.1)])
	ok(atora.is_empty(), "se vuelve a subir a las tablas por los ocho lados %s" % [atora])
	E.partida.equipo = ["claro"]; g.guardar(); change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; E.nueva(); E.cargar(); await entrar()
	ok(p.hecho and not p._toma.activo and not p._claro.visible and p._mitades[0].rotation.x > 0.3, "sigue abierto al volver")
	g.historia._sin_cristales(); ok(p._mats[0].albedo_color.s < 0.4 and p.visible, "al curarse el valle quedan claros"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://partida.json")); quit()

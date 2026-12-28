extends SceneTree
# todas: --movil = 29
# La historia fuera de orden: huellas por tierra, el Primero a la vista, nidos rotos antes de tiempo, Inés y el final de caza
var E
var g
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.3, 0); g.jugador.velocity = Vector3.ZERO
func usar(txt: String) -> bool:
	for u in g.interactivos.duplicate():
		if u.texto == txt and u.pos.distance_to(g.jugador.global_position) < 6.0: u.usar.call(); return true
	return false
func dicho() -> String:
	# todo lo que está en cola por decirse; lo limpia
	var s := str(g.hud._frase[0]) + " "
	for q in g.hud._dialogo: s += "%s: %s | " % [q[0], q[1]]
	g.hud._dialogo = []; g.hud._frase = ["", 0.0, ""]
	if g.hud._fin_dialogo.is_valid(): var f = g.hud._fin_dialogo; g.hud._fin_dialogo = Callable(); f.call(); g.hud._dialogo = []
	return s
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva()
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	while g.hud._linea >= 0: g.hud._t_linea = 99.0; await process_frame
	await espera(0.3); g.jugador._sin_dano = 9999.0
	var h = g.historia; var m = g.mundo; var s = m.sitios
	# la silueta: espera un momento tranquilo, no pelea, devuelve la cámara y no se repite
	E.partida.paso = 4; ir(s.campamento + Vector3(3, 0, 4)); dicho(); h._t_silueta = 0.5; g.jugador.libre = false; await espera(1.5); ok(not h._escena, "con un panel o una plática no aparece")
	g.jugador.libre = true; var vida: float = g.jugador.vida; var vista := false; var solo := false
	for k in 160:
		if k % 20 == 0 and not h._escena and not vista: ir(s.campamento + Vector3(3 + k * 0.1, 0, 4)); dicho()
		await espera(0.1)
		if g.hud.cine and not vista: vista = true; solo = root.get_camera_3d() != g.jugador.cam; var lejos: float = g.animales.back().global_position.distance_to(g.jugador.global_position); ok(solo and g.animales.back().tipo == "alfa" and lejos > 20.0, "la silueta aparece a %d m, con cámara propia" % lejos)
		if vista and not h._escena: break
	await espera(4.0); ok(vista and not h._escena and g.jugador.libre and root.get_camera_3d() == g.jugador.cam and g.jugador.vida >= vida and not g.animales.any(func(x): return x.tipo == "alfa"), "se va sola, sin pelea, y regresa la cámara"); dicho()
	h._t_silueta = 0.2; await espera(5.0); ok(not h._escena and h.paso() == 4 and g.sonido.fondo > 0.9, "sale una sola vez y vuelven los sonidos"); dicho(); h._t_silueta = 7.0
	# huellas
	var agua := 0; var salto := 0.0; var empina := 0.0
	for k in h._huellas.size():
		var p: Vector3 = h._huellas[k].global_position
		if m.altura(p.x, p.z) < 0.0: agua += 1
		if k:
			var a: Vector3 = h._huellas[k - 1].global_position
			salto = maxf(salto, Vector2(p.x - a.x, p.z - a.z).length()); empina = maxf(empina, rad_to_deg(atan2(absf(p.y - a.y), Vector2(p.x - a.x, p.z - a.z).length())))
	ok(agua == 0, "%d huellas, %d en agua" % [h._huellas.size(), agua]); ok(salto < 4.5, "sin huecos en el rastro: %.1f m" % salto); ok(empina < 50.0, "se sube a pie: %d grados (el cazador sube hasta 50)" % empina)
	E.partida.paso = 5; ir(h._huellas[60].global_position); await espera(0.7)
	ok(h.marca().distance_to(h._huellas[71].global_position) < 8.0, "la marca va por el rastro"); ok("Faltan" in h.tarea()[1], h.tarea()[1])
	# caminar todo el rastro siguiendo solo la marca de la brújula
	ir(h._huellas[0].global_position); var t := 0.0; var nado := 0; var frases := 0; var ultima := ""; var ant := Vector3.ZERO; var topa := 0; var c := 0
	Input.action_press("adelante"); Input.action_press("correr")
	while h.paso() == 5 and not h._escena and t < 260.0:
		g.jugador.mirar_a(h.marca() + Vector3(0, 1.5, 0)); await espera(0.2); t += 0.2
		if g.jugador.nadando: nado += 1
		c += 1
		if c % 5 == 0:
			if ant.distance_to(g.jugador.global_position) < 1.0:   # topó con algo: lo rodea, como haría cualquiera
				topa += 1; var w := "izquierda" if topa % 2 else "derecha"; Input.action_press(w); await espera(0.8); t += 0.8; Input.action_release(w)
			ant = g.jugador.global_position
		if g.hud._frase[0] != ultima and g.hud._frase[0] in h.PIENSA.values(): ultima = g.hud._frase[0]; frases += 1
	Input.action_release("adelante"); Input.action_release("correr")
	ok(h._escena, "llega corriendo al Mirador en %d s, topó %d veces, a %d m" % [t, topa, g.jugador.global_position.distance_to(s.mirador)]); ok(nado == 0, "sin nadar (%d)" % nado); ok(frases >= 3, "lee el rastro: %d frases" % frases)
	await espera(20.0); dicho(); ok(h.paso() == 6, "encuentro al llegar"); E.partida.paso = 5
	# el Primero, llegando por cualquier lado
	var mal := 0
	for k in 24:
		var a := k * TAU / 24; g.jugador.global_position = m.suelo(s.mirador.x + cos(a) * 12.8, s.mirador.z + sin(a) * 12.8); var p: Vector3 = h._donde_se_vea()
		if h._tapado(h._ojo_escena(p), p) > 0.05 or p.distance_to(g.jugador.global_position) > 13.0: mal += 1
	ok(mal == 0, "el Primero se ve entero desde 24 lados, mal %d" % mal)
	ir(s.mirador + Vector3(0, 0, -12)); await espera(0.5); ok(g.hud.cine and root.get_camera_3d() != g.jugador.cam, "escena del encuentro"); await espera(9.0)
	ok(h.paso() == 6 and g.jugador.libre and root.get_camera_3d() == g.jugador.cam, "la cámara regresa"); await espera(10.0); dicho()
	# antena y nido antes de conocer a Inés
	h._voz_antena(0); var d := dicho(); ok(not "Inés" in d, "antena antes de la radio: " + d); h.cumplir("radio", 0); dicho()
	for k in 40:
		if h._nidos.size() == 3: h.machete(h._nidos[0].pos, 30.0)
	dicho(); ok(h._nidos.size() == 2, "un nido roto antes de tiempo")
	E.partida.paso = 9; ir(s.estacion + Vector3(-2.5, 0, -1)); await espera(0.3); ok(usar("Usar la radio"), "radio"); d = dicho()
	ok("quedan dos" in d and "tablero" in d and not "Son tres" in d, "Inés sabe lo que ya hiciste"); await espera(0.2)
	ok(h.paso() == 10 and "1 / 3" in h.tarea()[0], h.tarea()[0]); h._voz_antena(1); ok("Inés" in dicho(), "antena después de la radio")
	E.partida.paso = 9
	for n in h._nidos.duplicate():
		for k in 40:
			if n in h._nidos: h.machete(n.pos, 30.0)
	dicho(); h._hablar(); d = dicho(); ok("Ya los rompí" in d and "hierbas" in d, "los tres rotos antes de llamar"); await espera(0.3); ok(h.paso() == 11, "sigue el antídoto")
	# después de cazarlo
	E.partida.paso = 15; E.partida.final = "caza"; dicho(); h._hablar(); d = dicho(); ok(not "Inés:" in d and "Bajo el volumen" in d, "tras cazarlo no platica: " + d)
	h._voz_antena(2); ok(not "Inés:" in dicho(), "ni en las antenas"); E.partida.encargos["carta"] = []; h._hablar(); ok("No vuelvas a llamar" in dicho() and "carta" in E.partida.encargos_hechos, "aún puede leerle la carta")
	h._hablar(); ok("ya no hay nadie" in dicho(), "y luego, silencio")
	E.partida.final = "antidoto"; dicho(); h._hablar(); ok("Inés:" in dicho(), "si lo curaste, sigue platicando")
	quit()

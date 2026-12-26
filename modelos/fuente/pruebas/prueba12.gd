extends SceneTree
# todas: --movil = 20
# Los momentos de la pelea final (se cubre con cristal, se rompe, se repite) y defenderse nadando
var E
var g
func espera(x: float): await create_timer(x, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.1, 0); g.jugador.velocity = Vector3.ZERO
func empieza():
	E.partida.paso = 12; ir(g.mundo.sitios.arena)
	while g.jefe == null or g.jefe.fijo: await physics_frame
	return g.jefe
func sin_suyos():
	for a in g.animales.duplicate(): if a.llamado: g.quitar_animal(a)
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 15; seed(5)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true; g.manadas.set_process(false); var j = g.jugador; var p = g.pelea; j._sin_dano = 1e9
	for a in g.animales.duplicate(): if a.ser: a.ser.nodo = null; g.quitar_animal(a)
	var x = await empieza(); var T: float = x.vida_total(); ok(x.vida == T, "empieza con toda la vida")
	x.recibir(T * 0.4, j.global_position); await espera(0.7); ok(x.estado == "bebe" and p._columnas.size() == 1, "al 62% se cubre con un cristal")
	var c: Dictionary = p._columnas[0]; var lejos: float = c.p.distance_to(j.global_position); ok(lejos > 8 and lejos < 40, "el cristal queda a tiro (%.0f m)" % lejos)
	var v: float = x.vida; x.recibir(100, j.global_position); ok(v - x.vida < 15, "la coraza aguanta: 100 de golpe quitan %.0f" % (v - x.vida))
	await espera(4.0); ok(x.global_position.distance_to(c.n.global_position) < 6.0 and x.estado == "bebe", "va hasta el cristal y no ataca")
	# una flecha de verdad
	E.partida.inv.flechas = 6; j.poner_arma(1); var n0 := 0
	while not p._columnas.is_empty() and n0 < 6:
		j.mirar_a(c.p); await espera(0.15); j.cam.look_at(c.p); g.disparar(); n0 += 1; await espera(0.9)
	ok(p._columnas.is_empty() and not c.n.visible and n0 <= 5, "se rompe con %d flechas sin tensar" % n0); ok(x.aturdido > 0 and x.estado == "persigue", "y se queda aturdido, sin coraza"); ok(p._sueltas.any(func(s): return s.n.global_position.distance_to(c.n.global_position) < 3.0), "devuelve las flechas")
	v = x.vida; x.recibir(30, j.global_position); ok(absf(v - x.vida - 30) < 1, "ahora sí le duele"); sin_suyos()
	x.recibir(x.vida - T * 0.3, j.global_position); await espera(0.7); ok(p._columnas.size() == 2 and p._columnas[0].n != p._columnas[1].n, "al 32% son dos cristales")
	p.machete(p._columnas[0].p, 100); await process_frame; ok(x.estado == "bebe" and p._columnas.size() == 1, "con uno roto sigue cubierto")
	p._bebe = 0.05; await espera(0.3); ok(p._columnas.is_empty() and x.estado == "persigue" and x.aturdido <= 0, "si no rompes el otro, la pelea sigue sola")
	# morir y repetir
	var rotas: int = get_nodes_in_group("columnas").filter(func(n): return not n.visible).size(); j._sin_dano = 0; j.danar(9999, x.global_position); await espera(7.5)
	ok(rotas == 2 and get_nodes_in_group("columnas").all(func(n): return n.visible) and not j.muerto, "al morir vuelven los cristales"); j._sin_dano = 1e9
	x = await empieza(); ok(absf(x.vida / T - 0.5) < 0.02, "y no repites todo: empieza a la mitad"); await espera(0.7); ok(p._columnas.is_empty() or x.vida <= T * 0.62, "sin cristales fuera de lugar")
	p._bebe = 0.0; await espera(0.2); sin_suyos(); x.recibir(T * 0.3, j.global_position); await espera(0.7); g.pelea._bebe = 0.0; await espera(0.2); x.recibir(9999, j.global_position); await espera(0.2); ok(g.historia.paso() == 14 and p._columnas.is_empty() and p._llego == 0, "se rinde y no quedan cristales encendidos")
	# nadando
	E.partida.paso = 15; for a in g.animales.duplicate(): g.quitar_animal(a)
	var h := Vector3.ZERO
	for k in 4000:
		var q := Vector3(230 + cos(k * 2.4) * sqrt(k) * 4.0, 0, 60 + sin(k * 2.4) * sqrt(k) * 4.0)
		if g.mundo.altura(q.x, q.z) < -2.5: h = q; break
	j.global_position = Vector3(h.x, -1.1, h.z); await espera(0.6); ok(j.nadando, "nada"); var p0: Vector3 = j.global_position; j.energia = 100; j._sin_dano = 0; Input.action_press("esquivar"); await espera(0.06); Input.action_release("esquivar")
	ok(j._sin_dano > 0.2 and j._esquiva > 0, "nadando también se esquiva"); await espera(0.4); ok(p0.distance_to(j.global_position) > 1.8, "con un impulso de %.1f m" % p0.distance_to(j.global_position))
	var ca = g.crear_animal("caiman_mutante", Vector3(j.global_position.x + 2.5, -0.5, j.global_position.z)); ca.casa = ca.global_position; ca.estado = "persigue"; ca._descanso_esp = 99; j.vida = 100; var golpes := []; var va: float = 100; var t := 0.0
	while t < 9.0:
		await physics_frame; t += 1.0 / 60
		if j.vida < va - 4: golpes.append([snappedf(t, 0.1), int(va - j.vida)])
		va = j.vida
	ok(golpes.size() in [1, 2] and golpes.all(func(q): return q[1] < 20), "quieto en el agua lo muerden, pero hay tiempo entre mordidas %s" % [golpes]); quit()

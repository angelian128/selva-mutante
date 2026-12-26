extends SceneTree
# todas: --movil = 20
# Peleas justas y animales congruentes: turnos, estación, aturdidos, los del Primero, leyendas y nidos con el valle lleno
var E
var g
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.3, 0); g.jugador.velocity = Vector3.ZERO
func limpia():
	for a in g.animales.duplicate():
		if a.ser != null: a.ser.nodo = null
		g.quitar_animal(a)
func trae(que: String, p: Vector3): var a = g.crear_animal(que, g.mundo.suelo(p.x, p.z)); a.estado = "persigue"; a.alerta = 1.0; return a
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 15; seed(5)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true; var j = g.jugador; var s: Dictionary = g.mundo.sitios; j._sin_dano = 1e9
	# turnos: cuatro jaguares, nunca más de dos atacando, y todos acaban atacando
	g.manadas.set_process(false); limpia(); ir(s.arena); var l := []; var quien := {}; var tope := 0; var junto := {}; var pega := 0.0
	for k in 4: l.append(trae("jaguar_mutante", s.arena + Vector3(cos(k * PI / 2), 0, sin(k * PI / 2)) * 12.0))
	for k in 900:
		await physics_frame; var n := 0
		for a in l:
			if a.estado == "ataca": n += 1; quien[a] = true
			# el que acaba de morder tarda un momento en apartarse; lo malo sería que se quedara
			var espera_cerca: bool = a.estado != "ataca" and not a in g.pelea._turnos and a.global_position.distance_to(j.global_position) < 1.8
			junto[a] = junto.get(a, 0.0) + 1.0 / 60 if espera_cerca else 0.0; pega = maxf(pega, junto[a])
		tope = maxi(tope, n)
	ok(tope <= 2 and tope > 0, "de cuatro jaguares atacan a la vez %d" % tope); ok(quien.size() == 4, "en 15 s atacaron %d de 4" % quien.size())
	ok(pega < 1.2, "los que esperan no se quedan pegados (se apartan en %.1f s)" % pega)
	# leyendo o platicando nadie ataca
	j.libre = false; await espera(1.6); var n2 := 0
	for k in 180: await physics_frame; for a in l: if a.estado == "ataca": n2 += 1
	ok(n2 == 0, "mientras lees nadie ataca"); j.libre = true
	# aturdido a medio golpe: no pega al despertar sin avisar
	limpia(); await espera(1.4); var b = trae("jaguar_mutante", s.arena + Vector3(2, 0, 0)); var t := 0
	while b.estado != "ataca" and t < 600: await physics_frame; t += 1
	b.aturdido = 0.5; await espera(0.2); ok(b.estado == "persigue" and b._pega <= 0 and b.aviso == 0, "aturdirlo le corta el golpe")
	# la estación
	limpia(); ir(s.estacion + Vector3(-1.2, 0, -1.5)); l = []
	for k in 3: l.append(trae("jaguar_mutante", s.estacion + Vector3(-6 + k * 5, 0, 12)))
	var dentro := 0; var ata := 0
	for k in 1500: await physics_frame; for a in l: if is_instance_valid(a): dentro += int(g.pelea.en_casa(a.global_position)); ata += int(a.estado == "ataca")
	ok(dentro == 0 and ata == 0, "ningún mutante entra a la estación ni pega por los muros"); ok(l.all(func(a): return a.estado in ["huye", "calma"]), "al rato se cansan y se van %s" % [l.map(func(a): return a.estado)])
	# depredador malherido
	limpia(); ir(s.arena); var h = trae("jaguar", s.arena + Vector3(6, 0, 0)); h.recibir(h.vida_total() * 0.8, j.global_position); ok(h.estado == "huye" and h.vivo(), "un jaguar malherido se retira")
	var hm = trae("jaguar_mutante", s.arena + Vector3(6, 0, 0)); hm.coraza = 0; hm.vida = 40; hm.recibir(5, j.global_position); ok(hm.estado == "persigue", "un mutante no")
	# el Primero: los suyos llegan de lejos, no se juntan al reintentar y se van cuando se rinde
	limpia(); E.partida.paso = 12; ir(s.arena); t = 0
	while (g.jefe == null or g.jefe.fijo) and t < 900: await physics_frame; t += 1
	var x = g.jefe; x.clavadas = 6; var f0: int = E.partida.inv.flechas; x.recibir(x.vida_total() * 0.45, j.global_position); await espera(0.6)
	var su: Array = g.animales.filter(func(a): return a.llamado); ok(su.size() == 1, "primero llama a %d" % su.size())
	ok(su.all(func(a): return a.global_position.distance_to(j.global_position) > 18.0), "llegan desde lejos %s" % [su.map(func(a): return int(a.global_position.distance_to(j.global_position)))])
	ok(x.clavadas == 3 and g.pelea._sueltas.size() == 1, "suelta flechas"); ir(g.pelea._sueltas[0].n.global_position); await espera(0.2); ok(E.partida.inv.flechas == f0 + 3, "se recogen al pasar")
	g.pelea.despedir(true); await process_frame; ok(g.animales.filter(func(a): return a.llamado).is_empty(), "si mueres no se juntan con los siguientes")
	g.pelea._bebe = 0.0; await espera(0.2); x.recibir(x.vida_total() * 0.35, j.global_position); await espera(0.6); su = g.animales.filter(func(a): return a.llamado); x.recibir(9999, j.global_position); await espera(0.1)
	ok(su.size() == 2 and su.all(func(a): return a.estado == "huye"), "cuando se rinde, los suyos se van"); await espera(9.0); ok(g.animales.filter(func(a): return a.llamado).is_empty(), "y no se quedan en el valle"); ok(g.historia.paso() == 14, "queda decidir")
	# valle lleno: la leyenda aparece
	E.partida.paso = 15; limpia(); await process_frame; var m = g.manadas; var le = m.seres.filter(func(q): return q.tipo == "sombra")[0]; ir(le.pos + Vector3(20, 0, 0))
	for k in (E.perfil("animales") if E.movil else 60): var a = trae("pecari", le.pos + Vector3(10 + k % 8, 0, k / 8)); a.estado = "persigue"; a.set_process(false)
	m.set_process(true); t = 0
	while le.nodo == null and t < 300: await physics_frame; t += 1
	ok(le.nodo != null, "la leyenda aparece aunque el valle esté lleno")
	limpia(); g.historia._nidos[0].aviso = false; ir(g.historia._nidos[0].pos + Vector3(20, 0, 0)); await espera(1.5)
	var gu: Array = m.seres.filter(func(q): return q.unico and q.tipo == "jaguar_mutante" and q.pos.distance_to(g.historia._nidos[0].pos) < 30.0); ok(gu.size() == 2 and gu.all(func(q): return q.nodo != null), "el nido tiene sus dos guardianes")
	ir(g.historia._nidos[0].pos + Vector3(160, 0, 0)); for q in gu: if q.nodo: q.nodo.estado = "calma"
	await espera(1.5); ok(gu.all(func(q): return q.nodo == null), "lejos del nido no ocupan lugar"); quit()

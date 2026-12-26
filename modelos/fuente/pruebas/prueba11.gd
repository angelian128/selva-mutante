extends SceneTree
# todas: --movil = 20
# Ataques de cada mutante y conducta de los animales: embestida, onda, escupitajo, salto, piara, manada y crías
var E
var g
var s: Vector3
func espera(x: float): await create_timer(x, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.1, 0); g.jugador.velocity = Vector3.ZERO
func limpia():
	for a in g.animales.duplicate(): g.quitar_animal(a)
	g.pelea.despedir(true); g.jugador.vida = 100; g.jugador._sin_dano = 0; g.jugador._furia = 0; ir(s)
func trae(que: String, d: Vector3, estado := "persigue"):
	var p := s + d; var a = g.crear_animal(que, g.mundo.suelo(p.x, p.z)); a.estado = estado; a.alerta = 1.0 if estado == "persigue" else 0.0; a.mirar(g.jugador.global_position); return a
func especial(a, cual: String):
	# lo deja listo para dar ese golpe y espera a que lo lance
	await espera(0.3); a._especial = cual; a.estado = "ataca"; a._pega = 0.75; a.aviso = 0.75; a._saco = 9.0; a._toco = false; a._clip = ""
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 15; seed(5)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true; g.manadas.set_process(false); s = g.mundo.sitios.arena; var j = g.jugador; g.hora = 0.4; await espera(1.5)
	# cada quien usa lo suyo por su cuenta
	for par in [["ciervo_mutante", 12.0, ["embiste"]], ["tapir_mutante", 4.0, ["pisa", "embiste"]], ["jaguar_mutante", 8.0, ["salta"]], ["caiman_mutante", 12.0, ["escupe"]]]:
		limpia(); j._sin_dano = 1e9; var a = trae(par[0], Vector3(par[1], 0, 0)); a._descanso_esp = 0.0; var v := {}; var rojo := true
		for k in 900:
			await physics_frame
			if a._especial != "" and not v.has(a._especial): v[a._especial] = true; rojo = rojo and a.aviso > 0.5 and E._ultima.has("va_" + a._especial)
		ok(not v.is_empty() and v.keys().all(func(x): return x in par[2]) and rojo, "%s: %s, con aviso propio" % [par[0], v.keys()])
	# embestida: pega si te quedas, falla si te quitas, y no da la vuelta
	limpia(); var c = trae("ciervo_mutante", Vector3(10, 0, 0)); await especial(c, "embiste"); await espera(1.6); ok(j.vida < 95, "la embestida pega a quien se queda (vida %d)" % j.vida)
	limpia(); c = trae("ciervo_mutante", Vector3(10, 0, 0)); await especial(c, "embiste"); await espera(0.72); ir(s + Vector3(0, 0, 4)); var r0: float = c._rumbo; await espera(0.9); ok(j.vida > 99 and absf(angle_difference(r0, c._rumbo)) < 0.1, "si te quitas pasa de largo, sin corregir")
	limpia(); var tr = null
	for l in g.mundo.troncos.values():
		for q in l: if q.z > 0.2 and absf(q.x) < 400 and absf(q.y) < 400 and g.mundo.altura(q.x, q.y) > 2.0 and g.mundo.pendiente(q.x, q.y) < 0.2 and not g.mundo.contaminado(Vector3(q.x, 0, q.y)): tr = q; break
		if tr != null: break
	s = Vector3(tr.x, 0, tr.y); limpia(); ir(s + Vector3(-3.5, 0, 0)); c = trae("ciervo_mutante", Vector3(7, 0, 0)); await especial(c, "embiste"); await espera(1.5); ok(c.aturdido > 0, "contra un tronco se aturde"); s = g.mundo.sitios.arena
	# onda: se salta o te pega
	limpia(); var w = trae("tapir_mutante", Vector3(4.5, 0, 0)); await especial(w, "pisa"); await espera(1.5); ok(j.vida < 95, "la onda pega (vida %d)" % j.vida)
	limpia(); w = trae("tapir_mutante", Vector3(4.5, 0, 0)); await especial(w, "pisa"); await espera(0.8); Input.action_press("saltar"); await espera(0.1); Input.action_release("saltar"); await espera(0.8); ok(j.vida > 99, "saltando se libra")
	# escupitajo: marca dónde cae
	limpia(); var k2 = trae("caiman_mutante", Vector3(11, 0, 0)); k2.casa = s; await especial(k2, "escupe"); await espera(0.9); ok(g.pelea._escupidos.size() == 1, "el escupitajo va por el aire, con su círculo"); await espera(1.2); ok(j.vida < 95 and g.pelea._escupidos.is_empty(), "pega si no te mueves (vida %d)" % j.vida)
	limpia(); k2 = trae("caiman_mutante", Vector3(11, 0, 0)); k2.casa = s; await especial(k2, "escupe"); await espera(0.9); ir(s + Vector3(0, 0, 4)); await espera(1.1); ok(j.vida > 99, "si sales del círculo no")
	limpia(); var z = trae("jaguar_mutante", Vector3(8, 0, 0)); await especial(z, "salta"); await espera(1.4); ok(j.vida < 95 and z.global_position.distance_to(j.global_position) > 0.9, "el salto alcanza a quien se queda y cae al lado (%.1f m)" % z.global_position.distance_to(j.global_position))
	limpia(); z = trae("jaguar_mutante", Vector3(8, 0, 0)); await especial(z, "salta"); await espera(0.74); z.aturdido = 1.0; await espera(0.3); ok(z._especial == "" and j.vida > 99, "aturdido, el salto se corta")
	# piara
	limpia(); var l := []
	for k in 5: l.append(trae("pecari", Vector3(9 + k % 2, 0, k * 1.5 - 3), "calma"))
	l[0].recibir(20, j.global_position); await espera(0.1); ok(l.all(func(a): return a.estado == "persigue"), "la piara planta cara"); await espera(5.0); var baja: float = 100 - j.vida; ok(baja > 3 and baja < 70, "y lastima sin matar (%d)" % baja); j._sin_dano = 1e9; await espera(7.0)
	ok(l.all(func(a): return not a.t.has("dano") and a.estado in ["huye", "calma"]), "después corren"); j._sin_dano = 0; j.vida = 100
	limpia(); var so = trae("pecari", Vector3(9, 0, 0), "calma"); so.recibir(20, j.global_position); await espera(0.1); ok(so.estado == "huye", "uno solo huye")
	# manada
	limpia(); l = [trae("cierva", Vector3(20, 0, 0), "calma"), trae("cierva", Vector3(26, 0, 6), "calma"), trae("cria", Vector3(24, 0, -4), "calma")]; l[0].despertar(); await process_frame; ok(l.all(func(a): return a.estado == "huye"), "si uno corre, corren todos")
	limpia(); ir(s + Vector3(-70, 0, 0)); var ma = trae("cierva", Vector3(0, 0, 0), "calma"); var cr = trae("cria", Vector3(14, 0, 0), "calma"); cr.casa = cr.global_position; await espera(28.0); ok(cr.global_position.distance_to(ma.global_position) < 9.0, "la cría anda con su mamá (%.0f m)" % cr.global_position.distance_to(ma.global_position)); quit()

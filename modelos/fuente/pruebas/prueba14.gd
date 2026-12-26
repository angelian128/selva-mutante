extends SceneTree
# todas: --movil = 28
# Los guardianes de la cueva y del pantano: avisan, se vencen peleando o resolviendo el reto, y dejan terminarlo
var E
var g
var z
func espera(x: float): await create_timer(x, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func hasta(f: Callable, s: float) -> bool:
	var t := 0.0
	while t < s and not f.call(): await physics_frame; t += 1.0 / 60
	return f.call()
func callar(): g.hud._dialogo = []; g.hud._nota = []; g.jugador.libre = true
func pon(p: Vector3): g.jugador.global_position = p; g.jugador.velocity = Vector3.ZERO
func anda(p: Vector3, s: float):
	# camina de verdad
	var t := 0.0; Input.action_press("adelante")
	while t < s and Vector2(g.jugador.global_position.x - p.x, g.jugador.global_position.z - p.z).length() > 0.5: g.jugador.mirar_a(p + Vector3(0, 1, 0)); await espera(0.1); t += 0.1
	Input.action_release("adelante")
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 6; seed(2)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true; g.manadas.set_process(false); g._t_clima = 9999; g.hora = 0.4; z = g.pelea.guardianes; var j = g.jugador
	for a in g.animales.duplicate(): if a.ser: a.ser.nodo = null; g.quitar_animal(a)
	# ---- cueva, por las buenas
	var c = g.historia._cueva; var T: Transform3D = c.global_transform
	pon(T * Vector3(0, 0.3, -5.5)); j.agachado = true; j.vida = 100; g.historia.empezar_encargo("cueva"); await espera(0.5); callar(); await espera(1.5)
	ok(z.ciego != null and z._que == "ronda", "el jaguar ciego está al fondo"); ok(j.vida >= 99, "quieto en la entrada no te ataca")
	await anda(T * Vector3(1.2, 0, -1.6), 6); ok(z._que in ["ronda", "olfatea"], "agachado no te oye (%s)" % z._que)
	Input.action_press("adelante"); j.agachado = false; j.mirar_a(T * Vector3(-3, 1, -2)); var oyo: bool = await hasta(func(): return z._que == "va", 1.5); Input.action_release("adelante"); ok(oyo, "de pie te oye y va")
	var v0: float = j.vida; var t0 := 0.0; var av := 0.0
	while z._que != "salta" and t0 < 5: await physics_frame; t0 += 1.0 / 60; if z._que in ["olfatea", "ronda"]: j.velocity = Vector3(1.5, 0, 0)
	while z._que == "salta" and j.vida == v0 and av < 2: await physics_frame; av += 1.0 / 60
	ok(j.vida < v0 and av > 0.7, "avisa %.1f s y muerde %.0f" % [av, v0 - j.vida]); j.vida = 100
	c._encender(2); await espera(0.3); callar(); await espera(2.5); var f: Vector3 = T * c.FUEGOS[2][0]
	ok(z.ciego.global_position.distance_to(f) > 2.9, "un fuego lo aleja (%.1f m)" % z.ciego.global_position.distance_to(f))
	pon(T * Vector3(2.4, 0.3, -0.2)); j.agachado = false; v0 = j.vida; for k in 8: j.velocity = Vector3(1, 0, 0); Input.action_press("izquierda" if k % 2 else "derecha"); await espera(0.4); Input.action_release("izquierda"); Input.action_release("derecha")
	ok(j.vida >= v0, "junto a la luz no te alcanza")
	c._encender(0); await espera(0.3); c._encender(1); await espera(1.5); callar()
	ok(c.hecho and z._que == "sale", "con los tres fuegos se va"); pon(T * Vector3(-3.0, 0.3, -2.0))
	ok(await hasta(func(): return z._que == "bebe", 15), "sale por la boca y bebe"); v0 = j.vida; pon(T * Vector3(0.5, 0.5, -10.0)); await espera(2.0); ok(j.vida >= v0 and "ciego_fin" in E.partida.vistos, "mientras bebe no ataca")
	pon(g.mundo.sitios.campamento); await espera(0.5); ok(z.ciego == null, "de lejos se quita")
	# ---- cueva, peleando
	E.partida.vistos.erase("ciego_fin"); E.partida.encargos["cueva"] = 0; c.hecho = false; for k in 3: if c._fuegos[k]: g.apagar(c._fuegos[k]); c._fuegos[k] = null
	pon(T * Vector3(0, 0.3, -5.5)); await espera(1.0); callar(); var a = z.ciego; j._sin_dano = 1e9; a.recibir(60, j.global_position); ok(a.guion and a.estado == "persigue" and a.vida < a.vida_total(), "los golpes le duelen")
	a.recibir(a.vida - a.vida_total() * 0.3, j.global_position); await espera(0.3); ok(z._que == "sale" and "ciego_fin" in E.partida.vistos, "herido se va sin morir")
	pon(g.mundo.sitios.campamento); await espera(0.5); pon(T * Vector3(0, 0.3, -5.5)); await espera(1.0); ok(z.ciego == null, "y ya no vuelve"); j._sin_dano = 0; j.vida = 100
	# ---- pantano
	var p = g.historia._pantano; var o: Vector3 = p.global_position; pon(o + Vector3(1, 0.9, 0)); g.historia.empezar_encargo("pantano"); await espera(0.5); callar(); await espera(1.0); ok(z.hondo == null, "el pantano empieza en calma")
	p._oyo = true; p._frase = 1; pon(o + Vector3(-2.3, 0.8, 1.0)); ok(await hasta(func(): return z._paso == "avisa", 8), "después de la primera parte se mueve algo abajo")
	v0 = j.vida; av = 0; while z._paso == "avisa" and av < 3: await physics_frame; av += 1.0 / 60
	await espera(0.6); ok(av > 1.3 and j.vida < v0, "avisa %.1f s con un círculo y muerde %.0f" % [av, v0 - j.vida]); j.vida = 100
	ok(z._paso == "arriba" and z.hondo.visible and z.hondo.centro().distance_to(j.global_position) < 6, "se queda a tiro"); a = z.hondo; v0 = a.vida; pon(o + Vector3(z._boca.x, 0.8, z._boca.z)); await espera(0.1); j.cuerpo.rotation.y = atan2(-(a.centro().x - j.global_position.x), -(a.centro().z - j.global_position.z));
	a.recibir(50, j.global_position); ok(a.vida < v0, "arriba le duele")
	ok(await hasta(func(): return z._paso == "abajo", 6), "vuelve al agua"); z._th = 0.5; pon(o + Vector3(0, 0.8, 0)); ok(await hasta(func(): return z._paso == "avisa", 3), "vuelve a avisar"); v0 = j.vida; await espera(2.6); ok(j.vida >= v0, "en medio de las tablas no alcanza")
	await hasta(func(): return z._paso == "abajo", 8); z._th = 0.2; p._voy = 1; await espera(2.0); ok(z._paso == "abajo", "mientras le cantas no sale"); await espera(3.5); ok(z._paso != "abajo", "si te callas, sí"); p._voy = 2; await espera(0.1)
	ok(z._paso == "abajo" or z._paso == "sale", "y al seguir la canción se detiene (%s)" % z._paso); j._sin_dano = 1e9; p._abrir(); await espera(1.0); callar(); ok(z._paso == "calmo", "la canción entera lo calma"); v0 = j.vida; await espera(15.0); callar(); ok(z.hondo == null and "hondo_fin" in E.partida.vistos and p._toma.activo, "se va y queda el premio")
	# ---- pantano, peleando
	E.partida.vistos.erase("hondo_fin"); p.abierto = false; p._toma.activo = false; p._voy = 0; await espera(0.3); z._th = 0.1; await hasta(func(): return z._paso == "arriba", 12); a = z.hondo
	if a: a.recibir(9999, j.global_position)
	await espera(0.5); ok(z.hondo == null and "hondo_fin" in E.partida.vistos, "peleando también se vence")
	quit()

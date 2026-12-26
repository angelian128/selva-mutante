extends SceneTree
# todas: --movil = 3
# Todo lo que se recoge se puede tomar: el botón nunca se queda en un letrero de al lado, y la venda del principio siempre sale
var E
var g
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.05, 0); g.jugador.velocity = Vector3.ZERO
func puntos(c) -> int:
	# desde cuántos de 24 lugares donde cabe el cazador sale el botón de tomarla
	var n := 0; var esp: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state; var f := PhysicsShapeQueryParameters3D.new(); f.shape = SphereShape3D.new(); f.shape.radius = 0.32
	for k in 24:
		var r: float = [0.6, 1.1, 1.6][k % 3]; var p: Vector3 = g.mundo.suelo(c.pos.x + cos(k * TAU / 24) * r, c.pos.z + sin(k * TAU / 24) * r)
		f.transform.origin = p + Vector3(0, 1.0, 0); f.exclude = [g.jugador.get_rid()]
		if not esp.intersect_shape(f, 1).is_empty(): continue
		g.jugador.global_position = p + Vector3(0, 0.05, 0); g._buscar_cerca()
		if g.cerca == c: n += 1
	return n
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva()
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	while g.hud._linea >= 0: g.hud._t_linea = 99.0; await process_frame
	await espera(0.3); g.jugador._sin_dano = 9999.0
	var h = g.historia; var camp: Vector3 = g.mundo.sitios.campamento; var antes: int = g.cosas.size()
	h._fibra_junto_al_fuego(); var nuevas: Array = g.cosas.slice(antes); ir(camp + Vector3(3, 0, 5)); await espera(0.5)
	var peor := 99
	for c in nuevas: peor = mini(peor, puntos(c))
	ok(nuevas.size() == 5 and peor >= 6, "%d fibras junto al fuego; la peor se toma desde %d de 24 lugares" % [nuevas.size(), peor])
	# de verdad: seguir la brújula, tomar tres y hacer la venda
	E.partida.paso = 3; E.partida.inv.fibra = 0; E.partida.inv.vendas = 0; ir(camp + Vector3(-1.5, 0, 3.0)); await espera(0.6); var tomadas := 0
	for k in 3:
		h._busca_t = -9999; var m = h.marca()
		if m == null: break
		ir(m + (g.jugador.global_position - m).normalized() * 0.9); await espera(0.3); g._buscar_cerca()
		if g.cerca != null and g.cerca.get("que", "") == "fibra": g._recoger(g.cerca); tomadas += 1
		else: tomadas = -9
		await espera(0.3)
	ok(tomadas > 0 and E.partida.inv.fibra >= 3, "va a donde manda la brújula: %d tomadas, %d fibras" % [tomadas, E.partida.inv.fibra])
	# lo que crece solo junto a cualquier letrero del valle
	var mal := []; var n := 0
	for u in g.interactivos.duplicate():
		var hay := []
		for c in g.cosas: if Vector2(c.pos.x - u.pos.x, c.pos.z - u.pos.z).length() < u.radio + 1.2: hay.append(c)
		if hay.is_empty(): continue
		ir(u.pos + Vector3(3, 0, 0)); await espera(0.15)
		for c in hay:
			if c.nodo == null: continue
			n += 1; var q := puntos(c)
			if q == 0: mal.append([u.texto, u.activo, c.que, snappedf(c.pos.distance_to(u.pos), 0.1)])
	ok(mal.is_empty() and h._sin_letrero(camp + Vector3(9, 0, 9)) and g.cosas.all(func(c): return h._sin_letrero(c.pos)), "ninguna quedó pegada a un letrero; %d cosas junto a letreros; no se pueden tomar: %s" % [n, mal]); quit()

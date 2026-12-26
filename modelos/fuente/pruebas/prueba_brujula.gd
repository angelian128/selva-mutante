extends SceneTree
# todas: --movil = 7
# La brújula guía por tierra: sigue corriendo solo lo que marca, sin saber nada más, y cuenta cuánto nada, cuánto topa y si llega
var E
var g
var META = null      # para probar un viaje que no toca en este capítulo
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.3, 0); g.jugador.velocity = Vector3.ZERO
func recto(a: Vector3, b: Vector3) -> float:
	# metros a nado yendo derecho
	var n := 0.0; var l := a.distance_to(b)
	for k in int(l): var p := a.lerp(b, k / l); n += 1.0 if g.mundo.altura(p.x, p.z) < -1.15 else 0.0
	return n
func sigue(nombre: String, meta: Vector3, encargo: bool, tope: float, nado_tope: float, cerca := 8.0) -> void:
	var h = g.historia; var a: Vector3 = g.jugador.global_position; var t := 0.0; var nado := 0.0; var topa := 0; var ant := a; var c := 0; var derecho := recto(a, meta)
	Input.action_press("adelante"); Input.action_press("correr")
	while t < tope and Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length() > cerca:
		var r = h.rumbo(encargo) if META == null else h._ruta.hacia("prueba", g.jugador.global_position, META)
		if r == null: break
		g.jugador.mirar_a(r[0] + Vector3(0, 1.5, 0)); g.jugador.energia = 100.0; g.jugador.vida = 100.0
		var p: Vector3 = g.jugador.global_position; await espera(0.2); t += 0.2; c += 1
		if g.jugador.nadando: nado += Vector2(g.jugador.global_position.x - p.x, g.jugador.global_position.z - p.z).length()
		if c % 5 == 0:
			if ant.distance_to(g.jugador.global_position) < 1.0:
				if OS.has_environment("VER"): print("vida topa en ", g.jugador.global_position.snapped(Vector3.ONE * 0.1), " marca ", (r[0] - g.jugador.global_position).snapped(Vector3.ONE * 0.1), " normal ", g.mundo.normal(p.x, p.z).snapped(Vector3.ONE * 0.01))
				topa += 1; var w := "izquierda" if (topa / 2) % 2 else "derecha"; Input.action_press(w); await espera(0.8); t += 0.8; Input.action_release(w)
			ant = g.jugador.global_position
	Input.action_release("adelante"); Input.action_release("correr")
	var d: float = Vector2(g.jugador.global_position.x - meta.x, g.jugador.global_position.z - meta.z).length()
	ok(d < cerca + 1.0 and nado <= nado_tope, "%s: %s en %d s, nada %d m (derecho serían %d), topa %d" % [nombre, "llega" if d < cerca + 1.0 else "quedó a %d m" % d, t, nado, derecho, topa])
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva()
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	while g.hud._linea >= 0: g.hud._t_linea = 99.0; await process_frame
	await espera(0.3); g.jugador._sin_dano = 99999.0
	for a in g.manadas.seres.duplicate(): if a.nodo != null: g.quitar_animal(a.nodo)
	g.manadas.seres.clear()   # solo se mide el camino
	var h = g.historia; var s = g.mundo.sitios
	E.partida.paso = 6; ir(s.mirador); await espera(0.3)
	var agua := Vector3(125, 0, 95); var r = h.rumbo(); ok(r != null and r[1] > 180.0 and r[0].distance_to(g.jugador.global_position) < 40.0, "la marca queda cerca y los metros son los del camino: %d" % r[1])
	h._busca_t = -9999
	await sigue("del Mirador al agua morada", agua, false, 120.0, 18.0, 114.0)   # al pisar la mancha la marca ya cambia
	E.partida.paso = 7; ir(s.mirador); await espera(0.3); await sigue("del Mirador a la estación", s.estacion, false, 200.0, 45.0)
	E.partida.paso = 12; ir(s.estacion + Vector3(0, 0, 14)); await espera(0.3); E.partida.paso = 12; await sigue("de la estación al claro del Primero", s.arena, false, 200.0, 0.0, 19.0)
	E.partida.paso = 6; E.partida.encargos = {"ruinas": []}; E.partida.sigue = "ruinas"; ir(s.campamento + Vector3(3, 0, 4)); await espera(0.3); await sigue("un encargo lejano: del campamento a las ruinas", h._ruinas.global_position + Vector3(0, 0, 13), true, 330.0, 40.0)
	# de aquí no se salía: la brújula mandaba contra un cerro
	E.partida.encargos = {}; E.partida.paso = 10; ir(s.estacion + Vector3(0, 0, 14)); await espera(0.3); h._ruta._rutas.clear(); META = s.nidos[1]; await sigue("de la estación al segundo nido", META, false, 120.0, 30.0, 14.0)
	ir(Vector3(-20, 0, 78)); await espera(0.3); h._ruta._rutas.clear(); META = h._ruinas.global_position + Vector3(0, 0, 13); await sigue("de la orilla frente al Mirador a las ruinas", META, false, 200.0, 40.0)
	quit()

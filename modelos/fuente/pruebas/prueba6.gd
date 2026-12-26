extends SceneTree
# todas: --movil --tactil --iphone = 64
# Los primeros minutos en un iPhone, solo con toques: la guía enseña cada control cuando hace falta. Y mide que en los menús todo quepa y se pueda tocar
var E
var g
var n := 0
func espera(s: float): await create_timer(s, true).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func manda(p: Vector2, baja: bool):
	var e := InputEventScreenTouch.new(); e.index = n; e.position = root.get_final_transform() * p; e.pressed = baja; Input.parse_input_event(e)
func toque(p: Vector2, seg := 0.12): n += 7; manda(p, true); await espera(seg); manda(p, false); await espera(0.1)
func arrastra(a: Vector2, b: Vector2, seg: float):
	n += 7; manda(a, true); await espera(0.1)
	for k in 10:
		var e := InputEventScreenDrag.new(); e.index = n; e.position = root.get_final_transform() * a.lerp(b, (k + 1) / 10.0); Input.parse_input_event(e); await espera(0.03)
	await espera(seg); manda(b, false); await espera(0.1)
func en_panel(id: String):
	for z in g.panel.zonas:
		if z[1] == id: await toque(z[0].get_center() * g.panel._esc); await espera(0.3); return
	print("FALLA no está en el panel ", id)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.2, 0); g.jugador.velocity = Vector3.ZERO
func cerca_de_presa(d: float):
	# en tierra firme, a esa distancia de la presa que marca la misión
	for x in g.manadas.seres:
		if not x.tipo in ["venado", "cierva"] or g.mundo.altura(x.pos.x, x.pos.z) < 3.0: continue
		for k in 12:
			var q := Vector3(x.pos.x + cos(k * 0.52) * d, 0, x.pos.z + sin(k * 0.52) * d)
			if g.mundo.altura(q.x, q.z) > 2.0 and g.mundo.pendiente(q.x, q.z) < 0.3: ir(q); await espera(0.3); g.historia._busca_t = -9999; return
	print("FALLA no hay venado en tierra firme")
func leccion(id: String, seg := 4.0) -> bool:
	var t := 0.0
	while g.guia.actual != id and t < seg: await espera(0.1); t += 0.1
	ok(g.guia.actual == id, "la guía enseña: " + id + ("" if g.guia.actual == id else "  (está en '%s', vistas %s)" % [g.guia.actual, E.partida.guia])); return g.guia.actual == id
func letrero(): await toque(g.tactil._letrero.get_center())
func revisa(nombre: String):
	# cada botón: al menos 38 puntos (los que más se usan, 44 o más) por lado, dentro de la pantalla y lejos de la barra de abajo; y ninguno encima de otro
	await process_frame; await process_frame; var p = g.panel; var pt: float = 390.0 / p.size.y * p._esc; var mal := []; var l: Array = p.zonas
	for i in l.size():
		var r: Rect2 = l[i][0]
		if minf(r.size.x, r.size.y) * pt < 38: mal.append([l[i][1], "chico", int(r.size.x * pt), int(r.size.y * pt)])
		if r.position.x < 0 or r.end.x > p._an + 1 or r.end.y * pt > 390 - 20: mal.append([l[i][1], "fuera"])
		for k in i:
			var a: Rect2 = l[k][0].grow(-2); if a.intersects(r.grow(-2)) and not a.encloses(r): mal.append([l[k][1], l[i][1], "encimados"])
	ok(mal.is_empty() and l.size() > 0, "%s: %d botones bien puestos %s" % [nombre, l.size(), mal])
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.tactil = true; root.content_scale_size = Vector2i(2336, 1080); root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE; E.nueva(); seed(7)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	var v := 0
	while g.hud._linea >= 0 and v < 12: await espera(0.8); await toque(Vector2(1100, 500)); v += 1
	ok(g.hud._linea < 0, "los toques pasan la introducción"); var h = g.historia; var T = g.tactil; g.jugador._sin_dano = 9999
	if await leccion("caminar", 2.0): var c: Vector2 = T._centro_palanca(); await arrastra(c, c + Vector2(0, -90), 1.0); ok("caminar" in E.partida.guia, "caminar: hecha")
	ir(g.mundo.sitios.inicio + Vector3(1.6, 0, 0.3))
	if await leccion("mirar", 7.0): await arrastra(Vector2(1500, 450), Vector2(1100, 450), 0.1); ok("mirar" in E.partida.guia, "mirar: hecha")
	if await leccion("leer"): await letrero(); await espera(0.7); ok(not g.hud._nota.is_empty(), "abre la nota"); await toque(Vector2(1100, 500)); await espera(0.4); ok(g.hud._nota.is_empty() and h.paso() == 1, "un toque la cierra y la misión avanza")
	await leccion("rombo", 6.0); v = 0
	while h.paso() == 1 and v < 14:
		ir(h.marca()); await espera(0.35)
		if v == 0: await leccion("juntar", 3.0)
		await letrero(); await espera(0.6); h._busca_t = -9999; v += 1
	ok(h.paso() == 2, "junta todo tocando el letrero (%d paradas)" % v); ir(g.mundo.sitios.campamento + Vector3(1.3, 0, 1.3))
	await leccion("fogata"); await letrero(); await espera(0.5); ok(h.paso() == 3, "enciende la fogata"); v = 0
	while E.partida.inv.fibra < 3 and v < 8: ir(h.marca()); await espera(0.35); await letrero(); await espera(0.6); h._busca_t = -9999; v += 1
	await leccion("venda", 7.0); await toque(T._arriba(3)); await espera(0.4); ok(g.panel.visible and g.panel.pag == "INVENTARIO", "la mochila abre"); await revisa("mochila")
	await en_panel("q_fibra"); ok("amarillentas" in g.panel._dijo[0], "un material dice dónde está"); await en_panel("r_vendas"); ok(E.partida.inv.vendas == 1, "fabrica la venda"); await revisa("mochila con venda")
	await en_panel("atras"); ok(not g.panel.visible, "Cerrar cierra al primer toque")
	if await leccion("curar"): await toque(T._donde("curar")); await espera(0.3); ok(h.paso() == 4, "la cruz cura y la misión avanza")
	# el otro camino: curarse desde la mochila
	E.partida.paso = 3; E.partida.cuenta = 0; E.partida.inv.vendas = 1; g.jugador.vida = 50; g.panel.abrir("INVENTARIO"); await espera(0.4); await en_panel("curarse"); ok(not g.panel.visible and not paused and g.jugador.vida > 90 and h.paso() == 4, "\"Curarme ahora\" cierra, cura y avanza")
	E.partida.puntos = 1; if await leccion("habilidad", 14.0): await toque(T._arriba(2)); await espera(0.4); ok(g.panel.pag == "HABILIDADES" and g.panel.visible, "abre habilidades")
	await revisa("caminos"); await en_panel("c_1"); await revisa("rama del arquero"); await en_panel("n_tiempo"); ok(not E.tiene("tiempo"), "tocar una habilidad solo la muestra"); await en_panel("n_pulso"); await en_panel("aprender"); ok(E.tiene("pulso"), "Aprender la aprende")
	await en_panel("reasignar"); ok(E.tiene("pulso"), "recuperar puntos pide confirmar"); await en_panel("reasignar"); ok(not E.tiene("pulso") and E.partida.puntos == 1, "y al segundo toque los regresa"); await en_panel("n_pulso"); await en_panel("aprender")
	await en_panel("atras"); ok(g.panel.visible and g.panel._camino < 0, "Volver regresa a los caminos")
	E.partida.encargos = {"radio": [0], "agua": []}; E.partida.sigue = "radio"
	for q in ["MAPA", "MISIONES", "BESTIARIO"]: await en_panel("p_" + q); await revisa(q.to_lower())
	await en_panel("p_MISIONES"); await en_panel("l_NOTAS"); await revisa("notas"); await en_panel("t_bote"); ok(g.panel._leyendo == "bote", "abre una nota"); await en_panel("atras"); ok(g.panel._leyendo == "" and g.panel.visible, "y vuelve")
	await en_panel("m_guia"); ok(g.panel._op == "GUÍA", "Cómo se juega"); for q in ["GENERAL", "PANTALLA", "GRÁFICOS", "SONIDO", "CONTROLES"]: await en_panel("p_" + q); await revisa("ajustes " + q.to_lower())
	var b: int = E.config.botones; await en_panel("botones_1"); ok(E.config.botones == b + 10, "agranda los botones"); await en_panel("botones_-1"); ok(E.config.botones == b, "y los regresa")
	await en_panel("atras"); await en_panel("atras"); ok(not g.panel.visible and not paused, "sale de ajustes y vuelve al juego"); E.partida.encargos = {}; E.partida.sigue = ""
	# cazar
	g.jugador.poner_arma(1); E.partida.inv.flechas = 12; cerca_de_presa(26)
	if await leccion("agacharse", 9.0): await toque(T._donde("agacharse")); ok(g.jugador.agachado, "se agacha%s" % ["" if g.jugador.agachado else " %s nada %s libre %s correr %s energia %s vistas %s" % [g.jugador.global_position, g.jugador.nadando, g.jugador.libre, Input.is_action_pressed("correr"), g.jugador.energia, E.partida.guia]])
	await cerca_de_presa(20)
	if await leccion("arco"): await toque(T._donde("fuego"), 1.0); await espera(0.4); ok(E.partida.inv.flechas < 12 and "arco" in E.partida.guia, "tensa y dispara")
	var a = g.crear_animal("venado", g.mundo.suelo(g.jugador.global_position.x + 1.5, g.jugador.global_position.z)); a.recibir(9999, g.jugador.global_position); await espera(0.3); ir(a.global_position); await leccion("despojar"); await letrero(); await espera(0.4); ok(h.paso() == 5, "aprovecha la presa y avanza")
	if await leccion("instinto", 9.0): await toque(T._donde("instinto")); await espera(0.1); ok(g.instinto > 0, "usa el instinto")
	a = g.crear_animal("jaguar", g.mundo.suelo(g.jugador.global_position.x + 9, g.jugador.global_position.z)); a.alerta = 1.0; a.estado = "persigue"
	if await leccion("esquivar"): await toque(T._donde("esquivar")); ok("esquivar" in E.partida.guia, "esquiva")
	# abrir y cerrar muchas veces, con toques rápidos encima del mismo lugar
	g.quitar_animal(a); v = 0
	for k in 12: await toque(T._arriba(k % 4), 0.05); await espera(0.3); v += int(g.panel.visible); await en_panel("atras"); v += int(not g.panel.visible and not paused)
	ok(v == 24, "abre y cierra 12 veces seguidas (%d de 24)" % v)
	# la decisión final: ningún toque suelto decide
	E.partida.paso = 13; E.partida.inv.antidoto = 1; a = g.crear_animal("alfa", g.mundo.suelo(g.jugador.global_position.x + 2, g.jugador.global_position.z)); a.fijo = true; h.evento("jefe", a); await espera(0.5); ok(not T._letrero.has_area() or g.cerca.texto != "Decidir", "Decidir no sale mientras Inés habla")
	v = 0
	while (g.cerca == null or g.cerca.get("texto", "") != "Decidir") and v < 60: await espera(0.5); v += 1
	await letrero(); await espera(0.4); ok(g.decision.visible, "abre la decisión"); var D = g.decision
	var zd := func(id): return D.zonas.filter(func(z): return z[1] == id)
	ok(zd.call("confirmar").is_empty(), "sin elegir no hay qué confirmar"); await toque(zd.call("o_0")[0][0].get_center() * D._esc); await espera(0.2); ok(E.partida.final == "" and D.visible and not zd.call("confirmar").is_empty(), "tocar uno solo lo elige")
	await toque(zd.call("luego")[0][0].get_center() * D._esc); await espera(0.3); ok(E.partida.final == "" and not D.visible and not paused, "\"Todavía no\" regresa"); await letrero(); await espera(0.4)
	await toque(zd.call("o_1")[0][0].get_center() * D._esc); await espera(0.2); await toque(zd.call("confirmar")[0][0].get_center() * D._esc); await espera(0.2); ok(E.partida.final == "antidoto", "confirmar decide")
	quit()

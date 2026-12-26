extends SceneTree
# todas: --movil = 9
# el celular no trabaja de más: 30 cuadros de entrada, nada a la espalda de la cámara y sin selva detrás del menú
func ok(b, t): print("BIEN " if b else "FALLA ", t)
func lugar(q, i): return Vector3(q.mm.buffer[i * 12 + 3], 0, q.mm.buffer[i * 12 + 11])
func _initialize():
	var E = root.get_node("Estado"); E.probando = true; await process_frame; E.nueva()
	ok(Engine.max_fps == 30 and E.config.tope_visto, "de entrada va a 30 cuadros")
	E.config.limite = 0; E.aplicar_config(); ok(Engine.max_fps == 60, "quien quiera lo pone a 60"); E.config.limite = 1; E.aplicar_config()
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; var g = current_scene
	ok(Engine.max_fps == 0, "mientras carga va sin tope")
	while not g.listo: await process_frame
	ok(Engine.max_fps == 30, "y al empezar lo vuelve a poner")
	g.hud._lineas = ["Uno"]; g.hud._linea = 0; g.hud._t_linea = 0.0; g.hud._dur_linea = 9.0; await process_frame; await process_frame; ok(root.disable_3d, "con el texto sobre negro la selva no se dibuja")
	g.hud._linea = -1; await process_frame; await process_frame; ok(not root.disable_3d, "y al terminar regresa")
	g.jugador.libre = false; var m = g.mundo; var pie: Vector3 = g.jugador.global_position; var mal := 0; var falta := 0; var menos := 0; var todo := 0
	for k in 16:
		var d := Vector3(cos(k * TAU / 16), 0, sin(k * TAU / 16)); m._centro = Vector3(9999, 0, 0); m.seguir(pie, pie, d)
		var van: Array = m._cerca.map(func(q): return q.mm.visible_instance_count if q.nodo.visible else 0)
		var suma := 0
		for q in m._cerca:
			for i in (q.mm.visible_instance_count if q.nodo.visible else 0):
				suma += 1; if (lugar(q, i) - pie).dot(d) < -m.ATRAS - 0.1: mal += 1
		m._rellenar(pie); var esta := 0
		for j in m._cerca.size():
			var q = m._cerca[j]; var de_frente := 0
			for i in (q.mm.visible_instance_count if q.nodo.visible else 0):
				esta += 1; if (lugar(q, i) - pie).dot(d) >= -m.ATRAS: de_frente += 1
			if de_frente != van[j]: falta += 1
		menos += esta - suma; todo += esta
	ok(mal == 0 and menos > 0, "a la espalda no se manda nada (%d de %d menos)" % [menos, todo])
	ok(falta == 0, "y no falta nada de lo que sí se puede ver")
	g.panel.abrir("INVENTARIO"); await process_frame; ok(root.disable_3d, "con la mochila abierta la selva no se dibuja"); g.panel.cerrar()
	quit()

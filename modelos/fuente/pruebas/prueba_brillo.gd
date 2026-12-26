extends SceneTree
# todas: --movil = 4
# El brillo de Ajustes llega a la imagen y no se sale de sus límites
func ok(b, t): print("BIEN " if b else "FALLA ", t)
func _initialize():
	var E = root.get_node("Estado"); E.probando = true; await process_frame; E.nueva()
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; var g = current_scene
	while not g.listo: await process_frame
	ok(is_equal_approx(g._amb.adjustment_brightness, 1.0) and g._amb.adjustment_enabled, "de fábrica el brillo no cambia nada")
	E.config.brillo = 140; E.cambio.emit(); ok(is_equal_approx(g._amb.adjustment_brightness, 1.4), "subir el brillo aclara el juego")
	E.config.brillo = 999; E.cambio.emit(); ok(is_equal_approx(g._amb.adjustment_brightness, 1.6), "un valor raro guardado no lo deja en blanco")
	var hay := false
	for a in g.panel._ajustes("PANTALLA") if g.panel.has_method("_ajustes") else g.panel.AJUSTES.PANTALLA: hay = hay or a[0] == "brillo"
	ok(hay, "el control está en Pantalla"); E.config.brillo = 100
	quit()

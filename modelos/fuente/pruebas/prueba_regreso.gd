extends "res://modelos/fuente/pruebas/prueba6.gd"
# todas: --movil --tactil --iphone = 11
# Al volver tras varios días sale el resumen; si pasó poco tiempo, no
func juego_nuevo():
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.size = Vector2i(1280, 592); await espera(0.6)
func guarda_hace(dias: float):
	E.partida.visto = int(Time.get_unix_time_from_system() - dias * 86400.0); var f := FileAccess.open("user://partida.json", FileAccess.WRITE); f.store_string(JSON.stringify(E.partida)); f.close()
func _initialize():
	await process_frame; await process_frame; E = root.get_node("Estado"); E.probando = true; root.size = Vector2i(1280, 592); E.nueva(); E.partida.paso = 10; E.partida.cuenta = 1; E.partida.usos = {"esquivar": 30, "curar": 12, "instinto": 1, "saltar": 9}; E.partida.encargos = {"radio": [0]}; E.partida.sigue = "radio"
	guarda_hace(6.2); ok(E.cargar() and int(E.fuera) == 6, "sabe que pasaron 6 días"); await juego_nuevo(); var R = g.regreso
	ok(R.visible and paused, "sale el resumen y el juego espera"); ok(R._tres == ["agacharse", "cambiar", "instinto"], "enseña lo que menos usó: %s" % [R._tres]); ok(not g.tactil.activo(), "sin botones detrás")
	for z in R.zonas: ok(z[0].size.y * R._esc / g.tactil._u > 44 and Rect2(Vector2.ZERO, R.size / R._esc).encloses(z[0]), "%s se puede tocar" % z[1])
	await toque(R.zonas[0][0].get_center() * R._esc); await espera(0.3); ok(not R.visible and not paused, "Seguir jugando lo quita al primer toque")
	g.jugador.libre = true; g.hud._dialogo = []; var n: int = E.partida.usos.get("agacharse", 0); await toque(g.tactil._donde("agacharse")); await espera(0.2); ok(E.partida.usos.get("agacharse", 0) == n + 1, "cuenta lo que usas")
	g.guardar(); ok(absf(E.partida.visto - Time.get_unix_time_from_system()) < 5.0, "al guardar anota la fecha")
	guarda_hace(1.0); E.cargar(); await juego_nuevo(); ok(not g.regreso.visible and not paused, "si fue ayer, no sale")
	var d: Dictionary = E.partida.duplicate(true); d.erase("visto"); d.erase("usos"); d.erase("mia"); var f := FileAccess.open("user://partida.json", FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close(); ok(E.cargar() and E.fuera == 0.0, "una partida de antes carga igual, sin resumen")
	E.nueva(); ok(E.fuera == 0.0, "partida nueva, sin resumen")
	quit()

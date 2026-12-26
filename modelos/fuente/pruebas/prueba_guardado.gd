extends SceneTree
# todas: --movil = 21
# La partida no se pierde aunque el archivo quede dañado: siempre hay una copia anterior
var E
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func escribe(r: String, t: String): var f := FileAccess.open(r, FileAccess.WRITE); f.store_string(t); f.close()
func lee(r: String) -> String: return FileAccess.get_file_as_string(r)
func limpia(): for r in [E.PARTIDA, E.NUEVA, E.ANTERIOR]: if FileAccess.file_exists(r): DirAccess.remove_absolute(r)
func guarda(paso: int): E.nueva(); E.partida.paso = paso; return E.guardar()
func _initialize():
	await process_frame; E = root.get_node("Estado"); limpia()
	ok(not E.hay_partida() and not E.cargar(), "sin archivos no hay partida")
	ok(guarda(3) and E.hay_partida() and E.cargar() and E.partida.paso == 3 and not E.recuperada, "guarda y abre la primera")
	guarda(5); E.nueva(); ok(E.cargar() and E.partida.paso == 5 and not FileAccess.file_exists(E.NUEVA), "abre la más reciente y no deja sobras")
	var buena := lee(E.PARTIDA)
	for d in [["a la mitad", buena.left(buena.length() / 2)], ["vacía", ""], ["con otra cosa", "[1, 2]"], ["con basura", "\u0001\u0002{{"]]:
		escribe(E.PARTIDA, d[1]); E.nueva(); ok(E.cargar() and E.partida.paso == 3 and E.recuperada, "partida %s: abre la anterior" % d[0])
	guarda(6); ok(JSON.parse_string(lee(E.ANTERIOR)).paso == 3 and E.cargar() and E.partida.paso == 6 and not E.recuperada, "una dañada no reemplaza al respaldo")
	# el teléfono cierra el juego en cada momento del guardado
	guarda(7); escribe(E.NUEVA, buena.left(40)); ok(E.cargar() and E.partida.paso == 7, "cerrado mientras escribía: sigue la de antes")
	guarda(8); DirAccess.rename_absolute(E.PARTIDA, E.NUEVA); ok(E.hay_partida() and E.cargar() and E.partida.paso == 8, "cerrado entre los dos cambios de nombre: no se pierde nada")
	ok(guarda(9) and E.cargar() and E.partida.paso == 9, "después de eso vuelve a guardar normal")
	limpia(); escribe(E.PARTIDA, buena); ok(E.cargar() and E.partida.paso == 5 and not E.recuperada, "abre las partidas guardadas con versiones de antes")
	limpia(); DirAccess.make_dir_absolute(E.NUEVA); escribe(E.PARTIDA, buena); ok(not guarda(4) and E.cargar() and E.partida.paso == 5, "si no se puede escribir, avisa y no toca la que había"); DirAccess.remove_absolute(E.NUEVA)
	# sacarla con un archivo y traerla en otro aparato
	limpia(); ok(E.sacar() == "", "sin partida no hay nada que sacar"); E.nueva(); E.partida.paso = 6; E.partida.pos = [1.5, 2.0, -3.0]; E.partida.inv.fibra = 7; E.guardar(); var archivo: String = E.sacar()
	limpia(); guarda(2); ok(E.traer(archivo) and lee(E.PARTIDA) == archivo and JSON.parse_string(lee(E.ANTERIOR)).paso == 2, "traerla deja la misma, letra por letra, y respalda la que había")
	ok(E.cargar() and E.partida.paso == 6 and E.partida.pos == [1.5, 2.0, -3.0] and E.partida.inv.fibra == 7, "y se sigue en el mismo punto")
	ok(E.traer("{\"paso\": 3}") and E.cargar() and E.partida.paso == 4, "acepta las de versiones de antes"); E.traer(archivo)
	var malos := ["", "hola", "[1]", "{\"nivel\": 2}", archivo.left(80), "{\"paso\": \"x\"}", "{\"paso\": 3, \"inv\": [1]}", "{\"paso\": 3, \"inv\": {\"fibra\": \"x\"}}", "{\"paso\": 3, \"pos\": [1]}", "{\"paso\": 3, \"notas\": 5}"]
	ok(malos.all(func(m): return not E.traer(m)), "rechaza %d archivos que no son una partida" % malos.size()); ok(lee(E.PARTIDA) == archivo, "y no toca la que había")
	# en el juego de verdad: continuar con la partida dañada
	limpia(); guarda(2); guarda(3); escribe(E.PARTIDA, "{\"paso\":"); E.cargar(); change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; var g = current_scene
	while not g.listo: await process_frame
	await process_frame; ok(E.partida.paso == 2 and "anterior" in str(g.hud._corto[0]), "el juego abre la anterior y lo dice"); g.guardar(); ok(g.hud.guardado > 0 and not E._leer(E.PARTIDA).is_empty(), "y al guardar queda sana"); limpia(); quit()

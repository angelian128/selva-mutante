extends SceneTree
# todas: --movil = 17
# sonido: que nada pida un archivo que no existe, pasos según el suelo, ambiente según la hora y música según lo que pasa
var E
var g
func ok(c, t): print(("BIEN  " if c else "FALLA ") + str(t))
func espera(s): for i in int(s * 30): await process_frame
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.disable_3d = true
	var S = g.sonido; var j = g.jugador; j.libre = true; j._sin_dano = 0
	# --- todos los nombres que aparecen en los guiones existen
	var faltan := []; var usados := {}
	var re := RegEx.create_from_string("son(?:3d)?\\(\"([a-z_0-9]+)\"(?: if [^,]*? else \"([a-z_0-9]+)\")?")
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			for m in re.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
				for i in [1, 2]:
					if m.get_string(i) != "" and m.get_string(i) != "paso_" and m.get_string(i) != "va_": usados[m.get_string(i)] = f
	for v in S.VOCES.values():
		for i in 4: if v[i] != "": usados[v[i]] = "VOCES"
	for v in S.LEJOS: usados[v[0]] = "LEJOS"
	for n in ["hojas", "arena", "lodo", "roca", "agua"]: usados["paso_" + n] = "suelo"
	for e in load("res://scripts/animal.gd").ESPECIALES.values():
		for x in e: usados["va_" + x[0]] = "ESPECIALES"
	for n in usados: if E._sonido(n) == null: faltan.append(n + " (" + usados[n] + ")")
	ok(usados.size() > 60 and faltan.is_empty(), "%d sonidos usados, faltan: %s" % [usados.size(), faltan])
	var sin_voz := []
	for t in load("res://scripts/animal.gd").TIPOS: if not S.VOCES.has(t): sin_voz.append(t)
	ok(sin_voz.is_empty(), "todos los animales tienen voz %s" % [sin_voz])
	# --- suelos
	var suelos := {}
	for i in 4000:
		var p: Vector3 = g.mundo.suelo(randf_range(-400, 400), randf_range(-400, 400)); suelos[S.suelo(p)] = suelos.get(S.suelo(p), 0) + 1
	ok(suelos.size() == 5 and suelos.hojas > 800, "suelos del valle: %s" % suelos)
	# --- pasos al caminar
	for a in g.animales.duplicate(): g.quitar_animal(a)
	var c: Vector3 = g.mundo.sitios.campamento; j.global_position = g.mundo.suelo(c.x + 4, c.z + 4); await espera(1)
	E._ultima.erase("paso_hojas"); E._ultima.erase("paso_lodo"); E._ultima.erase("paso_arena"); E._ultima.erase("paso_roca")
	Input.action_press("adelante"); await espera(2); Input.action_release("adelante")
	var piso := []
	for n in E._ultima: if n.begins_with("paso_"): piso.append(n)
	ok(not piso.is_empty(), "al caminar suena %s" % [piso])
	# --- ambiente
	var oye := func(): return E._ambiente.keys().filter(func(n): return E._ambiente[n].playing)
	g.lluvia = 0.0; g._llueve_meta = 0.0; g._t_clima = 999.0; g.hora = 0.5; await espera(4); var de_dia: Array = oye.call()
	ok("selva_dia" in de_dia and "cigarras" in de_dia and not "selva_noche" in de_dia and not "lluvia" in de_dia, "a mediodía: %s" % [de_dia])
	g.hora = 0.0; await espera(4); var de_noche: Array = oye.call()
	ok("selva_noche" in de_noche and not "selva_dia" in de_noche and not "cigarras" in de_noche, "de noche: %s" % [de_noche])
	g._llueve_meta = 1.0; g._t_clima = 999.0; g.lluvia = 1.0; await espera(4); ok("lluvia" in oye.call(), "con lluvia: %s" % [oye.call()])
	g.lluvia = 0.0; g._llueve_meta = 0.0; g.hora = 0.5
	var m: Vector3 = Vector3(g.mundo.mancha.x, 0.5, g.mundo.mancha.y); var antes: Vector3 = j.global_position
	j.global_position = m; S._medir(); ok(S._vol.contaminado[1] > 0.3, "en el agua morada zumba"); j.global_position = antes
	# --- música
	S._peligro = 0.0; S._explora = ""; S._descanso = 0.5; for i in 40: await process_frame; for a in g.animales.duplicate(): g.quitar_animal(a)
	ok(E._pista == "dia", "explorando de día: '%s'" % E._pista)
	S._t_musica = 0.1; await espera(1); for a in g.animales.duplicate(): g.quitar_animal(a)
	ok(E._pista == "" and S._descanso > 30.0, "después descansa %d s y queda la selva" % S._descanso)
	var p2: Vector3 = j.global_position + Vector3(20, 0, 0); var fiera = g.crear_animal("jaguar_mutante", g.mundo.suelo(p2.x, p2.z))
	fiera.estado = "alerta"; S._animales(); g._peleando = 0.0; S.musica(0.1, false); ok(E._pista == "peligro", "una fiera cerca: '%s'" % E._pista)
	fiera.despertar(); await espera(1); ok(E._pista == "pelea", "te persigue: '%s'" % E._pista)
	ok(E._musica.playing and E._musica.volume_linear > 0.5, "la música nueva ya se oye (%.2f)" % E._musica.volume_linear)
	await espera(2); ok(not E._musica_b.playing, "la anterior se detuvo")
	g.quitar_animal(fiera); g.jefe = g.crear_animal("alfa", g.mundo.suelo(p2.x, p2.z)); S.musica(0.1, false); ok(E._pista == "jefe", "el Primero: '%s'" % E._pista)
	g.quitar_animal(g.jefe); g.jefe = null
	for i in 60: E.son("toque")
	ok(E._voces <= E.MAX_VOCES, "nunca más de %d efectos a la vez (%d)" % [E.MAX_VOCES, E._voces])
	var fin := Time.get_ticks_msec() + 2500  # el sonido corre en tiempo real; la prueba va más rápido
	while Time.get_ticks_msec() < fin: await process_frame
	var quedan: int = E.get_children().filter(func(n): return n is AudioStreamPlayer and n.stream == E._sonido("toque")).size()
	ok(quedan == 0, "los efectos terminados se borran (quedan %d)" % quedan)
	quit()

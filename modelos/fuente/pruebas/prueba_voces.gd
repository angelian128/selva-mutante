extends SceneTree
# todas: --movil = 16
# voces: cada línea grabada existe en el juego, se oye con su letrero, se corta cuando debe y se puede apagar o cambiar de tono
var E
var g
func ok(c, t): print(("BIEN  " if c else "FALLA ") + str(t))
func espera(s): for i in int(s * 30): await process_frame
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.disable_3d = true
	var S = g.sonido; var h = g.hud; g.jugador.libre = true; h._linea = -1; h.callar(); g.manadas.set_process(false); g.historia.set_process(false)
	for a in g.animales.duplicate(): g.quitar_animal(a)
	# --- archivos y textos
	var crudo := ""
	for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd"): crudo += FileAccess.get_file_as_string("res://scripts/" + f)
	var todo := crudo.replace("\\\"", "\"")
	var faltan := []; var cortas := []; var usados := {}; var n := 0; var total := 0.0
	for l in FileAccess.get_file_as_string("res://modelos/fuente/sonido/voces.txt").split("\n"):
		if l.length() < 3 or l[1] != "|": continue
		var t: String = l.substr(2); var a: String = S.archivo_voz(t.replace("\\n", "\n")); n += 1; usados[a.get_file()] = true
		if not ResourceLoader.exists(a): faltan.append(t); continue
		var s: float = load(a).get_length(); total += s
		if s < 0.4 or s > 14.0: cortas.append(t)
		if not t in todo and not t.begins_with("Ya rompí") and not t.begins_with("Entonces quedan dos"): print("AVISO ya no está en el juego: ", t)
	ok(n > 100 and faltan.is_empty(), "%d líneas grabadas, %d s en total; faltan: %s" % [n, total, faltan]); ok(cortas.is_empty(), "todas duran algo razonable %s" % [cortas])
	var sobran := []
	for f in ResourceLoader.list_directory("res://voces"): if f.ends_with(".ogg") and not usados.has(f): sobran.append(f)
	ok(sobran.is_empty(), "no sobran archivos %s" % [sobran])
	# lo que se dice sin grabar no es una falla: se queda en texto
	var re := RegEx.create_from_string("(?:decir\\(|\\[\"(?:Inés|Tú|Radio|)\", )\"((?:[^\"\\\\]|\\\\.)+)\"")
	for m in re.search_all(crudo):
		var t: String = m.get_string(1).replace("\\\"", "\"")
		if " " in t and t.right(1) in [".", "?", "!", "\""] and not "%" in t and not ResourceLoader.exists(S.archivo_voz(t.replace("\\n", "\n"))): print("AVISO sin voz: ", t)
	# --- con su letrero
	var larga := "Pero si es para él, el agua se limpia. Para Nela y para todos. Solo que tarda."
	h.platica([["Inés", larga]]); await espera(0.4)
	ok(S._voz.playing and h._frase[0] == larga, "Inés se oye con su letrero"); ok(S._voz.pitch_scale == 1.0, "con su propio tono")
	ok(h._frase[1] + 0.4 > S._dicho.get_length(), "el letrero espera a que termine (%.1f de %.1f s)" % [h._frase[1], S._dicho.get_length()])
	await espera(0.6); ok(S._baja > 0.9, "la música y la selva bajan")
	h.callar(); await process_frame; ok(not S._voz.playing, "al callar se corta")
	await espera(0.6); ok(S._baja == 0.0, "y todo vuelve a su volumen")
	h.decir("Ahí estás.", 3); ok(S._voz.playing and is_equal_approx(S._voz.pitch_scale, S.GRAVE), "el cazador suena grave"); h.callar()
	E.config.cazador = 1; h.decir("Ahí estás.", 3); ok(S._voz.pitch_scale == 1.0, "o joven, con el ajuste"); h.callar(); E.config.cazador = 0
	h.decir("Una línea que nadie grabó.", 2); ok(not S._voz.playing and h._frase[0] != "", "sin grabar, queda el texto"); h.callar()
	h.decir("Ahí estás.", 3); g.historia._pantano._nota(0); ok(not S._voz.playing and h._frase[0] != "", "un cristal del pantano corta la voz y deja el letrero"); h.callar()
	# --- una escena: se pasa de línea y se corta la voz anterior
	h.escena(["Bajé el arco.", "No supe qué contestarle."], func(): pass); var p1 = S._dicho.packet_sequence; h._t_linea = 1.0; h.tocar(); await espera(0.2)
	ok(h._linea == 1 and S._voz.playing and S._dicho.packet_sequence != p1, "al adelantar una escena sigue la otra línea"); h._t_linea = 1.0; h.tocar(); await espera(0.2)
	ok(h._linea == -1 and not S._voz.playing, "y al terminar se calla")
	E.config.voces = 0; h.decir("Ahí estás.", 3); ok(not S._voz.playing and h._frase[0] == "Ahí estás.", "apagadas, solo queda el texto"); E.config.voces = 90
	quit()

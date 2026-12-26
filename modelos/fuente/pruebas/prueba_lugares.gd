extends SceneTree
# todas: --movil = 18
# cada rincón suena a lo suyo: ambiente, pisadas y sonidos sueltos en la cueva, la estación, las ruinas y el pantano
var E
var g
func ok(c, t): print(("BIEN  " if c else "FALLA ") + str(t))
func espera(s): for i in int(s * 30): await process_frame
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.disable_3d = true
	var S = g.sonido; var j = g.jugador; var h = g.historia; j.libre = true
	g.lluvia = 0.0; g._llueve_meta = 0.0; g._t_clima = 9999.0; g.hora = 0.42
	for n in ["cascada", "viento_piedra", "gota", "cruje", "burbuja", "piedra_pesada", "paso_madera"]:
		if E._sonido(n) == null: ok(false, "falta " + n)
	var cas: Array = h._cueva.get_children().filter(func(n): return n is AudioStreamPlayer3D)
	ok(cas.size() == 1 and "cascada" in cas[0].stream.resource_path and cas[0].stream.loop and cas[0].playing, "la cascada suena a cascada y se repite")
	var c: Vector3 = g.mundo.sitios.campamento
	j.global_position = g.mundo.suelo(c.x + 4, c.z + 4); await espera(1); S._medir()
	var afuera: float = S._vol.selva_dia[1]
	ok(S.lugar(j.global_position) == "" and S._vol.viento_piedra[1] == 0.0, "en el campamento no hay nada de esto")
	var est: Vector3 = g.mundo.sitios.estacion
	var lados := {"cueva": h._cueva.global_position + Vector3(0, 0.4, 0), "estacion": est + Vector3(0, 0.4, 2), "ruinas": h._ruinas.global_position + Vector3(5, 2.3, 0), "pantano": h._pantano.global_position + Vector3(9, 1.0, 0)}
	var suelta := {"cueva": "gota", "estacion": "cruje", "pantano": "burbuja"}; var piso := {"cueva": "roca", "estacion": "madera", "ruinas": "roca", "pantano": "madera"}
	for l in lados:
		for a in g.animales.duplicate(): g.quitar_animal(a)
		j.global_position = lados[l]; j.velocity = Vector3.ZERO; await espera(1); S._medir()
		ok(S.lugar(j.global_position) == l and j.global_position.distance_to(lados[l]) < 1.5, "parado en %s: %s" % [l, S.lugar(j.global_position)])
		ok(S.pisada(j.global_position) == piso[l], "ahí se pisa %s" % S.pisada(j.global_position))
		if suelta.has(l):
			E._ultima.erase(suelta[l]); S._t_lugar = 0.0; await espera(0.3); ok(E._ultima.has(suelta[l]), "se oye %s" % suelta[l])
		if l in ["cueva", "estacion"]: ok(S._vol.selva_dia[1] < afuera * 0.7, "la selva baja bajo techo: %.2f de %.2f" % [S._vol.selva_dia[1], afuera])
		if l == "ruinas":
			ok(S._vol.viento_piedra[1] > 0.25, "silba el viento entre las piedras")
			ok(S.pisada(h._ruinas.global_position + Vector3(0, h._ruinas.FONDO, 0)) == "agua", "en el estanque lleno se pisa agua")
			E._ultima.erase("piedra_pesada"); h._ruinas._girar(0); ok(E._ultima.has("piedra_pesada"), "la cabeza raspa al girar"); await espera(1.5)
	S._k_nota = 0; h._pantano.hecho = false; S._t_nota = 0.0; await espera(1); ok(S._k_nota == 0, "el pantano calla mientras el reto está pendiente")
	h._pantano.hecho = true; S._t_nota = 0.0; await espera(12); ok(S._k_nota == 7, "resuelto, tararea la canción una vez y descansa (%d notas)" % S._k_nota)
	quit()

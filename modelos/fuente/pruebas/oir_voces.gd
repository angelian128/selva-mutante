extends SceneTree
# graba voces dentro del juego, con su selva y su música: bash oir.sh oir_voces
var E
var g
func espera(s): for i in int(s * 30): await process_frame
func marca(t): print("MARCA %.2f %s" % [Engine.get_process_frames() / 30.0, t])
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); RenderingServer.render_loop_enabled = false
	seed(7)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.disable_3d = true
	var S = g.sonido; var h = g.hud; g.jugador.libre = true; g._t_clima = 9999.0; g.lluvia = 0.0; g._llueve_meta = 0.0; g.hora = 0.42; S._descanso = 0.0
	g.historia.set_process(false); h._linea = -1; h.callar()
	for a in g.animales.duplicate(): g.quitar_animal(a)
	var c: Vector3 = g.mundo.sitios.campamento; g.jugador.global_position = g.mundo.suelo(c.x + 4, c.z + 4); S._medir()
	for n in S._vol: S._vol[n][0] = S._vol[n][1]
	await espera(1.5); marca("piensa"); h.decir("Se detiene cada tanto. Como si me esperara.", 5); await espera(5.5); h.decir("Pudo matarme. ¿Por qué no lo hizo?", 5); await espera(5.5)
	g.jugador.global_position = g.mundo.sitios.estacion + Vector3(-2, 0.4, 0); S._medir()
	marca("radio"); g.historia._hablar() if g.historia.paso() == 9 else h.platica([["Radio", "...aquí Inés Montiel, en la frecuencia de siempre. Once años llamando. Si alguien me escucha..."], ["Tú", "Te escucho."], ["Inés", "¿Quién habla? ¿Dónde está mi mamá?"], ["Tú", "Aquí no hay nadie desde hace mucho. Dejó su cuaderno."], ["Inés", "...El cachorro que menciona dormía a los pies de mi cama. Yo le puse Primero."]])
	while not h.callado(): await process_frame
	marca("fin"); await espera(1.0); quit()

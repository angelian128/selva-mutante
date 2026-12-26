extends SceneTree
# recorre la cascada, la cueva, las ruinas, la estación y el pantano para grabar cómo suena cada uno: bash oir.sh oir_lugares
var E
var g
func espera(s): for i in int(s * 30): await process_frame
func ir(t, p: Vector3, mira: Vector3):
	for a in g.animales.duplicate(): g.quitar_animal(a)
	g.jugador.global_position = p; g.jugador.velocity = Vector3.ZERO; g.jugador.look_at(Vector3(mira.x, p.y, mira.z))
	g.sonido._medir()
	for n in g.sonido._vol: g.sonido._vol[n][0] = g.sonido._vol[n][1]
	print("MARCA %.2f %s" % [Engine.get_process_frames() / 30.0, t])
func anda(s): Input.action_press("adelante"); await espera(s); Input.action_release("adelante")
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); RenderingServer.render_loop_enabled = false
	seed(7)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.disable_3d = true
	var S = g.sonido; var h = g.historia; g.jugador.libre = true; g._t_clima = 9999.0; g.lluvia = 0.0; g._llueve_meta = 0.0; g.hora = 0.42; S._descanso = 9999.0
	var c = h._cueva
	ir("cascada", c.to_global(Vector3(1.5, 1.2, -13)), c.to_global(Vector3(0, 0, -8))); await espera(6)
	ir("cueva", c.to_global(Vector3(-2, 0.6, 1)), c.to_global(Vector3(3, 0, 1))); await espera(5); await anda(1.2); await espera(3)
	var r: Vector3 = h._ruinas.global_position
	ir("ruinas", r + Vector3(5, 2.3, 1), r + Vector3(5, 0, -5)); await espera(4); h._ruinas._girar(0); await espera(4)
	var e: Vector3 = g.mundo.sitios.estacion
	ir("estacion", e + Vector3(-2, 0.4, 2), e + Vector3(5, 0, 2)); S._t_lugar = 1.0; await espera(3); await anda(1.5); S._t_lugar = 0.5; await espera(5)
	var p: Vector3 = h._pantano.global_position
	ir("pantano", p + Vector3(12, 1, 0), p); S._t_nota = 6.0; h._pantano.hecho = true; await espera(2); await anda(2.0); await espera(14)
	ir("fin", p, p + Vector3.ONE); quit()

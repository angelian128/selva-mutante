extends SceneTree
# recorre día, peligro, pelea, noche y lluvia para grabar lo que de verdad sale del juego (lo corre oir.sh)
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
	var S = g.sonido; var j = g.jugador; j.libre = true
	var c: Vector3 = g.mundo.sitios.campamento
	g._t_clima = 999.0
	for a in g.animales.duplicate(): g.quitar_animal(a)
	j.global_position = g.mundo.suelo(c.x + 4, c.z + 4); g.hora = 0.42; S._descanso = 9.0
	S._medir(); for n in S._vol: S._vol[n][0] = S._vol[n][1]
	marca("dia quieto"); await espera(6)
	marca("dia caminando"); Input.action_press("adelante"); await espera(9); Input.action_release("adelante")
	marca("dia musica"); await espera(8)
	for a in g.animales.duplicate(): g.quitar_animal(a)
	var p2: Vector3 = j.global_position + Vector3(26, 0, 0); var f = g.crear_animal("jaguar_mutante", g.mundo.suelo(p2.x, p2.z)); f.fijo = true; f.estado = "alerta"
	marca("peligro"); S.voz(f, "nota"); await espera(9)
	marca("pelea"); f.fijo = false; f.despertar(); j.vida = 100.0
	for i in 5:
		for k in 45:
			await process_frame; j.vida = 100.0
		Input.action_press("atacar"); await process_frame; await process_frame; Input.action_release("atacar")
	marca("noche"); for a in g.animales.duplicate(): g.quitar_animal(a)
	g.hora = 0.95; g._peleando = 0.0; S._peligro = 0.0; S._descanso = 6.0; await espera(16)
	marca("lluvia"); g.lluvia = 1.0; g._llueve_meta = 1.0; S._t_trueno = 3.0; await espera(9)
	marca("fin"); quit()

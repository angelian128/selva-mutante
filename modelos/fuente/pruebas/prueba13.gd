extends SceneTree
# todas: --movil = 11
# Avisos antes de que un animal te descubra: recela, se le pasa si te agachas, y su cuerpo lo dice
var E
var g
func espera(x: float): await create_timer(x, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.1, 0); g.jugador.velocity = Vector3.ZERO
func trae(que: String, lado := 1.0):
	for a in g.animales.duplicate(): g.quitar_animal(a)
	var s: Vector3 = g.mundo.sitios.arena; var a = g.crear_animal(que, g.mundo.suelo(s.x, s.z)); a._rumbo = -PI / 2 * lado; a._meta = a.global_position; a._espera = 99.0; return a
func cabeza(a) -> float:
	# altura de la cabeza sobre las patas, ya con la postura puesta
	var sk: Skeleton3D = a._m.raiz.find_children("*", "Skeleton3D", true, false)[0]; return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin).y - a.global_position.y
func acerca(a, desde: float, vel: float) -> Array:
	# camina hacia él; devuelve [distancia de la señal, distancia al reaccionar, segundos de aviso]
	var s: Vector3 = a.global_position; var x := desde; var t := 0.0; var t1 := -1.0; var d1 := 0.0
	while x > 1.0:
		x -= vel / 60.0; ir(s + Vector3(x, 0, 0)); g.jugador.velocity = Vector3(-vel, 0, 0); await physics_frame; t += 1.0 / 60
		if t1 < 0 and a.estado == "alerta": t1 = t; d1 = x
		if a.estado in ["huye", "persigue", "ataca"]: return [d1, x, t - t1 if t1 >= 0 else 0.0]
	return [d1, 0.0, 99.0]
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 15; seed(4)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = false; g.manadas.set_process(false); g.hora = 0.4; g._t_clima = 9999; var j = g.jugador; j._sin_dano = 1e9
	for a in g.animales: if a.ser: a.ser.nodo = null
	for q in [["venado", 60.0, 3.2], ["jaguar", 45.0, 3.2], ["ciervo_mutante", 60.0, 3.2]]:
		var a = trae(q[0]); var r = await acerca(a, q[1], q[2])
		ok(r[2] > 2.0 and r[0] > r[1] + 5.0, "%s avisa antes: a %.0f m recela, a %.0f m reacciona, %.1f s" % [q[0], r[0], r[1], r[2]])
	var a = trae("venado", -1.0); var r = await acerca(a, 40.0, 3.2); ok(r[2] > 1.2, "por la espalda también avisa: %.1f s" % r[2])
	# recela y se le pasa
	a = trae("venado"); var s: Vector3 = a.global_position; ir(s + Vector3(60, 0, 0)); await espera(1.0); var h0 := cabeza(a)
	ir(s + Vector3(24, 0, 0)); await espera(2.0)
	ok(a.estado == "alerta" and a.alerta < 0.5, "a 24 m recela sin descubrirte (%.2f)" % a.alerta); ok(a._mira.cuello > 0.25, "levanta el cuello")
	await espera(0.5); print("cabeza %.2f -> %.2f" % [h0, cabeza(a)])
	j.agachado = true; await espera(3.0)
	ok(a.estado == "calma" and a.vivo(), "si te agachas se le pasa (%s)" % a.estado); await espera(1.0); ok(a._mira.cuello < 0.05, "y baja el cuello")
	# a punto de correr para la cola
	a = trae("venado"); a._pensar(0.0, 60.0, j.global_position); a.estado = "alerta"; a.alerta = 0.9; a._tenso = 0.0; for k in 60: a._posar(1.0 / 60)
	ok(a._iner.cola_alta > 0.9, "a punto de correr para la cola"); a.estado = "huye"; for k in 90: a._posar(1.0 / 60)
	ok(a._iner.cola_alta < 0.05, "al correr vuelve a su postura")
	a = trae("jaguar"); a.estado = "alerta"; a.alerta = 0.5; for k in 60: a._posar(1.0 / 60)
	ok(a._mira.cuello < -0.15, "la fiera baja la cabeza"); quit()

extends SceneTree
# todas: --movil = 6
# La cámara nunca queda del otro lado de un muro: pega al cazador a los muros de la estación, por fuera y por dentro, y lo hace mirar a todos lados
var g
var j
func ok(b: bool, t: String): print("BIEN " if b else "FALLA ", t)
func q(n: int): for i in n: await physics_frame
func tapada() -> bool:
	# del cazador al hombro y del hombro a la cámara: por una ventana sí puede pasar, por un muro no
	var e: PhysicsDirectSpaceState3D = j.get_world_3d().direct_space_state
	var hombro: Vector3 = j._brazo.global_position
	return [[j._pivote.global_position + Vector3(0, 0.08, 0), hombro], [hombro, j.cam.global_position]].any(func(t): return not e.intersect_ray(PhysicsRayQueryParameters3D.create(t[0], t[1], 1, [j.get_rid()])).is_empty())
func gira(apunta: bool) -> Array:
	# una vuelta completa pegado al muro: [cuadros malos, cuadros]
	var malos := 0; var n := 0; var g0: float = j.giro
	if apunta: Input.action_press("apuntar"); await q(12)
	for k in 48:
		j.giro = g0 + k * TAU / 48; await q(1); n += 1; malos += int(tapada())
	Input.action_release("apuntar"); j.giro = g0; await q(4)
	return [malos, n]
func _initialize():
	var E = root.get_node("Estado"); E.probando = true; E.nueva(); change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	j = g.jugador; j.libre = true; j._sin_dano = 9999; g._t_clima = 9999; g.hud._dialogo = []; E.partida.inv.flechas = 12; j.poner_arma(1)
	for a in get_nodes_in_group("animales"): a.set_process(false); a.set_physics_process(false)
	var c: Vector3 = g.mundo.sitios.estacion
	for dentro in [false, true]:
		for apunta in [false, true]:
			var malos := 0; var n := 0; var pegados := 0
			for p in [[-4, 4.2, 0], [4, 4.2, 0], [-3, -4.2, PI], [1, -4.2, PI], [-6.7, 0, -PI / 2], [-6.7, -2.5, -PI / 2], [6.7, 0, PI / 2], [6.7, 2, PI / 2]]:
				var fuera := Vector3(sin(p[2]), 0, cos(p[2])) * (-1.0 if dentro else 1.0)
				j.global_position = c + Vector3(p[0], 0.3, p[1]) + fuera * 1.6; j.velocity = Vector3.ZERO; j.giro = atan2(fuera.x, fuera.z); j.alza = -0.12; await q(6)
				Input.action_press("adelante"); await q(30); Input.action_release("adelante"); await q(6)
				pegados += int(j.test_move(j.global_transform, -fuera * 0.15))
				var r = await gira(apunta); malos += r[0]; n += r[1]
			ok(malos == 0 and pegados >= 6, "%s, %s: %d de %d cuadros con el muro en medio (%d de 8 pegados)" % ["por dentro" if dentro else "por fuera", "apuntando" if apunta else "caminando", malos, n, pegados])
	# de espaldas al muro no queda sitio: el cazador no debe tapar la pantalla
	j.global_position = c + Vector3(1, 0.3, -5.2); j.giro = PI; await q(6); Input.action_press("adelante"); await q(30); Input.action_release("adelante"); j.giro = 0.0; await q(20)
	ok(not j.cuerpo.visible, "de espaldas al muro no tapa la pantalla (cámara a %.2f m)" % j.cam.global_position.distance_to(j._pivote.global_position))
	# lejos de los muros la cámara sigue sobre el hombro
	j.global_position = g.mundo.suelo(g.mundo.sitios.campamento.x, g.mundo.sitios.campamento.z) + Vector3(0, 0.2, 0); await q(90)
	ok(j.cuerpo.visible and absf(j._brazo.position.x - 0.42) < 0.03, "en lo abierto la cámara vuelve al hombro (%.2f)" % j._brazo.position.x)
	quit()

extends SceneTree
# todas: = 27
# todas: --movil = 27
# el cazador reacciona al pelear: se dobla con los golpes sin dar la espalda, esquiva, se cura, cae vencido y camina de lado al apuntar
var E
var g
var j
var sk: Skeleton3D
func ok(c, t): print(("BIEN  " if c else "FALLA ") + str(t))
func cuadros(n): for i in n: await process_frame
func hueso(n) -> Vector3: return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
func toca(a, n := 2): Input.action_press(a); await cuadros(n); Input.action_release(a)
func resbala(n: int) -> float:
	# el pie que está más abajo no debe moverse sobre el suelo: velocidad del más quieto de los dos (mediana)
	var v := []; var a := [hueso("toes_l"), hueso("toes_r")]
	for i in n:
		await sk.skeleton_updated
		var b := [hueso("toes_l"), hueso("toes_r")]; var x := []
		for k in 2: var u: Vector3 = (b[k] - a[k]) * 30.0; u.y = 0; x.append(u.length())
		v.append(x.min()); a = b; await process_frame
	v.sort(); return v[v.size() / 2]
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	root.disable_3d = true; j = g.jugador; j.libre = true; g.hud._linea = -1; sk = j._m.raiz.find_children("*", "Skeleton3D", true, false)[0]
	for a in g.animales.duplicate(): g.quitar_animal(a)
	# un tramo despejado y casi plano
	var p = null; seed(5)
	for i in 6000:
		var x := randf_range(-350, 350); var z := randf_range(-350, 350); var h: float = g.mundo.altura(x, z); var plano := h > 1.0
		for k in 7: plano = plano and absf(g.mundo.altura(x, z - k * 6.0) - h) < 0.9 and g.mundo.empujar(Vector3(x, h, z - k * 6.0), 0.8).distance_to(Vector3(x, h, z - k * 6.0)) < 0.01
		if plano: p = Vector3(x, h, z); break
	var ir := func(): j.global_position = p + Vector3(0, 0.05, 0); j.giro = 0.0; j.velocity = Vector3.ZERO; j.energia = 100.0
	var gira := func() -> float: return absf(angle_difference(0.0, j.cuerpo.rotation.y))
	var vuelve := func(): ir.call(); j.cuerpo.rotation.y = 0.0; j.vida = 100.0; j._sin_dano = 0.0; j._golpeado = -9.0; j._accion = 0.0; j.apuntando = false
	E.partida.oso_usado = true; E.partida.inv.flechas = 20; j.poner_arma(1); vuelve.call(); await cuadros(20)
	# golpes parado: de frente se dobla hacia quien pega, por la espalda se arquea y de lado se va para el otro lado
	for q in [["de frente", Vector3(0, 0, -2), Vector3(0, 0, -1)], ["por la espalda", Vector3(0, 0, 2), Vector3(0, 0, 1)], ["por la derecha", Vector3(2, 0, 0), Vector3(-1, 0, 0)], ["por la izquierda", Vector3(-2, 0, 0), Vector3(1, 0, 0)]]:
		vuelve.call(); await cuadros(25); var v0: float = j.vida; var c0 := hueso("head") - hueso("hips"); var dobla := -9.0; var peor := 0.0
		j.danar(20, j.global_position + q[1])
		for i in 20: await sk.skeleton_updated; dobla = maxf(dobla, (hueso("head") - hueso("hips") - c0).dot(q[2])); peor = maxf(peor, gira.call()); await process_frame
		ok(dobla > 0.12 and peor < 0.12, "golpe %s: se dobla %.2f m y no se voltea (%.2f rad)" % [q[0], dobla, peor])
		if q[0] == "de frente": ok(is_equal_approx(v0 - j.vida, 20.0), "el daño es el mismo (%.1f)" % (v0 - j.vida))
	await cuadros(40); ok(j._clip == "idle" and j._sacude.quieto() and j._piernas._p_pasos == 0.0, "luego se asienta: " + j._clip)
	# esquivar
	vuelve.call(); await cuadros(15); var o: Vector3 = j.global_position; await toca("esquivar"); var cl: String = j._clip; await cuadros(9); var lejos: float = j.global_position.z - o.z; await cuadros(20)
	ok(cl == "dodge_b" and gira.call() < 0.1 and lejos > 2.6 and lejos < 3.7, "esquivar parado: %s, brinca %.1f m hacia atrás mirando al frente" % [cl, lejos])
	vuelve.call(); await cuadros(15); o = j.global_position; Input.action_press("derecha"); await toca("esquivar"); cl = j._clip; var bajo := 9.0
	for i in 10: await sk.skeleton_updated; bajo = minf(bajo, hueso("head").y - j.global_position.y); await process_frame
	ok(cl == "dodge" and bajo < 0.75 and j.global_position.x - o.x > 2.6, "esquivar a un lado: %s, rueda (cabeza a %.2f m) y avanza %.1f m" % [cl, bajo, j.global_position.x - o.x])
	await cuadros(12); ok(j._clip == "jog", "sale rodando a trotar: " + j._clip); Input.action_release("derecha"); await cuadros(30)
	# curarse
	vuelve.call(); j.poner_arma(0); E.partida.inv.vendas = 2; j.vida = 30.0; await cuadros(15); g.curar(); await cuadros(12)
	ok(j._clip == "heal" and j._venda.visible and not j._m.mallas.machete.visible and j.vida >= 75.0, "se venda (vida %.0f)" % j.vida); await cuadros(35); ok(j._clip == "idle" and not j._venda.visible and j._m.mallas.machete.visible, "y vuelve a sacar el machete")
	vuelve.call(); j.vida = 30.0; Input.action_press("adelante"); await cuadros(25); g.curar(); await cuadros(6); var r: float = await resbala(20); ok(j._clip == "heal" and j.plano_dir() > 3.3 and r < 0.9, "se venda trotando, sin frenar: %.1f m/s, resbala %.2f" % [j.plano_dir(), r])
	await toca("atacar", 1); ok(j._clip.begins_with("attack") and j._pega > 0, "atacar corta el gesto"); await process_frame; ok(j._m.mallas.machete.visible and not j._venda.visible, "con el machete en la mano"); Input.action_release("adelante"); await cuadros(40)
	E.partida.inv.vendas = 0; E.partida.inv.carne = 2; j.vida = 30.0; g.curar(); await cuadros(16); await sk.skeleton_updated; ok(j._clip == "eat" and hueso("hand_r").distance_to(hueso("head")) < 0.32, "come: la mano a %.2f m de la cabeza" % hueso("hand_r").distance_to(hueso("head"))); await cuadros(30)
	# apuntar y moverse a los ocho lados
	j.poner_arma(1); Input.action_press("apuntar")
	for q in [["adelante"], ["adelante", "derecha"], ["derecha"], ["derecha", "atras"], ["atras"], ["atras", "izquierda"], ["izquierda"], ["izquierda", "adelante"]]:
		vuelve.call(); await cuadros(10)
		for a in q: Input.action_press(a)
		await cuadros(20); r = await resbala(40); var y0: float = minf(hueso("toes_l").y, hueso("toes_r").y) - g.mundo.altura(j.global_position.x, j.global_position.z)
		ok(r < 0.35 and gira.call() < 0.1 and j.plano_dir() > 1.0 and y0 > -0.12, "apunta y va %s a %.1f m/s: el pie apoyado resbala %.2f m/s" % ["+".join(q), j.plano_dir(), r])
		for a in q: Input.action_release(a)
	Input.action_release("apuntar"); await cuadros(40); ok(j._piernas._p_pasos == 0.0, "y los pasos se apagan solos")
	# caer vencido
	vuelve.call(); await cuadros(10); j.danar(9999, j.global_position + Vector3(0, 0, -2)); await cuadros(20); await sk.skeleton_updated; var media: float = hueso("head").y - j.global_position.y; await cuadros(35); await sk.skeleton_updated
	ok(j.muerto and media > 0.6 and media < 1.45, "vencido, primero cae de rodillas (cabeza a %.2f m)" % media); ok(hueso("head").y - g.mundo.altura(hueso("head").x, hueso("head").z) < 0.5 and hueso("hips").y - j.global_position.y < 0.5, "y luego queda tendido")
	j.revivir(p); await cuadros(20); await sk.skeleton_updated; ok(j._clip == "idle" and hueso("head").y - j.global_position.y > 1.5, "revive de pie")
	var t := Time.get_ticks_usec(); j._piernas.pasos = true; j._piernas.plano = 1.5; j._piernas.rumbo = Vector3(1.5, 0, 0)
	for i in 2000: j._piernas._process_modification_with_delta(0.01)
	print("pasos de lado: %.4f ms por cuadro" % ((Time.get_ticks_usec() - t) / 2000000.0)); t = Time.get_ticks_usec()
	for i in 2000: j._sacude._process_modification_with_delta(0.01)
	print("sacudida en reposo: %.4f ms por cuadro" % ((Time.get_ticks_usec() - t) / 2000000.0))
	quit()

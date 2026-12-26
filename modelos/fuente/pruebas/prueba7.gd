extends SceneTree
# todas: = 16
# todas: --movil = 16
# el cuerpo del cazador dentro del juego: cada marcha a su velocidad, pies que no resbalan, los tres golpes y las piernas que siguen andando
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
	j.poner_arma(0); ir.call(); await cuadros(20); ok(j._clip == "idle", "quieto: " + j._clip)
	Input.action_press("adelante", 0.4); await cuadros(30); var r: float = await resbala(40); ok(j._clip == "walk" and r < 0.5, "palanca a medias: %s a %.1f m/s, el pie apoyado resbala %.2f m/s" % [j._clip, j.plano_dir(), r])
	Input.action_release("adelante"); ir.call(); Input.action_press("adelante"); await cuadros(30); r = await resbala(40); ok(j._clip == "jog" and r < 0.9, "palanca completa: %s a %.1f m/s, resbala %.2f m/s" % [j._clip, j.plano_dir(), r])
	ir.call(); Input.action_press("correr"); await cuadros(30); r = await resbala(40); ok(j._clip == "run" and r < 1.6, "corriendo: %s a %.1f m/s, resbala %.2f m/s" % [j._clip, j.plano_dir(), r])
	Input.action_press("derecha"); var ladeo := 0.0
	for i in 12: await process_frame; ladeo = maxf(ladeo, j._m.raiz.rotation.z)
	ok(ladeo > 0.02, "al dar vuelta a la derecha se ladea hacia adentro (%.2f)" % ladeo)
	for a in ["adelante", "derecha", "correr"]: Input.action_release(a)
	await cuadros(30); ok(absf(j._m.raiz.rotation.z) < 0.01 and absf(j._m.raiz.rotation.x) < 0.01, "parado queda derecho"); ok(j._clip == "idle", "se detiene: " + j._clip)
	await toca("agacharse"); await cuadros(12); ok(j._clip == "crouch" and hueso("toes_l").y > g.mundo.altura(hueso("toes_l").x, hueso("toes_l").z) - 0.06, "agachado, los pies sobre el suelo")
	ir.call(); Input.action_press("adelante"); await cuadros(25); r = await resbala(40); ok(j._clip == "crouch_walk" and r < 0.5, "anda agachado sin resbalar (%.2f m/s)" % r); Input.action_release("adelante"); await toca("agacharse"); await cuadros(20)
	# tres golpes seguidos: distintos, y el machete al frente justo cuando el juego cuenta el golpe
	ir.call(); await cuadros(10); var cl := []
	for i in 3:
		await toca("atacar", 1); cl.append(j._clip); var frente := -9.0
		while j._pega > 0: await process_frame
		await sk.skeleton_updated; var m: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand_r")); frente = -(Basis(Vector3.UP, j.cuerpo.rotation.y).inverse() * (m.origin - j.global_position)).z
		ok(frente > 0.35, "golpe %d (%s): la mano va %.2f m al frente al pegar" % [i + 1, cl[i], frente])
		while j._enfria > 0: await process_frame
	ok(cl == ["attack", "attack2", "attack3"], "combo " + str(cl)); await cuadros(30); ok(j._clip == "idle", "vuelve a su postura")
	# golpe en movimiento
	ir.call(); Input.action_press("adelante"); await cuadros(25); Input.action_press("atacar"); await cuadros(5); var paso := []
	for i in 8: await sk.skeleton_updated; paso.append((hueso("foot_l") - hueso("foot_r")).dot(Vector3(0, 0, 1))); await process_frame
	ok(j._piernas._peso > 0.5 and paso.max() - paso.min() > 0.12, "tajo andando: las piernas siguen (%.2f m de zancada)" % (paso.max() - paso.min())); Input.action_release("atacar"); Input.action_release("adelante"); await cuadros(40)
	ok(j._piernas._peso == 0.0, "y luego se apaga solo")
	var t := Time.get_ticks_usec()
	for i in 2000: j._piernas._process_modification_with_delta(0.0001)
	print("mano cerrada: %.4f ms por cuadro" % ((Time.get_ticks_usec() - t) / 2000000.0))
	quit()

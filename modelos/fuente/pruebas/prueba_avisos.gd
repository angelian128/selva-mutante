extends SceneTree
# todas: --movil = 8
# Avisos de los golpes especiales: cada mutante anuncia el suyo con el cuerpo, y el aviso termina justo cuando sale el golpe
var E
var g
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 15; seed(5)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true; g.manadas.set_process(false); g.hora = 0.4; var s: Vector3 = g.mundo.sitios.arena; var j = g.jugador
	for i in 45: await process_frame
	for q in [["ciervo_mutante", "embiste", 10.0, "charge"], ["tapir_mutante", "embiste", 10.0, "charge"], ["tapir_mutante", "pisa", 5.0, "stomp"], ["caiman_mutante", "escupe", 12.0, "spit"], ["jaguar_mutante", "salta", 8.0, "pounce"], ["alfa", "embiste", 14.0, "charge"], ["alfa", "pisa", 5.0, "stomp"], ["alfa", "salta", 9.0, "pounce"]]:
		for a in g.animales.duplicate(): g.quitar_animal(a)
		g.pelea.despedir(true); j.vida = 100; j._sin_dano = 1e9; j.global_position = g.mundo.suelo(s.x, s.z) + Vector3(0, 0.1, 0)
		var a = g.crear_animal(q[0], g.mundo.suelo(s.x + q[2], s.z)); a.jefe = q[0] == "alfa"; a.casa = s; a.estado = "persigue"; a.alerta = 1.0; a._enfria = 99.0; a.mirar(j.global_position)
		var sk: Skeleton3D = a._m.raiz.find_children("*", "Skeleton3D", true, false)[0]
		var alto := func(h: String): return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(h))).origin.y - a.global_position.y
		a._anima("idle"); await process_frame; await sk.skeleton_updated
		var cab: float = alto.call("head"); var cad: float = alto.call("hips"); var man: float = alto.call("hand_l")
		if a.jefe: a.vida = a.vida_total() * 0.3
		var n := 0
		while a._especial != q[1] and n < 60: n += 1; a._especial = ""; a.estado = "persigue"; a._elegir_especial(q[2], j.global_position)
		var clip: String = a._clip; var va: float = a._m.anim.speed_scale; var t := 0.0; var pega: float = a._pega; var mn := 9.0; var mx := -9.0; var man_al_pegar := 0.0; var aire := 0.0; var gordo := 1.0; var corre := ""; var seg := 0.0
		while a._especial == q[1] and seg < 2.3:
			await sk.skeleton_updated
			seg += 1.0 / 30.0; var c: float = alto.call("head")
			if a._pega > 0.0: t = seg; mn = minf(mn, c); mx = maxf(mx, c); gordo = maxf(gordo, sk.get_bone_pose_scale(sk.find_bone("neck")).x)
			elif man_al_pegar == 0.0: man_al_pegar = alto.call("hand_l")
			else: corre = "ram" if a._clip == "ram" else corre
			aire = maxf(aire, alto.call("foot_l"))
		var bien: bool = clip == q[3] and is_equal_approx(va, 1.0) and absf(t - pega) < 0.1; var que := ""
		match q[1]:
			"embiste": bien = bien and mn < cab * 0.8 and corre == "ram"; que = "baja la cabeza de %.2f a %.2f m y corre con ella abajo" % [cab, mn]
			"pisa": bien = bien and mx > cab * 1.45 and man_al_pegar < man + 0.35 * cad; que = "se alza de %.2f a %.2f m y cae al salir la onda" % [cab, mx]
			"escupe": bien = bien and gordo > 2.0; que = "infla el cuello"
			"salta": bien = bien and mn < cab * 0.72 and aire > cad * 0.5; que = "se agacha de %.2f a %.2f m y vuela (patas a %.2f m)" % [cab, mn, aire]
		ok(bien, "%s: %s [%s, %.2f de %.2f s, mano %.2f]" % [a.t.nombre, que, clip, t, pega, man_al_pegar])
	quit()

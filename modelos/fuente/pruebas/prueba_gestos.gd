extends SceneTree
# todas: = 30
# todas: --movil = 30
# el cazador parado, saltando y apuntando: pies quietos, respiración, saltos que suben lo de siempre, caída con las rodillas y mano en la cuerda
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
	E.partida.inv.flechas = 20; j.poner_arma(1); vuelve.call(); await cuadros(40)
	# parado
	await sk.skeleton_updated; var a := [hueso("foot_l"), hueso("foot_r")]; var mueve := 0.0; var xs := []; var ys := []; j._mira_en = 999.0
	for i in 250: await sk.skeleton_updated; mueve = maxf(mueve, maxf(a[0].distance_to(hueso("foot_l")), a[1].distance_to(hueso("foot_r")))); xs.append(hueso("hips").x); ys.append(hueso("chest").y); await process_frame
	ok(j._clip == "idle" and mueve < 0.02, "parado los pies no se mueven (%.3f m)" % mueve); ok(xs.max() - xs.min() > 0.07 and ys.max() - ys.min() > 0.004, "cambia el peso de pierna (%.2f m) y respira" % (xs.max() - xs.min()))
	j._mira_en = 0.0; await cuadros(3); var mira: bool = j._clip == "idle_look"; var g0: float = 9.0; var g1 := -9.0
	for i in 110: await sk.skeleton_updated; var f: Vector3 = (sk.global_transform.basis * sk.get_bone_global_pose(sk.find_bone("head")).basis * sk.get_bone_global_rest(sk.find_bone("head")).basis.inverse()).z; g0 = minf(g0, atan2(f.x, -f.z)); g1 = maxf(g1, atan2(f.x, -f.z)); await process_frame
	ok(mira and g0 < -0.5 and g1 > 0.5, "voltea a los dos lados (%.0f y %.0f grados)" % [rad_to_deg(g0), rad_to_deg(g1)]); await cuadros(40); ok(j._clip == "idle" and j._mira_en >= 8.0, "y vuelve a su postura")
	j._quieto = 99.0; await cuadros(8); Input.action_press("adelante"); await cuadros(6); ok(j._clip in ["walk", "jog"], "si lo mueves, deja de mirar: " + j._clip); Input.action_release("adelante"); await cuadros(30)
	# saltar: altura del cuerpo igual que siempre, encoge las piernas y cae con las rodillas
	for q in [["parado", "jump"], ["corriendo", "leap"]]:
		vuelve.call(); await cuadros(20)
		if q[0] == "corriendo": Input.action_press("adelante"); Input.action_press("correr"); await cuadros(20)
		var y0: float = j.global_position.y; var cl := ""; var sube := 0.0; var piernas := 9.0; var n := 0; Input.action_press("saltar"); await cuadros(2); Input.action_release("saltar"); cl = j._clip
		while not j.is_on_floor() and n < 60: await sk.skeleton_updated; sube = maxf(sube, j.global_position.y - y0); piernas = minf(piernas, hueso("hips").y - maxf(hueso("foot_l").y, hueso("foot_r").y)); n += 1; await process_frame
		var baja := 9.0; var pie := 9.0
		for i in 8: await sk.skeleton_updated; baja = minf(baja, hueso("hips").y - j.global_position.y); pie = minf(pie, minf(hueso("toes_l").y, hueso("toes_r").y) - j.global_position.y); await process_frame
		ok(cl == q[1] and sube > 1.1 and sube < 1.35, "salta %s: %s, sube %.2f m en %d cuadros" % [q[0], cl, sube, n]); ok(piernas < 0.6, "recoge las piernas (%.2f m)" % piernas); ok(baja < 0.82 and pie > -0.08, "cae con las rodillas (cadera a %.2f m) y sin hundir los pies (%.2f)" % [baja, pie])
		await cuadros(25); ok(j._clip == ("idle" if q[0] == "parado" else "run") and not j._salta, "y sigue: " + j._clip); Input.action_release("adelante"); Input.action_release("correr"); await cuadros(25)
	vuelve.call(); j.global_position.y += 5.0; await cuadros(19); ok(j._clip == "air", "de alto, manotea: " + j._clip); await cuadros(40); ok(j._clip == "idle" and j.vida > 0, "y se levanta (vida %.0f)" % j.vida)
	j.poner_arma(0); vuelve.call(); await cuadros(10); await toca("saltar"); await cuadros(4); await toca("atacar", 1); ok(j._clip.begins_with("attack") and j._pega > 0, "puede dar un tajo en el aire"); await cuadros(40); ok(j._clip == "idle" and not j._salta, "y cae bien")
	# apuntar
	j.poner_arma(1); vuelve.call(); Input.action_press("apuntar"); await cuadros(45)
	for al in [-0.8, 0.0, 0.6]:
		j.alza = al; await cuadros(25); await sk.skeleton_updated; var c: Node3D = j._arquero._cu[0]; var nudo: Vector3 = (c.global_transform * Vector3(0, 0.5, 0)); var k := nudo.distance_to(hueso("fingers_r"))
		ok(k < 0.12, "mirando a %.0f grados la mano está en la cuerda (%.2f m)" % [rad_to_deg(al), k])
	var fl := hueso("foot_l") - hueso("foot_r"); ok(j._clip == "aim" and -fl.z > 0.25, "de perfil, el pie izquierdo %.2f m adelante" % -fl.z); Input.action_release("apuntar"); await cuadros(30)
	# usar las manos: con el botón de siempre, según lo que dice el letrero
	for q in [["Tocar el cristal", 1, "touch"], ["Tocar el cristal", 0, "touch_l"], ["Girar la cabeza", 1, "push"], ["Encender la fogata", 1, "pick"], ["Tomar la concha", 0, "pick_l"], ["Descansar", 1, "idle"]]:
		j.poner_arma(q[1]); vuelve.call(); await cuadros(20); var usado := [0]; var u := {"pos": j.global_position + Vector3(1.3, 0, 0), "radio": 3.0, "texto": q[0], "activo": true, "usar": func(): usado[0] += 1}
		g.interactivos.append(u); await cuadros(12); await toca("usar"); g.interactivos.erase(u); await cuadros(1); var c: String = j._clip; var m: String = ["machete", "arco"][q[1]]; var escondida: bool = not j._m.mallas[m].visible; var lejos := 0.0; var cerca := 9.0
		for i in 14: await sk.skeleton_updated; var h := hueso("hand_l" if q[2].ends_with("_l") else "hand_r"); lejos = maxf(lejos, h.x - j.global_position.x); cerca = minf(cerca, h.y - j.global_position.y); await process_frame
		var v: float = gira.call(); await cuadros(18); var bien: bool = c == q[2] and usado[0] == 1 and j._clip == "idle" and j._m.mallas[m].visible and escondida == (q[2] == "push")
		if q[2] != "idle": bien = bien and absf(v - PI / 2) < 0.25 and lejos > 0.4 and (cerca < 0.5 if q[2].begins_with("pick") else true)
		ok(bien, "%s: %s, voltea hacia la cosa y alarga la mano %.2f m (a %.2f del suelo), en menos de un segundo" % [q[0], c, lejos, cerca])
	j.poner_arma(1); vuelve.call(); Input.action_press("adelante"); await cuadros(25); g._agacha_y_recoge(j.global_position); await cuadros(3); var r: float = await resbala(12); ok(j._clip == "pick" and j.plano_dir() > 3.3 and gira.call() < 0.1 and r < 1.0, "recoge al pasar sin frenar: %.1f m/s, resbala %.2f" % [j.plano_dir(), r]); Input.action_release("adelante"); await cuadros(30)
	var t := Time.get_ticks_usec()
	for i in 2000: j._piernas._t_hunde = 0.1; j._piernas._process_modification_with_delta(0.0001)
	print("recibir la caída: %.4f ms por cuadro" % ((Time.get_ticks_usec() - t) / 2000000.0));
	# lanza: los dos puños sobre el asta (medidas en cazador.py) y la punta en su sitio
	var jl = load("res://scripts/modelo.gd").cazador(); root.add_child(jl.raiz); var sl: Skeleton3D = jl.raiz.find_children("*", "Skeleton3D", true, false)[0]
	var puno := func(h: String, m: float) -> Array:
		var i := sl.find_bone(h); var b: Basis = sl.get_bone_global_pose(i).basis * sl.get_bone_global_rest(i).basis.inverse(); return [sl.get_bone_global_pose(i).origin + b * Vector3(-0.022 * m, -0.095, 0.06), b * Vector3(0, 0.17, 0.985).normalized()]
	for q in [["lance", 0.22, 1.0, 1.4, 1.5], ["lance_hold", 0.0, 1.1, 1.5, 0.9]]:
		jl.anim.play(q[0], 0); jl.anim.seek(q[1], true); jl.anim.advance(0); var de_: Array = puno.call("hand_r", 1.0); var iz: Array = puno.call("hand_l", -1.0); var lejos: float = Geometry3D.get_closest_point_to_segment_uncapped(iz[0], de_[0], de_[0] + de_[1]).distance_to(iz[0]); var punta: Vector3 = de_[0] + de_[1] * 1.3; var reg: Vector3 = de_[0] - de_[1] * 0.6
		ok(lejos < 0.04 and punta.y > q[2] and punta.y < q[3] and punta.z > q[4], "%s: la izquierda a %.0f cm del asta, punta a %.2f m de alto y %.2f al frente, regatón a %.2f" % [q[0], lejos * 100, punta.y, punta.z, reg.y])
	quit()

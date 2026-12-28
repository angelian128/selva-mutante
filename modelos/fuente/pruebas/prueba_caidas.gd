extends SceneTree
# todas: --movil = 14
# Al morir, el animal cae hacia donde lo empujan o cuesta abajo, y su cuerpo queda sobre la ladera: ni flotando ni hundido
var E
var g
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func huecos(a) -> Vector2:
	# mide la piel ya colocada: cuánto se hunde lo más bajo y cuánto suelo queda libre debajo del tronco (medianas de los tramos)
	var sk: Skeleton3D = a._m.raiz.find_children("*", "Skeleton3D", true, false)[0]; var m: MeshInstance3D = a._m.mallas.cuerpo; var ar: Array = m.mesh.surface_get_arrays(0); var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]; var hu: PackedInt32Array = ar[Mesh.ARRAY_BONES]; var pe: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
	var por := hu.size() / v.size(); var mt := []; var l := []; var tramos := {}
	for b in m.skin.get_bind_count():
		var h := m.skin.get_bind_bone(b); if h < 0: h = sk.find_bone(m.skin.get_bind_name(b))
		mt.append(sk.global_transform * sk.get_bone_global_pose(h) * m.skin.get_bind_pose(b))
	for i in range(0, v.size(), 3):
		var p := Vector3.ZERO
		for j in por:
			var w := pe[i * por + j]
			if w > 0: p += (mt[hu[i * por + j]] * v[i]) * w
		var y: float = p.y - g.mundo.altura(p.x, p.z); l.append(y); var z := int(round(a.to_local(p).z / (a.t.largo * 0.35)))
		if absi(z) <= 2: tramos[z] = minf(tramos.get(z, 9.0), y)
	l.sort(); var q: Array = tramos.values(); q.sort(); return Vector2(l[l.size() / 50], q[q.size() / 2])
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 15; seed(5)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = false; g.manadas.set_process(false); var ladera := []; var plano = null
	for i in 40000:
		var x := randf_range(-380, 380); var z := randf_range(-380, 380); var n: Vector3 = g.mundo.normal(x, z)
		if g.mundo.altura(x, z) < 2.0: continue
		if n.y < 0.93 and n.y > 0.88 and ladera.size() < 3:
			# laderas parejas; en el filo de una barranca ningún cuerpo tieso puede quedar pegado
			var pareja := true
			for k in 8: var o := Vector2.from_angle(k * PI / 4) * 3.0; pareja = pareja and g.mundo.normal(x + o.x, z + o.y).dot(n) > 0.985
			if pareja: ladera.append(Vector3(x, 0, z))
		if n.y > 0.999 and plano == null: plano = Vector3(x, 0, z)
		if ladera.size() == 3 and plano != null: break
	g.jugador.global_position = g.mundo.suelo(plano.x, plano.z)
	var peor := func(que: String, sitio: Vector3, giro: float, corre: bool, de: Vector3) -> Array:
		for a in g.animales.duplicate(): g.quitar_animal(a)
		var a = g.crear_animal(que, g.mundo.suelo(sitio.x, sitio.z)); a._rumbo = giro; a._rumbo_a = giro; a._pegar_suelo(1.0); g.jugador.global_position = g.mundo.suelo(sitio.x + 12, sitio.z)
		a._vel = a.t.corre if corre else 0.0; a.recibir(9999.0, a.global_position + a.global_basis * de); var clip: String = a._clip; var p0: Vector3 = a.global_position
		for i in 100: await process_frame
		var h := huecos(a); return [h, clip, p0.distance_to(a.global_position), a]
	# hacia dónde cae, en plano
	var r: Array = await peor.call("venado", plano, 0.0, false, Vector3(-5, 0, 0)); ok(r[1] == "die", "le pegan por la izquierda: cae a la derecha")
	r = await peor.call("venado", plano, 0.0, false, Vector3(5, 0, 0)); ok(r[1] == "die_l", "le pegan por la derecha: cae a la izquierda")
	r = await peor.call("venado", plano, 0.0, true, Vector3(0, 0, 5)); ok(r[1] == "die_run" and r[2] > 0.6 and r[2] < 2.4, "corriendo: rueda hacia adelante %.1f m" % r[2])
	# en ladera, de lado y a lo largo
	for que in ["venado", "jaguar", "tapir_mutante", "carpincho", "caiman_mutante"]:
		for corre in [false, true]:
			r = await peor.call(que, plano, 0.0, corre, Vector3(-5, 0, 0)); var base: float = maxf(r[0].y, 0.0); var hun := 0.0; var flo := 0.0
			for s in ladera:
				for giro in [0.0, PI / 2, PI, -PI / 2]: r = await peor.call(que, s, giro, corre, Vector3(-5, 0, 0)); hun = minf(hun, r[0].x); flo = maxf(flo, r[0].y)
			var e: float = g.animales[0].t.alto; ok(hun > -maxf(0.12 * e, 0.08) and flo < base + 0.12 * e, "%s%s en ladera: se hunde hasta %.0f cm y flota hasta %.0f cm (en plano %.0f; alto %.0f)" % [que, " corriendo" if corre else "", -hun * 100, flo * 100, base * 100, e * 100])
	# cuesta abajo gana, aunque el golpe venga de abajo
	var s0: Vector3 = ladera[0]; var n0: Vector3 = g.mundo.normal(s0.x, s0.z); var th := atan2(-n0.z, n0.x); var cl := []
	for k in 2: r = await peor.call("venado", s0, th + PI * k, false, Vector3(-3 if k == 1 else 3, 0, 0)); cl.append(r[1])
	ok(cl == ["die", "die_l"], "en ladera cae cuesta abajo (%s)" % [cl]); quit()

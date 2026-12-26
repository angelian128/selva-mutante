extends SceneTree
# Mide cuánto lastima cruzar a nado el río del agua morada, del Mirador hacia los mutantes, nadando derecho
# corre.sh 100 cruce.gd 40 "--movil"   (--esquiva: usa el impulso cuando un caimán brilla en rojo)
var E
var g
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 6
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true; var j = g.jugador; var esq := "--esquiva" in OS.get_cmdline_user_args(); var vidas := []; var mu := 0
	# los caimanes mutantes que hay, y un cruce de unos 27 m junto a cada uno
	var ca: Array = g.manadas.seres.filter(func(s): return s.tipo == "caiman_mutante"); print("vida caimanes ", ca.map(func(s): return Vector2i(int(s.pos.x), int(s.pos.z))))
	var n := 0
	for s in ca:
		for r in 2:
			seed(40 + n); n += 1; var c: Vector3 = s.grupo.pasto; var hondo = null; var ha := Vector3.ZERO
			for k in 16:
				var v := Vector3(cos(k * TAU / 16), 0, sin(k * TAU / 16)); var ok := true
				for m in range(-13, 14, 3): ok = ok and g.mundo.altura(c.x + v.x * 16.0 + v.z * m, c.z + v.z * 16.0 - v.x * m) < -1.3
				if ok: hondo = c + v * 16.0; ha = Vector3(v.z, 0, -v.x) * (1.0 if r == 0 else -1.0); break
			if hondo == null: continue
			var a: Vector3 = hondo - ha * 13.0; j.global_position = Vector3(a.x, -1.1, a.z); j.velocity = Vector3.ZERO; j.vida = 100; j.energia = 100; j._sin_dano = 0; j.muerto = false; j.giro = atan2(-ha.x, -ha.z); var t := 0.0; var golpes := 0; var va: float = 100; var minv: float = 100
			for x in g.animales.duplicate(): if x.ser == null: g.quitar_animal(x)
			while t < 25.0 and not j.muerto and (j.global_position - a).dot(ha) < 26.0:
				await physics_frame; t += 1.0 / 60; Input.action_press("adelante"); Input.action_press("correr"); Input.action_release("esquivar")
				if esq: for x in g.animales: if x.estado == "ataca" and x._pega > 0 and x._pega < 0.25: Input.action_press("esquivar")
				if j.vida < va - 4: golpes += 1
				va = j.vida
			Input.action_release("adelante"); Input.action_release("correr"); Input.action_release("esquivar")
			vidas.append(int(j.vida)); print("vida cruce %d: %.1f s, golpes %d, vida %d%s, avanzó %.0f m, sigue nadando %s" % [n, t, golpes, j.vida, " MUERE" if j.muerto else "", (j.global_position - a).dot(ha), j.nadando])
			for x in g.animales.duplicate():
				if x.t.get("agua", false):
					if x.ser: x.ser.nodo = null
					g.quitar_animal(x)
			if j.muerto: mu += 1; await create_timer(7.0, false).timeout; E.partida.paso = 6
			else: await create_timer(1.0, false).timeout
	print("vida RESUMEN cruces %d, muere %d, vida al llegar %s" % [vidas.size(), mu, vidas]); quit()

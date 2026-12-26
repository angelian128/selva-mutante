extends SceneTree
# Mide las peleas con un jugador simulado que apunta con error, tensa, esquiva tarde o no esquiva, y se cura.
# No dice si una pelea es divertida: dice cuánto dura, cuántas flechas pide y cuánto lastima, para comparar versiones.
# corre.sh 600 duelo.gd 80 "--quien=alfa --veces=6 --mano=normal"
# arma: arco (y machete al quedarse sin flechas) o lanza, que se planta contra embestidas y saltos.
# mano: torpe, normal o buena. equipo: nada o medio. quien: alfa (la pelea final completa) o cualquier tipo de animal.gd
const MANO := {"torpe": [2.6, 0.35, 0.1], "normal": [1.5, 0.6, 0.25], "buena": [0.8, 0.85, 0.45]}  # grados de error, esquiva, tira a la cabeza
var E
var g
var arg := {"quien": "alfa", "veces": "4", "mano": "normal", "equipo": "medio", "flechas": "24", "vendas": "3", "arma": "arco"}
func espera(s: float): await create_timer(s, false).timeout
func ir(p: Vector3): g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.3, 0); g.jugador.velocity = Vector3.ZERO
func suelta(tajo := false):
	if not tajo: Input.action_release("atacar")
	for a in ["apuntar", "esquivar", "correr", "izquierda", "derecha", "adelante", "atras", "curar"]: Input.action_release(a)
func _initialize():
	for a in OS.get_cmdline_user_args():
		if "=" in a: arg[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 12
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true
	var m := []
	for i in int(arg.veces): m.append(await pelea(i))
	var gana := m.filter(func(x): return x.gana)
	var pro := func(k): return snappedf(gana.reduce(func(s, x): return s + x[k], 0.0) / maxf(gana.size(), 1), 0.1)
	print("vida RESUMEN %s mano %s equipo %s: gana %d de %d; al ganar: %s s, %s flechas (%s al jefe), %s machetazos, %s de daño, %s vendas" % [arg.quien, arg.mano, arg.equipo, gana.size(), m.size(), pro.call("t"), pro.call("tiros"), pro.call("dados"), pro.call("tajos"), pro.call("dano"), pro.call("vendas")])
	quit()
func pelea(i: int) -> Dictionary:
	seed(100 + i); suelta(); var j = g.jugador; var mano: Array = MANO[arg.mano]
	for a in g.animales.duplicate(): if a.ser == null: g.quitar_animal(a)
	g.interactivos = g.interactivos.filter(func(u): return not "antídoto" in u.texto and not "ntídoto" in u.get("texto2", ""))
	E.partida.habilidades = ["pulso", "vida"] if arg.equipo == "medio" else []; E.partida.equipo = (["arco", "peto"] if arg.equipo == "medio" else []) + ["lanza"]
	E.partida.inv.flechas = int(arg.flechas); E.partida.inv.vendas = int(arg.vendas); E.partida.inv.carne = 3; j.vida = E.vida_max(); j.energia = 100; j.poner_arma(1); g.hora = 0.4
	var s: Vector3 = g.mundo.sitios.arena; var a
	g.pelea._llego = 0
	if arg.quien == "alfa":
		E.partida.paso = 12; ir(s); while g.jefe == null: await physics_frame
		a = g.jefe; while a.fijo: await physics_frame
	else:
		E.partida.paso = 15; ir(s); a = g.crear_animal(arg.quien, g.mundo.suelo(s.x + 14, s.z + 6)); a.casa = s; a.despertar(); a.estado = "persigue"
	var r := {"gana": false, "t": 0.0, "tiros": 0, "dados": 0, "tajos": 0, "dano": 0.0, "vendas": 0, "perf": 0, "cristal": 0.0, "fin": ""}
	var d := 1.0 / Engine.physics_ticks_per_second; var fl: int = E.partida.inv.flechas; var v: float = j.vida; var ve: int = E.partida.inv.vendas; var c0 := 0; var tomo := {}; var error := Vector3.ZERO; var lado := 1.0; var refu := 0; var golpes := []; var vivos := 0; var pega := -1.0; var furia := 0.0; var planta := 0.0
	while r.t < 400.0:
		await physics_frame; r.t += d
		if j.muerto: r.fin = "muere"; break
		if not is_instance_valid(a) or a.fijo or not a.vivo(): r.gana = true; r.fin = "gana"; break
		if a.clavadas > c0: r.dados += a.clavadas - c0
		c0 = a.clavadas
		if E.partida.inv.flechas < fl: r.tiros += fl - E.partida.inv.flechas
		fl = E.partida.inv.flechas
		if j.vida < v - 0.5: r.dano += v - j.vida; golpes.append(snappedf(r.t, 1))
		v = j.vida
		if j._pega > pega: r.tajos += 1
		pega = j._pega
		if j._furia > furia: r.perf += 1
		furia = j._furia
		if E.partida.inv.vendas < ve: r.vendas += ve - E.partida.inv.vendas
		ve = E.partida.inv.vendas
		suelta((j.arma == 0 and Engine.get_physics_frames() % 8 != 0) or (j.arma == 2 and (planta > 0 or Engine.get_physics_frames() % 8 != 0))); planta -= d  # el tajo se sostiene varios pasos, como un dedo de verdad
		# al que tiene más cerca de los que lo atacan
		var o = a; var md := 1e9
		for b in g.animales:
			if b.vivo() and not b.fijo and b.estado in ["persigue", "ataca"]:
				var x: float = b.global_position.distance_to(j.global_position)
				if x < md: md = x; o = b
		# si el Primero se alimenta, un jugador normal va por el cristal que brilla, salvo que tenga un jaguar encima
		var co = null
		if not g.pelea._columnas.is_empty() and (o == a or md > 7.0): co = g.pelea._columnas[0]; r.cristal += d
		var h: Vector3 = (co.p if co != null else o.global_position) - j.global_position; h.y = 0; var dist := h.length()
		if dist < 0.1: continue
		# esquiva: lo decide una vez por golpe, y reacciona tarde
		for b in g.animales:
			if b.vivo() and b.estado == "ataca" and b._pega > 0:
				if not tomo.has(b) or tomo[b][0] < b._pega: tomo[b] = [b._pega, randf() < mano[1], randf_range(0.08, 0.3)]
				tomo[b][0] = b._pega
				if arg.arma == "lanza" and b._especial in ["embiste", "salta"]:
					# se planta si alcanza a reconocer el aviso, con la misma habilidad con que esquivaría
					if tomo[b][1] and b._pega < tomo[b][2] + 0.35 and j.energia > 25: tomo[b][1] = false; planta = 1.9; Input.action_release("atacar")
				elif tomo[b][1] and b._pega < tomo[b][2]: tomo[b][1] = false; Input.action_press("derecha" if randf() < 0.5 else "izquierda"); Input.action_press("esquivar")
		if j.vida < E.vida_max() * 0.42 and Engine.get_physics_frames() % 40 == 0: Input.action_press("curar")
		if int(r.t * 2) % 6 == 0 and randf() < 0.1: lado = -lado
		if arg.arma == "lanza":
			if j.arma != 2: j.poner_arma(2)
			j.giro = lerp_angle(j.giro, atan2(-h.x, -h.z), 0.4)
			if planta > 0: Input.action_press("atacar")
			elif dist > 2.9 + o.t.radio: Input.action_press("adelante"); Input.action_press("correr")
			else:
				if dist < 2.2 + o.t.radio and o.estado != "ataca": Input.action_press("atras")
				if Engine.get_physics_frames() % 8 == 1 and j.energia > 24: Input.action_press("atacar")
		elif E.partida.inv.flechas > 0:
			if j.arma != 1: j.poner_arma(1)
			var meta: Vector3 = co.p + error * Vector3(1, 1, 0) * dist if co != null else o.centro() - o.global_basis.z * (o.t.largo * 0.8 if error.z > 0 else 0.0) + error * Vector3(1, 1, 0) * dist
			var cam: Vector3 = j.cam.global_position; var dd := (meta - cam).normalized()
			j.giro = lerp_angle(j.giro, atan2(-dd.x, -dd.z), 0.35); j.alza = lerpf(j.alza, asin(dd.y), 0.35)
			if co != null and dist > 24.0: Input.action_press("adelante"); Input.action_press("correr")
			elif dist < 6.0 and o.estado != "ataca":
				Input.action_press("atras"); Input.action_press("derecha" if lado > 0 else "izquierda")
				if j.tension < 0.5: Input.action_press("correr")
			elif int(r.t) % 3 == 0: Input.action_press("derecha" if lado > 0 else "izquierda")
			if dist > 2.5 or j.tension > 0:
				Input.action_press("apuntar")
				if j.tension >= 0.95 or (j.tension > 0.6 and dist < 5): Input.action_press("atacar"); var e: float = deg_to_rad(mano[0]); error = Vector3(randfn(0, e), randfn(0, e), 1.0 if randf() < mano[2] else 0.0)
		else:
			if j.arma != 0: j.poner_arma(0)
			j.giro = lerp_angle(j.giro, atan2(-h.x, -h.z), 0.4)
			if dist > (2.2 if co != null else 2.0 + o.t.radio): Input.action_press("adelante"); Input.action_press("correr")
			elif Engine.get_physics_frames() % 8 == 1 and (j.energia > 24 or j._t_combo > 0): Input.action_press("atacar")
	suelta()
	for b in g.animales: if b != a and b.vivo() and b.ser == null: vivos += 1
	print("vida %s: %s en %.0f s, flechas %d (dio %d), tajos %d, daño %d en %s, vendas %d, esquivas perfectas %d, le quedaba %d, siguen vivos %d, alimentándose %.0f s" % [arg.quien, r.fin if r.fin else "SIN FIN", r.t, r.tiros, r.dados, r.tajos, r.dano, golpes, r.vendas, r.perf, a.vida if is_instance_valid(a) else 0, vivos, r.cristal])
	if j.muerto: await espera(7.0)
	else:
		if arg.quien == "alfa": g.historia.evento("revive", null); E.partida.paso = 15
		else: await espera(0.3)
		if is_instance_valid(a) and a in g.animales: g.quitar_animal(a)
	return r

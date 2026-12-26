extends SceneTree
# todas: --movil --tactil = 27
# La lanza: se fabrica, se elige, pica de lejos y plantada frena al que embiste o salta
var E
var g
func espera(x: float): await create_timer(x, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func suelta(): Input.action_release("atacar"); Input.action_release("apuntar")
func pon(que: String, dist: float, lado := 0.0):
	# lo deja quieto enfrente del cazador; las coordenadas son hacia donde mira
	var j = g.jugador; var p: Vector3 = j.global_position + Basis(Vector3.UP, j.giro) * Vector3(lado, 0, -dist)
	var a = g.crear_animal(que, g.mundo.suelo(p.x, p.z)); a.coraza = 0.0; a.alerta = 1.0; a.estado = "persigue"; a._enfria = 99.0; a.aturdido = 99.0; return a
func limpia():
	suelta(); for a in g.animales.duplicate(): g.quitar_animal(a)
	var s: Vector3 = g.mundo.sitios.arena; g.jugador.global_position = g.mundo.suelo(s.x, s.z) + Vector3(0, 0.1, 0); g.jugador.velocity = Vector3.ZERO; g.jugador.energia = 100; g.jugador.vida = E.vida_max(); g.jugador._sin_dano = 0; await espera(0.8)
func pica(): Input.action_press("atacar"); await espera(0.1); Input.action_release("atacar"); await espera(0.35)
func ataca(que: String, golpe: String, dist: float, planta: bool, espalda := false):
	# el golpe especial de verdad, de principio a fin; devuelve [vida que perdió el cazador, vida que perdió él, aturdido]
	await limpia(); var j = g.jugador; var a = pon(que, dist * (-1.0 if espalda else 1.0)); a.aturdido = 0.0; a._descanso_esp = 99.0
	if planta: Input.action_press("atacar"); await espera(0.9)
	var v: float = j.vida; var va: float = a.vida; a._rumbo = atan2(-(j.global_position - a.global_position).x, -(j.global_position - a.global_position).z)
	a.estado = "ataca"; a._especial = golpe; a._pega = 0.3; a._saco = 9.0; a._toco = false; var at := 0.0
	for i in 110: await physics_frame; at = maxf(at, a.aturdido)
	suelta(); return [v - j.vida, va - a.vida, at]
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva(); E.partida.paso = 15; seed(5)
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	g.hud._linea = -1; g.jugador.libre = true; g.manadas.set_process(false); g._t_clima = 9999.0; g.hora = 0.4; var j = g.jugador
	for a in g.animales.duplicate(): if a.ser: a.ser.nodo = null
	await limpia()
	j.poner_arma(0); ok(j.siguiente() == 1, "sin lanza, del machete se pasa al arco"); Input.action_press("lanza"); await espera(0.1); Input.action_release("lanza"); ok(j.arma == 0, "no se saca una lanza que no se tiene")
	var r = E.RECETAS.filter(func(x): return x[0] == "lanza")[0]; E.partida.inv.madera = 6; E.partida.inv.piedra = 3; E.partida.inv.fibra = 2
	ok(E.fabricar(r) and E.lleva("lanza") and not E.puede_fabricar(r), "se fabrica una sola vez"); var vio := []
	for i in 3: Input.action_press("cambiar"); await espera(0.1); Input.action_release("cambiar"); await espera(0.1); vio.append(j.arma)
	ok(vio == [2, 1, 0], "se cambia machete, lanza, arco"); j.poner_arma(2); ok(j.lanza._malla.visible and not j._m.mallas.machete.visible and not j._m.mallas.arco.visible, "en la mano solo se ve la lanza")
	# estocada
	var a = pon("jaguar", 3.4); var v: float = a.vida; await pica(); ok(v - a.vida > 15 and v - a.vida < 45, "pica a 3.4 m y quita %.0f" % (v - a.vida)); ok(a.vivo() and a.vida > a.vida_total() * 0.7, "un piquete no mata a un jaguar")
	await limpia(); a = pon("jaguar", 3.4); v = a.vida; j.poner_arma(0); await pica(); ok(a.vida == v, "el machete no llega ahí"); j.poner_arma(2)
	await limpia(); a = pon("jaguar", 2.0, 2.4); v = a.vida; await pica(); ok(a.vida == v, "al de un lado no le da: pica derecho")
	await limpia(); a = pon("jaguar", 6.0); v = a.vida; await pica(); ok(a.vida == v, "ni al que está a 6 m")
	await limpia(); a = pon("venado", 2.5); var b = pon("venado", 3.6); a.estado = "calma"; await pica(); ok(a.vida < a.vida_total() and b.vida == b.vida_total(), "le da al primero de la fila")
	await limpia(); a = pon("jaguar", 1.6); v = a.vida; Input.action_press("atras"); await espera(0.4); await pica(); Input.action_release("atras"); ok(a.vida < v, "retrocediendo también le da")
	await limpia(); await pica(); ok(not j.lanza.plantada, "un toque no la planta"); Input.action_press("atacar"); await espera(0.7); ok(j.lanza.plantada, "sostenida, se planta")
	Input.action_press("adelante"); Input.action_press("correr"); await espera(0.8); ok(j.plano_dir() < 1.6 and j.plano_dir() > 0.6, "plantada camina despacio (%.1f m/s)" % j.plano_dir()); Input.action_release("adelante"); Input.action_release("correr")
	await espera(6.0); ok(not j.lanza.plantada, "no se aguanta plantada para siempre"); suelta(); await espera(0.2)
	await limpia(); Input.action_press("atacar"); await espera(0.7); Input.action_press("esquivar"); await espera(0.1); Input.action_release("esquivar"); ok(not j.lanza.plantada and j._esquiva > 0, "esquivar la suelta"); suelta(); await espera(0.6)
	# frenar
	for q in [["ciervo_mutante", "embiste", 7.0], ["tapir_mutante", "embiste", 7.0], ["jaguar_mutante", "salta", 5.0]]:
		var con = await ataca(q[0], q[1], q[2], true); var sin = await ataca(q[0], q[1], q[2], false)
		ok(con[0] <= 0.0 and con[1] > 40 and con[2] > 1.5, "%s: plantada lo frena (se hace %.0f, aturdido %.1f s)" % [q[0], con[1], con[2]]); ok(sin[0] > 5.0 and sin[1] <= 0.0, "%s: sin plantarla sí pega (%.0f)" % [q[0], sin[0]])
	var de = await ataca("ciervo_mutante", "embiste", 7.0, true, true); ok(de[0] > 5.0 and de[1] <= 0.0, "por la espalda no protege (%.0f)" % de[0])
	# mordida normal, y lo que no se puede frenar
	await limpia(); a = pon("jaguar", 1.8); Input.action_press("atacar"); await espera(0.9); v = j.vida; j._sin_dano = 0; j.golpe_de(a, 20.0); ok(v - j.vida > 5.0 and v - j.vida < 9.0, "la mordida baja de 20 a %.0f" % (v - j.vida)); await espera(0.45); v = j.vida; j.golpe_de(a, 20.0, false); ok(absf(v - j.vida - 20.0) < 1.0, "una onda o un escupitajo pasan completos")
	suelta(); await limpia(); j.vida = 1.0; Input.action_press("atacar"); await espera(0.7); j.danar(50, j.global_position + Vector3(0, 0, 1)); await espera(0.2); ok(j.muerto and not j.lanza.plantada, "al caer la suelta"); suelta()
	quit()

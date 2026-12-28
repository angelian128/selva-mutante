extends SceneTree
# todas: --movil = 14
# Inés llama por la radio de mano: habla del lugar o del momento, nunca a media pelea, ni seguido, ni dos veces lo mismo, y calla si cazaste al Primero
var E
var g
var h
func espera(s: float): await create_timer(s, false).timeout
func ok(c: bool, t: String): print(("BIEN  " if c else "FALLA ") + t)
func ir(p: Vector3): h._t_llamada = 99.0; g.jugador.global_position = g.mundo.suelo(p.x, p.z) + Vector3(0, 0.3, 0); g.jugador.velocity = Vector3.ZERO
func limpia(): g.hud._dialogo = []; g.hud._frase = ["", 0.0, ""]; g.hud._nota = []; g.jugador.libre = true; g.jugador.vida = E.vida_max()
func llama() -> String:
	# adelanta el reloj de la próxima llamada y dice cuál salió
	limpia(); var antes: int = E.partida.get("llamadas", []).size(); h._t_llamada = 0.1; var l := []
	for k in 8:
		# lo que piense el cazador en ese momento va primero; aquí se salta
		await espera(0.8); l = E.partida.get("llamadas", [])
		if l.size() > antes: break
		g.hud._frase = ["", 0.0, ""]
		for x in g.animales.duplicate(): if not x.fijo: g.quitar_animal(x)
	return l.back() if l.size() > antes else ""
func _initialize():
	E = root.get_node("Estado"); E.probando = true; E.nueva()
	change_scene_to_file("res://juego.tscn"); await process_frame; await process_frame; g = current_scene
	while not g.listo: await process_frame
	while g.hud._linea >= 0: g.hud._t_linea = 99.0; await process_frame
	h = g.historia; await espera(0.3); g.jugador._sin_dano = 99999.0; g.fauna.set_process(false); g.manadas.set_process(false)
	for a in g.animales.duplicate(): g.quitar_animal(a)
	var s = g.mundo.sitios; g.hora = 0.4; g._t_clima = 9999.0; g.lluvia = 0.0; g._llueve_meta = 0.0
	E.partida.paso = 6; ir(s.campamento + Vector3(3, 0, 4)); await espera(0.5); ok(await llama() == "", "antes de conocerla no llama")
	E.partida.paso = 10; ok(await llama() == "nela" and g.hud._dialogo.size() + (1 if g.hud._frase[1] > 0 else 0) >= 2, "ya que la conoces, pregunta por Nela")
	limpia(); await espera(2.0); ok(E.partida.llamadas.size() == 1 and h._t_llamada > 90.0, "no llama seguido")
	var a = g.crear_animal("jaguar_mutante", g.jugador.global_position + Vector3(9, 0, 0)); a.fijo = true; a.estado = "persigue"
	ok(await llama() == "", "a media pelea no habla"); h._t_llamada = 99.0; g.quitar_animal(a); await espera(0.2)
	limpia(); h._t_llamada = 0.1; g.jugador.vida = 20.0; await espera(1.0); ok(E.partida.llamadas.back() == "herida", "se da cuenta de que te lastimaron")
	g.hora = 0.9; ok(await llama() == "noche", "de noche"); g.hora = 0.4
	h._t_sin_avance = 300.0; ok(await llama() == "perdido", "si llevas rato sin acercarte")
	ir(s.mirador + Vector3(5, 0, 0)); await espera(0.5); ok(await llama() == "mirador", "en el Mirador")
	var mal := []
	for q in [["cueva", h._cueva.global_transform * Vector3(0, 0, -11)], ["ruinas", h._ruinas.global_position + Vector3(0, 0, 15)], ["pantano", h._pantano.entrada()]]:
		ir(q[1]); await espera(0.6)
		if await llama() != q[0]: mal.append(q[0])
		if await llama() != "": mal.append(q[0] + " interrumpe")
	ok(mal.is_empty(), "en cada reto comenta el lugar una vez y luego te deja pensar %s" % [mal])
	ir(s.campamento + Vector3(3, 0, 4)); await espera(0.5); ok(await llama() == "zapatos", "y luego platica de Primero")
	ok(await llama() == "", "cuando ya dijo todo, calla")
	E.partida.paso = 15; E.partida.final = "antidoto"; ok(await llama() == "azul", "si lo curaste, llama contenta")
	E.partida.llamadas = []; E.partida.final = "caza"; ok(await llama() == "", "si lo cazaste, no vuelve a llamar")
	E.partida.final = ""; E.partida.paso = 13; ok(await llama() == "", "en la pelea final no llama"); limpia(); quit()

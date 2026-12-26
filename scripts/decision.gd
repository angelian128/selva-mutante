extends "res://scripts/panel_tactil.gd"
# La decisión final: el juego se detiene, se elige con calma y se confirma. Un toque sin querer no decide nada.

var opciones := []   # [título, lo que se sabe, dibujo, color, acción]
var _va := -1

func preguntar(l: Array) -> void:
	opciones = l
	_va = -1
	_medir()
	_abre = 0.0
	sobre = ""
	visible = true
	juego.jugador.velocity = Vector3.ZERO
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Estado.son("abre", -4)

func cerrar() -> void:
	visible = false
	get_tree().paused = false
	juego.atrapar_raton()
	Estado.son("cierra", -4)

func atras() -> void:
	cerrar()

func _confirmar() -> void:
	if _va < 0:
		return
	var f: Callable = opciones[_va][4]
	cerrar()
	f.call()

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	if e.is_action_pressed("pausa") or e.is_action_pressed("ui_cancel"):
		cerrar()
	else:
		for par in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if e.is_action_pressed(par[0]):
				_mover(par[1])
		if e.is_action_pressed("ui_accept") and sobre != "":
			_activar()
	get_viewport().set_input_as_handled()

func _draw() -> void:
	zonas.clear()
	_esc = minf(size.y / 1080.0, size.x / 1920.0)
	_des = Vector2.ZERO
	draw_set_transform(_des, 0.0, Vector2.ONE * _esc)
	draw_rect(Rect2(Vector2.ZERO, size / _esc), Color(0.02, 0.015, 0.03, 0.82 * _abre))
	var m := (_x0 + _x1) / 2
	texto(Vector2(m, 130), "¿PARA QUIÉN ES EL ANTÍDOTO?", 62, HUESO, "cinzel-700", 1, 0, 4)
	texto(Vector2(m, 192), "Solo hay una dosis", 42, ORO, "rajdhani-700", 1)
	var an := minf((_x1 - _x0 - 40) / 2, 860)
	for i in opciones.size():
		var q: Array = opciones[i]
		var r := Rect2(m - an - 20 + i * (an + 40), 236, an, 560)
		var on := _va == i
		var s := zona(r, "o_%d" % i, func():
			_va = i
			Estado.son("equipa", -6)) and not Estado.tactil
		placa(r, Color(0.2, 0.145, 0.1, 0.96) if on else Color(0.05, 0.042, 0.035, 0.92), ORO if on else Color(HUESO, 0.6 if s else 0.3), 6 if on else 3, 28)
		var c := Vector2(r.get_center().x, r.position.y + 150)
		brillo(c, 460, Color(q[3], 0.6 if on else 0.3))
		icono(q[2], c, 190, HUESO)
		cabe(Vector2(c.x, r.position.y + 326), q[0], an - 70, 52, ORO if on else HUESO, "rajdhani-700", 1)
		parrafo(Vector2(r.position.x + 60, r.position.y + 396), q[1], an - 120, 40, Color(0.88, 0.85, 0.78), "barlow-400", HORIZONTAL_ALIGNMENT_CENTER)
	boton(Rect2(m - an - 20, 836, 420, 130), "Todavía no", "luego", cerrar, false, ORO if sobre == "luego" and not Estado.tactil else HUESO)
	var b := Rect2(m - an + 440, 836, 2 * an - 420, 130)
	if _va >= 0:
		boton(b, "Confirmar: " + opciones[_va][0], "confirmar", _confirmar, true)
	else:
		placa(b, Color(0.05, 0.042, 0.035, 0.8), Color(HUESO, 0.15))
		texto(b.get_center() + Vector2(0, 14), "Elige uno de los dos", 42, APAGADO, "rajdhani-700", 1)

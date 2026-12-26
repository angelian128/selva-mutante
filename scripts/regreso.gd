extends "res://scripts/panel_tactil.gd"
# Al volver después de varios días: en qué ibas, qué te falta y los controles que menos usaste

# acción: [dibujo, tecla, nombre, para qué]; en orden de importancia, por si nunca usó ninguno
const CONTROLES := {
	"esquivar": ["correr", "Alt", "Esquivar", "Cuando un animal brille en rojo."],
	"curar": ["curar", "H", "Curarte", "Usa una venda. Si no hay, carne o hierba."],
	"instinto": ["ojo", "V", "Instinto", "Hace brillar huellas y animales."],
	"agacharse": ["agachado", "C", "Agacharte", "Los animales tardan más en notarte."],
	"cambiar": ["machete", "Q", "Cambiar de arma", "Pasa del arco al machete."],
	"trampa": ["trampa", "T", "Trampa", "Atrapa al que la pise."],
	"rugir": ["craneo", "R", "Rugir", "Aturde a los que tengas cerca."],
	"saltar": ["saltar", "Espacio", "Saltar", "También sirve para salir del agua."],
}

var _tres := []

func saludar() -> void:
	_medir()
	_tres = menos_usados()
	_abre = 0.0
	sobre = ""
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func menos_usados() -> Array:
	var l := CONTROLES.keys().filter(func(a): return Estado.partida.inv.trampas > 0 if a == "trampa" else (Estado.tiene("rugido") if a == "rugir" else true))
	var orden := l.duplicate()
	var usos: Dictionary = Estado.partida.usos
	l.sort_custom(func(a, b):
		var x: int = usos.get(a, 0)
		var y: int = usos.get(b, 0)
		return orden.find(a) < orden.find(b) if x == y else x < y)
	return l.slice(0, 3)

func cerrar() -> void:
	visible = false
	get_tree().paused = false
	juego.atrapar_raton()
	Estado.son("cierra", -4)

func atras() -> void:
	cerrar()

func _unhandled_input(e: InputEvent) -> void:
	if visible:
		if e.is_action_pressed("pausa") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept") or e.is_action_pressed("usar"):
			cerrar()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	zonas.clear()
	_esc = minf(size.y / 1080.0, size.x / 1920.0)
	_des = Vector2.ZERO
	draw_set_transform(_des, 0.0, Vector2.ONE * _esc)
	draw_rect(Rect2(Vector2.ZERO, size / _esc), Color(0.02, 0.018, 0.015, 0.84 * _abre))
	var m := (_x0 + _x1) / 2
	texto(Vector2(m, 116), "DE VUELTA EN EL VALLE", 58, HUESO, "cinzel-700", 1, 0, 4)
	texto(Vector2(m, 174), "Pasaron %d días" % int(Estado.fuera), 40, ORO, "rajdhani-700", 1)
	var an := minf((_x1 - _x0 - 32) / 2, 900)
	var a := Rect2(m - an - 16, 214, an, 610)
	var b := Rect2(m + 16, 214, an, 610)
	for r in [a, b]:
		placa(r, Color(0.05, 0.042, 0.035, 0.94), Color(HUESO, 0.3), 3, 28)
	# en qué iba y qué le falta
	var h = juego.historia
	var ta: Array = h.tarea()
	var x := a.position.x + 44
	var w := an - 88
	_titulo(Vector2(x, 284), "IBAS EN")
	cabe(Vector2(x, 340), h.dato()[0], w, 38, Color(0.85, 0.81, 0.74), "barlow-500")
	var y := 400 + parrafo(Vector2(x, 396), ta[0], w, 46, HUESO, "rajdhani-700")
	_titulo(Vector2(x, y + 40), "CÓMO SEGUIR")
	y += 92 + parrafo(Vector2(x, y + 96), ta[1] if ta[1] != "" else ("Sigue el rombo dorado de la brújula" if h.marca() != null else "Nada urgente. Explora y termina los encargos que quieras"), w, 38, Color(0.88, 0.85, 0.78), "barlow-500")
	var id: String = Estado.partida.sigue
	if id != "" and Estado.partida.encargos.has(id) and y < 760:
		var e: Array = h.ENCARGOS[id]
		icono(e[1], Vector2(x + 18, y + 26), 40, Color(0.6, 0.9, 1.0))
		cabe(Vector2(x + 50, y + 38), e[2] + ("   %d / %d" % [h.hechos(id), e[3]] if e[3] > 1 else ""), w - 50, 38, Color(0.72, 0.92, 1.0))
	# lo que menos usó
	x = b.position.x + 44
	_titulo(Vector2(x, 284), "LO QUE MENOS USASTE")
	for i in _tres.size():
		var c: Array = CONTROLES[_tres[i]]
		y = 390 + i * 160
		boton_chico(self, c[0], Vector2(x + 60, y), 58)
		cabe(Vector2(x + 146, y - 8), c[2] + ("" if Estado.tactil else "   (%s)" % c[1]), w - 146, 46, HUESO)
		cabe(Vector2(x + 146, y + 42), c[3], w - 146, 38, Color(0.85, 0.81, 0.74), "barlow-400")
	boton(Rect2(m - 380, 852, 760, 134), "Seguir jugando", "seguir", cerrar, true)

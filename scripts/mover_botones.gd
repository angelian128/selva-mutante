extends "res://scripts/panel_tactil.gd"
# Acomodar los controles: se arrastran con el dedo sobre el juego detenido. Si uno no cabe, regresa a donde estaba.

var _lug := {}        # como tactil._lugares: control -> cuánto se movió
var _que := ""        # el que se está arrastrando
var _dedo := -1
var _toma := Vector2.ZERO   # del centro del control al dedo
var _va := Vector2.ZERO     # por dónde va, en pantalla
var _mal := 0.0             # segundos que dura el aviso de que no cupo

func abrir_editor() -> void:
	_medir()
	_lug = juego.tactil._lugares.duplicate()
	_que = ""
	_dedo = -1
	_mal = 0.0
	_abre = 0.0
	visible = true
	juego.guia.visible = false  # vuelve sola al seguir jugando
	get_tree().paused = true

func cerrar() -> void:
	var g := {}
	for b in _lug:
		if _lug[b].length() > 0.5:
			g[b] = [snappedf(_lug[b].x, 0.1), snappedf(_lug[b].y, 0.1)]
	Estado.config.lugares = g
	Estado.guardar_config()
	visible = false
	juego.panel.abrir("CONTROLES")

func atras() -> void:
	cerrar()

func _todos() -> Array:
	return juego.tactil.BOTONES.keys() + ["palanca"]

func _process(d: float) -> void:
	super(d)
	_mal -= d

func _unhandled_input(e: InputEvent) -> void:
	if visible:
		if e.is_action_pressed("pausa") or e.is_action_pressed("ui_cancel"):
			cerrar()
		get_viewport().set_input_as_handled()

func _input(e: InputEvent) -> void:
	if not visible:
		return
	var T = juego.tactil
	if e is InputEventScreenTouch:
		if e.pressed and _dedo < 0 and _abre >= 1.0:
			var md := 12.0
			for b in _todos():
				var c: Vector2 = T.lugar(b, _lug.get(b, Vector2.ZERO))
				var d: float = e.position.distance_to(c) / T._u - T.radio(b)
				if d < md:
					md = d
					_que = b
					_toma = c - e.position
			if md < 12.0:
				_dedo = e.index
				_va = e.position + _toma
				_mal = 0.0
				Estado.son("toque", -8)
			else:
				_evento(e)
		elif not e.pressed and e.index == _dedo:
			var l := _con(_va)
			if T.cabe(_que, l):
				_lug = l
				Estado.son("equipa", -6)
			else:
				_mal = 3.0
				Estado.son("no", -8)
			_dedo = -1
			_que = ""
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		if e.index == _dedo:
			_va = e.position + _toma
		get_viewport().set_input_as_handled()

func _con(p: Vector2) -> Dictionary:
	var l := _lug.duplicate()
	l[_que] = juego.tactil.movido(_que, p)
	return l

func _draw() -> void:
	zonas.clear()
	_esc = minf(size.y / 1080.0, size.x / 1920.0)
	_des = Vector2.ZERO
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.018, 0.015, 0.6 * _abre))
	var T = juego.tactil
	var u: float = T._u
	for b in _todos():
		if b == _que:
			var c: Vector2 = T.lugar(b, _lug.get(b, Vector2.ZERO))
			draw_arc(c, T.radio(b) * u, 0, TAU, 48, Color(HUESO, 0.35), 2 * u, true)  # de dónde salió
		else:
			_control(b, T.lugar(b, _lug.get(b, Vector2.ZERO)), 1.0)
	if _que != "":
		var bien: bool = T.cabe(_que, _con(_va))
		draw_arc(_va, (T.radio(_que) + 5) * u, 0, TAU, 48, VERDE if bien else ROJO, 4 * u, true)
		_control(_que, _va, 1.0 if bien else 0.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _esc)
	var m := (_x0 + _x1) / 2
	placa(Rect2(m - 520, 24, 1040, 250), Color(0.05, 0.042, 0.035, 0.95), Color(HUESO, 0.3), 3, 28)
	cabe(Vector2(m, 84), "Ahí no cabe: regresó a su lugar" if _mal > 0 else "Arrastra cada botón a donde te acomode", 980, 44, ROJO if _mal > 0 else HUESO, "rajdhani-700", 1)
	if _lug.is_empty():
		placa(Rect2(m - 490, 124, 520, 124), Color(0.05, 0.042, 0.035, 0.8), Color(HUESO, 0.15))
		texto(Vector2(m - 230, 200), "Dejar como estaba", 42, APAGADO, "rajdhani-700", 1)
	else:
		boton(Rect2(m - 490, 124, 520, 124), "Dejar como estaba", "reiniciar", func():
			_lug = {}
			_mal = 0.0
			Estado.son("equipa", -6))
	boton(Rect2(m + 54, 124, 436, 124), "Listo", "listo", cerrar, true)

func _control(b: String, c: Vector2, a: float) -> void:
	var r: float = juego.tactil.radio(b) * juego.tactil._u
	if b == "palanca":
		boton_grande(self, "palanca", c, r, a)
		boton_chico(self, "perilla", c, r * 0.41, a)
	elif b == "fuego":
		boton_grande(self, "arco", c, r, a)
	else:
		boton_chico(self, "machete" if b == "cambiar" else juego.tactil.BOTONES[b][3], c, r, a)

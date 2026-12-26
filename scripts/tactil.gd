extends Control
# Controles para tocar: palanca a la izquierda, cámara a la derecha y botones. Se quitan solos si usas teclado, ratón o control.

const ORO := Color(0.95, 0.76, 0.3)
const HUESO := Color(0.96, 0.94, 0.88)
# botón: [desde la derecha, desde abajo, radio, dibujo, acción]; medidas en puntos de pantalla
const BOTONES := {"fuego": [96, 98, 43, "", ""], "saltar": [34, 40, 25, "saltar", "saltar"], "esquivar": [164, 42, 26, "correr", "esquivar"], "agacharse": [34, 156, 25, "agachado", "agacharse"],
	"cambiar": [92, 180, 25, "", "cambiar"], "instinto": [177, 102, 25, "ojo", "instinto"], "curar": [222, 38, 24, "curar", "curar"], "trampa": [150, 158, 24, "trampa", "trampa"], "rugir": [208, 152, 23, "craneo", "rugir"]}
const PALANCA := [78, 82, 46]  # lo mismo, pero desde la izquierda
# arriba, de derecha a izquierda: dibujo y página que abre
const ARRIBA := [["engrane", "MISIONES"], ["mapa", "MAPA"], ["rama", "HABILIDADES"], ["mochila", "INVENTARIO"]]

var juego
var _u := 1.0
var _lugares := {}      # lo que el jugador movió, si cabe en esta pantalla
var _m := Vector4.ZERO  # izquierda, arriba, derecha, abajo
var _dedos := {}        # dedo -> [qué, dónde empezó, dónde va]
var _palanca := Vector2.ZERO
var _t_fuego := -1.0
var _soltar := []       # [acción, segundos]
var _pildoras := []     # [Rect2, acción]
var _letrero := Rect2()
var _corre := false
var _estado := []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(_medir)
	Estado.cambio.connect(_medir)
	_medir.call_deferred()

func _medir() -> void:
	# _u: cuánto mide un punto de pantalla (como los de iOS) en las unidades del juego
	# el ajuste "Tamaño de los botones" agranda todo junto, así nada se encima
	var o := Lienzo.orillas()
	var k: float = Estado.config.botones / 100.0
	_m = o[0] / k
	_u = clampf(size.y / o[1], size.y / 900.0, size.y / 330.0) * k
	_lugares = {}
	var g = Estado.config.lugares
	if g is Dictionary:
		for b in g:
			if (BOTONES.has(b) or b == "palanca") and g[b] is Array and g[b].size() == 2:
				_lugares[b] = Vector2(g[b][0], g[b][1])
	# en otra pantalla, o con otro tamaño, puede que ya no quepan así: entonces van donde siempre
	if not _lugares.keys().all(func(b): return cabe(b, _lugares)):
		_lugares = {}

func margen() -> Vector2:
	return Vector2(_m.x, _m.y) * _u

func activo() -> bool:
	return Estado.tactil and juego.listo and not juego.panel.visible and not juego.decision.visible and not juego.mover.visible

func _jugando() -> bool:
	return activo() and juego.jugador.libre and not juego.hud.ocupado() and not juego.hud.cine and not juego.hud.caido

func _donde(b: String) -> Vector2:
	return lugar(b, _lugares.get(b, Vector2.ZERO))

func radio(b: String) -> float:
	return (PALANCA if b == "palanca" else BOTONES[b])[2]

func lugar(b: String, mueve: Vector2) -> Vector2:
	# siempre se calcula como diestro; el modo zurdo es lo mismo en espejo
	var zurdo: bool = Estado.config.zurdo
	var t := size / _u
	var p: Vector2
	if b == "palanca":
		p = Vector2((_m.z if zurdo else _m.x) + PALANCA[0], t.y - _m.w - PALANCA[1])
	else:
		p = Vector2(t.x - ((_m.x if zurdo else _m.z) - 6 + BOTONES[b][0]), t.y - (_m.w - 4 + BOTONES[b][1]))
	p += mueve
	if zurdo:
		p.x = t.x - p.x
	return p * _u

func movido(b: String, p: Vector2) -> Vector2:
	# al revés: cuánto hay que mover ese control para que quede en p
	var d := (p - lugar(b, Vector2.ZERO)) / _u
	return Vector2(-d.x if Estado.config.zurdo else d.x, d.y)

func cabe(b: String, l: Dictionary) -> bool:
	# dentro de la pantalla, sin tocar otro control, ni la misión, ni la franja donde salen las frases
	var p := lugar(b, l.get(b, Vector2.ZERO)) / _u
	var r := radio(b)
	var t := size / _u
	var techo := _m.y + 50.0
	if (p.x < t.x * 0.5) != Estado.config.zurdo:
		techo = t.y * 0.41  # ahí arriba está la misión
	if b == "palanca":
		techo = maxf(techo, minf(t.y * 0.56, t.y - _m.w - PALANCA[1] - r - 1))
	if p.x - r < _m.x or p.x + r > t.x - _m.z or p.y + r > t.y - _m.w - 4 or p.y - r < techo:
		return false
	for o in BOTONES.keys() + ["palanca"]:
		if o != b and p.distance_to(lugar(o, l.get(o, Vector2.ZERO)) / _u) < r + radio(o) + 5:
			return false
	var h := hueco(l)
	var h0 := hueco({})
	return h.y - h.x >= minf(240.0 * _u, h0.y - h0.x) - 1.0

func _hay(b: String) -> bool:
	match b:
		"curar": return Estado.partida.inv.vendas > 0 or Estado.partida.inv.carne > 0 or Estado.partida.inv.hierba > 0 or juego.historia.paso() == 3
		"trampa": return Estado.partida.inv.trampas > 0
		"rugir": return Estado.tiene("rugido") if Estado.HABILIDADES.has("rugido") else false
	return true

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and not Estado.tactil:
		Estado.tactil = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif Estado.tactil and ((e is InputEventKey and e.pressed) or e is InputEventJoypadButton or (e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION)):
		Estado.tactil = false
		_limpiar()
		if not juego.panel.visible:
			juego.atrapar_raton()
	if e is InputEventScreenTouch:
		if e.pressed:
			if activo():
				_toca(e.index, e.position)
				get_viewport().set_input_as_handled()
		elif _dedos.has(e.index):
			_levanta(e.index)
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		var q: Array = _dedos[e.index]
		if q[0] == "palanca":
			q[2] = e.position
		elif q[0] in ["ver", "fuego"]:
			juego.jugador.tocar_camara((e.position - q[2]) / _u)
			q[2] = e.position
		get_viewport().set_input_as_handled()

func _toca(i: int, p: Vector2) -> void:
	if juego.hud.ocupado():
		juego.hud.tocar()
		return
	for q in _pildoras:
		if q[0].grow(8 * _u if q[0].size.x > 50 * _u else 1.5 * _u).has_point(p):
			_dedos[i] = ["nada", p, p]
			q[1].call()
			return
	if not _jugando():
		return
	var mejor := ""
	var md := 1e9
	for b in BOTONES:
		var d: float = p.distance_to(_donde(b)) / _u - BOTONES[b][2]
		if _hay(b) and d < 9.0 and d < md:
			md = d
			mejor = b
	if mejor == "fuego":
		_dedos[i] = ["fuego", p, p]
		_t_fuego = 0.0
		Input.action_press("apuntar" if juego.jugador.arma == 1 else "atacar")
	elif mejor != "":
		_dedos[i] = [mejor, p, p]
		Input.action_press(BOTONES[mejor][4])
		_soltar.append([BOTONES[mejor][4], 0.1])
	elif (p.x > size.x * 0.58) if Estado.config.zurdo else (p.x < size.x * 0.42):
		_dedos[i] = ["palanca", Vector2(clampf(p.x, (_m.x + 50) * _u, size.x - (_m.z + 50) * _u), minf(p.y, size.y - 50 * _u)), p]
	else:
		_dedos[i] = ["ver", p, p]

func _levanta(i: int) -> void:
	if _dedos[i][0] == "fuego":
		_disparar()
	_dedos.erase(i)

func _disparar() -> void:
	if juego.jugador.arma == 1 and Input.is_action_pressed("apuntar") and Estado.partida.inv.flechas > 0:
		# un toque rápido también dispara, con el arco apenas tensado
		Input.action_press("atacar")
		_soltar.append(["atacar", 0.14])
		_soltar.append(["apuntar", 0.4])
	else:
		Input.action_release("atacar")
		Input.action_release("apuntar")
	_t_fuego = -1.0

func _limpiar() -> void:
	_dedos.clear()
	for s in _soltar:
		Input.action_release(s[0])
	_soltar.clear()
	_palanca = Vector2.ZERO
	for a in ["adelante", "atras", "izquierda", "derecha", "correr", "atacar", "apuntar"]:
		Input.action_release(a)

func _process(d: float) -> void:
	# primero, para que ningún botón se quede apretado al abrirse un menú
	for s in _soltar.duplicate():
		s[1] -= d
		if s[1] <= 0:
			Input.action_release(s[0])
			_soltar.erase(s)
	visible = activo()
	if not visible:
		if not _dedos.is_empty():
			_limpiar()
		return
	if not _jugando() and not _dedos.is_empty():
		_limpiar()
	if _t_fuego >= 0:
		_t_fuego += d
	var v := Vector2.ZERO
	for i in _dedos:
		var q: Array = _dedos[i]
		if q[0] == "palanca":
			v = (q[2] - q[1]) / (44.0 * _u)
			if v.length() > 1.5:
				q[1] = q[2] - v.normalized() * 1.5 * 44.0 * _u  # la palanca sigue al dedo
	if v != Vector2.ZERO or _palanca != Vector2.ZERO:
		_corre = v.length() > 1.12 and v.y < 0.1
		_palanca = v.limit_length(1.0)
		var w := _palanca if _palanca.length() > 0.16 else Vector2.ZERO
		for q in [["izquierda", -w.x], ["derecha", w.x], ["adelante", -w.y], ["atras", w.y]]:
			if q[1] > 0.02:
				Input.action_press(q[0], q[1])
			else:
				Input.action_release(q[0])
		if _corre:
			Input.action_press("correr")
		else:
			Input.action_release("correr")
	# los botones solo se vuelven a dibujar si algo cambió: hacerlo en cada cuadro gastaba mucho procesador
	var j = juego.jugador
	var h = juego.hud
	var k: Dictionary = juego.cerca if juego.cerca != null else {}
	var e := [_lugares, Estado.config.zurdo, _dedos.keys(), _dedos.values().map(func(q): return q[0]), _m, _palanca, _corre, _u, size, j.arma, j.agachado, j.libre, snappedf(j.tension, 0.05), snappedf(juego.instinto / juego.instinto_max, 0.05), Estado.partida.inv.hash(), Estado.partida.puntos, k.get("que", ""), k.get("texto", ""), h.ocupado(), h.cine, h.caido, h.cargando >= 0, juego.historia.pide(), Time.get_ticks_msec() / 300 % 2 if juego.historia.pide() != "" else 0]
	if e != _estado:
		_estado = e
		queue_redraw()

func _boton(n: String, c: Vector2, r: float, on := false, a := 1.0) -> void:
	if on:
		r *= 0.95
	Lienzo.boton_chico(self, n, c, r, a)
	if on:
		_grande("aro", c, r)

func _grande(n: String, c: Vector2, r: float, a := 1.0) -> void:
	Lienzo.boton_grande(self, n, c, r, a)

func _arriba(i: int) -> Vector2:
	return Vector2(size.x - (_m.z + 20 + 47 * i) * _u, (_m.y + 22) * _u)

func _centro_palanca() -> Vector2:
	return _donde("palanca")

func hueco(l := _lugares) -> Vector2:
	# franja libre entre los controles de un lado y los del otro, para que ninguna frase quede debajo
	var h := Vector2(0, size.x)
	for b in BOTONES.keys() + ["palanca"]:
		var x := lugar(b, l.get(b, Vector2.ZERO)).x
		var r := (radio(b) + 10) * _u
		if x < size.x / 2:
			h.x = maxf(h.x, x + r)
		else:
			h.y = minf(h.y, x - r)
	return h

func ancla(n: String) -> Array:
	# [centro, radio] de un control, para que la guía lo señale; vacío si ahora no se ve
	if n == "palanca":
		return [_centro_palanca(), PALANCA[2] * _u]
	if n == "ver":
		return [Vector2(size.x * (0.37 if Estado.config.zurdo else 0.63), size.y * 0.42), 24 * _u]
	if n == "letrero":
		return [_letrero.get_center(), _letrero.size.y / 2] if _letrero.has_area() else []
	for i in ARRIBA.size():
		if ARRIBA[i][0] == n:
			return [_arriba(i), 20 * _u]
	return [_donde(n), BOTONES[n][2] * _u] if BOTONES.has(n) and _hay(n) else []

func _pildora(s: String, c: Vector2, col: Color, f: Callable) -> void:
	var fu := Lienzo.fuente("rajdhani-700")
	var t := int(17 * _u)
	var w := fu.get_string_size(s, 0, -1, t).x + 54 * _u
	# un letrero largo no tapa los botones; si no cabe, prefiere pisar la palanca
	var h := hueco() + Vector2(-2, 2) * _u
	c.x = maxf(c.x, h.x + w / 2) if Estado.config.zurdo else minf(c.x, h.y - w / 2)
	var r := Rect2(c - Vector2(w / 2, 19 * _u), Vector2(w, 38 * _u))
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.09, 0.095, 0.085, 0.86)
	e.border_color = Color(HUESO, 0.85)
	e.set_border_width_all(int(1.5 * _u))
	e.set_corner_radius_all(int(19 * _u))
	draw_style_box(e, r)
	# rombo de color, como los del botón grande
	var ro := Vector2(r.position.x + 21 * _u, c.y)
	draw_colored_polygon(PackedVector2Array([ro - Vector2(0, 7 * _u), ro + Vector2(5.5 * _u, 0), ro + Vector2(0, 7 * _u), ro - Vector2(5.5 * _u, 0)]), col)
	draw_string(fu, Vector2(r.position.x + 35 * _u, c.y + t * 0.33), s, 0, -1, t, HUESO)
	_pildoras.append([r, f])
	_letrero = r

func _draw() -> void:
	_pildoras.clear()
	_letrero = Rect2()
	if juego.hud.ocupado() or juego.hud.cine or juego.hud.caido or juego.hud.cargando >= 0:
		return
	var fu := Lienzo.fuente("rajdhani-700")
	# palanca
	var c := _centro_palanca()
	for i in _dedos:
		if _dedos[i][0] == "palanca":
			c = _dedos[i][1]
	_grande("palanca", c, 46 * _u, 0.9)
	if _corre and _palanca != Vector2.ZERO:
		_grande("aro", c, 46 * _u)
	_boton("perilla", c + _palanca * 40 * _u, 19 * _u, false, 0.8 if _palanca == Vector2.ZERO else 1.0)
	# botones
	var j = juego.jugador
	var pide: String = juego.historia.pide()
	var usados := _dedos.values().map(func(q): return q[0])
	for b in BOTONES:
		if not _hay(b):
			continue
		var p := _donde(b)
		var r: float = BOTONES[b][2] * _u
		var on: bool = b in usados or (b == "agacharse" and j.agachado) or (b == "instinto" and juego.instinto > 0)
		if b == "fuego":
			_grande("arco" if j.arma == 1 else "machete", p, r * (0.96 if on else 1.0))
			if j.tension > 0:
				draw_arc(p, r + 3 * _u, -PI / 2, -PI / 2 + TAU * j.tension, 48, ORO if j.tension >= 1 else HUESO, 5 * _u, true)
		elif b == "cambiar":
			_boton("machete" if j.arma == 1 else "arco", p, r, on)
		else:
			_boton(BOTONES[b][3], p, r, on)
		if b == "instinto" and juego.instinto > 0:
			# cuánto le queda al instinto
			draw_arc(p, r + 4 * _u, -PI / 2, -PI / 2 + TAU * juego.instinto / juego.instinto_max, 40, ORO, 3 * _u, true)
		if b == "curar" and pide == "curar":
			_llama(p, r)
		var n := -1
		match b:
			"fuego": n = Estado.partida.inv.flechas if j.arma == 1 else -1
			"curar": n = Estado.partida.inv.vendas if Estado.partida.inv.vendas > 0 else (Estado.partida.inv.carne if Estado.partida.inv.carne > 0 else Estado.partida.inv.hierba)
			"trampa": n = Estado.partida.inv.trampas
		if n >= 0:
			var tn := int(15 * _u)
			var pn := p + Vector2(r * 0.78, r * 0.74)
			var an := maxf(fu.get_string_size(str(n), 0, -1, tn).x + 8 * _u, 17 * _u)
			draw_rect(Rect2(pn - Vector2(an / 2, 9 * _u), Vector2(an, 18 * _u)), Color(0.07, 0.075, 0.065, 0.88))
			draw_string(fu, pn + Vector2(-an / 2, 5.5 * _u), str(n), HORIZONTAL_ALIGNMENT_CENTER, an, tn, HUESO if n > 0 else Color(1, 0.35, 0.25))
	# arriba a la derecha
	for i in ARRIBA.size():
		var p := _arriba(i)
		var pag: String = ARRIBA[i][1]
		_boton(ARRIBA[i][0], p, 20 * _u)
		if pag == "INVENTARIO" and pide in ["vendas", "antidoto"]:
			_llama(p, 20 * _u)
		if pag == "HABILIDADES" and Estado.partida.puntos > 0:
			# cuántos puntos hay por gastar
			var q := p + Vector2(15, 14) * _u
			draw_circle(q, 9 * _u, ORO)
			draw_string(fu, q + Vector2(-9, 4.7) * _u, str(Estado.partida.puntos), HORIZONTAL_ALIGNMENT_CENTER, 18 * _u, int(14 * _u), Color(0.1, 0.08, 0.05))
		_pildoras.append([Rect2(p - Vector2.ONE * 22 * _u, Vector2.ONE * 44 * _u), func(): juego.panel.abrir(pag)])
	# usar
	if juego.cerca != null and j.libre:
		var k: Dictionary = juego.cerca
		var s: String = "Recoger " + Estado.RECURSOS[k.que][0].to_lower() if k.has("que") else k.texto
		var p := Vector2(size.x * 0.5, size.y - (_m.w + 36) * _u)
		_pildora(s, p, ORO, _accion.bind("usar"))

func _llama(c: Vector2, r: float) -> void:
	# late alrededor del botón que pide la misión; si la guía ya lo está señalando, no hace falta
	if juego.guia.actual in ["venda", "curar", "antidoto"]:
		return
	var k := Time.get_ticks_msec() / 300 % 2
	draw_arc(c, r + (4 + 4 * k) * _u, 0, TAU, 40, Color(ORO, 1.0 - 0.35 * k), 3 * _u, true)

func _accion(a: String) -> void:
	Input.action_press(a)
	_soltar.append([a, 0.1])

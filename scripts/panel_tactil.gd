extends "res://scripts/panel.gd"
# Los mismos menús, acomodados para el dedo: letra que se lee en un celular, botones de al menos 44 puntos
# y nada pegado a la orilla de abajo, donde el iPhone se queda con los toques. Con teclado o control se ve panel.gd.
# Aquí 1080 es siempre el alto de la pantalla: en un iPhone, 28 unidades son unos 10 puntos.

const VERDE := Color(0.6, 0.9, 0.65)
const ROJO := Color(1.0, 0.5, 0.38)
const AZUL := Color(0.6, 0.9, 1.0)
const LISTAS := ["GENERAL", "PANTALLA", "GRÁFICOS", "SONIDO", "CONTROLES", "GUÍA"]
const DONDE := {
	"madera": "Madera: ramas tiradas en el suelo, sobre todo bajo los árboles.",
	"piedra": "Piedra: montones grises en el suelo. Sirve para flechas y trampas.",
	"fibra": "Fibra: plantas amarillentas y altas. Tres hacen una venda.",
	"hierba": "Hierba curativa: mata azul. Cura un poco y se usa en el antídoto.",
	"carne": "Carne: sale de los animales que cazas. Tócala con la cruz para curarte.",
	"cuero": "Cuero: sale de los animales que cazas. Con él se hace equipo.",
	"muestra": "Muestra mutante: la dejan los mutantes y los nidos de cristal.",
	"flechas": "Flechas: se fabrican, y recuperas algunas al despojar un animal.",
	"vendas": "Vendas: se fabrican con 3 de fibra. Se usan con el botón de la cruz.",
	"trampas": "Trampas: se fabrican. Ponlas en el camino de un animal.",
	"antidoto": "Antídoto: una sola dosis. Tú decides para quién.",
}
# qué hace cada control: dibujo, nombre y cómo se usa
const GUIA := [
	["palanca", "Caminar y correr", "Arrastra a la izquierda. A fondo, corres."],
	["", "Mirar", "Arrastra en cualquier parte de la derecha."],
	["arco", "Arco", "Mantén para tensar, arrastra para apuntar y suelta."],
	["machete", "Machete", "Toca para golpear. El tercer golpe pega más."],
	["correr", "Esquivar", "Tócalo cuando un animal brille en rojo."],
	["agachado", "Agacharse", "Los animales tardan más en notarte."],
	["ojo", "Instinto", "Hace brillar huellas y animales cercanos."],
	["curar", "Curarse", "Usa una venda. Si no hay, carne o hierba."],
	["trampa", "Trampa", "Sale cuando llevas una. Atrapa al que la pise."],
	["saltar", "Saltar", "También sirve para salir del agua."],
]

var _an := 1920.0     # ancho de la pantalla en unidades
var _x0 := 40.0       # orillas libres de la cámara y la barra del iPhone
var _x1 := 1880.0
var _y1 := 1040.0
var _leyendo := ""    # nota abierta
var _seguro := 0.0    # segundos para confirmar que sí quiere reasignar

func _ready() -> void:
	super()
	resized.connect(_medir)
	_medir.call_deferred()

func _medir() -> void:
	var o := orillas()
	_an = maxf(size.x / maxf(size.y, 1.0), 16.0 / 9.0) * 1080.0
	var pt: float = 1080.0 / o[1]
	_x0 = maxf(o[0].x * pt, 40)
	_x1 = _an - maxf(o[0].z * pt, 40)
	_y1 = 1080 - maxf(o[0].w * pt, 30)

func abrir(p: String) -> void:
	_medir()
	_leyendo = ""
	_dijo[1] = 0.0
	super(p)

func atras() -> void:
	if _leyendo != "":
		_leyendo = ""
		Estado.son("cierra", -8)
	else:
		super()

func _process(d: float) -> void:
	super(d)
	_seguro -= d

func _input(e: InputEvent) -> void:
	# el toque se toma aquí, antes que nadie: ningún otro letrero de la pantalla puede quedárselo
	if visible and Estado.tactil and e is InputEventScreenTouch:
		if e.pressed and _abre >= 1.0:
			_evento(e)
		get_viewport().set_input_as_handled()

func _ir(p: String) -> void:
	_leyendo = ""
	_dijo[1] = 0.0
	super(p)

func _ajustes(op: String) -> Array:
	if op == "GUÍA":
		return []
	return super(op).map(func(a): return [a[0], a[1], ["60", "30"] if a[0] == "limite" and Estado.movil else a[2], {"limite": "Con 30 el teléfono trabaja la mitad, se calienta menos y dura más la batería.\nCon 60 se mueve más suave, pero calienta más.", "contador": a[3].replace(" (también con F3)", ""), "sensibilidad": "Qué tan rápido gira la cámara al arrastrar el dedo."}.get(a[0], a[3])]) if Estado.tactil else super(op)

func _draw() -> void:
	if not Estado.tactil:
		if _op == "GUÍA":
			_op = "CONTROLES"
		_marco = Rect2(545, 128, 850, 850)
		super()
		return
	zonas.clear()
	_esc = minf(size.y / 1080.0, size.x / 1920.0)
	_des = Vector2.ZERO
	draw_set_transform(_des, 0.0, Vector2.ONE * _esc)
	fondo("roca.webp", Color(1.25, 1.18, 1.1))
	# orillas oscuras para que el centro resalte
	var n := Color(0, 0, 0, 0)
	var o := Color(0, 0, 0, 0.6)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(420, 0), Vector2(420, 1080), Vector2(0, 1080)]), PackedColorArray([o, n, n, o]))
	draw_polygon(PackedVector2Array([Vector2(_an - 420, 0), Vector2(_an, 0), Vector2(_an, 1080), Vector2(_an - 420, 1080)]), PackedColorArray([n, o, o, n]))
	if _config:
		_pestanas(LISTAS, _op)
		if _op == "GUÍA":
			_guia_dedo()
		else:
			_config_dedo()
	elif pag == "HABILIDADES" and _camino >= 0:
		_constelacion_dedo()
	else:
		_pestanas(PAGINAS, pag)
		match pag:
			"INVENTARIO": _inventario_dedo()
			"HABILIDADES": _caminos_dedo()
			"MAPA": _mapa_dedo()
			"MISIONES": _misiones_dedo()
			"BESTIARIO": _bestiario_dedo()
	if _leyendo != "":
		_nota_dedo()
	_cerrar_dedo()
	if _abre < 1:
		todo(Color(0, 0, 0, 1 - _abre))

# ---------- piezas ----------
func placa(r: Rect2, relleno: Color, borde := Color.TRANSPARENT, g := 3.0, k := 20.0) -> void:
	# tablilla con las esquinas cortadas, como el marco de la vida
	var a := r.position
	var b := r.end
	var v := PackedVector2Array([a + Vector2(k, 0), Vector2(b.x - k, a.y), Vector2(b.x, a.y + k), b - Vector2(0, k), b - Vector2(k, 0), Vector2(a.x + k, b.y), Vector2(a.x, b.y - k), a + Vector2(0, k)])
	draw_colored_polygon(v, relleno)
	if borde.a > 0:
		v.append(v[0])
		draw_polyline(v, borde, g, true)

func cabe(p: Vector2, s: String, ancho: float, tam: int, c: Color, f := "rajdhani-700", al := 0) -> void:
	# achica la letra solo si no cabe
	var w := fuente(f).get_string_size(s, 0, -1, tam).x
	texto(p, s, int(tam * minf(1.0, ancho / w)) if w > 0 else tam, c, f, al)

func boton(r: Rect2, s: String, id: String, f: Callable, fuerte := false, c := HUESO) -> void:
	zona(r, id, f)
	placa(r, Color(0.86, 0.6, 0.2) if fuerte else Color(0.1, 0.085, 0.07, 0.92), Color(1, 0.9, 0.65) if fuerte else Color(HUESO, 0.5))
	cabe(r.get_center() + Vector2(0, 14), s, r.size.x - 40, 42, Color(0.1, 0.07, 0.03) if fuerte else c, "rajdhani-700", 1)

func _pestanas(l: Array, act: String) -> void:
	draw_rect(Rect2(0, 0, _an, 144), Color(0, 0, 0, 0.88))
	draw_rect(Rect2(0, 144, _an, 2), Color(ORO, 0.35))
	var fu := fuente("rajdhani-700")
	var largo := 0.0
	for p in l:
		largo += fu.get_string_size(p, 0, -1, 40).x
	var hueco: float = clampf((_x1 - 290 - _x0 - largo) / l.size(), 10, 90)
	var x := _x0
	for p in l:
		var w := fu.get_string_size(p, 0, -1, 40).x
		zona(Rect2(x - hueco / 2, 0, w + hueco, 146), "p_" + p, _ir.bind(p))
		texto(Vector2(x, 90), p, 40, Color.WHITE if p == act else Color(0.7, 0.66, 0.58))
		if p == act:
			imagen("linea.png", Rect2(x - 8, 102, w + 16, 24), ORO)
			rombo(Vector2(x + w / 2, 145), 10, ORO)
		if p == "HABILIDADES" and Estado.partida.puntos > 0:
			draw_circle(Vector2(x + w + 14, 46), 23, ORO)
			texto(Vector2(x + w + 14, 58), str(Estado.partida.puntos), 34, Color(0.1, 0.07, 0.03), "rajdhani-700", 1)
		x += w + hueco

func _cerrar_dedo() -> void:
	# arriba a la derecha, grande y siempre en el mismo lugar
	var vuelve: bool = _leyendo != "" or (_config and not solo_config) or (_camino >= 0 and pag == "HABILIDADES" and not _config)
	var r := Rect2(_x1 - 250, 20, 250, 106)
	zona(Rect2(r.position.x - 14, 0, _an - r.position.x + 14, 150), "atras", atras)
	placa(r, Color(0.42, 0.25, 0.13), ORO)
	var c := r.position + Vector2(48, 53)
	if vuelve:
		draw_polyline(PackedVector2Array([c + Vector2(9, -18), c + Vector2(-9, 0), c + Vector2(9, 18)]), HUESO, 7, true)
	else:
		draw_line(c - Vector2(15, 15), c + Vector2(15, 15), HUESO, 7, true)
		draw_line(c + Vector2(-15, 15), c + Vector2(15, -15), HUESO, 7, true)
	texto(r.position + Vector2(82, 68), "Volver" if vuelve else "Cerrar", 44, HUESO)

func _titulo(p: Vector2, s: String) -> void:
	rombo(p + Vector2(10, -13), 9, ORO)
	texto(p + Vector2(34, 0), s, 40, ORO, "rajdhani-700", 0, 0, 3)

# ---------- mochila ----------
func _inventario_dedo() -> void:
	_titulo(Vector2(_x0, 210), "MOCHILA")
	var lado := clampf((_x1 - _x0) * 0.09, 146, 180)
	var i := 0
	for k in Estado.RECURSOS:
		var n: int = Estado.partida.inv.get(k, 0)
		var r := Rect2(_x0 + (i % 4) * (lado + 12), 236 + (i / 4) * 202, lado, 190)
		zona(r, "q_" + k, func():
			_dijo = [DONDE[k], 6.0, true]
			Estado.son("toque", -8))
		placa(r, Color(0.17, 0.125, 0.09, 0.95) if n > 0 else Color(0.075, 0.06, 0.05, 0.85), Color(HUESO, 0.28 if n > 0 else 0.1), 2, 14)
		icono(Estado.RECURSOS[k][1], r.position + Vector2(lado / 2, 80), 92, (Color(0.75, 0.5, 1.0) if k == "muestra" else (Color(0.5, 0.95, 0.65) if k in ["antidoto", "hierba"] else HUESO)) if n > 0 else Color(1, 1, 1, 0.2))
		cabe(r.position + Vector2(lado / 2, 170), Estado.RECURSOS[k][0].get_slice(" ", 0), lado - 14, 32, HUESO if n > 0 else APAGADO, "barlow-500", 1)
		if n > 0:
			texto(r.position + Vector2(lado - 12, 42), str(n), 42, ORO, "rajdhani-700", 2)
		i += 1
	# premios de los encargos; lo que se fabrica ya dice "Lo llevas puesto" en su receta
	var equipo := []
	for id in Estado.REGALOS:
		var g: Array = Estado.REGALOS[id]
		equipo.append([id, g[0], g[1], g[2]])
	texto(Vector2(_x0, 894), "Premios de encargos", 34, APAGADO)
	var paso := minf((4 * lado + 36) / equipo.size(), lado + 12)
	i = 0
	for q in equipo:
		var t: bool = Estado.lleva(q[0])
		var c := Vector2(_x0 + paso * (i + 0.5), 956)
		zona(Rect2(c - Vector2(paso / 2, 56), Vector2(paso, 118)), "w_" + q[0], func():
			_dijo = ["%s%s: %s" % [q[1], "" if t else " (aún no lo tienes)", q[3]], 6.0, true]
			Estado.son("toque", -8))
		draw_circle(c, 42, Color(0.075, 0.06, 0.05, 0.9))
		draw_arc(c, 42, 0, TAU, 40, ORO if t else Color(HUESO, 0.15), 2.5, true)
		icono(q[2], c, 54, ORO if t else Color(1, 1, 1, 0.16))
		i += 1
	# recetas
	var x := _x0 + 4 * lado + 36 + 56
	var an := (_x1 - x - 16) / 2
	_titulo(Vector2(x, 210), "FABRICAR")
	var pide: String = juego.historia.pide()
	i = 0
	for r in Estado.RECETAS:
		var ok: bool = Estado.puede_fabricar(r)
		var ya: bool = r[1] == 0 and Estado.lleva(r[0])
		var q := Rect2(x + (i / 4) * (an + 16), 236 + (i % 4) * 164, an, 152)
		zona(q, "r_" + r[0], _fabrica.bind(r))
		var toca: bool = pide == r[0]
		placa(q, Color(0.36, 0.23, 0.12) if ok else (Color(0.12, 0.15, 0.10) if ya else Color(0.085, 0.068, 0.055, 0.92)), Color(ORO, 0.65 + 0.35 * sin(reloj * 5)) if toca else Color(HUESO, 0.4 if ok else 0.12), 5 if toca else 2)
		icono(r[3], q.position + Vector2(66, 76), 88, ORO if ya else (HUESO if ok else APAGADO))
		var tx := q.position.x + 126
		cabe(Vector2(tx, q.position.y + 46), "%s%s" % [r[2], "  x%d" % r[1] if r[1] > 1 else ""], an - 140 - (180 if ok else 0), 40, HUESO if ok or ya else Color(0.75, 0.71, 0.64))
		cabe(Vector2(tx, q.position.y + 84), r[5], an - 140, 32, Color(0.82, 0.78, 0.7) if ok or ya else APAGADO, "barlow-400")
		if ya:
			texto(Vector2(tx, q.position.y + 130), "Lo llevas puesto", 34, ORO)
		else:
			for k in r[4]:
				var t: int = Estado.partida.inv.get(k, 0)
				var c := VERDE if t >= r[4][k] else ROJO
				icono(Estado.RECURSOS[k][1], Vector2(tx + 18, q.position.y + 119), 38, c)
				texto(Vector2(tx + 44, q.position.y + 131), "%d/%d" % [mini(t, 99), r[4][k]], 34, c)
				tx += 148
		if ok:
			# la tarjeta completa se toca; el letrero solo lo hace evidente
			var b := Rect2(q.end.x - 170, q.position.y + 8, 160, 50)
			placa(b, Color(0.86, 0.6, 0.2), Color.TRANSPARENT, 0, 12)
			texto(b.get_center() + Vector2(0, 12), "Fabricar", 35, Color(0.1, 0.07, 0.03), "rajdhani-700", 1)
		i += 1
	# qué pasó, o qué conviene tocar
	var s := "Toca un material para saber dónde está"
	var c := Color(0.8, 0.76, 0.68)
	if _dijo[1] > 0:
		s = _dijo[0]
		c = ORO if _dijo[2] else ROJO
	elif pide in ["vendas", "antidoto"]:
		s = "Toca " + ("Venda" if pide == "vendas" else "Antídoto") + " para fabricar"
		c = ORO
	var f := Rect2(x, 900, _x1 - x, 104)
	placa(f, Color(0, 0, 0, 0.55))
	var cura: bool = Estado.partida.inv.vendas > 0 and juego.jugador.vida < Estado.vida_max() - 1
	if cura:
		boton(Rect2(f.end.x - 330, 896, 330, 112), "Curarme ahora", "curarse", _curarse, true)
	cabe(Vector2(x + 34, 966), s, f.size.x - (400 if cura else 60), 38, c, "barlow-500")

func _curarse() -> void:
	cerrar()
	juego.curar()

# ---------- habilidades ----------
func _por_aprender(c: String) -> int:
	return Estado.HABILIDADES.keys().filter(func(id): return Estado.HABILIDADES[id][0] == c and Estado.puede_aprender(id)).size()

func _caminos_dedo() -> void:
	var an := (_x1 - _x0 - 3 * 20) / 4
	for i in 4:
		var c: Array = CAMINOS[i]
		var r := Rect2(_x0 + i * (an + 20), 176, an, _y1 - 176)
		var x := r.get_center().x
		var bloq: bool = c[0] == "mutacion" and not Estado.partida.mutacion
		var lista := _por_aprender(c[0])
		zona(r, "c_%d" % i, func():
			_camino = i
			_nodo = ""
			sobre = ""
			Estado.son("equipa", -6))
		placa(r, Color(0.05, 0.042, 0.035, 0.72), Color(ORO, 0.6 + 0.3 * sin(reloj * 4)) if lista > 0 else Color(HUESO, 0.18), 3, 28)
		var t := tex("pincel%d.png" % i)
		var w := 300.0
		var h := w * t.get_height() / t.get_width()
		draw_texture_rect(t, Rect2(x - w / 2, 480 - h / 2, w, h), false, Color(1, 1, 1, 0.3 if bloq else 0.85))
		brillo(Vector2(x, 350), 480, Color(c[3], 0.08 if bloq else 0.3))
		icono(c[2], Vector2(x, 350 + sin(reloj * 1.6 + i) * 4), 220, Color(0.95, 0.9, 0.8, 0.35 if bloq else 1.0))
		draw_rect(Rect2(r.position.x + 3, 510, an - 6, 230), Color(0.05, 0.042, 0.035, 0.55))
		cabe(Vector2(x, 558), c[1], an - 40, 50, HUESO, "rajdhani-700", 1)
		imagen("linea.png", Rect2(x - 130, 568, 260, 20), c[3])
		# una marca por habilidad: se ve de un vistazo cuánto falta
		var ids: Array = Estado.HABILIDADES.keys().filter(func(id): return Estado.HABILIDADES[id][0] == c[0])
		for k in ids.size():
			var p := Vector2(x + (k - (ids.size() - 1) / 2.0) * 44, 618)
			rombo(p, 14, c[3] if Estado.tiene(ids[k]) else Color(0, 0, 0, 0.6), HUESO if Estado.tiene(ids[k]) else APAGADO, 2.5)
		parrafo(Vector2(r.position.x + 28, 688), "Está en los nidos de cristal. Todavía no la has encontrado." if bloq else c[4].replace("\n", " "), an - 56, 34, Color(0.88, 0.85, 0.78), "barlow-400", HORIZONTAL_ALIGNMENT_CENTER)
		var s := "Bloqueada" if bloq else ("Ver camino" if lista == 0 else ("Puedes aprender 1" if lista == 1 else "Puedes elegir entre %d" % lista))
		var b := Rect2(r.position.x + 28, r.end.y - 108, an - 56, 82)
		placa(b, Color(0.86, 0.6, 0.2) if lista > 0 else Color(0.1, 0.085, 0.07, 0.95), Color.TRANSPARENT if lista > 0 else Color(HUESO, 0.35))
		cabe(b.get_center() + Vector2(0, 13), s, b.size.x - 30, 38, Color(0.1, 0.07, 0.03) if lista > 0 else (APAGADO if bloq else HUESO), "rajdhani-700", 1)

func _constelacion_dedo() -> void:
	var c: Array = CAMINOS[_camino]
	var col: Color = c[3]
	var mut: bool = c[0] == "mutacion"
	fondo("fondo_arbol.webp", Color(0.42, 0.42, 0.45))
	todo(Color(0, 0, 0, 0.35))
	var pos: Dictionary = NODOS_M if mut else NODOS
	var ficha := Rect2(_x1 - 690, 176, 690, _y1 - 176)
	var o := Vector2((_x0 + ficha.position.x - 40) / 2, 600)
	var ex := minf((ficha.position.x - 40 - _x0) / 2 - 120, 520) / 240.0
	var en := func(i: int) -> Vector2: return o + Vector2(pos[i].x * ex, pos[i].y * 1.2)
	brillo(o, 1150, Color(col, 0.20))
	for r in [410.0, 446.0]:
		draw_arc(o, r, 0, TAU, 96, Color(col, 0.16), 2, true)
	for k in 70:
		var q := Vector2(fmod(k * 173.7, ficha.position.x), fmod(k * 97.3, 1000.0) + 60)
		draw_circle(q, 1.2 + k % 3 * 0.6, Color(1, 1, 1, 0.12 + 0.12 * sin(reloj * 1.3 + k)))
	icono(c[2], o, 420, Color(col, 0.09))
	if _nodo == "" or Estado.HABILIDADES[_nodo][0] != c[0]:
		# de entrada, la primera que se pueda aprender
		_nodo = Estado.id_de(c[0], 1)
		for i in pos:
			if Estado.puede_aprender(Estado.id_de(c[0], i)):
				_nodo = Estado.id_de(c[0], i)
				break
	for i in pos:
		for p in ([1] if i == 2 else []) if mut else Estado.REQUIERE[i]:
			var med: bool = Estado.tiene(Estado.id_de(c[0], p))
			var on: bool = med and Estado.tiene(Estado.id_de(c[0], i))
			if on:
				draw_line(en.call(i), en.call(p), Color(col, 0.35), 18, true)
			draw_line(en.call(i), en.call(p), Color(1, 0.96, 0.85, 0.95 if on else (0.5 if med else 0.2)), 5.0 if on else 3.0, true)
			if med and not on:
				brillo(en.call(p).lerp(en.call(i), fmod(reloj * 0.6, 1.0)), 34, Color(ORO, 0.9))
	for i in pos:
		var id: String = Estado.id_de(c[0], i)
		var h: Array = Estado.HABILIDADES[id]
		var p: Vector2 = en.call(i)
		var fin: bool = i == 6 or (mut and i == 2)
		var r := 72.0 if fin else 62.0
		var tiene: bool = Estado.tiene(id)
		var libre: bool = Estado.desbloqueada(id)
		zona(Rect2(p - Vector2(100, 80), Vector2(200, 180)), "n_" + id, func():
			_nodo = id
			Estado.son("toque", -8))
		if tiene:
			brillo(p, r * 5, Color(col, 0.7))
		if _chispa > 0 and _nodo == id:
			draw_arc(p, r + (1 - _chispa) * 190, 0, TAU, 64, Color(ORO, _chispa), 7, true)
		var fon := Color(col.darkened(0.25), 1) if tiene else Color(0.05, 0.05, 0.06, 0.96)
		var bor := HUESO if tiene else (ORO if libre else APAGADO.darkened(0.3))
		if fin:
			rombo(p, r + 16, fon, bor, 4)
		else:
			draw_circle(p, r, fon)
			draw_arc(p, r, 0, TAU, 48, bor, 4, true)
		if _nodo == id:
			# la elegida: un segundo aro que respira
			brillo(p, r * 4.2, Color(ORO, 0.35))
			draw_arc(p, r + (30 if fin else 15) + 3 * sin(reloj * 4), 0, TAU, 56, ORO, 5, true)
		icono(h[3], p, r * 1.15, HUESO if tiene else (Color(0.9, 0.85, 0.75) if libre else Color(0.42, 0.41, 0.39)))
		if not libre:
			icono("padlock", p + Vector2(r * 0.74, -r * 0.74), 40, APAGADO)
		var ab := p.y + r + (56 if fin else 50)
		var la := fuente("rajdhani-700").get_string_size(h[4], 0, -1, 34).x
		draw_rect(Rect2(p.x - la / 2 - 8, ab - 28, la + 16, 38), Color(0.04, 0.035, 0.03, 0.8))
		texto(Vector2(p.x, ab), h[4], 34, ORO if _nodo == id else (HUESO if tiene or libre else APAGADO), "rajdhani-700", 1)
	texto(Vector2(_x0, 92), c[1], 62, HUESO, "cinzel-700", 0, 0, 5)
	imagen("linea.png", Rect2(_x0 - 6, 106, 460, 24), col)
	texto(Vector2(_x1 - 290, 88), "%d %s" % [Estado.partida.puntos, "punto" if Estado.partida.puntos == 1 else "puntos"], 44, ORO if Estado.partida.puntos > 0 else APAGADO, "rajdhani-700", 2)
	# ficha
	var h: Array = Estado.HABILIDADES[_nodo]
	var m := ficha.get_center().x
	placa(ficha, Color(0.03, 0.028, 0.026, 0.86), Color(col, 0.7), 3, 28)
	brillo(Vector2(m, 316), 420, Color(col, 0.4))
	icono(h[3], Vector2(m, 316), 176, HUESO)
	cabe(Vector2(m, 476), h[4], 620, 54, HUESO, "rajdhani-700", 1)
	imagen("linea.png", Rect2(m - 200, 490, 400, 22), col)
	parrafo(Vector2(ficha.position.x + 50, 566), h[5], 590, 40, Color(0.9, 0.87, 0.8), "barlow-400", HORIZONTAL_ALIGNMENT_CENTER)
	var b := Rect2(ficha.position.x + 50, ficha.end.y - 262, 590, 124)
	var falta: int = h[2] - Estado.partida.puntos
	if Estado.puede_aprender(_nodo):
		boton(b, "Aprender por %d %s" % [h[2], "punto" if h[2] == 1 else "puntos"], "aprender", func():
			if Estado.aprender(_nodo):
				_chispa = 1.0, true)
	else:
		var tx := "Aprendida"
		var tc := VERDE
		if not Estado.tiene(_nodo):
			tc = APAGADO
			if not Estado.desbloqueada(_nodo):
				tx = "Primero aprende la anterior" if not mut or Estado.partida.mutacion else "Rompe un nido de cristal para abrirla"
			else:
				tx = "Te %s %d %s. Ganas uno al subir de nivel" % ["falta" if falta == 1 else "faltan", falta, "punto" if falta == 1 else "puntos"]
		cabe(b.get_center() + Vector2(0, 14), tx, 600, 42, tc, "rajdhani-700", 1)
	if not Estado.partida.habilidades.is_empty():
		var rs := Rect2(ficha.position.x + 50, ficha.end.y - 122, 590, 100)
		boton(rs, "¿Seguro? Toca otra vez" if _seguro > 0 else "Recuperar todos mis puntos", "reasignar", func():
			if _seguro > 0:
				_seguro = 0.0
				Estado.reasignar()
			else:
				_seguro = 3.0
				Estado.son("toque", -8), false, ROJO if _seguro > 0 else Color(0.8, 0.76, 0.68))

# ---------- mapa ----------
func _mapa_dedo() -> void:
	var lado := _y1 - 176
	_marco = Rect2(_x1 - lado - 8, 172, lado, lado)
	_pinta_mapa()
	var an := _marco.position.x - 40 - _x0
	_titulo(Vector2(_x0, 210), "VIAJAR A UNA FOGATA")
	var camps: Dictionary = juego.historia.campamentos()
	var i := 0
	for id in camps:
		var c: Dictionary = camps[id]
		var r := Rect2(_x0 + (i % 2) * (an + 16) / 2, 240 + (i / 2) * 134, (an - 16) / 2, 118)
		if c.fuego:
			zona(r, "l_" + id, func():
				cerrar()
				juego.viajar(c.pos))
		placa(r, Color(0.36, 0.23, 0.12) if c.fuego else Color(0.075, 0.06, 0.05, 0.85), Color(HUESO, 0.4 if c.fuego else 0.1), 2)
		icono("campfire", r.position + Vector2(62, 59), 66, ORO if c.fuego else Color(1, 1, 1, 0.15))
		cabe(r.position + Vector2(112, 73), c.nombre if c.fuego else "Sin encontrar", r.size.x - 136, 40, HUESO if c.fuego else APAGADO)
		i += 1
	_titulo(Vector2(_x0, 696), "SEÑALES")
	var l := [["", "Tu misión", ORO], ["campfire", "Fogata encendida", ORO], ["crystal-growth", "Nido de cristal", Color(0.8, 0.5, 1)], ["*", "Agua que lastima", Color(0.55, 0.3, 0.72)], ["+", "Tu marca", MIA]]
	for k in l.size():
		var p := Vector2(_x0 + 28 + (k % 2) * (an + 16) / 2, 744 + (k / 2) * 62)
		if l[k][0] == "":
			rombo(p, 16, ORO)
		elif l[k][0] == "*":
			draw_rect(Rect2(p - Vector2(20, 14), Vector2(40, 28)), l[k][2])
		elif l[k][0] == "+":
			alfiler(p + Vector2(0, 22), 13)
		else:
			icono(l[k][0], p, 48, l[k][2])
		texto(p + Vector2(44, 13), l[k][1], 38, HUESO, "rajdhani-500")
	texto(Vector2(_x0 + 28 + (an + 16) / 2 - 20, 881), "Explorado: %d%%" % int(100.0 * Estado.partida.descubierto.size() / 1024.0), 38, ORO)
	cabe(Vector2(_x0, 942), "Toca el mapa para poner tu marca: la brújula te lleva." if Estado.partida.mia.is_empty() else "Toca tu marca para quitarla. Al llegar se quita sola.", an, 40, MIA, "barlow-500")
	cabe(Vector2(_x0, 994), "Camina para descubrir más. Las antenas abren zonas enteras.", an, 36, Color(0.8, 0.76, 0.68), "barlow-400")

# ---------- misiones ----------
func _misiones_dedo() -> void:
	var h = juego.historia
	var p: Array = h.dato()
	var ta: Array = h.tarea()
	var iz := (_x1 - _x0) * 0.42
	var pr := Rect2(_x0, 176, iz, 400)
	placa(pr, Color(0.05, 0.042, 0.035, 0.75), Color(ORO, 0.4), 2, 28)
	cabe(Vector2(_x0 + 36, 240), p[0], iz - 72, 40, ORO)
	var alto := parrafo(Vector2(_x0 + 36, 300), ta[0], iz - 72, 46, HUESO, "rajdhani-700")
	parrafo(Vector2(_x0 + 36, 306 + alto), ta[1], iz - 72, 36, Color(0.85, 0.81, 0.74))
	texto(Vector2(_x0 + 36, 548), "Nivel %d" % Estado.partida.nivel, 38, ORO)
	var m: int = Estado.xp_para(Estado.partida.nivel)
	draw_rect(Rect2(_x0 + 190, 528, iz - 230, 16), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(_x0 + 190, 528, (iz - 230) * Estado.partida.xp / m, 16), ORO)
	var i := 0
	for it in [["guardar", "Guardar", func():
			juego.guardar()
			_dijo = ["Guardada", 2.0, true]
			Estado.son("equipa", -4)], ["conf", "Ajustes", func():
			_config = true
			_op = "GENERAL"
			sobre = ""], ["guia", "Cómo se juega", func():
			_config = true
			_op = "GUÍA"
			sobre = ""], ["menu", "Salir al menú", func():
			if juego.jefe == null and not juego.jugador.muerto:
				juego.guardar()
			get_viewport().disable_3d = false
			get_tree().paused = false
			Engine.time_scale = 1.0
			get_tree().change_scene_to_file("res://main.tscn")]]:
		var s: String = "Partida guardada" if it[0] == "guardar" and _dijo[1] > 0 else it[1]
		boton(Rect2(_x0 + (i % 2) * (iz + 16) / 2, 600 + (i / 2) * 140, (iz - 16) / 2, 124), s, "m_" + it[0], it[2], false, ORO if s != it[1] else HUESO)
		i += 1
	cabe(Vector2(_x0 + 6, 926), "Se guarda solo cada rato y al avanzar la historia.", iz, 34, APAGADO, "barlow-400")
	# encargos y notas
	var x := _x0 + iz + 44
	var an := _x1 - x
	i = 0
	for q in [["ENCARGOS", "Encargos  %d / %d" % [Estado.partida.encargos_hechos.size(), h.ENCARGOS.size()]], ["NOTAS", "Notas  %d / %d" % [Estado.partida.notas.size(), h.NOTAS.size()]]]:
		var r := Rect2(x + i * (an + 12) / 2, 172, (an - 12) / 2, 120)
		zona(r, "l_" + q[0], func():
			_lista = q[0]
			_fila = ""
			Estado.son("pagina", -8))
		var act: bool = _lista == q[0]
		placa(r, Color(0.36, 0.23, 0.12) if act else Color(0.075, 0.06, 0.05, 0.85), ORO if act else Color(HUESO, 0.2), 3)
		texto(r.get_center() + Vector2(0, 14), q[1], 42, HUESO if act else APAGADO, "rajdhani-700", 1)
		i += 1
	i = 0
	# en tres columnas, para que cada botón siga del tamaño de un dedo
	var a3 := (an - 24) / 3
	if _lista == "NOTAS":
		for id in h.NOTAS:
			var t: bool = id in Estado.partida.notas
			var r := Rect2(x + (i % 3) * (a3 + 12), 304 + (i / 3) * 118, a3, 108)
			if t:
				zona(r, "t_" + id, func():
					_leyendo = id
					Estado.son("pagina", -4))
			placa(r, Color(0.2, 0.145, 0.1) if t else Color(0.075, 0.06, 0.05, 0.8), Color(HUESO, 0.35 if t else 0.08), 2)
			var titulo: String = h.NOTAS[id][0] if t else "Sin encontrar"
			# los títulos largos van en dos renglones
			if fuente("barlow-500").get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > a3 - 40:
				parrafo(r.position + Vector2(22, 46), titulo, a3 - 36, 34, HUESO, "barlow-500")
			else:
				texto(r.position + Vector2(22, 66), titulo, 36, HUESO if t else APAGADO, "barlow-500")
			i += 1
		return
	if not h.ENCARGOS.has(_fila):
		_fila = Estado.partida.sigue
	for id in h.ENCARGOS:
		var e: Array = h.ENCARGOS[id]
		var va: bool = Estado.partida.encargos.has(id)
		var hecho: bool = id in Estado.partida.encargos_hechos
		var r := Rect2(x + (i % 3) * (a3 + 12), 304 + (i / 3) * 138, a3, 126)
		if va or hecho:
			zona(r, "e_" + id, func():
				_fila = id
				if va:
					Estado.partida.sigue = id
				Estado.son("equipa", -6))
		placa(r, Color(0.2, 0.145, 0.1) if va or hecho else Color(0.075, 0.06, 0.05, 0.8), ORO if _fila == id else Color(HUESO, 0.3 if va or hecho else 0.08), 3 if _fila == id else 2)
		icono(e[1] if va or hecho else "uncertainty", r.position + Vector2(48, 63), 62, ORO if hecho else (AZUL if va else APAGADO.darkened(0.3)))
		cabe(r.position + Vector2(90, 56 if va or hecho else 75), e[0] if va or hecho else "Por descubrir", r.size.x - 104, 38, HUESO if va or hecho else APAGADO)
		if va or hecho:
			cabe(r.position + Vector2(90, 98), "Cumplido" if hecho else "%d / %d%s" % [h.hechos(id), e[3], "  ·  En la brújula" if Estado.partida.sigue == id else ""], r.size.x - 104, 33, ORO if hecho else AZUL, "rajdhani-500")
		i += 1
	var y := 744.0
	if Estado.partida.encargos.has(_fila) or _fila in Estado.partida.encargos_hechos:
		var e: Array = h.ENCARGOS[_fila]
		cabe(Vector2(x, y + 26), e[2], an, 42, AZUL)
		var a2 := parrafo(Vector2(x, y + 74), e[5], an, 35, HUESO)
		cabe(Vector2(x, y + 92 + a2), "Premio: " + e[4], an, 38, ORO)
	else:
		parrafo(Vector2(x, y + 26), "Los encargos son opcionales. Se descubren explorando, leyendo notas y hablando por la radio.", an, 36, Color(0.8, 0.76, 0.68))

func _nota_dedo() -> void:
	zonas.clear()
	todo(Color(0, 0, 0, 0.8))
	var n: Array = juego.historia.NOTAS[_leyendo]
	var an := minf(_x1 - _x0 - 300, 1400)
	var x := maxf(_x0, (_an - 300 - an) / 2)
	var tam := que_quepa(n[1], "barlow-500", an - 160, 800, letra(38))
	var alto := fuente("barlow-500").get_multiline_string_size(n[1], HORIZONTAL_ALIGNMENT_LEFT, an - 160, tam).y
	var r := Rect2(x, maxf(30, 540 - (alto + 220) / 2), an, minf(alto + 220, 1020))
	imagen("panel.png", r, Color(0.87, 0.82, 0.69))
	texto(r.position + Vector2(80, 100), n[0], 50, Color(0.2, 0.12, 0.06))
	imagen("linea.png", Rect2(r.position + Vector2(72, 112), Vector2(an - 150, 24)), Color(0.45, 0.25, 0.1, 0.8))
	parrafo(r.position + Vector2(80, 142 + tam), n[1], an - 160, tam, Color(0.17, 0.12, 0.08), "barlow-500")

# ---------- bestiario ----------
func _bestiario_dedo() -> void:
	var T: Dictionary = preload("res://scripts/animal.gd").TIPOS
	var ver := ""
	var hay := ""
	for id in FICHAS:
		if int(Estado.partida.bestiario.get(id, 0)) > 0 or (id == "alfa" and Estado.partida.paso > 5):
			hay = id if hay == "" else hay
			if _fila == "b" + id:
				ver = id
	ver = hay if ver == "" else ver
	var iz := (_x1 - _x0) * 0.56
	var an := (iz - 5 * 10) / 6
	var al := (_y1 - 176 - 20) / 3
	var i := 0
	for id in FICHAS:
		var visto: bool = int(Estado.partida.bestiario.get(id, 0)) > 0 or (id == "alfa" and Estado.partida.paso > 5)
		var r := Rect2(_x0 + (i % 6) * (an + 10), 176 + (i / 6) * (al + 10), an, al)
		if visto:
			zona(r, "b_" + id, func():
				_fila = "b" + id
				Estado.son("toque", -8))
		placa(r, Color(0.36, 0.23, 0.12) if ver == id else (Color(0.17, 0.125, 0.09, 0.95) if visto else Color(0.075, 0.06, 0.05, 0.8)), ORO if ver == id else Color(HUESO, 0.25 if visto else 0.08), 2)
		icono(FICHAS[id][0] if visto else "uncertainty", r.position + Vector2(an / 2, al * 0.44), 108, HUESO if visto else Color(1, 1, 1, 0.13))
		if visto:
			var no: PackedStringArray = T[id].nombre.get_slice(",", 0).split(" ", true, 1)
			for k in no.size():
				cabe(r.position + Vector2(an / 2, al - 26 - 34 * (no.size() - 1 - k)), no[k], an - 16, 34, HUESO, "rajdhani-700", 1)
		i += 1
	var x := _x0 + iz + 50
	var ad := _x1 - x
	if ver == "":
		parrafo(Vector2(x, 260), "Caza un animal para llenar su ficha. Ahí verás sus costumbres y su punto débil.", ad, 42, Color(0.8, 0.76, 0.68))
		return
	var t: Dictionary = T[ver]
	var mu: bool = t.get("mutante", false)
	imagen("brocha.png", Rect2(x - 20, 180, ad + 20, 120), Color(0.36, 0.2, 0.52) if mu else Color(0.36, 0.25, 0.16))
	cabe(Vector2(x + 20, 258), t.nombre.to_upper(), ad - 60, 50, HUESO)
	parrafo(Vector2(x, 366), FICHAS[ver][1], ad, 40, HUESO)
	var y := 650.0
	for q in [["Vida", t.vida / 1000.0 if ver == "alfa" else t.vida / 600.0], ["Fuerza", t.get("dano", 0.0) / 32.0], ["Velocidad", t.corre / 10.5], ["Vista", minf(t.ve / 30.0, 1)]]:
		texto(Vector2(x, y), q[0], 40, Color(0.85, 0.81, 0.74))
		var w := (ad - 200) / 10
		for k in 10:
			draw_rect(Rect2(x + 200 + k * w, y - 26, w - 8, 22), (Color(0.7, 0.4, 1.0) if mu else ORO) if k < int(ceil(q[1] * 10)) else Color(1, 1, 1, 0.1))
		y += 72
	texto(Vector2(x, y + 20), "Cazados: %d" % int(Estado.partida.bestiario.get(ver, 0)), 42, ORO)

# ---------- ajustes ----------
func _config_dedo() -> void:
	var l := _ajustes(_op)
	var act: Array = l[0]
	var an := (_x1 - _x0) * 0.6
	var y := 182.0
	for a in l:
		var id: String = a[0]
		if _fila == id:
			act = a
	for a in l:
		var id: String = a[0]
		var r := Rect2(_x0, y, an, 124)
		zona(r, "a_" + id, func():
			_fila = id
			if a[2] == null:
				_cambiar(id, 1)
			else:
				Estado.son("toque", -8))
		placa(r, Color(0.2, 0.145, 0.1) if act == a else Color(0.085, 0.068, 0.055, 0.9), Color(ORO, 0.7) if act == a else Color(HUESO, 0.15), 2)
		cabe(r.position + Vector2(36, 76), a[1], an - 36 - (240 if a[2] == null else 500), 42, HUESO, "barlow-500")
		if a[2] == null:
			# interruptor
			var on: bool = Estado.config[id]
			var c := Vector2(r.end.x - 110, y + 62)
			for q in [-38.0, 38.0]:
				draw_circle(c + Vector2(q, 0), 33, Color(0.86, 0.6, 0.2) if on else Color(0.28, 0.26, 0.24))
			draw_rect(Rect2(c - Vector2(38, 33), Vector2(76, 66)), Color(0.86, 0.6, 0.2) if on else Color(0.28, 0.26, 0.24))
			draw_circle(c + Vector2(38 if on else -38, 0), 26, HUESO)
			texto(c + Vector2(-92, 14), "Sí" if on else "No", 40, HUESO if on else APAGADO, "rajdhani-700", 2)
		else:
			for q in [[r.end.x - 460, -1], [r.end.x - 136, 1]]:
				var b := Rect2(q[0], y + 6, 130, 112)
				var cb := b.get_center()
				var d: int = q[1]
				zona(b, "%s_%d" % [id, d], func():
					_fila = id
					_cambiar(id, d))
				placa(b, Color(0.36, 0.23, 0.12), Color(HUESO, 0.4), 2)
				draw_polyline(PackedVector2Array([cb + Vector2(-9 * d, -20), cb + Vector2(10 * d, 0), cb + Vector2(-9 * d, 20)]), HUESO, 7, true)
			cabe(Vector2(r.end.x - 233, y + 76), _valor(a), 186, 42, ORO, "rajdhani-700", 1)
		y += 136
	if _op == "CONTROLES" and juego != null:
		boton(Rect2(_x0, y + 4, an, 112), "Mover los botones", "mover", func():
			cerrar()
			juego.mover.abrir_editor())
		y += 124
		boton(Rect2(_x0, y + 4, an, 112), "Se repetirá al volver al juego" if Estado.partida.guia.is_empty() else "Repetir la guía de los primeros minutos", "repetir", func():
			Estado.partida.guia = []
			Estado.son("equipa", -6))
	var x := _x0 + an + 50
	imagen("brocha.png", Rect2(x - 20, 180, _x1 - x + 20, 110), Color(0.32, 0.29, 0.26))
	cabe(Vector2(x + 14, 250), act[1], _x1 - x - 50, 44, HUESO)
	var alto := parrafo(Vector2(x, 346), act[3], _x1 - x, 37, Color(0.86, 0.82, 0.75))
	if act[0] == "brillo":
		# muestra: tres tonos de noche; con buen brillo se distinguen los tres
		for k in 3:
			var c: float = [0.035, 0.07, 0.13][k] * Estado.config.brillo / 100.0
			placa(Rect2(x + k * 190, 400 + alto, 176, 150), Color(c * 0.8, c, c * 1.3), Color(HUESO, 0.12), 2)
		parrafo(Vector2(x, 610 + alto), "Deja el brillo donde distingas los tres cuadros.", _x1 - x, 32, APAGADO)
	if act[0] == "botones":
		# muestra a escala de cómo van a quedar
		boton_grande(self, "arco", Vector2((x + _x1) / 2, 480 + alto), 119.0 * Estado.config.botones / 100.0)
	if _op == "GENERAL" and Estado.movil:
		boton(Rect2(x, 588, _x1 - x, 112), "Sacar mi partida", "sacar", _sacar_partida)
		boton(Rect2(x, 716, _x1 - x, 112), "Traer mi partida", "traer", _traer_partida)
	if _op == "GENERAL":
		parrafo(Vector2(x, 870), "Creado con Godot. Plantas y texturas de Poly Haven (CC0). Iconos de game-icons.net (CC BY 3.0). Letras Cinzel, Rajdhani y Barlow (OFL).", _x1 - x, 28, APAGADO)

func _guia_dedo() -> void:
	var an := (_x1 - _x0 - 24) / 2
	var al := (_y1 - 176 - 4 * 12) / 5
	for i in GUIA.size():
		var g: Array = GUIA[i]
		var r := Rect2(_x0 + (i % 2) * (an + 24), 176 + (i / 2) * (al + 12), an, al)
		placa(r, Color(0.085, 0.068, 0.055, 0.9), Color(HUESO, 0.2), 2)
		var c := r.position + Vector2(92, al / 2)
		if GRANDES.has(g[0]):
			boton_grande(self, g[0], c, al * 0.36)
			if g[0] == "palanca":
				boton_chico(self, "perilla", c, al * 0.16)
		elif g[0] != "":
			boton_chico(self, g[0], c, al * 0.4)
		else:
			dedo(self, c + Vector2(sin(reloj * 2.4) * 34, 0), 30)
		cabe(r.position + Vector2(186, al / 2 - 12), g[1], an - 210, 44, HUESO)
		var dice: String = g[2]
		if Estado.config.zurdo and i < 2:
			dice = ["Arrastra a la derecha. A fondo, corres.", "Arrastra en cualquier parte de la izquierda."][i]
		cabe(r.position + Vector2(186, al / 2 + 38), dice, an - 210, 36, Color(0.85, 0.81, 0.74), "barlow-400")

static func dedo(en: CanvasItem, c: Vector2, r: float, a := 1.0) -> void:
	# una yema con su onda: "aquí va el dedo"
	en.draw_circle(c, r, Color(0.96, 0.94, 0.88, 0.32 * a))
	en.draw_arc(c, r, 0, TAU, 40, Color(0.96, 0.94, 0.88, 0.95 * a), r * 0.12, true)
	en.draw_circle(c, r * 0.42, Color(0.95, 0.76, 0.3, a))

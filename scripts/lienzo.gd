class_name Lienzo
extends Control
# Base de las pantallas: se dibuja sobre 1920 x 1080 y cada zona tocable se registra al dibujarla.

static var _tex := {}
static var _fuentes := {}

const MIA := Color(0.62, 0.95, 0.5)  # la marca propia, para no confundirla con la misión ni con el encargo

var zonas := []  # [Rect2, id, acción]
var sobre := ""
var elegido := ""
var reloj := 0.0
var _esc := 1.0
var _des := Vector2.ZERO
var _raton := Vector2.ZERO
var _usa_mando := false

static func tex(ruta: String) -> Texture2D:
	if not _tex.has(ruta):
		_tex[ruta] = load("res://ui/" + ruta) if ResourceLoader.exists("res://ui/" + ruta) else null
	return _tex[ruta]

# lugar de cada dibujo en ui/botones.svg (lo hace modelos/fuente/botones.py): los chicos miden 256 y su aro 116; los grandes [esquina, lado, su aro]
const CHICOS := ["ojo", "correr", "saltar", "trampa", "machete", "arco", "agachado", "curar", "craneo", "mochila", "rama", "mapa", "engrane", "perilla", "lanza"]
const GRANDES := {"arco": [Vector2(0, 0), 384, 130], "machete": [Vector2(384, 0), 384, 130], "palanca": [Vector2(768, 0), 384, 160], "lanza": [Vector2(1152, 0), 384, 130], "aro": [Vector2(768, 896), 256, 106.7]}

static func boton_chico(en: CanvasItem, n: String, c: Vector2, r: float, a := 1.0) -> void:
	var k := CHICOS.find(n)
	en.draw_texture_rect_region(tex("botones.svg"), Rect2(c - Vector2.ONE * r * 128 / 116, Vector2.ONE * r * 256 / 116), Rect2(k % 6 * 256, 384 + k / 6 * 256, 256, 256), Color(1, 1, 1, a))

static func boton_grande(en: CanvasItem, n: String, c: Vector2, r: float, a := 1.0) -> void:
	var q: Array = GRANDES[n]
	var t: float = r * q[1] / 2.0 / q[2]
	en.draw_texture_rect_region(tex("botones.svg"), Rect2(c - Vector2.ONE * t, Vector2.ONE * t * 2), Rect2(q[0], Vector2.ONE * q[1]), Color(1, 1, 1, a))

static func orillas() -> Array:
	# [izquierda, arriba, derecha y abajo que tapan la cámara y la barra del iPhone, alto de la pantalla], en puntos como los de iOS
	var m := Vector4(14, 8, 14, 8)
	var alto := 390.0
	if OS.has_feature("web"):
		alto = float(JavaScriptBridge.eval("window.innerHeight"))
		var q = JSON.parse_string(str(JavaScriptBridge.eval("JSON.stringify(window.margenes ? window.margenes() : [0,0,0,0])")))
		if q is Array and q.size() == 4:
			m = Vector4(maxf(q[0], 14), maxf(q[1], 8), maxf(q[2], 14), maxf(q[3], 8))
	elif "--iphone" in OS.get_cmdline_user_args():
		m = Vector4(59, 8, 59, 21)  # para probar con las orillas de un iPhone 16
	return [m, maxf(alto, 200.0)]

static func fuente(n: String) -> Font:
	if not _fuentes.has(n):
		_fuentes[n] = load("res://ui/%s.ttf" % n)
	return _fuentes[n]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(d: float) -> void:
	if visible:
		reloj += d
		if _toca_dibujar(d):
			queue_redraw()

func _toca_dibujar(_d: float) -> bool:
	return true

func empezar() -> void:
	zonas.clear()
	_esc = minf(size.x / 1920.0, size.y / 1080.0)
	_des = (size - Vector2(1920, 1080) * _esc) / 2.0
	draw_set_transform(_des, 0.0, Vector2.ONE * _esc)

func fondo(ruta: String, tinte := Color.WHITE, zoom := 1.0) -> void:
	draw_set_transform(Vector2.ZERO)
	var t := tex(ruta)
	var e := maxf(size.x / t.get_width(), size.y / t.get_height()) * zoom
	var s := t.get_size() * e
	draw_texture_rect(t, Rect2((size - s) / 2.0, s), false, tinte)
	draw_set_transform(_des, 0.0, Vector2.ONE * _esc)

func franja(y: float, h: float, c: Color) -> void:
	draw_rect(Rect2(-_des.x / _esc, y, size.x / _esc, h), c)

func todo(c: Color) -> void:
	draw_rect(Rect2(-_des / _esc, size / _esc), c)

func texto(pos: Vector2, s: String, tam := 24, c := Color.WHITE, f := "rajdhani-700", al := 0, ancho := 0.0, sep := 0) -> void:
	if Estado.tactil:
		tam = maxi(tam, 24)
	var fu := fuente(f)
	if sep > 0:
		var clave := "%s_%d" % [f, sep]
		if not _fuentes.has(clave):
			var v := FontVariation.new()
			v.base_font = fu
			v.spacing_glyph = sep
			_fuentes[clave] = v
		fu = _fuentes[clave]
	if al != 0:
		var w := fu.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		pos.x -= w / 2.0 if al == 1 else w
	draw_string(fu, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, c)

func parrafo(pos: Vector2, s: String, ancho: float, tam := 24, c := Color.WHITE, f := "barlow-400", al := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var fu := fuente(f)
	draw_multiline_string(fu, pos, s, al, ancho, tam, -1, c)
	return fu.get_multiline_string_size(s, al, ancho, tam).y

static func letra(tam: int) -> int:
	# el ajuste "Letra grande": para la misión, lo que dicen y las notas
	return roundi(tam * 1.25) if Estado.config.letra else tam

func que_quepa(s: String, f: String, ancho: float, alto: float, tam: int) -> int:
	# el tamaño más grande, hasta tam, con el que el párrafo cabe
	while tam > 20 and fuente(f).get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, ancho, tam).y > alto:
		tam -= 1
	return tam

func alfiler(punta: Vector2, r: float, c := MIA) -> void:
	# la marca que pone el jugador; señala con la punta
	var o := punta - Vector2(0, r * 2.2)
	for q in [[r + 4.0, Color(0, 0, 0, 0.75)], [r, c]]:
		draw_colored_polygon(PackedVector2Array([o + Vector2(-q[0] * 0.9, q[0] * 0.4), o + Vector2(q[0] * 0.9, q[0] * 0.4), punta + Vector2(0, q[0] - r)]), q[1])
		draw_circle(o, q[0], q[1])
	draw_circle(o, r * 0.42, Color(0.05, 0.08, 0.05))

func icono(n: String, centro: Vector2, tam: float, c := Color.WHITE) -> void:
	var t := tex("iconos/%s.svg" % n)
	if t:
		draw_texture_rect(t, Rect2(centro - Vector2.ONE * tam / 2.0, Vector2.ONE * tam), false, c)

func brillo(centro: Vector2, tam: float, c: Color) -> void:
	draw_texture_rect(tex("brillo.png"), Rect2(centro - Vector2.ONE * tam / 2.0, Vector2.ONE * tam), false, c)

func imagen(ruta: String, r: Rect2, c := Color.WHITE) -> void:
	draw_texture_rect(tex(ruta), r, false, c)

func rombo(p: Vector2, r: float, relleno: Color, borde := Color.TRANSPARENT, g := 2.0) -> void:
	var v := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	draw_colored_polygon(v, relleno)
	if borde.a > 0:
		v.append(v[0])
		draw_polyline(v, borde, g, true)

func tecla(pos: Vector2, k: String, etiqueta := "", alfa := 1.0) -> void:
	if Estado.tactil:
		if etiqueta != "" and k != "Enter":
			texto(pos + Vector2(2, 29), etiqueta, 29, Color(0.95, 0.76, 0.3, alfa), "rajdhani-700")
		return
	var w := maxf(40, 20 + 13 * k.length())
	imagen("tecla.png", Rect2(pos, Vector2(w, 38)), Color(1, 1, 1, alfa))
	texto(pos + Vector2(w / 2, 26), k, 20, Color(0.08, 0.07, 0.05, alfa), "rajdhani-700", 1)
	if etiqueta != "":
		texto(pos + Vector2(w + 12, 27), etiqueta, 25, Color(0.92, 0.9, 0.86, alfa), "rajdhani-500")

func zona(r: Rect2, id: String, accion: Callable) -> bool:
	zonas.append([r, id, accion])
	return id == sobre

func _gui_input(e: InputEvent) -> void:
	_evento(e)

func _evento(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		# el toque se lee directo. Hacerlo pasar por ratón fallaba en iPhone: ahí cada dedo trae un número nuevo
		# y al cerrar un menú Godot se quedaba esperando que se levantara el anterior
		if e.pressed:
			_usa_mando = false
			_raton = (e.position - _des) / _esc
			sobre = ""
			for z in zonas:
				if z[0].has_point(_raton):
					sobre = z[1]
			_activar()
		accept_event()
	elif e is InputEventMouse:
		_usa_mando = false
		_raton = (e.position - _des) / _esc
		var antes := sobre
		sobre = ""
		for z in zonas:
			if z[0].has_point(_raton):
				sobre = z[1]
		if sobre != antes and sobre != "":
			Estado.son("toque", -14)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_activar()
			accept_event()

func _activar() -> void:
	for z in zonas.duplicate():
		if z[1] == sobre:
			z[2].call()
			return

func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for par in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if e.is_action_pressed(par[0]):
			_mover(par[1])
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("ui_accept") and sobre != "":
		_activar()
		get_viewport().set_input_as_handled()

func _mover(dir: Vector2) -> void:
	_usa_mando = true
	var desde := Vector2(0, 0)
	for z in zonas:
		if z[1] == sobre:
			desde = z[0].get_center()
	var mejor := INF
	var cual := ""
	for z in zonas:
		if z[1] == sobre:
			continue
		var d: Vector2 = z[0].get_center() - desde
		var a := d.dot(dir)
		if a <= 4.0 and sobre != "":
			continue
		var costo := a + absf(d.dot(dir.orthogonal())) * 2.2
		if costo < mejor:
			mejor = costo
			cual = z[1]
	if cual != "":
		sobre = cual
		Estado.son("toque", -14)

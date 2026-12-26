extends Lienzo
# Panel principal

var panel
var _salida := 0.0
var _destino := Callable()
var _polvo := []
var _hay_nueva := false  # ya se publicó una versión más nueva que esta
var _mira := 0.0
var _seguro := 0.0  # segundos para confirmar que se borra la partida

func _ready() -> void:
	super()
	Entrada.preparar()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	Estado.musica("tema")
	Estado.ambiente({"selva_dia": 0.18, "agua": 0.12})
	for i in 90:
		_polvo.append([Vector2(randf() * 1920, randf() * 1080), randf_range(1.0, 3.2), randf_range(8, 34), randf() * TAU])
	panel = load("res://scripts/panel_tactil.gd").new()
	panel.solo_config = true
	panel.visible = false
	add_child(panel)
	sobre = "continuar" if Estado.hay_partida() else "nueva"

func _process(d: float) -> void:
	super(d)
	_seguro -= d
	_mira -= d
	if _mira <= 0.0 and OS.has_feature("web"):
		_mira = 1.0
		_hay_nueva = JavaScriptBridge.eval("window.hayNueva ? 1 : 0") == 1
	if _destino.is_valid():
		_salida += d * 1.4
		if _salida >= 1.15:
			var f := _destino
			_destino = Callable()
			f.call()

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		Estado.tactil = true
	elif e is InputEventKey or e is InputEventJoypadButton or (e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION):
		Estado.tactil = false

func _ir(f: Callable) -> void:
	if not _destino.is_valid():
		Estado.son("equipa")
		_destino = f

func _nueva() -> void:
	# empezar de cero borra lo guardado: que no pase por un toque sin querer
	if Estado.hay_partida() and _seguro <= 0:
		_seguro = 4.0
		Estado.son("no", -8)
	else:
		_ir(_jugar.bind(true))

func _jugar(nueva: bool) -> void:
	Estado.recuperada = false
	if nueva or not Estado.cargar():
		Estado.nueva()
	get_tree().change_scene_to_file("res://juego.tscn")

func _draw() -> void:
	empezar()
	fondo("fondo_menu.webp", Color.WHITE, 1.03 + 0.02 * sin(reloj * 0.12))
	var o := -_des / _esc
	var al := size.y / _esc
	draw_polygon(PackedVector2Array([o, o + Vector2(760, 0), o + Vector2(760, al), o + Vector2(0, al)]), PackedColorArray([Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6)]))
	var parpadeo := 0.0 if fmod(reloj, 5.3) < 0.13 else 1.0
	for x in [338, 376]:
		brillo(Vector2(x, 377), 70, Color(1, 0.6, 0.12, 0.8 * parpadeo))
		draw_set_transform(_des + Vector2(x, 377) * _esc, 0, Vector2(1.0, 0.6) * _esc)
		draw_circle(Vector2.ZERO, 9, Color(1, 0.78, 0.25, parpadeo))
		draw_set_transform(_des + Vector2(x, 377) * _esc, 0, Vector2(0.2, 0.6) * _esc)
		draw_circle(Vector2.ZERO, 9, Color(0.08, 0.04, 0, parpadeo))
	draw_set_transform(_des, 0.0, Vector2.ONE * _esc)
	for p in _polvo:
		var q: Vector2 = p[0] + Vector2(sin(reloj * 0.5 + p[3]) * 40, -reloj * p[2])
		q.y = fposmod(q.y, 1080)
		brillo(q, p[1] * 7, Color(0.8, 0.5, 1.0, 0.35 + 0.3 * sin(reloj * 1.7 + p[3])) if q.x < 900 else Color(1, 0.8, 0.5, 0.3))
	imagen("logo.png", Rect2(610, 90, 800, 430))
	var y := 690.0
	var items := []
	if _hay_nueva:
		items.append(["version", "HAY VERSIÓN NUEVA: CARGARLA", _ir.bind(func(): JavaScriptBridge.eval("location.reload()"))])
	if Estado.hay_partida():
		items.append(["continuar", "CONTINUAR", _ir.bind(_jugar.bind(false))])
	items.append(["nueva", "¿BORRAR TU PARTIDA? TOCA OTRA VEZ" if _seguro > 0 else "NUEVA PARTIDA", _nueva])
	items.append(["config", "CONFIGURACIÓN", func(): panel.abrir("GRÁFICOS")])
	if not OS.has_feature("web"):
		items.append(["salir", "SALIR", func(): get_tree().quit()])
	var alto := 128.0 if Estado.tactil else 56.0
	var tam := 54 if Estado.tactil else 38
	if Estado.tactil:
		y = 1000 - alto * (items.size() - 0.5)
	for it in items:
		var s := zona(Rect2(80, y - 12 - alto / 2, 700 if Estado.tactil else 500, alto - 2), it[0], it[2])
		if s:
			imagen("linea.png", Rect2(100, y + 6, 640 if Estado.tactil else 480, 24), Color(0.95, 0.76, 0.3))
			rombo(Vector2(86, y - 12), 8 + sin(reloj * 4), Color(0.95, 0.76, 0.3))
		texto(Vector2(112, y + 2), it[1], tam, Color(0, 0, 0, 0.6), "rajdhani-700", 0, 0, 3)
		texto(Vector2(110, y), it[1], tam, Color(0.95, 0.76, 0.3) if s else Color(0.96, 0.94, 0.9), "rajdhani-700", 0, 0, 3)
		y += alto
	texto(Vector2(1870, 1046), "Versión 0.27", 20, Color(1, 1, 1, 0.55), "barlow-400", 2)
	if _salida > 0:
		todo(Color(0, 0, 0, minf(_salida, 1)))
		texto(Vector2(960, 560), "Cargando la selva...", 34, Color(1, 1, 1, minf(_salida, 1)), "rajdhani-500", 1, 0, 3)

extends Lienzo
# Lo que se ve encima del juego

const ORO := Color(0.95, 0.76, 0.3)
const HUESO := Color(0.96, 0.94, 0.88)
var juego
var cargando := 0.0
var jefe = null
var cine := false
var caido := false
var acierto := 0.0
var curado := 0.0
var guardado := 0.0
var mision_nueva := 0.0

var _avisos := []
var _corto := ["", 0.0]
var _frase := ["", 0.0, ""]
var _dialogo := []
var _fin_dialogo := Callable()
var _numeros := []
var _recogidos := []
var _dolor := 0.0
var _dir_dolor := Vector3.ZERO
# dónde quedaron en la pantalla el rombo de la misión y el dibujo del encargo, para que la guía los señale
var rombo_en := Vector2.ZERO
var azul_en := Vector2.ZERO
var _baja := 0.0
var _lado := 0.0
# lo que ya está escrito en la pantalla, para que la guía no se le encime
var ocupa := []
var caja_mision := Rect2()
var _fin_mision := 0.0
var _xp := 0.0
var _lineas := []
var _linea := -1
var _t_linea := 0.0
var _dur_linea := 0.0
var _fin := Callable()
var _telon := 0.0
var _telon_f := Callable()
var _telon_v := 0.0
var _nota := []
var _t_nota := 0.0
var _cine := 0.0
var _caido := 0.0
var _vida_vis := 100.0
var _t_dibujo := 0.0
var _abre_ojo := 0.0

func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func aviso(titulo: String, texto_: String, ic := "") -> void:
	_avisos.append([titulo, texto_, ic, 0.0])
	Estado.son("f_capitulo", -7)

func aviso_corto(s: String) -> void:
	_corto = [s, 2.6]

func decir(s: String, seg: float) -> void:
	if not callado():
		_dialogo.append(["", s])
	else:
		_frase = [s, maxf(seg, _di(s, "")), ""]

func platica(l: Array, fin := Callable()) -> void:
	# conversación: cada línea espera a la anterior
	_dialogo.append_array(l)
	if fin.is_valid():
		_fin_dialogo = fin

func _di(s: String, quien: String) -> float:
	# si la línea está grabada, el letrero dura al menos lo que tarda en decirse
	var t: float = juego.sonido.habla(s, quien in ["Inés", "Radio"]) if juego.sonido else 0.0
	return t + 0.5 if t > 0.0 else 0.0

func callar() -> void:
	# lo que quedaba por decir ya no viene al caso; lo que iba a pasar al terminar sí pasa
	_dialogo.clear()
	_frase = ["", 0.0, ""]
	juego.sonido.corta_voz()
	if _fin_dialogo.is_valid():
		var f := _fin_dialogo
		_fin_dialogo = Callable()
		f.call()
	_dialogo.clear()

func callado() -> bool:
	return _dialogo.is_empty() and _frase[1] <= 0.0

func numero(p: Vector3, n: float, critico: bool) -> void:
	_numeros.append([p + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), str(int(ceil(n))), critico, 0.0])
	if _numeros.size() > 12:
		_numeros.pop_front()

func ocupado() -> bool:
	return _linea >= 0 or not _nota.is_empty()

func tocar() -> void:
	# seguir una escena o cerrar una nota
	if _linea >= 0 and _t_linea > 0.6:
		_t_linea = maxf(_t_linea, 90.0)
	elif not _nota.is_empty() and _t_nota > 0.4:
		_nota = []
		Estado.son("cierra", -4)
		juego.jugador.set_deferred("libre", true)

func xp(n: int, subio: bool) -> void:
	_xp = 3.0
	_recogidos.append(["+%d experiencia" % n, "upgrade", 0.0])
	if subio:
		aviso("NIVEL %d" % Estado.partida.nivel, "Tienes un punto de habilidad", "upgrade")

func recogido(l: Array) -> void:
	for p in l:
		_recogidos.append(["+%d  %s" % [p[1], Estado.RECURSOS[p[0]][0]], Estado.RECURSOS[p[0]][1], 0.0])
	while _recogidos.size() > 6:
		_recogidos.pop_front()

func herir(desde: Vector3) -> void:
	_dolor = 1.0
	_dir_dolor = desde

func escena(l: Array, fin: Callable) -> void:
	_lineas = l
	_linea = 0
	_t_linea = 0.0
	_fin = fin
	_dur_linea = _dura()

func _dura() -> float:
	return maxf(3.0 + _lineas[_linea].length() * 0.045, _di(_lineas[_linea], "") + 0.4)

func telon(f: Callable) -> void:
	_telon_v = 1.0
	_telon_f = f

func leer(titulo: String, cuerpo_: String) -> void:
	_nota = [titulo, cuerpo_]
	_t_nota = 0.0
	Estado.son("pagina", 0)
	juego.jugador.libre = false
	juego.jugador.velocity = Vector3.ZERO

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("cuadros"):
		Estado.config.contador = not Estado.config.contador
	elif e.is_action_pressed("completa"):
		Estado.config.completa = not Estado.config.completa
		Estado.guardar_config()
	var toca: bool = e.is_action_pressed("usar") or e.is_action_pressed("saltar") or e.is_action_pressed("pausa") or e.is_action_pressed("atacar") or e.is_action_pressed("ui_accept")
	if not toca or e.is_echo():
		return
	if ocupado():
		tocar()
		get_viewport().set_input_as_handled()

func _process(d: float) -> void:
	super(d)
	if not juego.listo or get_tree().paused:
		return
	d /= maxf(Engine.time_scale, 0.05)
	acierto = maxf(0, acierto - d * 4)
	curado = maxf(0, curado - d)
	guardado = maxf(0, guardado - d)
	if _avisos.is_empty():
		mision_nueva = maxf(0, mision_nueva - d * 0.25)
	_dolor = maxf(0, _dolor - d * 1.2)
	_xp = maxf(0, _xp - d)
	_corto[1] -= d
	_frase[1] -= d
	if _frase[1] <= -0.15 and not _dialogo.is_empty() and _linea < 0 and _nota.is_empty():
		var q: Array = _dialogo.pop_front()
		if q[0] != "" and _frase[2] == "":
			Estado.son("radio", -14)
		_frase = [q[1], maxf(2.0 + q[1].length() * 0.048, _di(q[1], q[0])), q[0]]
	elif _frase[1] <= -0.15 and _fin_dialogo.is_valid() and _dialogo.is_empty():
		var f := _fin_dialogo
		_fin_dialogo = Callable()
		_frase[2] = ""
		f.call()
	for n in _numeros.duplicate():
		n[3] += d
		if n[3] > 0.9:
			_numeros.erase(n)
	_t_nota += d
	_abre_ojo = minf(_abre_ojo + d * 0.7, 1.0) if _linea < 0 else 0.0
	_cine = move_toward(_cine, 1.0 if cine else 0.0, d * 2)
	_caido = move_toward(_caido, 1.0 if caido else 0.0, d * 0.7)
	_vida_vis = lerpf(_vida_vis, juego.jugador.vida, minf(d * 5, 1))
	for r in _recogidos.duplicate():
		r[2] += d
		if r[2] > 3.2:
			_recogidos.erase(r)
	if not _avisos.is_empty():
		_avisos[0][3] += d
		if _avisos[0][3] > 4.2:
			_avisos.pop_front()
	if _linea >= 0:
		_t_linea += d
		if _t_linea > _dur_linea:
			_linea += 1
			_t_linea = 0
			if _linea >= _lineas.size():
				_linea = -1
				juego.sonido.corta_voz()
				_fin.call()
			else:
				_dur_linea = _dura()
	if _telon_v > 0:
		_telon = minf(_telon + d * 1.8, 1.25)
		if _telon >= 1.25:
			_telon_v = -1.0
			_telon_f.call()
	elif _telon > 0:
		_telon = maxf(0, _telon - d * 1.2)

func _toca_dibujar(d: float) -> bool:
	# celular: los letreros se rehacen 20 veces por segundo, no en cada cuadro; al apuntar, siempre
	if not Estado.movil or cargando >= 0 or juego.jugador.apuntando or _telon > 0 or _linea >= 0 or _abre_ojo < 1:
		return true
	_t_dibujo += d
	if _t_dibujo < 0.048:
		return false
	_t_dibujo = 0.0
	return true

func _grupo(x := 0.0, y := 0.0) -> void:
	_baja = y
	_lado = x
	draw_set_transform(_des + Vector2(x, y) * _esc, 0.0, Vector2.ONE * _esc)

func _draw() -> void:
	empezar()
	var t: bool = Estado.tactil and cargando < 0
	if t:
		# en el celular todo va más grande y pegado a las orillas
		_esc *= 1.22
		_des = (size - Vector2(1920, 1080) * _esc) / 2.0
		_grupo()
	var iz: float = -_des.x / _esc + juego.tactil.margen().x / _esc if t else 0.0
	var ar: float = -_des.y / _esc + 6.0 if t else 0.0
	# la misión va del lado de la palanca; en modo zurdo es el derecho, debajo de los menús
	var mx := iz - 40
	var my := ar + 62
	if t and Estado.config.zurdo:
		mx = (size.x - _des.x - juego.tactil._m.z * juego.tactil._u) / _esc - 736
		my = maxf(my, ((juego.tactil._m.y + 44) * juego.tactil._u - _des.y) / _esc - 42)
	if cargando >= 0:
		_dibuja_carga()
		return
	if _linea >= 0:
		todo(Color.BLACK)
		var dur := _dur_linea
		var a := clampf(minf(_t_linea * 1.4, (dur - _t_linea) * 1.4), 0, 1)
		var tam := 72 if _lineas[_linea] == "FIN" else 40
		parrafo(Vector2(260, 520), _lineas[_linea], 1400, tam, Color(HUESO, a), "barlow-400" if tam < 60 else "cinzel-700", HORIZONTAL_ALIGNMENT_CENTER)
		tecla(Vector2(1690, 1000), "E", "Seguir", 0.55)
		return
	var j = juego.jugador
	var inv: Dictionary = Estado.partida.inv
	# bordes
	if juego.instinto > 0:
		var k: float = clampf(juego.instinto, 0, 1) * 0.55
		_borde(Color(0.95, 0.6, 0.12, k * 0.5))
	if _dolor > 0:
		_borde(Color(0.75, 0.03, 0.02, _dolor * 0.75))
	elif j.vida < Estado.vida_max() * 0.28 and not j.muerto:
		_borde(Color(0.7, 0.02, 0.02, 0.35 + 0.15 * sin(reloj * 5)))
	if curado > 0:
		_borde(Color(0.3, 0.9, 0.4, curado * 0.35))
	if _cine > 0:
		franja(-_des.y / _esc - 4, (_des.y / _esc) + 4 + 110 * _cine, Color.BLACK)
		franja(1080 - 110 * _cine, 110 * _cine + _des.y / _esc + 4, Color.BLACK)
	var ver: bool = not cine and not juego.panel.visible and not juego.decision.visible and not juego.regreso.visible and _nota.is_empty() and not caido
	if ver:
		if not t:
			_brujula()
		if t:
			_grupo(mx, my)
			caja_mision = Rect2()
		if t:
			# un letrero de capítulo ocupa ese lugar unos segundos; al irse, la misión vuelve resaltada
			if _avisos.is_empty():
				_mision_dedo()
			else:
				_fin_mision = 0.0
			_grupo(0, ar - 14)  # encima de la sombra de la misión
			_brujula()
		else:
			_mision()
		if t:
			_grupo(iz - 34, ar - 962)
		_barras(j, inv)
		if t:
			_grupo()
		_mira(j)
		_marcas()
		if juego.cerca != null and j.libre and not t:
			_accion_cerca()
		var y := 560.0
		var l := _recogidos
		if t:
			# debajo de la misión, mida lo que mida, y arriba de la palanca
			_grupo(mx - 1400)
			y = maxf(370, my + _fin_mision + 58)
			l = _recogidos.slice(-maxi(1, int((640 - y) / 38)))
		for r in l:
			var a := clampf(minf(r[2] * 5, 3.2 - r[2]), 0, 1)
			var caja := Rect2(_des + Vector2(_lado + 1480, _baja + y - 26) * _esc, Vector2(300, 34) * _esc)
			if t and ocupa.any(func(o): return o.intersects(caja)):
				break  # lo que se dice va primero; lo recogido no se le encima
			icono(r[1], Vector2(1500, y - 8), 30, Color(ORO, a))
			texto(Vector2(1526, y), r[0], 25, Color(HUESO, a), "rajdhani-700")
			y += 38
		if t:
			_grupo(0, ar - 800)
		if jefe != null and is_instance_valid(jefe):
			texto(Vector2(960, 962), jefe.t.nombre.to_upper(), 30, HUESO, "cinzel-700", 1, 0, 4)
			imagen("fila.png", Rect2(540, 974, 840, 30), Color(0, 0, 0, 0.65))
			draw_rect(Rect2(560, 983, 800 * clampf(jefe.vida / jefe.vida_total(), 0, 1), 11), Color(0.6, 0.2, 0.95))
	if t:
		_grupo()
	# en el celular las frases van en la franja libre entre la palanca y los botones
	var cx := 960.0
	var ancho := 1080.0
	if t:
		var hu: Vector2 = juego.tactil.hueco()
		cx = ((hu.x + hu.y) / 2 - _des.x) / _esc
		ancho = maxf((hu.y - hu.x) / _esc - 60, 460)
	var tope := 706.0
	ocupa.clear()
	if _frase[1] > 0 and Estado.config.subtitulos and not juego.panel.visible and _nota.is_empty():
		var a := clampf(_frase[1] * 3, 0, 1)
		var fu := fuente("barlow-500")
		var tl := letra(32)
		var tn := letra(24)
		var sube := tn - 24.0
		var w: float = minf(fu.get_string_size(_frase[0], 0, -1, tl).x, ancho)
		var h: float = fu.get_multiline_string_size(_frase[0], HORIZONTAL_ALIGNMENT_CENTER, w + 2, tl).y
		var y := 908.0 - h - ((112.0 if juego.cerca != null else 62.0) if t else 0.0)
		tope = minf(tope, y - (66 + sube if _frase[2] != "" else 34))
		_ocupa(Rect2(cx - w / 2 - 30, y - (54 + sube if _frase[2] != "" else 12), w + 60, h + (64 + sube if _frase[2] != "" else 22)))
		imagen("fila.png", Rect2(cx - w / 2 - 30, y - 12, w + 60, h + 22), Color(0, 0, 0, 0.6 * a))
		parrafo(Vector2(cx - w / 2 - 1, y + tl - 2), _frase[0], w + 2, tl, Color(HUESO, a), "barlow-500", HORIZONTAL_ALIGNMENT_CENTER)
		if _frase[2] != "":
			var q: String = _frase[2].to_upper()
			var wq: float = fuente("rajdhani-700").get_string_size(q, 0, -1, tn).x
			imagen("fila.png", Rect2(cx - wq / 2 - 44, y - 48 - sube, wq + 88, 36 + sube), Color(0, 0, 0, 0.6 * a))
			if q != "TÚ":
				draw_circle(Vector2(cx - wq / 2 - 20, y - 26 - sube / 2), 6 + 1.5 * sin(reloj * 9), Color(1, 0.5, 0.25, a))
			texto(Vector2(cx, y - 18), q, tn, Color(ORO, a), "rajdhani-700", 1, 0, 3)
	if _corto[1] > 0 and not juego.panel.visible:
		# arriba de la frase, si hay una
		var a := clampf(_corto[1] * 2, 0, 1)
		var tam := letra(34 if t else 28)
		var fu := fuente("rajdhani-700")
		var w := minf(fu.get_string_size(_corto[0], 0, -1, tam).x, minf(ancho, 720) if t else 1800.0)
		var h := fu.get_multiline_string_size(_corto[0], HORIZONTAL_ALIGNMENT_CENTER, w + 2, tam).y
		var y := tope - h
		_ocupa(Rect2(cx - w / 2 - 34, y - 8, w + 68, h + 18))
		imagen("fila.png", Rect2(cx - w / 2 - 34, y - 8, w + 68, h + 18), Color(0, 0, 0, 0.6 * a))
		parrafo(Vector2(cx - w / 2 - 1, y + tam * 0.86), _corto[0], w + 2, tam, Color(HUESO, a), "rajdhani-700", HORIZONTAL_ALIGNMENT_CENTER)
	if not _avisos.is_empty() and not juego.panel.visible:
		var v: Array = _avisos[0]
		var a := clampf(minf(v[3] * 2.5, (4.2 - v[3]) * 2), 0, 1)
		var cor := (1.0 - a) * 30
		imagen("brocha.png", Rect2(960 - 480, 172, 960, 190), Color(0, 0, 0, 0.72 * a))
		if v[2] != "":
			icono(v[2], Vector2(960, 168 - cor), 84, Color(ORO, a))
		texto(Vector2(960, 268), v[0], 54, Color(HUESO, a), "cinzel-700", 1, 0, 6)
		texto(Vector2(960, 312), v[1], 28, Color(ORO, a), "rajdhani-700", 1, 0, 1)
	if guardado > 0:
		icono("campfire", Vector2(1850, 1030), 38, Color(HUESO, minf(guardado, 1) * (0.6 + 0.4 * sin(reloj * 6))))
	if not _nota.is_empty():
		_dibuja_nota()
	if _caido > 0:
		todo(Color(0.08, 0, 0, _caido * 0.75))
		texto(Vector2(960, 540), "EL VALLE TE VENCIÓ", 76, Color(0.92, 0.2, 0.14, _caido), "cinzel-700", 1, 0, 8)
	if _abre_ojo < 1:
		todo(Color(0, 0, 0, 1 - _abre_ojo))
	if _telon > 0:
		todo(Color(0, 0, 0, minf(_telon, 1)))

func _dibuja_carga() -> void:
	fondo("fondo_menu.webp", Color(0.3, 0.3, 0.3))
	franja(900, 200, Color(0, 0, 0, 0.6))
	icono("paw-print", Vector2(110, 990), 62, Color(ORO, 0.7 + 0.3 * sin(reloj * 5)))
	texto(Vector2(165, 982), "El valle despierta...", 34, HUESO, "rajdhani-700", 0, 0, 2)
	imagen("fila.png", Rect2(160, 996, 1600, 26), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(172, 1004, 1576 * cargando, 9), ORO)

func _borde(c: Color) -> void:
	var o := -_des / _esc
	var s := size / _esc
	var t := Color(c, 0)
	var g := 230.0
	for q in [[o, o + Vector2(s.x, 0), o + Vector2(s.x - g, g), o + Vector2(g, g)], [o + Vector2(0, s.y), o + s, o + s - Vector2(g, g), o + Vector2(g, s.y - g)],
			[o, o + Vector2(0, s.y), o + Vector2(g, s.y - g), o + Vector2(g, g)], [o + Vector2(s.x, 0), o + s, o + s - Vector2(g, g), o + Vector2(s.x - g, g)]]:
		draw_polygon(PackedVector2Array(q), PackedColorArray([c, c, t, t]))

func _ocupa(r: Rect2) -> void:
	ocupa.append(Rect2(_des + r.position * _esc, r.size * _esc))

func _brujula() -> void:
	var g: float = juego.jugador.giro
	var azul = juego.historia.rumbo(true)
	if azul != null:
		var v: Vector3 = azul[0] - juego.jugador.global_position
		var x := 960 + clampf(angle_difference(-g, atan2(v.x, -v.z)), -1.08, 1.08) * 270
		icono(juego.historia.ENCARGOS[Estado.partida.sigue][1], Vector2(x, 88), 27, Color(0.6, 0.9, 1.0))
		azul_en = _des + Vector2(x, 88 + _baja) * _esc
	imagen("linea.png", Rect2(660, 58, 600, 20), Color(1, 1, 1, 0.55))
	var mia = juego.historia.rumbo_mio()
	for k in 24:
		var a := k * TAU / 24.0
		var d := angle_difference(-g, a)
		if absf(d) < 1.05:
			var x := 960 + d * 270
			var al := 1.0 - absf(d) / 1.05
			if k % 6 == 0:
				texto(Vector2(x, 54), ["N", "E", "S", "O"][k / 6], 28, Color(HUESO, al), "rajdhani-700", 1)
			else:
				draw_line(Vector2(x, 48), Vector2(x, 56), Color(HUESO, al * 0.6), 2)
	var j: Vector3 = juego.jugador.global_position
	var m = juego.historia.rumbo()
	var l := []
	for c in juego.historia.campamentos().values():
		if c.fuego and c.pos.distance_to(j) < 260:
			l.append([c.pos, "campfire", Color(1, 0.6, 0.3), false])
	if m != null:
		l.append([m[0], "", ORO, true])
	var xm := -999.0  # dónde quedó el rombo de la misión
	for q in l:
		var v: Vector3 = q[0] - j
		var d := angle_difference(-g, atan2(v.x, -v.z))
		var x := 960 + clampf(d, -1.08, 1.08) * 270
		if q[3]:
			rombo(Vector2(x, 86), (12 if Estado.tactil else 9) + 2 * sin(reloj * 4), ORO)
			xm = x
			rombo_en = _des + Vector2(x, 86 + _baja) * _esc
			texto(Vector2(x, 126 if Estado.tactil else 122), "%d m" % int(m[1]), 30 if Estado.tactil else 21, ORO, "rajdhani-700", 1)
		elif absf(d) < 1.05:
			icono(q[1], Vector2(x, 88), 24, q[2])
	if mia != null:
		var v: Vector3 = mia[0] - j
		var x := 960 + clampf(angle_difference(-g, atan2(v.x, -v.z)), -1.08, 1.08) * 270
		alfiler(Vector2(x, 100), 10 if Estado.tactil else 8)
		# si la misión queda en el mismo rumbo, sus metros van en medio y estos a un lado
		var lado := 104 if Estado.tactil else 74
		var junto := absf(x - xm) < lado
		texto(Vector2(xm + (lado if x >= xm else -lado) if junto else x, 126 if Estado.tactil else 122), "%d m" % int(mia[1]), 30 if Estado.tactil else 21, MIA, "rajdhani-700", 1)

func _mision() -> void:
	var p: Array = juego.historia.dato()
	var c := HUESO.lerp(ORO, clampf(mision_nueva * 1.5, 0, 1))
	var baja := 10.0 if Estado.config.letra else 0.0
	# sombra que se desvanece hacia la derecha, para que se lea sobre las hojas
	var f := Color(0, 0, 0, 0.5)
	var nada := Color(0, 0, 0, 0)
	for q in [[44.0, 66.0, nada, f], [66.0, 138.0 + baja * 2, f, f], [138.0 + baja * 2, 166.0 + baja * 2, f, nada]]:
		draw_polygon(PackedVector2Array([Vector2(-60, q[0]), Vector2(360, q[0]), Vector2(360, q[1]), Vector2(-60, q[1])]), PackedColorArray([q[2], q[2], q[3], q[3]]))
		draw_polygon(PackedVector2Array([Vector2(360, q[0]), Vector2(860, q[0]), Vector2(860, q[1]), Vector2(360, q[1])]), PackedColorArray([q[2], nada, nada, q[3]]))
	texto(Vector2(52, 72), p[0], 21, ORO, "rajdhani-700", 0, 0, 2)
	rombo(Vector2(60, 100), 7, ORO)
	var ta: Array = juego.historia.tarea()
	var s: String = ta[0]
	texto(Vector2(82, 111 + baja / 2), s, letra(29), Color(0, 0, 0, 0.7), "rajdhani-700")
	texto(Vector2(80, 109 + baja / 2), s, letra(29), c, "rajdhani-700")
	var co: String = ta[1]
	if co != "" and (not Estado.tactil or _avisos.is_empty()):
		texto(Vector2(81, 143 + baja * 1.6), co, letra(22), Color(0, 0, 0, 0.7), "barlow-500")
		texto(Vector2(80, 142 + baja * 1.6), co, letra(22), Color(HUESO, 0.85), "barlow-500")
	var id: String = Estado.partida.sigue
	if id != "" and Estado.partida.encargos.has(id):
		var e: Array = juego.historia.ENCARGOS[id]
		var y := 184.0 + baja * 3 if co != "" else 150.0 + baja * 1.6
		icono(e[1], Vector2(62, y - 8), 26, Color(0.6, 0.9, 1.0))
		s = e[2] + ("   %d / %d" % [juego.historia.hechos(id), e[3]] if e[3] > 1 else "")
		texto(Vector2(83, y + 1), s, letra(23), Color(0, 0, 0, 0.7), "rajdhani-700")
		texto(Vector2(82, y), s, letra(23), Color(0.72, 0.92, 1.0), "rajdhani-700")

func _mision_dedo() -> void:
	# lo mismo con letra que se lee en un celular; el consejo se parte en renglones
	var p: Array = juego.historia.dato()
	var ta: Array = juego.historia.tarea()
	var an := 640.0
	var t1 := letra(36)
	var t2 := letra(30)
	var consejo: String = ta[1]
	var alto := fuente("rajdhani-700").get_multiline_string_size(ta[0], HORIZONTAL_ALIGNMENT_LEFT, an, t1).y
	var alto2 := fuente("barlow-500").get_multiline_string_size(consejo, HORIZONTAL_ALIGNMENT_LEFT, an, t2).y if consejo != "" else 0.0
	var id: String = Estado.partida.sigue
	var va: bool = id != "" and Estado.partida.encargos.has(id)
	var fin := 84.0 + alto + alto2 + (22.0 + t2 if va else 0.0)
	_fin_mision = fin
	caja_mision = Rect2(0, _des.y + (24 + _baja) * _esc, _des.x + (_lado + 90 + an) * _esc, fin * _esc)
	var o := 1.0  # hacia dónde se desvanece la sombra
	var ox := 0.0
	if Estado.config.zurdo:
		caja_mision.position.x = _des.x + (_lado + 30) * _esc
		caja_mision.size.x = size.x - caja_mision.position.x
		o = -1.0
		ox = 772.0
	var f := Color(0, 0, 0, 0.55)
	var nada := Color(0, 0, 0, 0)
	for q in [[24.0, 60.0, nada, f], [60.0, fin, f, f], [fin, fin + 40, f, nada]]:
		draw_polygon(PackedVector2Array([Vector2(ox - 400 * o, q[0]), Vector2(ox + 420 * o, q[0]), Vector2(ox + 420 * o, q[1]), Vector2(ox - 400 * o, q[1])]), PackedColorArray([q[2], q[2], q[3], q[3]]))
		draw_polygon(PackedVector2Array([Vector2(ox + 420 * o, q[0]), Vector2(ox + 860 * o, q[0]), Vector2(ox + 860 * o, q[1]), Vector2(ox + 420 * o, q[1])]), PackedColorArray([q[2], nada, nada, q[3]]))
	texto(Vector2(52, 76), p[0], 26, ORO, "rajdhani-700", 0, 0, 2)
	rombo(Vector2(60, 104), 9, ORO)
	parrafo(Vector2(80, 80 + t1), ta[0], an, t1, HUESO.lerp(ORO, clampf(mision_nueva * 1.5, 0, 1)), "rajdhani-700")
	if consejo != "":
		parrafo(Vector2(80, 82 + alto + t2), consejo, an, t2, Color(HUESO, 0.92), "barlow-500")
	if va:
		var s: String = juego.historia.ENCARGOS[id][2]
		if juego.historia.ENCARGOS[id][3] > 1:
			s += "   %d / %d" % [juego.historia.hechos(id), juego.historia.ENCARGOS[id][3]]
		var e: Array = juego.historia.ENCARGOS[id]
		icono(e[1], Vector2(62, fin - 10), 34, Color(0.6, 0.9, 1.0))
		texto(Vector2(86, fin), s, que_quepa(s, "rajdhani-700", an, t2 * 1.6, letra(29)), Color(0.72, 0.92, 1.0), "rajdhani-700")

func _barras(j, inv: Dictionary) -> void:
	var mx: float = Estado.vida_max()
	# marco oscuro con puntas, como los botones
	draw_colored_polygon(PackedVector2Array([Vector2(28, 988), Vector2(46, 970), Vector2(474, 970), Vector2(492, 988), Vector2(474, 1006), Vector2(46, 1006)]), Color(0.08, 0.085, 0.075, 0.82))
	for q in [[Vector2(52, 970), Vector2(468, 970)], [Vector2(52, 1006), Vector2(468, 1006)]]:
		draw_line(q[0], q[1], Color(HUESO, 0.55), 2.0, true)
	for g in [[46.0, -1.0], [474.0, 1.0]]:
		draw_polyline(PackedVector2Array([Vector2(g[0], 964), Vector2(g[0] + 24 * g[1], 988), Vector2(g[0], 1012)]), Color(HUESO, 0.9), 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(g[0] - 2 * g[1], 974), Vector2(g[0] + 12 * g[1], 988), Vector2(g[0] - 2 * g[1], 1002)]), Color(0.91, 0.57, 0.23), 2.5, true)
	icono("health-normal", Vector2(70, 988), 26, HUESO)
	draw_rect(Rect2(94, 979, 370 * clampf(_vida_vis / mx, 0, 1), 18), Color(0.95, 0.85, 0.75, 0.8))
	draw_rect(Rect2(94, 979, 370 * clampf(j.vida / mx, 0, 1), 18), Color(0.80, 0.16, 0.10))
	if j.energia < 99:
		draw_rect(Rect2(94, 1014, 370, 5), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(94, 1014, 370 * j.energia / 100.0, 5), Color(0.9, 0.8, 0.35) if not j._cansado else Color(0.9, 0.3, 0.2))
	if _xp > 0:
		var a := minf(_xp, 1)
		texto(Vector2(52, 956), "Nivel %d" % Estado.partida.nivel, 22, Color(HUESO, a), "rajdhani-700")
		draw_rect(Rect2(140, 946, 324, 5), Color(0, 0, 0, 0.5 * a))
		draw_rect(Rect2(140, 946, 324.0 * Estado.partida.xp / Estado.xp_para(Estado.partida.nivel), 5), Color(ORO, a))
	if Estado.tactil:
		return
	# arma
	icono(["machete", "bow-arrow", "stone-spear"][j.arma], Vector2(1800, 972), 92, Color(HUESO, 0.95))
	if j.arma == 1:
		texto(Vector2(1738, 1000), str(inv.flechas), 46, HUESO if inv.flechas > 0 else Color(0.95, 0.3, 0.2), "rajdhani-700", 2)
	var x := 520.0
	for q in [["H", "vendas", "bandage-roll"], ["T", "trampas", "wolf-trap"]]:
		if inv[q[1]] > 0:
			icono(q[2], Vector2(x + 20, 984), 36, HUESO)
			texto(Vector2(x + 44, 1003), str(inv[q[1]]), 25, HUESO)
			tecla(Vector2(x + 72, 966), q[0], "", 0.8)
			x += 140
	if Estado.partida.puntos > 0:
		tecla(Vector2(1610, 1030), "K", "%d %s" % [Estado.partida.puntos, "punto" if Estado.partida.puntos == 1 else "puntos"], 0.6 + 0.3 * sin(reloj * 3))
	if j.agachado:
		icono("hidden", Vector2(960, 1000), 44, Color(HUESO, 0.75))

func _mira(j) -> void:
	var c := Vector2(960, 540)
	if j.apuntando:
		var r: float = 13.0 + acierto * 8 + 26.0 * (1.0 - j.tension)
		if j.tension > 0:
			draw_arc(c, r + 17, -PI / 2, -PI / 2 + TAU * j.tension, 40, Color(ORO if j.tension >= 1 else HUESO, 0.8), 3, true)
		for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
			draw_line(c + v * r, c + v * (r + 11), HUESO, 2.5, true)
		draw_circle(c, 2.6, ORO)
	elif j.arma == 1:
		draw_circle(c, 2.4, Color(HUESO, 0.55))
	if acierto > 0:
		for v in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + v * 9, c + v * 17, Color(1, 0.35, 0.2, acierto), 3, true)
	if _dolor > 0.1:
		var v: Vector3 = _dir_dolor - j.global_position
		var a := angle_difference(-j.giro, atan2(v.x, -v.z)) - PI / 2
		draw_arc(c, 150, a - 0.3, a + 0.3, 16, Color(0.95, 0.12, 0.08, _dolor), 9, true)

func _marcas() -> void:
	# ojos sobre los animales que te están notando y vida de los heridos
	var cam: Camera3D = juego.jugador.cam
	for a in juego.animales:
		if not a.vivo() or a.fijo or a == jefe:
			continue
		var d: float = a.global_position.distance_to(cam.global_position)
		if d > 60:
			continue
		var p3: Vector3 = a.centro() + Vector3(0, a.t.alto * 0.7 + 0.45, 0)
		var atras := cam.is_position_behind(p3)
		var p := Vector2.INF if atras else (cam.unproject_position(p3) - _des) / _esc
		if a.estado == "alerta" and a.alerta > 0.05:
			if not p.is_finite() or p.x < 40 or p.x > 1880:
				# una fiera que te busca fuera de la vista: el ojo aparece del lado donde está
				if not a.t.has("dano"):
					continue
				var v: Vector3 = a.global_position - juego.jugador.global_position
				var g := angle_difference(-juego.jugador.giro, atan2(v.x, -v.z)) - PI / 2
				p = Vector2(960, 540) + Vector2.from_angle(g) * 215
				draw_arc(Vector2(960, 540), 262, g - 0.09, g + 0.09, 8, Color(1, 0.6, 0.2, 0.9), 5, true)
			# blanco: algo oyó; naranja y rojo: ya casi te descubre
			var c := HUESO.lerp(Color(1, 0.62, 0.15), smoothstep(0.2, 0.45, a.alerta)).lerp(Color(1, 0.2, 0.1), smoothstep(0.6, 0.95, a.alerta))
			draw_circle(p, 25, Color(0, 0, 0, 0.45))
			icono("semi-closed-eye", p, 34, c)
			draw_arc(p, 25, -PI / 2, -PI / 2 + TAU * minf(a.alerta, 1), 24, c, 5, true)
			continue
		if not p.is_finite():
			continue
		if a.vida < a.vida_total() - 0.5:
			draw_rect(Rect2(p - Vector2(36, 3), Vector2(72, 6)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(p - Vector2(36, 3), Vector2(72 * clampf(a.vida / a.vida_total(), 0, 1), 6)), Color(0.85, 0.2, 0.12))

	for n in _numeros:
		if cam.is_position_behind(n[0]):
			continue
		var p: Vector2 = (cam.unproject_position(n[0]) - _des) / _esc
		if p.is_finite():
			var k: float = n[3] / 0.9
			var tam := int((44 if n[2] else 30) * (1.0 + 0.5 * maxf(0.0, 1.0 - n[3] * 8.0)))
			p.y -= 46 * sqrt(k)
			texto(p + Vector2(2, 2), n[1], tam, Color(0, 0, 0, 0.7 * (1 - k * k)), "rajdhani-700", 1)
			texto(p, n[1], tam, Color(ORO if n[2] else HUESO, 1 - k * k), "rajdhani-700", 1)

func _accion_cerca() -> void:
	var c: Dictionary = juego.cerca
	var s: String = "Recoger " + Estado.RECURSOS[c.que][0].to_lower() if c.has("que") else c.texto
	var w: float = fuente("rajdhani-700").get_string_size(s, 0, -1, 29).x + 60
	imagen("fila.png", Rect2(960 - w / 2 - 30, 738, w + 60, 62), Color(0, 0, 0, 0.6))
	tecla(Vector2(960 - w / 2, 750), "E")
	texto(Vector2(960 - w / 2 + 54, 779), s, 29, HUESO)

func _dibuja_nota() -> void:
	todo(Color(0, 0, 0, 0.62 * minf(_t_nota * 4, 1)))
	var y := 170 + 40 * (1.0 - minf(_t_nota * 4, 1))
	var an := 1040.0 if Estado.config.letra else 800.0
	var x := 960 - an / 2
	imagen("panel.png", Rect2(x, y, an, 720), Color(0.87, 0.82, 0.69))
	texto(Vector2(x + 80, y + 120), _nota[0], 42, Color(0.2, 0.12, 0.06), "rajdhani-700")
	imagen("linea.png", Rect2(x + 70, y + 134, an - 160, 22), Color(0.45, 0.25, 0.1, 0.8))
	var tam := que_quepa(_nota[1], "barlow-500", an - 160, 440, letra(30))
	parrafo(Vector2(x + 80, y + 175 + tam), _nota[1], an - 160, tam, Color(0.17, 0.12, 0.08), "barlow-500")
	tecla(Vector2(885, y + 640), "E", "")
	if Estado.tactil:
		texto(Vector2(960, y + 667), "Toca para seguir", 36, Color(0.5, 0.24, 0.06), "rajdhani-700", 1)
	else:
		texto(Vector2(940, y + 667), "Cerrar", 28, Color(0.2, 0.12, 0.06), "rajdhani-700")

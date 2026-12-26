extends Node3D
# El pantano de cristal: una pasarela sobre el agua morada y cinco cristales que repiten lo que oyen.
# Reto: tocarlos en el orden de la canción que Lea dejó grabada, primero un pedazo y luego entera

const SITIO := Vector2(328, 218)
const ALTO := 0.6                      # las tablas, sobre el agua
const LADO := 3.0                      # mitad de la plataforma
const ORILLA := 17.6                   # la pasarela sale hacia el este hasta tierra firme
const LEJOS := 4.5                     # de los cristales al centro
const TALLAS := [4.7, 4.1, 3.6, 3.0, 2.5]   # el más grande es el más grave
const TONOS := [1.0, 9.0 / 8.0, 5.0 / 4.0, 3.0 / 2.0, 5.0 / 3.0]
const CANTO := [2, 4, 3, 1, 2, 1, 0]
const FRASES := [3, 5, 7]              # cuántas notas pide cada vez
const QUIETO := 0.12                   # cuánto brillan cuando nadie los toca
const AYUDA := 3                       # con estos errores seguidos, el que sigue se enciende solo
const PARTE := 2                       # el cristal que se abre

var juego
var hecho := false
var abierto := false
var sonando := false
var al_lograr: Callable
var _az := RandomNumberGenerator.new()
var _mats := []
var _brillo := [0.0, 0.0, 0.0, 0.0, 0.0]
var _colores := []
var _halos := []
var _calla := 0.0        # 1 mientras suena la cinta: los que no cantan se apagan
var _fallos := 0
var _pulso := 0.0
var _usos := []
var _mitades := []
var _resto: MeshInstance3D
var _claro: MeshInstance3D
var _cinta: Dictionary
var _toma: Dictionary
var _oyo := false
var _toco := false
var _frase := 0
var _voy := 0

func _alt(x: float, z: float) -> float:
	return juego.mundo.altura(global_position.x + x, global_position.z + z)

func colocar() -> void:
	# el origen queda a la altura del agua, que es 0
	global_position = Vector3(SITIO.x, 0, SITIO.y)
	juego.mundo.despejar(global_position, 6.2)
	juego.mundo.despejar(global_position + Vector3(ORILLA - 0.5, 0, 0), 1.6)

func entrada() -> Vector3:
	return global_position + Vector3(ORILLA + 2.5, _alt(ORILLA + 2.5, 0), 0)

func a_la_vista() -> Array:
	var l := []
	for x in range(-6, int(ORILLA) + 5, 2):
		for z in ([-4, 0, 4] if x < 5 else [0]):
			l.append(global_position + Vector3(x, _alt(x, z), z))
	return l

# ---------- cristales ----------
func _mat(tono: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.15
	m.emission_enabled = true
	_tinte(m, tono, Estado.partida.final == "antidoto")
	return m

func _tinte(m: StandardMaterial3D, tono: float, limpio: bool) -> void:
	m.albedo_color = Color.from_hsv(0.52, 0.3, 0.9) if limpio else Color.from_hsv(tono, 0.86, 0.72)
	m.emission = Color.from_hsv(0.52, 0.5, 0.6) if limpio else Color.from_hsv(tono, 0.85, 1.0)
	m.emission_energy_multiplier = QUIETO
	var i := _mats.find(m)
	if i >= 0 and i < _colores.size():
		_colores[i] = m.albedo_color

func _punta(st: SurfaceTool, t: Transform3D, r: float, alto: float, de := 0, a := 6) -> void:
	# un cristal de seis lados con la punta de lado; con menos lados queda partido y se ve su cara de adentro
	var abajo := []
	var arriba := []
	for k in range(de, a + 1):
		var v := Vector3(cos(TAU * k / 6), 0, sin(TAU * k / 6))
		abajo.append(v * r * 0.82)
		arriba.append(v * r + Vector3(0, alto * (0.72 + 0.07 * cos(TAU * k / 6 + 0.8)), 0))
	var fin := Vector3(r * 0.2, alto, r * 0.1) if a - de == 6 else Vector3(0, alto, 0)
	for k in a - de:
		var claro := 0.42 + 0.58 * absf(sin((de + k) * 2.3 + alto))
		_cara(st, t, [abajo[k], arriba[k], arriba[k + 1]], claro)
		_cara(st, t, [abajo[k], arriba[k + 1], abajo[k + 1]], claro)
		_cara(st, t, [arriba[k], fin, arriba[k + 1]], claro + 0.45)
	if a - de < 6:
		var n := a - de
		_cara(st, t, [abajo[n], arriba[n], arriba[0]], 1.5)
		_cara(st, t, [abajo[n], arriba[0], abajo[0]], 1.5)
		_cara(st, t, [arriba[n], fin, arriba[0]], 1.6)

func _cara(st: SurfaceTool, t: Transform3D, p: Array, claro: float) -> void:
	var q := p.map(func(v): return t * v)
	var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
	for v in q:
		st.set_color(Color.WHITE * claro * lerpf(0.2, 1.0, smoothstep(-0.6, 2.4, v.y)))
		st.set_normal(n)
		st.add_vertex(v)

func _nueva() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _malla(st: SurfaceTool, mat: Material, lejos: float, sombra := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	if Estado.movil:
		m.visibility_range_end = lejos
	if not sombra or Estado.movil:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func _ramo(st: SurfaceTool, p: Vector3, alto: float, n: int) -> void:
	# puntas chicas que salen inclinadas alrededor de un lugar
	for k in n:
		var g := TAU * k / n + _az.randf_range(-0.4, 0.4)
		var h := alto * _az.randf_range(0.35, 0.75)
		var b := Basis(Vector3(sin(g), 0, -cos(g)), -_az.randf_range(0.25, 0.65)) * Basis(Vector3.UP, g)
		_punta(st, Transform3D(b, p + Vector3(cos(g), 0, sin(g)) * alto * 0.09), h * 0.13, h)

func _lugar(i: int) -> Vector3:
	# en abanico del sur al norte, por el oeste: de la entrada se ven de izquierda a derecha
	var g := PI / 2 + PI * i / 4.0
	return Vector3(cos(g), 0, sin(g))

func _halo(p: Vector3, alto: float) -> MeshInstance3D:
	# resplandor del que canta: de día es lo que se distingue
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	m.mesh.size = Vector2(3.4, alto * 1.7)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.albedo_texture = load("res://ui/brillo.png")
	mat.albedo_color = Color.BLACK
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = p + Vector3(0, alto * 0.58, 0)
	m.visible = false
	add_child(m)
	return m

func _cristales(c: StaticBody3D) -> void:
	for i in 5:
		var d := _lugar(i)
		var p := d * LEJOS
		p.y = _alt(p.x, p.z) - 0.4
		var alto: float = TALLAS[i] - p.y
		var mat := _mat(0.72 + 0.032 * i)
		_mats.append(mat)
		_colores.append(mat.albedo_color)
		_halos.append(_halo(p, alto))
		var st := _nueva()
		_ramo(st, p, TALLAS[i], 5)
		var t := Transform3D(Basis(Vector3.UP, i * 1.3), p)
		if i == PARTE:
			for k in 2:
				var mitad := _nueva()
				_punta(mitad, Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO), 0.62, alto, k * 3, k * 3 + 3)
				var m := _malla(mitad, mat, 150.0)
				m.position = p
				_mitades.append(m)
		else:
			_punta(st, t, 0.38 + 0.06 * TALLAS[i], alto)
		var m := _malla(st, mat, 150.0)
		if i == PARTE:
			_resto = m
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = Vector3(1.1, alto, 1.1)
		s.position = p + Vector3(0, alto / 2, 0)
		c.add_child(s)
		var u := {"pos": global_position + d * (LADO - 0.5) + Vector3(0, ALTO, 0), "radio": 1.5, "texto": "Tocar el cristal", "activo": true}
		u["usar"] = tocar.bind(i)
		juego.interactivos.append(u)
		_usos.append(u)
	# los que nadie toca, regados por el agua
	var st := _nueva()
	for q in [[-9, -7, 2.6], [-12, 1, 3.4], [-8, 9, 2.2], [-2, 12, 1.6], [3, -9, 1.9], [7, 6, 1.5], [9, -5, 1.4], [13, 5, 1.1], [-15, -10, 3.0], [-3, -13, 2.2], [15, -3.5, 0.9]]:
		var p := Vector3(q[0], 0, q[1])
		p.y = _alt(p.x, p.z) - 0.3
		_punta(st, Transform3D(Basis.from_euler(Vector3(0.12, q[0], 0.1)), p), 0.12 * q[2], q[2] - p.y)
		_ramo(st, p, q[2], 4)
	_mats.append(_mat(0.74))
	_malla(st, _mats[5], 120.0, false)

# ---------- la pasarela ----------
func _madera(c: StaticBody3D) -> void:
	var a = load("res://scripts/armar.gd").new()
	var z := -LADO
	while z < LADO:
		var w := _az.randf_range(0.26, 0.36)
		var l := LADO * 2 + _az.randf_range(-0.25, 0.35)
		a.caja("madera_vieja", Vector3(_az.randf_range(-0.12, 0.12), ALTO - 0.04 + _az.randf_range(-0.015, 0.015), z + w / 2), Vector3(l, 0.08, w - 0.03), Vector3(0, _az.randf_range(-0.012, 0.012), 0))
		z += w
	var x := LADO + 0.05
	while x < ORILLA:
		var w := _az.randf_range(0.24, 0.34)
		if _az.randf() > 0.07:
			a.caja("madera_vieja", Vector3(x + w / 2, ALTO - 0.04 + _az.randf_range(-0.02, 0.02), _az.randf_range(-0.1, 0.1)), Vector3(w - 0.03, 0.08, 1.8 + _az.randf_range(-0.2, 0.25)), Vector3(0, _az.randf_range(-0.04, 0.04), 0))
		x += w
	for s in [-1.0, 1.0]:
		a.caja("madera", Vector3((LADO + ORILLA) / 2, ALTO - 0.16, s * 0.62), Vector3(ORILLA - LADO, 0.16, 0.12))
		a.caja("madera", Vector3(0, ALTO - 0.16, s * 2.2), Vector3(LADO * 2 - 0.2, 0.16, 0.14))
		a.caja("madera", Vector3(s * 2.4, ALTO - 0.24, 0), Vector3(0.14, 0.16, LADO * 2 - 0.2))
		# pilotes: unos cuantos asoman
		for q in [[-2.9, 2.9, 0.5], [2.9, 2.9, 0.9], [6.0, 0.95, 0.75], [9.6, 0.95, 0.1], [13.2, 0.95, 0.7], [16.8, 0.95, 0.35]]:
			var y := _alt(q[0], q[1] * s) - 0.4
			var h: float = ALTO + q[2] * (1.0 if s > 0 else 0.6) - y
			a.cilindro("madera", Vector3(q[0], y + h / 2, q[1] * s), 0.1, h, Vector3(0.03 * s, 0, 0.02), Transform3D(), 0.085, 7)
	# reborde, para ver dónde se acaban las tablas; se abre en la pasarela
	for s in [-1.0, 1.0]:
		a.caja("madera", Vector3(0, ALTO + 0.05, s * (LADO + 0.02)), Vector3(LADO * 2 + 0.2, 0.13, 0.13))
		a.caja("madera", Vector3(LADO + 0.02, ALTO + 0.05, s * (LADO + 0.95) / 2), Vector3(0.13, 0.13, LADO - 0.95))
		# tablón con travesaños por donde se vuelve a subir
		var t := Transform3D(Basis(Vector3.RIGHT, s * PI / 4), Vector3(-1.6, ALTO - 1.1, s * (LADO + 1.1)))
		a.caja("madera_vieja", Vector3.ZERO, Vector3(0.8, 0.07, 3.1), Vector3.ZERO, t)
		for k in 6:
			a.caja("madera", Vector3(0, 0.06, -1.25 + 0.5 * k), Vector3(0.74, 0.06, 0.09), Vector3.ZERO, t)
	a.caja("madera", Vector3(-LADO - 0.02, ALTO + 0.05, 0), Vector3(0.13, 0.13, LADO * 2))
	# mesita con la grabadora
	a.caja("madera_vieja", Vector3(2.1, ALTO + 0.74, 2.1), Vector3(0.95, 0.06, 0.7))
	for q in [[-0.4, -0.28], [0.4, -0.28], [-0.4, 0.28], [0.4, 0.28]]:
		a.caja("madera", Vector3(2.1 + q[0], ALTO + 0.36, 2.1 + q[1]), Vector3(0.07, 0.72, 0.07))
	var g := Transform3D(Basis(Vector3.UP, PI + 0.6), Vector3(2.1, ALTO + 0.77, 2.1))
	a.caja("carbon", Vector3(0, 0.11, 0), Vector3(0.52, 0.22, 0.17), Vector3.ZERO, g)
	a.caja("metal", Vector3(0, 0.12, 0.088), Vector3(0.2, 0.12, 0.01), Vector3.ZERO, g)
	for s in [-1.0, 1.0]:
		a.cilindro("metal", Vector3(s * 0.18, 0.11, 0.09), 0.065, 0.02, Vector3(PI / 2, 0, 0), g)
		a.cilindro("papel", Vector3(s * 0.045, 0.12, 0.096), 0.026, 0.01, Vector3(PI / 2, 0, 0), g, -1.0, 8)
		a.caja("metal", Vector3(s * 0.2, 0.27, 0), Vector3(0.02, 0.1, 0.03), Vector3.ZERO, g)
	a.caja("metal", Vector3(0, 0.32, 0), Vector3(0.42, 0.02, 0.03), Vector3.ZERO, g)
	# poste con la hoja clavada
	a.cilindro("madera", Vector3(2.3, ALTO + 0.6, -2.3), 0.09, 1.5, Vector3.ZERO, Transform3D(), 0.08, 7)
	a.caja("madera_vieja", Vector3(2.22, ALTO + 1.1, -2.22), Vector3(0.5, 0.4, 0.04), Vector3(0, -PI / 4, 0))
	a.caja("papel", Vector3(2.195, ALTO + 1.1, -2.195), Vector3(0.24, 0.31, 0.012), Vector3(0, -PI / 4, 0.06))
	a.cerrar(self, 95.0)
	# macizo hasta el fondo, para que nadie quede atorado debajo
	for q in [[Vector3(0, ALTO - 1.5, 0), Vector3(LADO * 2, 3.0, LADO * 2)], [Vector3((LADO + ORILLA) / 2, ALTO - 1.5, 0), Vector3(ORILLA - LADO, 3.0, 1.8)], [Vector3(2.1, ALTO + 0.4, 2.1), Vector3(0.95, 0.8, 0.7)], [Vector3(2.3, ALTO + 0.7, -2.3), Vector3(0.25, 1.4, 0.25)]]:
		_choque(c, Transform3D(Basis(), q[0]), q[1])
	# cuestas bajo el agua por los lados, para que quien caiga pueda volver a subir
	for q in [[0.0, LADO, 0.0, 8.0], [PI / 2, LADO, 0.0, 8.0], [PI, LADO, 0.0, 8.0], [-PI / 2, LADO, 0.0, 8.0], [0.0, 0.9, (LADO + ORILLA) / 2, ORILLA - LADO], [PI, 0.9, -(LADO + ORILLA) / 2, ORILLA - LADO]]:
		var t := Transform3D(Basis(Vector3.UP, q[0]), Vector3.ZERO) * Transform3D(Basis(Vector3.RIGHT, PI / 4), Vector3(q[2], ALTO, q[1]))
		_choque(c, t * Transform3D(Basis(), Vector3(0, -0.2, 1.6)), Vector3(q[3], 0.4, 3.2))
	# rampa enterrada en la orilla
	var baja := maxf(0.0, ALTO - _alt(ORILLA + 1.2, 0)) + 0.12
	var pend := atan2(baja, 1.3)
	_choque(c, Transform3D(Basis(Vector3.BACK, -pend), Vector3(ORILLA - 0.03, ALTO, 0)) * Transform3D(Basis(), Vector3(0.8, -0.15, 0)), Vector3(1.6, 0.3, 1.8))

func _choque(c: StaticBody3D, t: Transform3D, tam: Vector3) -> void:
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = tam
	s.transform = t
	c.add_child(s)

func construir(ya: bool) -> void:
	hecho = ya
	abierto = ya
	_az.seed = 57
	var c := StaticBody3D.new()
	add_child(c)
	_cristales(c)
	_madera(c)
	_cinta = {"pos": global_position + Vector3(1.7, ALTO, 1.7), "radio": 1.9, "texto": "Oír la cinta", "activo": true}
	_cinta["usar"] = oir
	juego.interactivos.append(_cinta)
	var v := {"pos": global_position + Vector3(1.9, ALTO, -1.9), "radio": 1.9, "texto": "Leer la hoja", "activo": true, "nota": "pantano"}
	v["usar"] = func(): juego.historia.leer_nota("pantano")
	juego.interactivos.append(v)
	# el que está adentro: el único que no es morado
	var st := _nueva()
	_punta(st, Transform3D(Basis(), Vector3(0, -0.02, 0)), 0.13, 0.42)
	_punta(st, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.02, 0)), 0.13, 0.3)
	var mc := _mat(0.52)
	mc.albedo_color = Color(0.75, 1.0, 1.0)
	mc.emission = Color(0.45, 0.95, 1.0)
	mc.emission_energy_multiplier = 1.1
	_claro = _malla(st, mc, 60.0, false)
	_claro.position = _lugar(PARTE) * LEJOS + Vector3(0, ALTO + 1.15, 0)
	_claro.visible = false
	_toma = {"pos": _usos[PARTE].pos, "radio": 1.8, "texto": "Tomar el cristal claro", "activo": false}
	_toma["usar"] = _tomar
	juego.interactivos.append(_toma)
	_partir(1.0 if ya else 0.0)

func _partir(t: float) -> void:
	# las dos mitades se vencen hacia los lados
	for k in 2:
		_mitades[k].rotation.x = (1.0 if k == 0 else -1.0) * 0.42 * t

# ---------- la canción ----------
func _activos(si: bool) -> void:
	_cinta.activo = si
	for i in 5:
		_usos[i].activo = si and not (i == PARTE and abierto and not hecho)

func _nota(i: int, db := 0.0) -> void:
	# va directo y no por son3d, que desafina un poco cada sonido a propósito
	juego.sonido.corta_voz()  # que nadie hable encima de las notas
	_brillo[i] = 1.0
	var p := AudioStreamPlayer3D.new()
	p.bus = "Efectos"
	p.stream = load("res://sonidos/nota_cristal.ogg")
	p.volume_db = db
	p.unit_size = 14.0
	p.max_db = 0.0
	p.max_distance = 90.0
	p.pitch_scale = TONOS[i]
	add_child(p)
	p.position = _lugar(i) * LEJOS + Vector3(0, 2, 0)
	Estado._suena(p)

func _espera(s: float) -> Signal:
	return get_tree().create_timer(s, false).timeout

func oir() -> void:
	# la cinta suena y los cristales contestan
	if sonando:
		return
	sonando = true
	_activos(false)
	var cam := _mirar_todos()
	Estado.son3d("abre", _cinta.pos, -4.0, 1.3)
	await _espera(0.9)
	for k in (FRASES[_frase] if not hecho else CANTO.size()):
		_nota(CANTO[k])
		await _espera(0.62)
	await _espera(0.5)
	juego.jugador.cam.make_current()
	cam.queue_free()
	juego.hud.cine = false
	juego.jugador.libre = true
	if _fallos >= AYUDA and not hecho:
		juego.hud.decir("Si me fijo bien, el que sigue brilla un poco.", 4)
	elif not _oyo and not hecho:
		juego.hud.decir("Los cristales repiten la canción de la cinta. Puedo contestarles, en el mismo orden.", 6)
	_oyo = true
	_voy = 0
	sonando = false
	_activos(true)

func _mirar_todos() -> Camera3D:
	# mientras suena la cinta se ven los cinco a la vez, desde la pasarela
	var jug = juego.jugador
	jug.libre = false
	jug.velocity = Vector3.ZERO
	juego.hud.cine = true
	var cam := Camera3D.new()
	add_child(cam)
	cam.far = jug.cam.far
	cam.fov = 62.0
	var inicio: Transform3D = jug.cam.global_transform
	var fin := global_transform * Transform3D(Basis(), Vector3(6.6, 3.6, 0.4)).looking_at(Vector3(-2.4, 1.5, 0), Vector3.UP)
	cam.global_transform = inicio
	cam.make_current()
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_method(func(k): cam.global_transform = inicio.interpolate_with(fin, k), 0.0, 1.0, 0.8)
	return cam

func tocar(i: int) -> void:
	if sonando:
		return
	_nota(i)
	juego.jugador.temblar(0.08)
	if not _oyo and not hecho and not _toco:
		_toco = true
		juego.hud.decir("Suena como una campana. En la mesa hay una grabadora.", 5)
	if not _oyo or hecho or abierto:
		return
	if i != CANTO[_voy]:
		sonando = true
		_activos(false)
		_voy = 0
		_fallos += 1
		await _espera(0.35)
		Estado.son3d("cristal", _usos[i].pos, 2.0, 0.7)
		juego.hud.aviso_corto("Esa no era. Escucha otra vez")
		await _espera(1.3)
		sonando = false
		oir()
		return
	_voy += 1
	if _voy < FRASES[_frase]:
		return
	sonando = true
	_activos(false)
	_frase += 1
	_fallos = 0
	await _espera(1.0)
	if _frase < FRASES.size():
		juego.hud.aviso_corto("La canción sigue   %d / %d" % [_frase, FRASES.size()])
		await _espera(0.8)
		sonando = false
		oir()
	else:
		_abrir()

func _abrir() -> void:
	# el pantano canta entero y el cristal de en medio se parte
	abierto = true
	juego.hud.decir("Ahora cantan todos.", 4)
	for i in CANTO:
		_nota(i)
		await _espera(0.42)
	for i in [0, 2, 3]:
		_nota(i, -4.0)
	Estado.son3d("rompe_cristal", _usos[PARTE].pos, 2.0, 0.8)
	juego.jugador.temblar(0.6)
	_claro.visible = true
	var t := create_tween()
	t.tween_method(_partir, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	sonando = false
	_activos(true)
	_toma.activo = true

func _tomar() -> void:
	_toma.activo = false
	_claro.visible = false
	hecho = true
	_activos(true)
	var l := [["", "Este no es morado. Es claro, como era el agua antes."]]
	if juego.historia.ines_habla():
		l += [["Inés", "¿Qué es eso que suena? Espera. No lo apagues."], ["Inés", "Mi mamá me cantaba eso para dormir."]]
	else:
		l += [["", "Es una canción de cuna. Alguien la cantó aquí, y el pantano no la olvidó."]]
	juego.hud.platica(l)
	al_lograr.call()

func aclarar() -> void:
	# el valle ya se curó: los cristales se quedan, pero transparentes
	for m in _mats:
		_tinte(m, 0.5, true)

func _process(d: float) -> void:
	if juego.jugador.global_position.distance_squared_to(global_position) > 14400.0:
		return
	_calla = move_toward(_calla, 1.0 if sonando and juego.hud.cine else 0.0, d * 3.0)
	_pulso += d
	var toca: int = CANTO[_voy] if _fallos >= AYUDA and not sonando and not abierto and _voy < CANTO.size() else -1
	for i in 5:
		_brillo[i] = move_toward(_brillo[i] * exp(-2.2 * d), 0.0, d * 0.05)
		# el que se va a tocar se enciende un poco
		var cerca := 0.35 if juego.cerca != null and is_same(juego.cerca, _usos[i]) else 0.0
		if i == toca:
			cerca += 0.75 + 0.35 * sin(_pulso * 4.0)
		var b: float = minf(1.0, _brillo[i] * 1.6)
		_mats[i].emission_energy_multiplier = (QUIETO + cerca) * (1.0 - _calla * 0.8) + 2.6 * b
		_mats[i].albedo_color = _colores[i].darkened(0.65 * _calla * (1.0 - b))
		_halos[i].visible = b > 0.02
		_halos[i].material_override.albedo_color = Color.from_hsv(_mats[i].emission.h, 0.45, 1.0) * b
	if _claro.visible:
		_claro.rotation.y += d * 0.8

func muestras() -> Array:
	# para calentar.gd: lo que solo existe aquí
	return [[_claro.mesh, _claro.material_override], [_halos[0].mesh, _halos[0].material_override]]

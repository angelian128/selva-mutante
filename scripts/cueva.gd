extends Node3D
# La cueva tras la cascada: una bóveda de roca pegada al risco del este del rastro. El eje +Z entra al cerro; la boca mira a -Z.
# Reto: encender tres fuegos en el orden en que los animales pintados bajan al agua

const SITIO := Vector2(-29.7, -229.54)
const ADENTRO := Vector2(-0.3827, 0.9239)
const RADIO := 9.0
const FUEGOS := [[Vector3(-3.5, 0, 0.4), "la serpiente", 1], [Vector3(-1.2, 0, 3.2), "el jaguar", 2], [Vector3(3.4, 0, 1.2), "el venado", 0]]   # lugar, animal, turno
const PISTAS := ["Se apagaron. El orden importa.", "Se apagaron. La pintura de la entrada dice quién baja primero al agua.", "Se apagaron. El venado baja primero. El último es al que los otros dos le temen."]
const VUELTAS := 48
const PISOS := 13

var juego
var hecho := false
var al_lograr: Callable
var _n := FastNoiseLite.new()
var _prendidos := []
var _fallos := 0
var _fuegos := [null, null, null]
var _usos := []
var _piso_y := 0.0
var _agua: ShaderMaterial
var _mural: Node3D
# lo del mismo material se junta en una sola malla, para que el celular dibuje poco
var _st_laja := SurfaceTool.new()
var _st_pinta := SurfaceTool.new()
var _st_agua := SurfaceTool.new()

func _alt(x: float, z: float) -> float:
	var p := global_transform * Vector3(x, 0, z)
	return juego.mundo.altura(p.x, p.z) - global_position.y

func colocar() -> void:
	var y: float = juego.mundo.altura(SITIO.x, SITIO.y)
	global_transform = Transform3D(Basis(Vector3(ADENTRO.y, 0, -ADENTRO.x), Vector3.UP, Vector3(ADENTRO.x, 0, ADENTRO.y)), Vector3(SITIO.x, y, SITIO.y))
	juego.mundo.despejar(global_position, RADIO)
	juego.mundo.despejar(global_transform * Vector3(0, 0, -9.5), 3.6)

func adentro(p: Vector3) -> bool:
	var q := global_transform.affine_inverse() * p
	return absf(q.x) < 6.5 and q.z > -6.0 and q.z < 7.0 and q.y < 6.0

func boca() -> Vector3:
	return global_transform * Vector3(0, _alt(0, -9.5), -9.5)

func a_la_vista() -> Array:
	# puntos donde no debe nacer ningún arbusto
	var l := []
	for x in range(-8, 9, 2):
		for z in range(-14, 9, 2):
			l.append(global_transform * Vector3(x, 0, z))
	return l

# ---------- la bóveda ----------
func _fuera(i: int, j: int) -> Vector3:
	var a := TAU * (i % VUELTAS) / VUELTAS
	var f := PI / 2 * j / (PISOS - 1)
	# paredes casi derechas y techo ancho; por atrás se alarga hasta el risco
	var c := pow(cos(f), 0.38) if j < PISOS - 1 else 0.0
	var v := Vector3(sin(a) * c, pow(sin(f), 0.8), -cos(a) * c)
	var p := Vector3(v.x * 7.2, v.y * (5.6 + 3.4 * smoothstep(-0.4, 0.9, v.z)), v.z * (7.6 if v.z < 0.0 else 12.0))
	p += Vector3(v.x, v.y * 0.5, v.z) * (_n.get_noise_3dv(p * 1.0) * 1.7 + _n.get_noise_3dv(p * 2.7) * 0.6)
	return p - Vector3(0, 0.9 if j == 0 else 0.0, 0)

func _dentro(i: int, j: int) -> Vector3:
	var a := TAU * (i % VUELTAS) / VUELTAS
	var f := PI / 2 * j / (PISOS - 1)
	var c := pow(cos(f), 0.5) if j < PISOS - 1 else 0.0
	var v := Vector3(sin(a) * c, sin(f), -cos(a) * c)
	var p := Vector3(v.x * 5.7, v.y * 4.5, v.z * 6.1)
	p += v * _n.get_noise_3dv(p * 1.9 + Vector3(40, 0, 0)) * 0.7
	return p - Vector3(0, 0.6 if j == 0 else 0.0, 0)

func _boca(i: int, j: int) -> bool:
	# celdas que no se hacen: el arco de la entrada
	var k := posmod(i + VUELTAS / 2, VUELTAS) - VUELTAS / 2
	return j < 5 and k >= -2 and k < 2 or j == 5 and k >= -1 and k < 1

func _triangulo(st: SurfaceTool, p: Array, c: Array) -> void:
	for k in [0, 2, 1, 0, 3, 2]:
		st.set_color(c[k])
		st.set_uv(Vector2.ZERO)
		st.add_vertex(p[k])

func _color_fuera(p: Vector3) -> Color:
	var h := clampf(p.y / 7.0, 0.0, 1.0)
	var musgo := clampf(smoothstep(-0.1, 0.35, _n.get_noise_3dv(p * 1.6 + Vector3(9, 9, 9)) + h * 0.35 - 0.1), 0.0, 1.0)
	return Color(0.60, 0.58, 0.53).lerp(Color(0.34, 0.44, 0.20), musgo) * lerpf(0.6, 1.0, h)

func _color_dentro(p: Vector3) -> Color:
	# adentro casi no llega la luz: va pintada, porque el celular no calcula rebotes
	var l := smoothstep(-1.0, -6.4, p.z)
	return Color(0.17, 0.155, 0.14).lerp(Color(0.46, 0.44, 0.40), l * l)

func _boveda() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in PISOS - 1:
		for i in VUELTAS:
			if _boca(i, j):
				continue
			var o := [_fuera(i, j), _fuera(i, j + 1), _fuera(i + 1, j + 1), _fuera(i + 1, j)]
			var d := [_dentro(i, j), _dentro(i + 1, j), _dentro(i + 1, j + 1), _dentro(i, j + 1)]
			_triangulo(st, o, o.map(_color_fuera))
			_triangulo(st, d, d.map(_color_dentro))
	# el grueso de la roca en la entrada
	for j in 7:
		for i in range(-4, 5):
			for q in [[i, j, i + 1, j, i, j - 1], [i, j, i, j + 1, i - 1, j]]:
				if j == 0 and q[5] < 0 or _boca(i, j) == _boca(q[4], q[5]):
					continue
				var a := posmod(q[0], VUELTAS)
				var b := posmod(q[2], VUELTAS)
				var p := [_fuera(a, q[1]), _fuera(b, q[3]), _dentro(b, q[3]), _dentro(a, q[1])]
				# por los dos lados: la cámara pasa rozando
				for v in 2:
					_triangulo(st, p, p.map(func(x): return _color_fuera(x).lerp(_color_dentro(x), 0.55)))
					p.reverse()
	st.index()
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = roca()
	add_child(m)
	m.create_trimesh_collision()
	# piso
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-6, 6):
		for z in range(-7, 7):
			var p := []
			for q in [Vector2(x, z), Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(x, z + 1)]:
				p.append(Vector3(q.x, _alt(q.x, q.y) + 0.05, q.y))
			if Vector2((x + 0.5) / 6.3, (z + 0.5) / 7.0).length() < 1.0:
				p.reverse()
				_triangulo(st, p, p.map(func(v): return _color_dentro(v) * 1.15))
	st.index()
	st.generate_normals()
	m = MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = roca()
	_adentro(m)
	add_child(m)

func _adentro(m: MeshInstance3D) -> void:
	# lo de adentro no da sombra, y en el celular no se dibuja de lejos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Estado.movil:
		m.visibility_range_end = 40.0

static func roca() -> StandardMaterial3D:
	if not Modelo._mats.has("o_cueva"):
		var m := Modelo.tri("roca", Color(1.5, 1.45, 1.38), 0.3)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		Modelo._mats["o_cueva"] = m
	return Modelo._mats["o_cueva"]

static func pintura() -> StandardMaterial3D:
	if not Modelo._mats.has("o_pintura"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://texturas/pinturas.webp")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.95
		Modelo._mats["o_pintura"] = m
	return Modelo._mats["o_pintura"]

# ---------- piedras pintadas ----------
func _laja(p: Vector3, giro: float, tam: Vector2, pinta: Array) -> void:
	# una piedra parada, mirando hacia giro, con figuras: [celda, lugar, tamaño, color]
	var b := Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, -0.06), p + Vector3(0, _alt(p.x, p.z), 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var borde := []
	for k in n:
		var a := TAU * k / n
		var s := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.55), signf(sin(a)) * pow(absf(sin(a)), 0.6))
		s *= 1.0 + _n.get_noise_2d(k * 31.0 + p.x * 50.0, p.z * 40.0) * 0.16
		borde.append(Vector3(s.x * tam.x / 2, tam.y / 2 + s.y * tam.y / 2 - (0.3 if s.y < -0.4 else 0.0), 0))
	var claro := Color(0.62, 0.55, 0.45)
	for k in n:
		var a: Vector3 = borde[k]
		var c: Vector3 = borde[(k + 1) % n]
		var f := Vector3(0, 0, 0.16)
		for q in [Vector3(0, tam.y / 2, 0.2), c * Vector3(0.94, 0.97, 1) + f, a * Vector3(0.94, 0.97, 1) + f]:
			st.set_color(claro)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(q)
		_triangulo(st, [a - f, c - f, c * Vector3(0.94, 0.97, 1) + f, a * Vector3(0.94, 0.97, 1) + f], [claro * 0.5, claro * 0.5, claro, claro])
	st.generate_normals()
	_st_laja.append_from(st.commit(), 0, b)
	_pintar(_st_pinta, b * Transform3D(Basis(), Vector3(0, 0, 0.225)), pinta)

func _pintar(st: SurfaceTool, t: Transform3D, pinta: Array) -> void:
	# un tamaño negativo voltea la figura
	for q in pinta:
		var u := Vector2(q[0] % 4, q[0] / 4) * Vector2(0.25, 0.5)
		for k in [[0, 1], [0, 0], [1, 0], [0, 1], [1, 0], [1, 1]]:
			st.set_color(q[3])
			st.set_uv(u + Vector2(k[0] if q[2] > 0.0 else 1 - k[0], k[1]) * Vector2(0.25, 0.5))
			st.set_normal(t.basis * Vector3.BACK)
			st.add_vertex(t * Vector3(q[1].x + (k[0] - 0.5) * absf(q[2]), q[1].y + (0.5 - k[1]) * absf(q[2]), 0.0))

func _poner(st: SurfaceTool, mat: Material, padre: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	_adentro(m)
	padre.add_child(m)
	return m

# ---------- agua ----------
func _cinta(puntos: Array, ancho: float, espuma: Array) -> void:
	# puntos en metros locales; espuma: [blancura, cuánto se ve] de cada punto
	var st := _st_agua
	var largo := 0.0
	var filas := []
	for i in puntos.size():
		var p: Vector3 = puntos[i]
		if i:
			largo += p.distance_to(puntos[i - 1])
		var v: Vector3 = (puntos[mini(i + 1, puntos.size() - 1)] - puntos[maxi(i - 1, 0)]) * Vector3(1, 0, 1)
		var l := v.normalized().cross(Vector3.UP) if v.length() > 0.05 else Vector3.RIGHT
		filas.append([p, l, largo, espuma[i]])
	for i in filas.size() - 1:
		for k in 4:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var f: Array = filas[i + q[0]]
				var x: float = (k + q[1]) / 4.0
				var w: float = ancho * (1.0 + 0.12 * sin((i + q[0]) * 2.1))
				st.set_color(Color(f[3][0], 0, 0, f[3][1]))
				st.set_uv(Vector2(x, f[2]))
				st.set_normal(Vector3.UP if absf(f[3][0]) < 0.6 else Vector3(0, 0.5, -0.86))
				st.add_vertex(f[0] + f[1] * (x - 0.5) * w)

func _techo(z: float) -> float:
	# lo más alto entre el cerro y la bóveda, sobre el eje
	var r := _alt(0, z)
	for j in PISOS - 1:
		for i in [0, VUELTAS / 2]:
			if i == 0 and j < 6:
				continue
			var a := _fuera(i, j)
			var b := _fuera(i, j + 1)
			if (z - a.z) * (z - b.z) <= 0.0 and absf(a.z - b.z) > 0.001:
				r = maxf(r, lerpf(a.y, b.y, (z - a.z) / (b.z - a.z)))
	return r

func _cascada() -> void:
	_agua = ShaderMaterial.new()
	_agua.shader = load("res://shaders/cascada.gdshader")
	_agua.set_shader_parameter("ruido", juego.mundo.ruido_tex)
	# baja del risco, corre sobre la bóveda y cae frente a la boca
	var p := []
	var e := []
	var z := 15.0
	var y := 99.0
	var labio := _fuera(0, 6)
	while z > labio.z:
		y = minf(y, _techo(z) + 0.28)
		p.append(Vector3(sin(z * 0.6) * 0.35 * smoothstep(-4.0, 2.0, z), y, z))
		e.append([1.0 if p.size() > 1 and p[-2].y - y > 0.35 else 0.55, 0.0 if p.size() == 1 else 1.0])
		z -= 0.6
	var orilla := minf(labio.z - 0.9, -8.6)
	for k in range(1, 9):
		var t := k / 8.0
		p.append(Vector3(0, lerpf(y, 0.0, t * t), lerpf(labio.z, orilla, minf(1.0, pow(t, 0.55)))))
		e.append([lerpf(0.8, 1.0, t), 1.0 if k < 8 else 0.0])
	_cinta(p, 3.0, e)
	# poza: anillos de espuma que se abren desde donde cae
	var st := _st_agua
	var c := Vector3(0, 0, orilla - 0.4)
	var nivel := _alt(c.x, c.z) + 0.12
	for k in 28:
		for r in 5:
			for q in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var a: float = TAU * (k + q[1]) / 28.0
				var s: float = (r + q[0]) / 5.0
				var radio := s * (2.9 + 0.35 * sin(a * 3.0 + 1.0))
				st.set_color(Color(1.0 - s * 0.75, 0, 0, 1.0 if s < 0.95 else 0.0))
				st.set_uv(Vector2(0.3 + 0.4 * absf(fmod(a / PI, 2.0) - 1.0), s * 3.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(c.x + cos(a) * radio * 1.15, maxf(nivel, _alt(c.x + cos(a) * radio * 1.15, c.z + sin(a) * radio) + 0.05), c.z + sin(a) * radio))
	# arroyo hasta el lago
	p = []
	e = []
	for k in 25:
		var t := k / 24.0
		var q := Vector3(2.0 + 13.0 * t, 0, -10.2 - 9.5 * t + sin(t * 9.0) * 0.8)
		q.y = _alt(q.x, q.z) + 0.07
		p.append(q)
		e.append([0.35, minf(1.0, t * 8.0) * minf(1.0, (1.0 - t) * 5.0)])
	_cinta(p, 1.5, e)
	var w := MeshInstance3D.new()
	w.mesh = st.commit()
	w.material_override = _agua
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)
	var s := AudioStreamPlayer3D.new()
	s.stream = Estado.en_bucle("lluvia")
	s.bus = "Efectos"
	s.pitch_scale = 0.72
	s.unit_size = 5.0
	s.max_distance = 46.0
	s.volume_db = -3.0
	add_child(s)
	s.position = Vector3(0, 1.0, orilla)
	s.play()
	# piedras junto a la boca y en la poza, las mismas del valle
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Plantas.ligera("rock_moss_set_01", 1).duplicate()
	mm.mesh.surface_set_material(0, Plantas.solido("rock_moss_set_01", Color(0.66, 0.69, 0.66)))
	var l := [[-3.2, -8.0, 1.5], [3.3, -7.9, 1.7], [-3.9, -9.8, 0.9], [3.9, -9.4, 0.8], [-2.8, -11.8, 0.7], [0.6, -12.6, 0.6], [-6.4, -5.6, 1.9], [6.6, -5.2, 1.8]]
	mm.instance_count = l.size()
	for i in l.size():
		var q := Vector3(l[i][0], 0, l[i][1])
		q.y = _alt(q.x, q.z) - 0.15 * l[i][2]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.3).scaled(Vector3.ONE * l[i][2]), q))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	add_child(n)

func construir(ya: bool) -> void:
	hecho = ya
	_n.seed = 63
	_n.frequency = 0.16
	for st in [_st_laja, _st_pinta, _st_agua]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_boveda()
	_cascada()
	var ocre := Color(0.55, 0.13, 0.05)
	var negro := Color(0.10, 0.07, 0.06)
	# la pintura que da el orden: bajan al agua de uno en uno
	_laja(Vector3(3.6, 0, -2.6), -PI / 2 - 0.35, Vector2(3.0, 1.9), [[0, Vector2(0.95, 1.2), 0.85, ocre], [1, Vector2(0.05, 1.12), 0.8, ocre], [2, Vector2(-0.88, 1.15), 0.85, ocre], [6, Vector2(0.75, 0.5), 0.75, negro], [6, Vector2(0.0, 0.5), 0.75, negro], [6, Vector2(-0.75, 0.5), 0.75, negro]])
	for i in 3:
		var f: Array = FUEGOS[i]
		var p: Vector3 = f[0]
		var hacia := atan2(-p.x, -p.z - 1.0)
		_laja(p - Vector3(sin(hacia), 0, cos(hacia)) * 1.15, hacia, Vector2(1.25, 1.7), [[[1, 2, 0][i], Vector2(0, 1.0), 1.0, ocre]])
		var q := p + Vector3(0, _alt(p.x, p.z) + 0.05, 0)
		for n in Modelo.objeto(self, ["fogata_piedras", "fogata_lenos"]).get_children():
			n.position = q
			_adentro(n)
		var u := {"pos": global_transform * q, "radio": 2.3, "texto": "Encender el fuego: " + f[1], "activo": not hecho}
		u["usar"] = _encender.bind(i)
		juego.interactivos.append(u)
		_usos.append(u)
	var v := {"pos": global_transform * (Vector3(2.7, 0.6 + _alt(2.7, -2.4), -2.4)), "radio": 2.0, "texto": "Mirar la pintura", "activo": true, "nota": "cueva"}
	v["usar"] = func(): juego.historia.leer_nota("cueva")
	juego.interactivos.append(v)
	# el mural del fondo solo se ve con los tres fuegos
	_laja(Vector3(1.4, 0, 4.7), PI - 0.12, Vector2(3.4, 2.7), [[4, Vector2(-1.25, 2.2), 0.42, negro], [5, Vector2(-0.8, 2.35), 0.4, negro], [4, Vector2(1.2, 2.25), 0.44, negro]])
	var t := Transform3D(Basis(Vector3.UP, PI - 0.12) * Basis(Vector3.RIGHT, -0.06), Vector3(1.4, _alt(1.4, 4.7), 4.7))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_pintar(st, t * Transform3D(Basis(), Vector3(0, 0, 0.228)), [[3, Vector2(-0.8, 1.25), 1.5, ocre], [2, Vector2(0.75, 1.15), -1.4, ocre], [6, Vector2(0, 0.42), 0.9, Color(0.08, 0.22, 0.26)], [7, Vector2(0.05, 2.1), 0.7, ocre]])
	_mural = _poner(st, pintura(), self)
	_poner(_st_pinta, pintura(), self)
	_poner(_st_laja, roca(), self).create_trimesh_collision()
	_mural.visible = hecho
	if hecho:
		for i in 3:
			_prender(i)

func _prender(i: int) -> void:
	var p: Vector3 = FUEGOS[i][0]
	_fuegos[i] = juego.fogata(global_transform * (p + Vector3(0, _alt(p.x, p.z) + 0.05, 0)))
	_usos[i].activo = false

func _encender(i: int) -> void:
	_prender(i)
	Estado.son("fuego_prende", -2)
	_prendidos.append(i)
	if FUEGOS[i][2] != _prendidos.size() - 1:
		# fuera de turno: se apagan todos
		for u in _usos:
			u.activo = false
		await get_tree().create_timer(1.1, false).timeout
		Estado.son("no", -4)
		_fallos += 1
		juego.hud.decir(PISTAS[mini(_fallos, PISTAS.size()) - 1], 4 if _fallos == 1 else 6)
		_prendidos.clear()
		for k in 3:
			_usos[k].activo = true
			if _fuegos[k]:
				juego.apagar(_fuegos[k])
				_fuegos[k] = null
		return
	if _prendidos.size() < 3:
		return
	hecho = true
	await get_tree().create_timer(0.8, false).timeout
	_mural.visible = true
	Estado.son("instinto", -2)
	juego.hud.platica([["", "Con los tres fuegos aparece otra pintura. Alguien baja su arco frente a un jaguar."], ["", "Los dos beben de la misma agua."], ["", "Abajo hay tres cabezas de piedra junto a un lago redondo. Al suroeste."]])
	al_lograr.call()

func _process(_d: float) -> void:
	_agua.set_shader_parameter("dia", juego.mundo.mat_agua.get_shader_parameter("dia") if juego.mundo.mat_agua.get_shader_parameter("dia") != null else 1.0)

func muestras() -> Array:
	# para calentar.gd: [malla, material] de los efectos que solo existen aquí
	var q := QuadMesh.new()
	var a := q.surface_get_arrays(0)
	a[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return [[m, roca()], [m, pintura()], [m, _agua]]

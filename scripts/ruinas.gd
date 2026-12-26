extends Node3D
# Las ruinas hundidas: una plataforma de piedra a la orilla del lago del suroeste. Los ejes son los del mundo: -Z es el norte y +X el este.
# Reto: girar tres cabezas de piedra hacia donde dice la inscripción. El estanque se vacía y su piso baja en escalones

const Cueva := preload("res://scripts/cueva.gd")
const SITIO := Vector2(-364, 292)
const ALTO := 1.9          # la plataforma, sobre el agua del lago
const FONDO := 1.5         # piso del estanque lleno
const BAJO := 0.25         # último escalón, ya vacío
const MEDIO := Vector2(6.0, 5.5)
const POZO := Vector2(3.0, 2.5)
const LOSAS := 6
# lugar, nombre, figura de la pintura, hacia dónde empieza, hacia dónde debe mirar (0 norte, 1 este, 2 sur, 3 oeste)
const CABEZAS := [[Vector3(4.4, 0, -3.8), "el venado", 0, 2, 1], [Vector3(-4.4, 0, -3.8), "el jaguar", 2, 0, 3], [Vector3(4.4, 0, 3.8), "la serpiente", 1, 1, 2]]
const RUMBOS := ["norte", "este", "sur", "oeste"]

var juego
var hecho := false
var abierto := false
var al_lograr: Callable
var _n := FastNoiseLite.new()
var _st := SurfaceTool.new()
var _mira := [0, 0, 0]
var _nodos := []
var _usos := []
var _losas := []
var _rampa: AnimatableBody3D
var _agua: MeshInstance3D
var _mat_agua: ShaderMaterial
var _concha: MeshInstance3D
var _toma: Dictionary
var _k := 0
var _giros := 0

func _alt(x: float, z: float) -> float:
	return juego.mundo.altura(global_position.x + x, global_position.z + z)

func colocar() -> void:
	# el origen queda a la altura del lago, que es 0
	global_position = Vector3(SITIO.x, 0, SITIO.y)
	juego.mundo.despejar(global_position, 8.5)
	juego.mundo.despejar(global_position + Vector3(0, 0, 8.5), 3.0)

func a_la_vista() -> Array:
	var l := []
	for x in range(-8, 9, 2):
		for z in range(-8, 13, 2):
			l.append(global_position + Vector3(x, _alt(x, z), z))
	return l

# ---------- piedra ----------
func _tono(p: Vector3, n: Vector3, claro: float) -> Color:
	# musgo arriba y en manchas, piedra oscura donde llega el agua
	var musgo := smoothstep(0.0, 0.4, _n.get_noise_3dv(p * 2.2) + n.y * 0.22 - 0.02)
	return Color(0.62, 0.61, 0.57).lerp(Color(0.33, 0.39, 0.23), musgo * 0.7) * claro * lerpf(0.42, 1.0, smoothstep(-0.2, 0.7, p.y))

func _cara(st: SurfaceTool, t: Transform3D, p: Array, claro: float) -> void:
	# cuatro esquinas vistas desde afuera, en el sentido del reloj
	var q := p.map(func(v): return t * v)
	var n: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_color(_tono(q[k], n, claro))
		st.set_uv(Vector2.ZERO)
		st.set_normal(n)
		st.add_vertex(q[k])

func _bloque(st: SurfaceTool, t: Transform3D, tam: Vector3, gasto := 0.05, punta := 1.0) -> void:
	# caja de piedra con las esquinas gastadas; punta < 1 la adelgaza arriba
	_k += 1
	var c := []
	for i in 8:
		var s := Vector3(-1 if i & 1 == 0 else 1, -1 if i & 2 == 0 else 1, -1 if i & 4 == 0 else 1)
		var v := s * tam * 0.5
		if s.y > 0:
			v *= Vector3(punta, 1, punta)
		c.append(v - s * gasto * (0.5 + _n.get_noise_2d(_k * 37.0 + i * 11.0, i * 53.0)))
	var claro := 0.92 + 0.35 * _n.get_noise_2d(_k * 71.0, 5.0)
	for f in [[4, 6, 7, 5], [1, 3, 2, 0], [5, 7, 3, 1], [0, 2, 6, 4], [6, 2, 3, 7], [0, 4, 5, 1]]:
		_cara(st, t, f.map(func(i): return c[i]), claro)

func _tambor(st: SurfaceTool, t: Transform3D, r: float, alto: float, r2 := -1.0) -> void:
	_k += 1
	var a := []
	var b := []
	for k in 8:
		var v := Vector3(cos(TAU * k / 8), 0, sin(TAU * k / 8))
		a.append(v * r - Vector3(0, alto / 2, 0))
		b.append(v * (r if r2 < 0.0 else r2) + Vector3(0, alto / 2, 0))
	var claro := 0.92 + 0.35 * _n.get_noise_2d(_k * 71.0, 5.0)
	for k in 8:
		var m := (k + 1) % 8
		_cara(st, t, [a[m], b[m], b[k], a[k]], claro)
		if k % 2 == 0:
			_cara(st, t, [Vector3(0, alto / 2, 0), b[k], b[m], b[(k + 2) % 8]], claro)

func _malla(st: SurfaceTool, padre: Node3D, lejos: float, sombra: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Cueva.roca()
	if Estado.movil:
		m.visibility_range_end = lejos
	if not sombra:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(m)
	return m

func _nueva() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _choque(c: Node3D, t: Transform3D, tam: Vector3) -> CollisionShape3D:
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = tam
	c.add_child(s)
	s.transform = t
	return s

func _en(x: float, y: float, z: float, giro := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(giro), Vector3(x, y, z))

# ---------- la plataforma ----------
func _plataforma(c: StaticBody3D) -> void:
	# muros por hiladas, con las juntas corridas
	var h := 0.64
	for lado in 4:
		var largo: float = MEDIO.x if lado % 2 == 0 else MEDIO.y
		var fuera: float = MEDIO.y if lado % 2 == 0 else MEDIO.x
		var g := Transform3D(Basis(Vector3.UP, lado * PI / 2), Vector3.ZERO)
		for j in 5:
			var y := ALTO - h * (j + 0.5)
			var x := -largo + (0.0 if j % 2 == 0 else -0.6)
			while x < largo:
				var w := 1.45 + 0.5 * _n.get_noise_2d(x * 40.0 + lado * 200.0, j * 90.0)
				var a := maxf(x, -largo)
				var b := minf(x + w, largo)
				x += w
				# del lado del lago se cayeron unas piedras de la orilla
				if b - a < 0.25 or lado == 2 and j == 0 and a > 1.6:
					continue
				_bloque(_st, g * _en((a + b) / 2, y, fuera - 0.45 + 0.05 * _n.get_noise_2d(a * 90.0, j * 33.0)), Vector3(b - a - 0.03, h - 0.02, 0.9))
	# piso de losas alrededor del estanque
	for i in 8:
		for j in 8:
			var x := -MEDIO.x + 0.75 + 1.5 * i
			var z := -MEDIO.y + 0.6875 + 1.375 * j
			if absf(x) < POZO.x and absf(z) < POZO.y - 0.1:
				continue
			_bloque(_st, _en(x, ALTO - 0.17 + 0.03 * _n.get_noise_2d(i * 77.0, j * 91.0), z), Vector3(1.47, 0.4, 1.35), 0.04)
	# brocal y paredes del estanque
	for s in [-1.0, 1.0]:
		_bloque(_st, _en(0, 0.98, s * (POZO.y + 0.25)), Vector3(POZO.x * 2 + 1.0, 2.0, 0.5), 0.03)
		_bloque(_st, _en(s * (POZO.x + 0.25), 0.98, 0), Vector3(0.5, 2.0, POZO.y * 2 + 0.2), 0.03)
		_choque(c, _en(0, ALTO / 2 - 1.5, s * (MEDIO.y + POZO.y) / 2), Vector3(MEDIO.x * 2, ALTO + 3.0, MEDIO.y - POZO.y))
		_choque(c, _en(s * (MEDIO.x + POZO.x) / 2, ALTO / 2 - 1.5, 0), Vector3(MEDIO.x - POZO.x, ALTO + 3.0, POZO.y * 2))
	_bloque(_st, _en(-POZO.x + 0.3, 0.72, 0), Vector3(0.6, 1.96, POZO.y * 2), 0.03)
	_bloque(_st, _en(0, -0.3, 0), Vector3(POZO.x * 2, 0.8, POZO.y * 2), 0.0)
	# las rampas empiezan apenas afuera de la orilla, para que el pie no tope con un filo
	_choque(c, _en(-POZO.x + 0.06, ALTO, 0, Vector3(0, 0, -0.62)) * _en(0.35, -0.2, 0), Vector3(0.9, 0.4, POZO.y * 2))
	_choque(c, _en(0, -0.4, 0), Vector3(POZO.x * 2, 1.0, POZO.y * 2))
	# escalera del sur, hasta meterse en la tierra
	var baja := ALTO - minf(_alt(-1.5, 10.0), _alt(1.5, 10.0)) + 0.5
	var pasos := ceili(baja / 0.21)
	for k in pasos:
		_bloque(_st, _en(0, ALTO - 0.21 * (k + 1) - 0.4, MEDIO.y + 0.33 * (k + 0.5)), Vector3(4.2, 0.8, 0.36), 0.04)
	var pend := atan2(0.21, 0.33)
	var d := Vector2(0.33, 0.21).length() * pasos
	_choque(c, _en(0, ALTO, MEDIO.y + 0.1, Vector3(pend, 0, 0)) * _en(0, -0.2, d / 2), Vector3(4.2, 0.4, d))
	for s in [-1.0, 1.0]:
		_bloque(_st, _en(s * 2.4, ALTO - 0.75, MEDIO.y + 0.7), Vector3(0.7, 2.2, 1.5), 0.08)
		_choque(c, _en(s * 2.4, ALTO - 0.75, MEDIO.y + 0.7), Vector3(0.7, 2.2, 1.5))

func _alrededor(c: StaticBody3D) -> void:
	# portal del norte, con el dintel vencido
	for s in [-1.0, 1.0]:
		var alto := 4 if s < 0.0 else 3
		for k in alto:
			_bloque(_st, _en(s * 2.0, ALTO + 0.5 + k * 0.98, -4.6, Vector3(0, 0.05 * _n.get_noise_2d(k * 90.0, s * 40.0) * 4.0, 0)), Vector3(0.95 - k * 0.04, 1.0, 0.95 - k * 0.04), 0.06)
		_choque(c, _en(s * 2.0, ALTO + alto * 0.49, -4.6), Vector3(0.95, alto * 0.98, 0.95))
	_bloque(_st, _en(0.0, ALTO + 3.62, -4.6, Vector3(0.0, 0.03, -0.24)), Vector3(5.2, 0.75, 1.0), 0.09)
	# columnas rotas dentro del lago y piedras caídas
	for q in [[8.6, -5.0, 3.4, 0.06, 0.1], [11.5, -0.5, 1.9, -0.05, 0.08], [6.0, -10.5, 2.5, 0.12, -0.05], [-2.0, -10.0, 1.3, -0.1, 0.06], [12.5, -8.0, 2.7, -0.2, -0.24]]:
		var y := _alt(q[0], q[1]) - 0.3
		var base := _en(q[0], y, q[1], Vector3(q[3], 0, q[4]))
		var alto: float = q[2] - y
		var n := ceili(alto / 0.95)
		for k in n:
			_tambor(_st, base * _en(0, (k + 0.5) * alto / n, 0, Vector3(0, k * 0.4, 0)), 0.58 - k * 0.012, alto / n - 0.03, -1.0 if k < n - 1 else 0.44)
		_choque(c, base * _en(0, alto / 2, 0), Vector3(1.0, alto, 1.0))
	for q in [[4.0, -6.9, 1.1, 0.5], [2.4, -7.6, 0.8, 1.3], [5.8, -6.8, 0.9, 2.1], [-7.2, 2.0, 0.9, 0.7], [-7.0, -3.4, 0.7, 1.9], [4.3, 7.4, 0.8, 0.4], [-4.4, 9.2, 0.6, 1.0]]:
		_bloque(_st, _en(q[0], maxf(_alt(q[0], q[1]), -0.5) + 0.15, q[1], Vector3(0.25, q[3], 0.2)), Vector3(1.3, 0.8, 0.95) * q[2], 0.1)

# ---------- las tres cabezas ----------
func _cabeza(st: SurfaceTool, i: int) -> void:
	# miran a -Z
	var ojo := []
	match i:
		0:
			_bloque(st, _en(0, 0.42, 0.05), Vector3(0.62, 0.74, 0.62), 0.07, 0.9)
			_bloque(st, _en(0, 0.3, -0.42, Vector3(0.12, 0, 0)), Vector3(0.36, 0.36, 0.55), 0.06)
			for s in [-1.0, 1.0]:
				_bloque(st, _en(s * 0.43, 0.62, 0.1, Vector3(0, s * 0.4, s * 0.5)), Vector3(0.36, 0.17, 0.12), 0.03)
				_bloque(st, _en(s * 0.24, 1.08, 0.12, Vector3(0, 0, -s * 0.32)), Vector3(0.12, 0.72, 0.12), 0.01, 0.8)
				_bloque(st, _en(s * 0.42, 1.12, 0.12, Vector3(0, 0, -s * 1.1)), Vector3(0.1, 0.4, 0.1), 0.01, 0.7)
				_bloque(st, _en(s * 0.31, 1.42, 0.12, Vector3(0, 0, s * 0.35)), Vector3(0.1, 0.42, 0.1), 0.01, 0.6)
			ojo = [0.24, 0.52, -0.21]
		1:
			_bloque(st, _en(0, 0.42, 0.08), Vector3(0.9, 0.78, 0.7), 0.1, 0.86)
			_bloque(st, _en(0, 0.33, -0.36), Vector3(0.56, 0.28, 0.32), 0.05)
			_bloque(st, _en(0, 0.08, -0.32), Vector3(0.5, 0.13, 0.3), 0.03)
			for s in [-1.0, 1.0]:
				_bloque(st, _en(s * 0.33, 0.86, 0.12), Vector3(0.26, 0.24, 0.16), 0.04, 0.7)
				_bloque(st, _en(s * 0.18, 0.14, -0.49, Vector3(PI, 0, 0)), Vector3(0.09, 0.2, 0.08), 0.0, 0.3)
			ojo = [0.23, 0.57, -0.24]
		2:
			_tambor(st, _en(0, 0.12, 0.05), 0.56, 0.24)
			_tambor(st, _en(0, 0.33, 0.1), 0.42, 0.2)
			_bloque(st, _en(0, 0.58, 0.12, Vector3(0.3, 0, 0)), Vector3(0.4, 0.5, 0.36), 0.05)
			_bloque(st, _en(0, 0.86, -0.18), Vector3(0.62, 0.26, 0.86), 0.09, 0.8)
			_bloque(st, _en(0, 0.68, -0.22), Vector3(0.48, 0.1, 0.7), 0.04)
			for s in [-1.0, 1.0]:
				_bloque(st, _en(s * 0.05, 0.75, -0.72, Vector3(0, -s * 0.35, 0)), Vector3(0.05, 0.05, 0.34), 0.0)
			ojo = [0.25, 0.89, -0.32]
	for s in [-1.0, 1.0]:
		# ojos: piedra negra, un poco salida
		var m := BoxMesh.new()
		m.size = Vector3(0.1, 0.09, 0.1)
		var a := m.get_mesh_arrays()
		for k in a[Mesh.ARRAY_INDEX]:
			st.set_color(Color(0.05, 0.045, 0.04))
			st.set_uv(Vector2.ZERO)
			st.set_normal(a[Mesh.ARRAY_NORMAL][k])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][k] + Vector3(s * ojo[0], ojo[1], ojo[2]))

func _figura(st: SurfaceTool, t: Transform3D, celda: int, tam: float) -> void:
	var u := Vector2(celda % 4, celda / 4) * Vector2(0.25, 0.5)
	for q in [[0, 1], [0, 0], [1, 0], [0, 1], [1, 0], [1, 1]]:
		st.set_color(Color(0.55, 0.13, 0.05))
		st.set_uv(u + Vector2(q[0], q[1]) * Vector2(0.25, 0.5))
		st.set_normal(t.basis * Vector3.BACK)
		st.add_vertex(t * Vector3((q[0] - 0.5) * tam, (0.5 - q[1]) * tam, 0))

func construir(ya: bool) -> void:
	hecho = ya
	abierto = ya
	_n.seed = 91
	_n.frequency = 0.16
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := StaticBody3D.new()
	add_child(c)
	_plataforma(c)
	_alrededor(c)
	var pinta := _nueva()
	for i in 3:
		var q: Array = CABEZAS[i]
		_bloque(_st, _en(q[0].x, ALTO + 0.45, q[0].z), Vector3(1.0, 1.0, 1.0), 0.0)
		_choque(c, _en(q[0].x, ALTO + 0.9, q[0].z), Vector3(1.0, 1.8, 1.0))
		for k in 4:
			# el animal pintado en las cuatro caras del pedestal
			_figura(pinta, _en(q[0].x, ALTO + 0.5, q[0].z, Vector3(0, k * PI / 2, 0)) * _en(0, 0, 0.505), q[2], 0.72)
		var st := _nueva()
		_cabeza(st, i)
		var m := _malla(st, self, 70.0, true)
		m.position = q[0] + Vector3(0, ALTO + 0.95, 0)
		_mira[i] = q[4] if ya else q[3]
		m.rotation.y = -_mira[i] * PI / 2
		_nodos.append(m)
		var u := {"pos": global_position + q[0] * Vector3(0.86, 0, 0.86) + Vector3(0, ALTO, 0), "radio": 2.3, "texto": "Girar " + q[1], "activo": not ya}
		u["usar"] = _girar.bind(i)
		juego.interactivos.append(u)
		_usos.append(u)
	# la piedra con la pista, al pie de la escalera
	var y := _alt(3.6, 9.4)
	var piedra := _en(3.6, y + 0.5, 9.4, Vector3(-0.25, 0.4, 0))
	for q in [[0, -0.3, 0.45], [2, 0.3, 0.45], [1, 0.0, -0.02], [7, 0.0, 0.72]]:
		_figura(pinta, piedra * _en(q[1], q[2], 0.18), q[0], 0.5 if q[0] < 7 else 0.24)
	var pm := MeshInstance3D.new()
	pm.mesh = pinta.commit()
	pm.material_override = Cueva.pintura()
	pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Estado.movil:
		pm.visibility_range_end = 40.0
	add_child(pm)
	_bloque(_st, piedra, Vector3(1.3, 1.7, 0.35), 0.06)
	_choque(c, piedra, Vector3(1.3, 1.7, 0.35))
	var v := {"pos": global_position + Vector3(3.8, y + 0.2, 10.0), "radio": 2.2, "texto": "Leer la piedra", "activo": true, "nota": "ruinas"}
	v["usar"] = func(): juego.historia.leer_nota("ruinas")
	juego.interactivos.append(v)
	# pedestal del estanque: asoma cuando baja el piso
	_bloque(_st, _en(2.35, 0.35, 0), Vector3(0.6, 1.1, 0.6), 0.04)
	_malla(_st, self, 150.0, true)
	_estanque()
	_nivel(1.0 if ya else 0.0)

# ---------- el estanque ----------
func _estanque() -> void:
	var ancho := (POZO.x * 2 - 0.6) / LOSAS
	for i in LOSAS:
		var st := _nueva()
		_bloque(st, Transform3D(), Vector3(ancho - 0.02, 0.42, POZO.y * 2 - 0.02), 0.03)
		_losas.append(_malla(st, self, 45.0, false))
		_losas[i].position = Vector3(-POZO.x + 0.6 + ancho * (i + 0.5), 0, 0)
	# un solo piso que se inclina: el cazador baja con él
	_rampa = AnimatableBody3D.new()
	_rampa.sync_to_physics = false
	add_child(_rampa)
	_rampa.position = Vector3(-POZO.x + 0.6, FONDO, 0)
	_choque(_rampa, _en(ancho * LOSAS / 2, -0.15, 0), Vector3(ancho * LOSAS + 0.3, 0.3, POZO.y * 2))
	# el agua usa el mismo efecto que la cascada, casi quieto
	_mat_agua = ShaderMaterial.new()
	_mat_agua.shader = load("res://shaders/cascada.gdshader")
	_mat_agua.set_shader_parameter("ruido", juego.mundo.ruido_tex)
	var w := _nueva()
	for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
		w.set_color(Color(0.22, 0, 0, 1.0))
		w.set_uv(Vector2(0.25 + 0.5 * q[0], q[1] * 2.0))
		w.set_normal(Vector3.UP)
		w.add_vertex(Vector3((q[0] * 2 - 1) * POZO.x, 0, (q[1] * 2 - 1) * POZO.y))
	_agua = MeshInstance3D.new()
	_agua.mesh = w.commit()
	_agua.material_override = _mat_agua
	_agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if Estado.movil:
		_agua.visibility_range_end = 45.0
	add_child(_agua)
	# la concha, una espiral
	var s := _nueva()
	for k in 14:
		var a := k * 0.62
		var r := 0.2 * pow(0.86, k)
		_tambor(s, _en(cos(a) * r, r * 0.7 + k * 0.012, sin(a) * r, Vector3(PI / 2, -a, 0)), r * 0.75, r * 0.9, r * 0.6)
	_concha = MeshInstance3D.new()
	_concha.mesh = s.commit()
	var mc := StandardMaterial3D.new()
	mc.albedo_color = Color(0.88, 0.55, 0.46)
	mc.roughness = 0.3
	_concha.material_override = mc
	_concha.position = Vector3(2.35, 0.9, 0)
	_concha.scale = Vector3.ONE * 1.2
	if Estado.movil:
		_concha.visibility_range_end = 40.0
	add_child(_concha)
	_concha.visible = false
	_toma = {"pos": global_position + Vector3(1.9, 0.5, 0), "radio": 2.2, "texto": "Tomar la concha", "activo": false}
	_toma["usar"] = _tomar
	juego.interactivos.append(_toma)

func _nivel(t: float) -> void:
	# 0 lleno, 1 vacío
	var ancho := (POZO.x * 2 - 0.6) / LOSAS
	for i in LOSAS:
		_losas[i].position.y = lerpf(FONDO, FONDO - (FONDO - BAJO) * (i + 0.6) / LOSAS, t) - 0.21
	_rampa.rotation.z = -atan2((FONDO - BAJO) * t, ancho * LOSAS)
	_agua.position.y = lerpf(ALTO - 0.13, BAJO - 0.1, minf(1.0, t * 1.15))
	_agua.visible = t < 0.95

func _girar(i: int) -> void:
	if abierto:
		return
	for u in _usos:
		u.activo = false
	_mira[i] = (_mira[i] + 1) % 4
	Estado.son3d("piedra_pesada", _nodos[i].global_position, 2.0)
	juego.jugador.temblar(0.25)
	var t := create_tween()
	t.tween_property(_nodos[i], "rotation:y", _nodos[i].rotation.y - PI / 2, 0.8).set_trans(Tween.TRANS_SINE)
	await t.finished
	juego.hud.aviso_corto("Ahora mira al " + RUMBOS[_mira[i]])
	if range(3).all(func(k): return _mira[k] == CABEZAS[k][4]):
		_abrir()
		return
	_giros += 1
	if _giros == 8:
		juego.hud.decir("La piedra de la entrada dice a dónde mira cada una.", 5)
	elif _giros >= 14 and _giros % 6 == 2:
		# lleva rato: se dice completa la de la primera que falta
		for c in 3:
			if _mira[c] != CABEZAS[c][4]:
				juego.hud.decir("%s debe mirar al %s." % [CABEZAS[c][1][0].to_upper() + CABEZAS[c][1].substr(1), RUMBOS[CABEZAS[c][4]]], 6)
				break
	for u in _usos:
		u.activo = true

func _abrir() -> void:
	abierto = true
	Estado.son3d("chapoteo", _agua.global_position, 5.0, 0.6)
	Estado.son3d("piedra_pesada", _agua.global_position, 3.0, 0.65)
	juego.jugador.temblar(0.8)
	juego.hud.decir("El agua se está yendo. El piso baja.", 4)
	_concha.visible = true
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_method(_nivel, 0.0, 1.0, 5.0).set_trans(Tween.TRANS_SINE)
	await t.finished
	_toma.activo = true

func _tomar() -> void:
	_toma.activo = false
	_concha.visible = false
	hecho = true
	juego.hud.platica([["", "Una concha de mar, tan lejos del mar. Alguien la trajo hasta aquí."], ["", "Pesa poco. Con ella en la mano, el agua se siente menos fría."]])
	al_lograr.call()

func _process(_d: float) -> void:
	var v = juego.mundo.mat_agua.get_shader_parameter("dia")
	_mat_agua.set_shader_parameter("dia", v if v != null else 1.0)

func muestras() -> Array:
	# para calentar.gd: lo que solo existe aquí
	return [[_concha.mesh, _concha.material_override]]

extends Node3D
# La estación de Lea por dentro. Cada rincón cuenta algo: la cama de Inés, la cobija del Primero, su jaula abierta,
# el tablero con el mapa del agua y la radio. El cuarto mide 13.4 x 8.4; la puerta da a +Z

const RADIO := Vector3(-3.3, 0.95, -3.5)
const BITACORA := Vector3(3.0, 0.94, -3.35)
const PISO := 0.05

var luz_morada: OmniLight3D
var _a
var _az := RandomNumberGenerator.new()

func _mesa(p: Vector3, tam: Vector3, mat := "madera_vieja") -> void:
	_a.caja(mat, p + Vector3(0, tam.y - 0.03, 0), Vector3(tam.x, 0.06, tam.z))
	_a.caja(mat, p + Vector3(0, tam.y - 0.13, 0), Vector3(tam.x - 0.16, 0.14, tam.z - 0.14))
	for x in [-1, 1]:
		for z in [-1, 1]:
			_a.caja(mat, p + Vector3(x * (tam.x / 2 - 0.07), tam.y / 2 - 0.03, z * (tam.z / 2 - 0.07)), Vector3(0.08, tam.y - 0.06, 0.08))
	_a.choque(p + Vector3(0, tam.y / 2, 0), tam)

func _silla(t: Transform3D) -> void:
	_a.caja("madera", Vector3(0, 0.45, 0), Vector3(0.44, 0.05, 0.42), Vector3.ZERO, t)
	for x in [-0.18, 0.18]:
		_a.caja("madera", Vector3(x, 0.22, 0.17), Vector3(0.045, 0.44, 0.045), Vector3.ZERO, t)
		_a.caja("madera", Vector3(x, 0.47, -0.18), Vector3(0.045, 0.94, 0.045), Vector3.ZERO, t)
	for y in [0.68, 0.86]:
		_a.caja("madera", Vector3(0, y, -0.18), Vector3(0.36, 0.09, 0.03), Vector3.ZERO, t)

func _frasco(p: Vector3, lleno: bool) -> void:
	_a.cilindro("mutacion" if lleno else "concreto", p + Vector3(0, 0.09, 0), 0.055, 0.18, Vector3.ZERO, Transform3D(), -1.0, 8)
	_a.cilindro("madera", p + Vector3(0, 0.2, 0), 0.04, 0.05, Vector3.ZERO, Transform3D(), -1.0, 6)

func _libros(p: Vector3, n: int, largo_x := true) -> void:
	var d := 0.0
	for i in n:
		var g := _az.randf_range(0.04, 0.08)
		var h := _az.randf_range(0.2, 0.29)
		var q := p + (Vector3(d, h / 2, 0) if largo_x else Vector3(0, h / 2, d))
		_a.caja(["oxido", "lona", "madera", "oxido2"][_az.randi() % 4], q, Vector3(g, h, 0.18) if largo_x else Vector3(0.18, h, g))
		d += g + 0.006

func _hoja(p: Vector3, giro: float, tam := Vector2(0.21, 0.29)) -> void:
	_a.caja("papel", p, Vector3(tam.x, 0.008, tam.y), Vector3(0, giro, 0))
	var b := Transform3D(Basis(Vector3.UP, giro), p)
	for k in 5:
		_a.caja("carbon", Vector3(-0.01 * (k % 3), 0.005, -0.09 + k * 0.04), Vector3(0.15 - 0.03 * (k % 3), 0.003, 0.009), Vector3.ZERO, b)

func _monigote(t: Transform3D, alto: float, mat: String) -> void:
	# figura de dibujo infantil, plana contra la pared
	_a.bola(mat, Vector3(0, alto, 0), Vector3(0.05, 0.05, 0.008), Vector3.ZERO, t, 8)
	_a.caja(mat, Vector3(0, alto * 0.62, 0), Vector3(0.035, alto * 0.5, 0.008), Vector3.ZERO, t)
	for x in [-1, 1]:
		_a.caja(mat, Vector3(x * 0.022, alto * 0.2, 0), Vector3(0.01, alto * 0.4, 0.008), Vector3(0, 0, x * 0.12), t)
		_a.caja(mat, Vector3(x * 0.04, alto * 0.68, 0), Vector3(0.07, 0.01, 0.008), Vector3(0, 0, x * 0.5), t)

func construir() -> void:
	_a = load("res://scripts/armar.gd").new()
	_az.seed = 212
	# mesa de la bitácora
	_mesa(Vector3(3.0, 0, -3.6), Vector3(2.6, 0.93, 0.85))
	_a.caja("metal", Vector3(2.2, 1.14, -3.75), Vector3(0.44, 0.42, 0.36))
	_a.caja("papel", Vector3(2.2, 1.18, -3.565), Vector3(0.3, 0.2, 0.01))
	for i in 4:
		_frasco(Vector3(3.5 + i * 0.16, 0.93, -3.78 + 0.05 * (i % 2)), i < 3)
	_hoja(Vector3(3.55, 0.936, -3.4), 0.4)
	_hoja(Vector3(2.62, 0.936, -3.35), -0.25)
	# microscopio
	_a.caja("carbon", Vector3(4.0, 0.95, -3.4), Vector3(0.16, 0.04, 0.22))
	_a.cilindro("metal", Vector3(4.0, 1.12, -3.43), 0.03, 0.32, Vector3(0.35, 0, 0))
	_a.caja("carbon", Vector3(4.0, 1.05, -3.49), Vector3(0.05, 0.22, 0.05))
	# mesa de la radio, con la silla de quien se quedó esperando
	_mesa(Vector3(-3.5, 0, -3.6), Vector3(2.6, 0.93, 0.85))
	var r := RADIO + Vector3(0, -0.02, -0.15)
	_a.caja("madera", r + Vector3(0, 0.2, 0), Vector3(0.72, 0.4, 0.34))
	_a.caja("carbon", r + Vector3(0, 0.2, 0.175), Vector3(0.64, 0.32, 0.015))
	_a.caja("papel", r + Vector3(0.12, 0.28, 0.185), Vector3(0.3, 0.09, 0.01))
	_a.caja("oxido", r + Vector3(0.16, 0.28, 0.192), Vector3(0.012, 0.09, 0.01))
	for x in [0.02, 0.13, 0.24]:
		_a.cilindro("metal", r + Vector3(x, 0.13, 0.19), 0.032, 0.04, Vector3(PI / 2, 0, 0))
	for y in 5:
		_a.caja("metal", r + Vector3(-0.18, 0.1 + y * 0.05, 0.186), Vector3(0.2, 0.016, 0.01))
	_a.cilindro("metal", r + Vector3(-0.3, 0.75, -0.05), 0.008, 0.75, Vector3(0, 0, 0.12))
	_a.cilindro("metal", r + Vector3(0.55, 0.04, 0.12), 0.07, 0.05)   # micrófono de mesa
	_a.cilindro("metal", r + Vector3(0.55, 0.16, 0.12), 0.012, 0.22)
	_a.bola("carbon", r + Vector3(0.55, 0.29, 0.13), Vector3(0.085, 0.11, 0.085))
	_libros(Vector3(-4.6, 0.93, -3.75), 6)
	_hoja(Vector3(-2.55, 0.936, -3.45), 0.7)
	_silla(Transform3D(Basis(Vector3.UP, PI + 0.5), Vector3(-3.2, PISO, -2.55)))
	# la otra silla quedó tirada
	_silla(Transform3D(Basis.from_euler(Vector3(-PI / 2, 0.8, 0)), Vector3(1.7, PISO + 0.2, -2.0)))
	# tablero entre las ventanas: el valle, los tres nidos y el hilo que los une
	var t := Vector3(0.5, 1.75, -4.12)
	_a.caja("madera_vieja", t, Vector3(2.0, 1.25, 0.05))
	_a.caja("papel", t + Vector3(-0.3, 0.05, 0.03), Vector3(1.05, 0.95, 0.01))
	var nidos := [Vector3(-0.62, -0.18, 0.05), Vector3(-0.2, 0.33, 0.05), Vector3(0.1, -0.05, 0.05)]
	for i in 3:
		var q: Vector3 = t + nidos[i]
		var w: Vector3 = t + nidos[(i + 1) % 3]
		_a.bola("mutacion", q, Vector3(0.08, 0.08, 0.03), Vector3.ZERO, Transform3D(), 8)
		_a.caja("oxido", (q + w) / 2, Vector3(q.distance_to(w), 0.012, 0.01), Vector3(0, 0, atan2(w.y - q.y, w.x - q.x)))
	for i in 7:
		var x := -0.75 + i * 0.14
		_a.caja("lona", t + Vector3(x, sin(i * 1.1) * 0.12 - 0.05, 0.037), Vector3(0.17, 0.035, 0.008), Vector3(0, 0, cos(i * 1.1) * 0.7))
	for q in [Vector3(0.5, 0.35, 0.03), Vector3(0.78, 0.28, 0.03), Vector3(0.55, -0.1, 0.03), Vector3(0.8, -0.25, 0.03)]:
		_a.caja("papel", t + q, Vector3(0.21, 0.27, 0.01), Vector3(0, 0, q.y * 0.5))
		var b := Transform3D(Basis(Vector3.BACK, q.y * 0.5), t + q)
		for k in 5:
			_a.caja("carbon", Vector3(-0.01 * (k % 3), 0.09 - k * 0.04, 0.006), Vector3(0.16 - 0.03 * (k % 3), 0.008, 0.004), Vector3.ZERO, b)
	_a.caja("oxido2", Vector3(0.5, 0.42, -3.9), Vector3(1.7, 0.75, 0.5))
	for x in [-0.08, 0.5, 1.08]:
		_a.caja("carbon", Vector3(x, 0.55, -3.645), Vector3(0.18, 0.025, 0.02))
	_a.choque(Vector3(0.5, 0.42, -3.9), Vector3(1.7, 0.8, 0.5))
	# mesa de trabajo al centro, con el mapa abierto y una lámpara encima
	_mesa(Vector3(0.7, 0, 0.3), Vector3(1.9, 0.88, 1.0))
	_a.caja("papel", Vector3(0.6, 0.886, 0.3), Vector3(1.1, 0.008, 0.72), Vector3(0, 0.12, 0))
	for q in [Vector3(0.2, 0.9, 0.05), Vector3(1.05, 0.9, 0.5)]:
		_a.bola("piedra", q, Vector3(0.12, 0.08, 0.1), Vector3.ZERO, Transform3D(), 6)
	_a.cilindro("metal", Vector3(1.4, 0.94, 0.1), 0.045, 0.1)
	_libros(Vector3(1.32, 0.88, 0.5), 3)
	_a.cilindro("carbon", Vector3(0.7, 2.72, 0.3), 0.008, 0.66)
	_a.cilindro("oxido", Vector3(0.7, 2.36, 0.3), 0.26, 0.16, Vector3.ZERO, Transform3D(), 0.05, 14)
	_a.bola("papel", Vector3(0.7, 2.28, 0.3), Vector3(0.12, 0.14, 0.12))
	# estante del fondo: muestras, cajas y libros
	var e := Vector3(-6.45, 0, -1.9)
	for z in [-1.1, 1.1]:
		_a.caja("madera_vieja", e + Vector3(0, 1.05, z), Vector3(0.42, 2.0, 0.06))
	for y in [0.2, 0.8, 1.4, 2.0]:
		_a.caja("madera_vieja", e + Vector3(0, y, 0), Vector3(0.42, 0.05, 2.2))
	for i in 9:
		_frasco(e + Vector3(_az.randf_range(-0.06, 0.1), 1.425, -0.95 + i * 0.2), i in [1, 2, 5])
	_libros(e + Vector3(0.05, 0.825, -0.95), 12, false)
	_a.caja("lona", e + Vector3(0.02, 0.98, 0.6), Vector3(0.32, 0.3, 0.5), Vector3(0, 0.1, 0))
	_a.caja("madera", e + Vector3(0, 0.39, -0.5), Vector3(0.34, 0.32, 0.7))
	_a.caja("oxido2", e + Vector3(0, 0.37, 0.45), Vector3(0.34, 0.28, 0.5), Vector3(0, -0.12, 0))
	_a.choque(e + Vector3(0, 1.05, 0), Vector3(0.44, 2.0, 2.3))
	# la cama de Inés y, a los pies, la cobija del cachorro con su pelota y su plato
	var c := Vector3(-6.1, 0, 2.5)
	_a.caja("madera", c + Vector3(0, 0.33, 0), Vector3(0.95, 0.1, 2.0))
	for x in [-0.42, 0.42]:
		for z in [-0.95, 0.95]:
			_a.caja("madera", c + Vector3(x, 0.3, z), Vector3(0.08, 0.6, 0.08))
	_a.caja("madera", c + Vector3(0, 0.62, 0.97), Vector3(0.95, 0.35, 0.05))
	_a.caja("papel", c + Vector3(0, 0.44, 0), Vector3(0.86, 0.14, 1.85))
	_a.caja("oxido", c + Vector3(0.02, 0.48, -0.3), Vector3(0.94, 0.12, 1.2), Vector3(0, 0.03, 0))
	_a.bola("papel", c + Vector3(0, 0.56, 0.7), Vector3(0.6, 0.18, 0.36))
	_a.choque(c + Vector3(0, 0.35, 0), Vector3(0.95, 0.7, 2.0))
	for i in 9:
		var g := i * TAU / 9
		_a.bola("lona", Vector3(-5.95 + cos(g) * 0.42, PISO + 0.07, 0.75 + sin(g) * 0.36), Vector3(0.36, 0.2, 0.3), Vector3(0, -g, 0), Transform3D(), 8)
	_a.bola("lona", Vector3(-5.95, PISO + 0.02, 0.75), Vector3(0.9, 0.12, 0.8))
	_a.bola("oxido", Vector3(-5.15, PISO + 0.11, 1.0), Vector3.ONE * 0.22, Vector3.ZERO, Transform3D(), 12)
	_a.cilindro("metal", Vector3(-5.3, PISO + 0.04, 0.4), 0.1, 0.08, Vector3.ZERO, Transform3D(), 0.14, 12)
	# dibujos de Inés sobre la cama
	var pared := Basis(Vector3.UP, PI / 2)
	for q in [[Vector3(-6.67, 1.5, 2.9), 0.05], [Vector3(-6.67, 1.62, 2.25), -0.08], [Vector3(-6.67, 1.45, 1.65), 0.06]]:
		var b := Transform3D(pared * Basis(Vector3.BACK, q[1]), q[0])
		_a.caja("papel", Vector3.ZERO, Vector3(0.5, 0.38, 0.01), Vector3.ZERO, b)
	var d := Transform3D(pared * Basis(Vector3.BACK, -0.08), Vector3(-6.66, 1.5, 2.25))
	_monigote(d.translated_local(Vector3(0.13, 0, 0)), 0.24, "oxido")
	_monigote(d.translated_local(Vector3(0.03, 0, 0)), 0.15, "lona")
	_a.bola("carbon", Vector3(-0.12, 0.09, 0), Vector3(0.15, 0.08, 0.01), Vector3.ZERO, d, 8)
	_a.bola("carbon", Vector3(-0.2, 0.13, 0), Vector3(0.06, 0.06, 0.01), Vector3.ZERO, d, 8)
	for x in [-0.16, -0.12, -0.08]:
		_a.bola("mutacion", Vector3(x, 0.12, 0.004), Vector3(0.018, 0.018, 0.01), Vector3.ZERO, d, 6)
	# los otros dos: la casa junto al lago, y el cachorro dormido bajo el sol
	d = Transform3D(pared * Basis(Vector3.BACK, 0.05), Vector3(-6.66, 1.38, 2.9))
	_a.caja("oxido", Vector3(0.08, 0.1, 0), Vector3(0.16, 0.12, 0.01), Vector3.ZERO, d)
	for x in [-1, 1]:
		_a.caja("carbon", Vector3(0.08 + x * 0.05, 0.19, 0.002), Vector3(0.13, 0.014, 0.01), Vector3(0, 0, x * -0.6), d)
	for k in 3:
		_a.caja("mutacion", Vector3(-0.12 + 0.02 * k, 0.03 + k * 0.03, 0), Vector3(0.16, 0.012, 0.01), Vector3(0, 0, 0.1), d)
	d = Transform3D(pared * Basis(Vector3.BACK, 0.06), Vector3(-6.66, 1.33, 1.65))
	_a.bola("carbon", Vector3(0, 0.07, 0), Vector3(0.24, 0.08, 0.01), Vector3.ZERO, d, 8)
	_a.bola("carbon", Vector3(-0.13, 0.06, 0), Vector3(0.08, 0.06, 0.01), Vector3.ZERO, d, 8)
	_a.bola("oxido", Vector3(0.14, 0.22, 0), Vector3(0.08, 0.08, 0.01), Vector3.ZERO, d, 8)
	# la jaula, abierta: nunca la cerró
	var j := Vector3(5.7, PISO, 2.7)
	for y in [0.03, 1.1]:
		for z in [-0.6, 0.6]:
			_a.caja("metal", j + Vector3(0, y, z), Vector3(1.5, 0.05, 0.05))
		for x in [-0.75, 0.75]:
			_a.caja("metal", j + Vector3(x, y, 0), Vector3(0.05, 0.05, 1.2))
	for i in 9:
		for z in [-0.6, 0.6]:
			_a.cilindro("metal", j + Vector3(-0.75 + i * 0.1875, 0.56, z), 0.014, 1.08, Vector3.ZERO, Transform3D(), -1.0, 5)
	for i in 7:
		_a.cilindro("metal", j + Vector3(0.75, 0.56, -0.6 + i * 0.2), 0.014, 1.08, Vector3.ZERO, Transform3D(), -1.0, 5)
	var puerta := Transform3D(Basis(Vector3.UP, 1.9), j + Vector3(-0.75, 0, -0.6))
	for i in 7:
		_a.cilindro("metal", Vector3(0, 0.56, i * 0.19), 0.014, 1.0, Vector3.ZERO, puerta, -1.0, 5)
	for y in [0.08, 1.04]:
		_a.caja("metal", Vector3(0, y, 0.57), Vector3(0.04, 0.04, 1.18), Vector3.ZERO, puerta)
	_a.bola("lona", j + Vector3(0.1, 0.06, 0), Vector3(1.0, 0.12, 0.8))
	_a.choque(j + Vector3(0, 0.55, 0), Vector3(1.5, 1.1, 1.2))
	# el muro roto: escombro y cristal que entra por el hueco
	for i in 12:
		var g := _az.randf_range(0.14, 0.5)
		_a.bola("concreto", Vector3(_az.randf_range(5.0, 6.6), PISO + g * 0.25, _az.randf_range(-3.9, -1.7)), Vector3(g, g * 0.7, g * 0.9), Vector3(i, i * 2.0, 0), Transform3D(), 6)
	# papeles por el piso, como si alguien hubiera salido con prisa
	for i in 14:
		_hoja(Vector3(_az.randf_range(-4.5, 4.8), PISO + 0.008 + i * 0.0008, _az.randf_range(-2.6, 3.6)), _az.randf() * TAU)
	_a.cerrar(self)
	for q in [[Vector3(6.1, 0, -3.5), 1.5, 0.3], [Vector3(5.3, 0, -3.7), 0.9, 2.0], [Vector3(6.35, 0, -2.4), 1.0, 4.0]]:
		var k := Modelo.objeto(self, ["cristal"])
		k.position = q[0] + Vector3(0, PISO, 0)
		k.scale = Vector3.ONE * q[1]
		k.rotation.y = q[2]
		k.add_to_group("cristales")
	luz_morada = _luz(Vector3(5.6, 1.1, -2.8), Color(0.6, 0.3, 1.0), 1.6, 5.0)
	_luz(Vector3(0.7, 2.0, 0.3), Color(1.0, 0.74, 0.42), 2.2, 8.5)

func _luz(p: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	add_child(l)
	l.position = p
	return l

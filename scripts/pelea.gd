extends Node
# Pone orden en las peleas: quién ataca y quién espera su turno, dónde no entran los animales,
# las flechas que caen del Primero y qué hacen los suyos cuando él se rinde.

const CASA := Vector2(7.0, 4.5)  # media estación, de muro a muro
const A_LA_VEZ := [1, 2, 2]      # cuántos atacan al mismo tiempo, según la dificultad (sin contar al Primero)

var juego
var _turnos := []
var _t := 0.0
var _calma := 0.0   # un respiro después de leer o platicar
var _sueltas := []  # {n: nodo, t: segundos, cuantas}
var _ondas := []    # {n, p: centro, r: radio, hasta, dano, de, dio}
var _escupidos := []  # {n, marca, de: desde, a: hasta, t, seg, dano, quien}
var _columnas := []   # cristales del claro de los que se alimenta: {n, p, vida, luz, aro, flechas}
var _primero = null   # el Primero mientras se alimenta
var _bebe := 0.0      # segundos que le quedan de alimentarse
var _llego := 0       # hasta qué momento llegó la pelea, por si hay que repetirla
var _rayo: CylinderMesh
var _onda: TorusMesh
var _gota: SphereMesh
var guardianes

func _ready() -> void:
	guardianes = load("res://scripts/guardianes.gd").new()
	guardianes.juego = juego
	add_child(guardianes)

# ---------- turnos ----------
func le_toca(a) -> bool:
	if not atacable():
		return false
	if a.t.get("agua", false):
		return a.descansa <= 0.0 or not juego.jugador.nadando
	return a.jefe or a in _turnos

func atacable() -> bool:
	return juego.jugador.libre and _calma <= 0.0 and not en_casa(juego.jugador.global_position)

func _repartir() -> void:
	var l := []
	for a in juego.animales:
		if a.estado in ["persigue", "ataca"] and not a.jefe and not a.t.get("agua", false):
			# primero el más cercano; quien acaba de pegar deja pasar a otro
			var x: float = a.global_position.distance_to(juego.jugador.global_position) + (14.0 if a.descansa > 0.0 else (-3.0 if a in _turnos else 0.0))
			l.append([-99.0 if a.estado == "ataca" else x, a])
	l.sort_custom(func(p, q): return p[0] < q[0])
	var n: int = A_LA_VEZ[int(Estado.config.dificultad)]
	if juego.jefe != null:
		n = 1
	_turnos = l.slice(0, n).map(func(p): return p[1])

# ---------- la estación ----------
func en_casa(p: Vector3, margen := 0.0) -> bool:
	var c: Vector3 = juego.mundo.sitios.estacion
	return absf(p.x - c.x) < CASA.x + margen and absf(p.z - c.z) < CASA.y + margen

func fuera(p: Vector3, radio: float) -> Vector3:
	# ningún animal cruza los muros: resbala por fuera
	if not en_casa(p, radio):
		return p
	var c: Vector3 = juego.mundo.sitios.estacion
	var x := p.x - c.x
	var z := p.z - c.z
	if CASA.x + radio - absf(x) < CASA.y + radio - absf(z):
		p.x = c.x + (CASA.x + radio) * (1.0 if x > 0 else -1.0)
	else:
		p.z = c.z + (CASA.y + radio) * (1.0 if z > 0 else -1.0)
	return p

func choca(p: Vector3, radio: float, hacia: Vector3) -> bool:
	# de frente contra un muro o un tronco; de lado solo resbala
	var saca: Vector3 = juego.mundo.empujar(p, radio * 0.7) - p
	return en_casa(p, radio) or (saca.length() > 0.02 and saca.normalized().dot(hacia) < -0.7)

# ---------- el Primero y los suyos ----------
func llamar(a, cuantos: int) -> void:
	# llegan corriendo desde fuera del claro, por donde no se está mirando
	var j: Vector3 = juego.jugador.global_position
	var atras: Vector3 = juego.jugador.cam.global_basis.z
	for k in cuantos:
		var g := atan2(atras.x, atras.z) + (k - (cuantos - 1) * 0.5) * 1.5
		var p := j
		for i in 12:
			var v := Vector3(sin(g + i * 0.5), 0, cos(g + i * 0.5)) * 27.0
			p = juego.mundo.suelo(j.x + v.x, j.z + v.z)
			if p.y > 0.6 and juego.mundo.pendiente(p.x, p.z) < 0.4:
				break
		var x = juego.crear_animal("jaguar_mutante", p)
		x.llamado = true
		x.mirar(j)
		x.despertar()
	tirar_flechas(a)

func empezar(a) -> void:
	# si ya se había avanzado, no se repite todo desde el principio
	_columnas.clear()
	a.vida = a.vida_total() * [1.0, 0.8, 0.5][_llego]

func momento(a, cual: int) -> void:
	# deja de pelear y se cubre con el cristal del claro, mientras los suyos lo cuidan
	_llego = maxi(_llego, cual)
	llamar(a, cual)
	_primero = a
	_bebe = 16.0 + 6.0 * cual
	var j: Vector3 = juego.jugador.global_position
	var l: Array = get_tree().get_nodes_in_group("columnas").filter(func(n): return n.visible)
	# ni pegadas al cazador ni al otro lado del claro
	l.sort_custom(func(p, q): return absf(p.global_position.distance_to(j) - 19.0) < absf(q.global_position.distance_to(j) - 19.0))
	for n in l.slice(0, cual):
		var p: Vector3 = n.global_position
		var aro := _malla(malla_onda(), p + Vector3(0, 0.3, 0))
		aro.scale = Vector3(2.6, 2.0, 2.6)
		_columnas.append({"n": n, "p": p + Vector3(0, 1.6, 0), "vida": 60.0, "luz": _malla(malla_rayo(), p + Vector3(0, 9.0, 0)), "aro": aro, "flechas": 0})
	if _columnas.is_empty():
		_primero = null
		return
	a.beber(_detras(_columnas[0].n.global_position))
	juego.hud.decir("Se cubre con el cristal que brilla. Si lo rompo, se queda sin coraza." if cual == 1 else "Ahora son dos cristales. Tengo que romper los dos.", 6)

func _detras(p: Vector3) -> Vector3:
	# del otro lado del cristal, para no taparle el tiro a quien está en el claro
	var c: Vector3 = juego.mundo.sitios.arena
	return p + ((p - c) * Vector3(1, 0, 1)).normalized() * 4.0

func malla_rayo() -> Mesh:
	if _rayo == null:
		_rayo = CylinderMesh.new()
		_rayo.top_radius = 0.05
		_rayo.bottom_radius = 0.16
		_rayo.height = 18.0
		_rayo.radial_segments = 6
		_rayo.rings = 0
		_rayo.material = malla_onda().surface_get_material(0)
	return _rayo

func flecha(a: Vector3, b: Vector3, dano: float) -> bool:
	for c in _columnas:
		if Geometry3D.get_closest_point_to_segment(c.p, a, b).distance_to(c.p) < 2.3:
			c.flechas += 1
			_danar_columna(c, dano)
			return true
	return false

func machete(p: Vector3, dano: float) -> bool:
	for c in _columnas:
		if Vector2(p.x - c.p.x, p.z - c.p.z).length() < 3.2:
			_danar_columna(c, dano)
			return true
	return false

func _danar_columna(c: Dictionary, dano: float) -> void:
	c.vida -= dano
	juego.salpicar(c.p, true)
	Estado.son3d("cristal", c.p, 5.0)
	juego.hud.acierto = 1.0
	if c.vida > 0.0:
		return
	for k in 4:
		juego.salpicar(c.p + Vector3(randf_range(-1, 1), randf_range(-0.5, 1.5), randf_range(-1, 1)), true)
	Estado.son3d("rompe_cristal", c.p, 9.0)
	juego.jugador.temblar(0.8)
	_quitar_columna(c, true)
	if c.flechas > 0:
		_soltar_en(c.p, c.flechas)
	if _columnas.is_empty() and _primero != null:
		var a = _primero
		_primero = null
		a.sin_coraza(4.5)
		juego.hud.aviso_corto("Se quedó sin coraza. ¡Ahora!")
	elif not _columnas.is_empty():
		juego.hud.aviso_corto("Falta uno")
		_primero.beber(_detras(_columnas[0].n.global_position))

func _quitar_columna(c: Dictionary, rota: bool) -> void:
	c.luz.queue_free()
	c.aro.queue_free()
	if rota:
		_ver_columna(c.n, false)
	_columnas.erase(c)

func _ver_columna(n: Node3D, si: bool) -> void:
	n.visible = si
	for s in n.find_children("*", "CollisionShape3D", true, false):
		s.set_deferred("disabled", not si)

func _alimentar(d: float) -> void:
	if _primero == null:
		return
	_bebe -= d
	for c in _columnas:
		var x := 1.0 + 0.12 * sin(_bebe * 6.0)
		c.aro.scale = Vector3(2.6 * x, 2.0, 2.6 * x)
	if _bebe <= 0.0 or not is_instance_valid(_primero) or _primero.fijo:
		# si no se rompe, la pelea sigue: solo se pierde la oportunidad
		for c in _columnas.duplicate():
			_quitar_columna(c, false)
		if is_instance_valid(_primero) and not _primero.fijo:
			_primero.sin_coraza(0.0)
		_primero = null

func _soltar_en(p: Vector3, n: int) -> void:
	var g := Node3D.new()
	juego.add_child(g)
	g.global_position = juego.mundo.suelo(p.x, p.z)
	for i in mini(n, 5):
		var m := MeshInstance3D.new()
		m.mesh = juego.malla_flecha(false)
		g.add_child(m)
		m.position = Vector3(sin(i * 2.4) * 0.35, 0.28, cos(i * 2.4) * 0.35)
		m.rotation = Vector3(0.35 * sin(i * 1.7), 0, 0.35 * cos(i * 2.9))
	_sueltas.append({"n": g, "t": 90.0, "cuantas": n})

func tirar_flechas(a) -> void:
	# al sacudirse se le caen la mitad de las que trae clavadas
	var n := ceili(a.clavadas / 2.0)
	if n <= 0:
		return
	a.clavadas -= n
	var v: Vector3 = juego.jugador.global_position - a.global_position
	v.y = 0
	_soltar_en(a.global_position + v.normalized() * minf(3.0, v.length() * 0.5), n)
	juego.hud.aviso_corto("Se le cayeron %d flechas. Pasa por ellas" % n if n > 1 else "Se le cayó una flecha. Pasa por ella")

func despedir(ya := false) -> void:
	# sin él no tienen por qué pelear: se van, o desaparecen si hay que volver a empezar
	for a in juego.animales.duplicate():
		if a.llamado and a.vivo():
			if ya:
				juego.quitar_animal(a)
			else:
				a.retirarse()
	_bebe = 0.0
	_alimentar(0.0)
	if not ya:
		_llego = 0
	if ya:
		for n in get_tree().get_nodes_in_group("columnas"):
			_ver_columna(n, true)
		for s in _sueltas:
			s.n.queue_free()
		_sueltas.clear()
		for s in _ondas + _escupidos:
			s.n.queue_free()
			if s.has("marca"):
				s.marca.queue_free()
		_ondas.clear()
		_escupidos.clear()

# ---------- golpes que no son mordidas ----------
func _brillo() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.08, 0.75)
	m.emission_enabled = true
	m.emission = Color(0.55, 0.1, 1.0)
	m.emission_energy_multiplier = 0.9
	return m

func malla_onda() -> Mesh:
	if _onda == null:
		_onda = TorusMesh.new()
		_onda.inner_radius = 0.93
		_onda.outer_radius = 1.0
		_onda.rings = 40
		_onda.ring_segments = 4
		_onda.material = _brillo()
	return _onda

func malla_escupido() -> Mesh:
	if _gota == null:
		_gota = SphereMesh.new()
		_gota.radius = 0.2
		_gota.height = 0.4
		_gota.radial_segments = 10
		_gota.rings = 5
		_gota.material = malla_onda().surface_get_material(0)
	return _gota

func _malla(m: Mesh, p: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	juego.add_child(n)
	n.global_position = p
	return n

func onda(de, hasta: float, dano: float) -> void:
	# el suelo tiembla en círculo: se salta, se esquiva o se sale de ahí
	var p: Vector3 = de.global_position
	var n := _malla(malla_onda(), p + Vector3(0, 0.2, 0))
	n.quaternion = Quaternion(Vector3.UP, juego.mundo.normal(p.x, p.z))
	n.scale = Vector3(0.5, 1.0, 0.5)
	_ondas.append({"n": n, "p": p, "r": 0.5, "hasta": hasta, "dano": dano, "de": de, "dio": false})
	Estado.son3d("rompe_cristal", p, 4.0, 0.6)
	juego.jugador.temblar(clampf(1.6 - p.distance_to(juego.jugador.global_position) * 0.08, 0.0, 1.2))

func escupir(de, dano: float) -> void:
	# va a donde ibas a estar, y el círculo en el suelo dice dónde cae
	var j = juego.jugador
	var a: Vector3 = j.global_position + Vector3(j.velocity.x, 0, j.velocity.z) * 0.45
	a = juego.mundo.suelo(a.x, a.z)
	a.y = maxf(a.y, 0.0)
	var o: Vector3 = de.centro() - de.global_basis.z * de.t.largo
	var m := _malla(malla_onda(), a + Vector3(0, 0.12, 0))
	m.quaternion = Quaternion(Vector3.UP, juego.mundo.normal(a.x, a.z))
	m.scale = Vector3(1.8, 0.5, 1.8)
	_escupidos.append({"n": _malla(malla_escupido(), o), "marca": m, "de": o, "a": a, "t": 0.0, "seg": 1.05, "dano": dano, "quien": de})
	Estado.son3d("chapoteo", o, 0.0, 0.7)

func _golpear(s: Dictionary, quien) -> void:
	if is_instance_valid(quien) and juego.jugador.libre:
		juego.jugador.golpe_de(quien, s.dano, false)

func _mover_golpes(d: float) -> void:
	var j = juego.jugador
	for s in _ondas.duplicate():
		var antes: float = s.r
		s.r += 11.0 * d
		s.n.scale = Vector3(s.r, 1.0, s.r)
		var x := Vector2(j.global_position.x - s.p.x, j.global_position.z - s.p.z).length()
		if not s.dio and x > antes - 0.35 and x < s.r + 0.1:
			var alto: float = j.global_position.y - juego.mundo.altura(j.global_position.x, j.global_position.z)
			if alto < 0.35 and absf(j.global_position.y - s.p.y) < 3.0:
				s.dio = true
				_golpear(s, s.de)
		if s.r > s.hasta:
			s.n.queue_free()
			_ondas.erase(s)
	for s in _escupidos.duplicate():
		s.t += d / s.seg
		if s.t < 1.0:
			s.n.global_position = s.de.lerp(s.a, s.t) + Vector3(0, sin(s.t * PI) * 3.2, 0)
			continue
		for k in 2:
			juego.salpicar(s.a + Vector3(0, 0.2 + k * 0.2, 0), true)
		Estado.son3d("chapoteo", s.a, 2.0, 0.8)
		if s.a.distance_to(j.global_position) < 1.9:
			_golpear(s, s.quien)
		s.n.queue_free()
		s.marca.queue_free()
		_escupidos.erase(s)

# ---------- cada cuadro ----------
func _process(d: float) -> void:
	if not juego.listo:
		return
	_calma = 1.2 if not juego.jugador.libre else _calma - d
	_mover_golpes(d)
	_alimentar(d)
	var j: Vector3 = juego.jugador.global_position
	for s in _sueltas.duplicate():
		s.t -= d
		if s.n.global_position.distance_to(j) < 1.8 and not juego.jugador.muerto:
			Estado.dar("flechas", s.cuantas)
			juego.hud.recogido([["flechas", s.cuantas]])
			Estado.son("equipa", -6)
			s.t = 0.0
		if s.t <= 0.0:
			s.n.queue_free()
			_sueltas.erase(s)
	_t -= d
	if _t > 0.0:
		return
	_t = 0.25
	_repartir()
	for a in juego.animales.duplicate():
		# los que se fueron no se quedan ocupando lugar en el valle
		if a.llamado and a.estado in ["huye", "calma"] and a.global_position.distance_to(j) > 48.0:
			juego.quitar_animal(a)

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

# ---------- turnos ----------
func le_toca(a) -> bool:
	if not atacable():
		return false
	return a.jefe or a.t.get("agua", false) or a in _turnos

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

func tirar_flechas(a) -> void:
	# al sacudirse se le caen la mitad de las que trae clavadas
	var n := ceili(a.clavadas / 2.0)
	if n <= 0:
		return
	a.clavadas -= n
	var g := Node3D.new()
	juego.add_child(g)
	var v: Vector3 = juego.jugador.global_position - a.global_position
	v.y = 0
	var p: Vector3 = a.global_position + v.normalized() * minf(3.0, v.length() * 0.5)
	g.global_position = juego.mundo.suelo(p.x, p.z)
	for i in mini(n, 5):
		var m := MeshInstance3D.new()
		m.mesh = juego.malla_flecha(false)
		g.add_child(m)
		m.position = Vector3(sin(i * 2.4) * 0.35, 0.28, cos(i * 2.4) * 0.35)
		m.rotation = Vector3(0.35 * sin(i * 1.7), 0, 0.35 * cos(i * 2.9))
	_sueltas.append({"n": g, "t": 90.0, "cuantas": n})
	juego.hud.aviso_corto("Se le cayeron %d flechas. Pasa por ellas" % n if n > 1 else "Se le cayó una flecha. Pasa por ella")

func despedir(ya := false) -> void:
	# sin él no tienen por qué pelear: se van, o desaparecen si hay que volver a empezar
	for a in juego.animales.duplicate():
		if a.llamado and a.vivo():
			if ya:
				juego.quitar_animal(a)
			else:
				a.retirarse()
	if ya:
		for s in _sueltas:
			s.n.queue_free()
		_sueltas.clear()

# ---------- cada cuadro ----------
func _process(d: float) -> void:
	if not juego.listo:
		return
	_calma = 1.2 if not juego.jugador.libre else _calma - d
	var j: Vector3 = juego.jugador.global_position
	for s in _sueltas.duplicate():
		s.t -= d
		if s.n.global_position.distance_to(j) < 1.8 and not juego.jugador.muerto:
			Estado.dar("flechas", s.cuantas)
			juego.hud.recogido([["flechas", s.cuantas]])
			Estado.son("item_madera1", -6)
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

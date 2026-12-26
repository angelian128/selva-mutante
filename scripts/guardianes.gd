extends Node
# Los dos animales que cuidan un lugar con secreto. Cada uno se vence peleando o resolviendo el reto.
# Cueva: un jaguar viejo y ciego. Va hacia el ruido, no hacia ti; la luz de cada fuego lo aleja y con los tres se va a beber.
# Pantano: un caimán que sale junto a las tablas. Mientras contestas la canción no se mueve, y entera lo calma.

const CUEVA := Vector2(4.3, 4.7)      # hasta dónde anda adentro, en metros desde el centro de la cueva
const RINCON := Vector3(-0.4, 0, 3.4)
const LUZ := 3.3                      # a qué distancia lo mantiene un fuego
const OIDO := 9.0
const FUERA := 1.1                    # qué tan lejos de la orilla de las tablas queda el cuerpo del caimán
const TABLAS := 2.1                   # qué tanto alcanza su mordida desde donde marca
const SALIDAS := [45.0, 112.5, 157.5, 202.5, 247.5, 315.0]   # huecos entre los cristales, en grados

var juego
var ciego = null
var hondo = null
var _que := ""        # qué está haciendo el jaguar: ronda, va, olfatea, salta, cansado, sale, bebe
var _t := 0.0
var _oyo = null       # de dónde vino el último ruido (local)
var _oidas := {}      # flechas clavadas que ya oyó
var _paso := ""       # qué está haciendo el caimán: abajo, avisa, sale, arriba, baja, calmo
var _th := 5.0
var _marca: MeshInstance3D
var _boca := Vector3.ZERO    # dónde muerde
var _lugar := Vector3.ZERO   # dónde queda el cuerpo
var _callado := 9.0   # segundos sin tocar un cristal
var _voy := 0
var _mordio := false

func _ya(id: String) -> bool:
	return id in Estado.partida.vistos

func _listo(id: String) -> void:
	if not _ya(id):
		Estado.partida.vistos.append(id)

func _dano(a) -> float:
	return a.t.dano * [0.6, 1.0, 1.4][int(Estado.config.dificultad)]

func _crear(que: String, p: Vector3):
	var a = juego.crear_animal(que, p)
	a.guion = true
	a.estado = "persigue"
	a.alerta = 1.0
	a.coraza = 0.0
	return a

func _quitar(a) -> void:
	if a != null and is_instance_valid(a) and a in juego.animales:
		juego.quitar_animal(a)

func _mira(a, hacia: Vector3, d: float, vel: float) -> void:
	hacia.y = 0
	a._girar(hacia, d, vel)
	a.quaternion = a.quaternion.slerp(Quaternion(Vector3.UP, a._rumbo), minf(10.0 * d, 1.0))

func _process(d: float) -> void:
	if not juego.listo or juego.historia._cueva == null or juego.historia._pantano == null:
		return
	if juego.jugador.muerto:
		# al volver a empezar están otra vez en su lugar
		_quitar(ciego)
		_quitar(hondo)
		_borrar_marca()
		ciego = null
		hondo = null
		return
	_cueva(d, juego.historia._cueva)
	_pantano(d, juego.historia._pantano)

# ---------- la cueva ----------
func _en_cueva(c, p: Vector3) -> Vector3:
	return c.global_transform.affine_inverse() * p

func _cueva(d: float, c) -> void:
	var j = juego.jugador
	var yo := _en_cueva(c, j.global_position)
	if ciego == null:
		if not c.hecho and not _ya("ciego_fin") and Estado.partida.encargos.has("cueva") and yo.length() < 14.0:
			ciego = _crear("ciego", c.global_transform * RINCON)
			ciego._rumbo = c.global_rotation.y
			_que = "ronda"
			_t = 2.0
			_oyo = null
			_oidas.clear()
		return
	if not is_instance_valid(ciego) or not ciego.vivo():
		_listo("ciego_fin")
		ciego = null
		return
	if yo.length() > 45.0:
		if _que in ["sale", "bebe"]:
			_listo("ciego_fin")
		_quitar(ciego)
		ciego = null
		return
	var p := _en_cueva(c, ciego.global_position)
	if ciego.vida < ciego.vida_total() * 0.35 and not _que in ["sale", "bebe"]:
		# no pelea hasta morir: le deja la cueva a quien le ganó
		_listo("ciego_fin")
		ciego.aviso = 0.0
		_que = "sale"
		juego.sonido.voz(ciego, "nota")
		juego.hud.decir("Se va. Ya no quiere pelear.", 4)
	elif c.hecho and not _que in ["sale", "bebe"]:
		_listo("ciego_fin")
		ciego.aviso = 0.0
		_que = "sale"
	_t -= d
	if ciego.aturdido > 0.0:
		ciego.aturdido -= d
		ciego._anima("idle", 0.4)
		_pisar(c, p, d)
		return
	if _que in ["sale", "bebe"]:
		_irse(c, p, yo, d)
		return
	var fuego = _fuego_cerca(c, p)
	if fuego != null:
		# la luz le duele aunque no la vea: se aparta antes que nada
		if _que in ["salta", "va"]:
			ciego.aviso = 0.0
			juego.sonido.voz(ciego, "nota")
			juego.primera("ciego_luz", "El calor del fuego lo aleja. Junto a la luz no me alcanza.")
			_que = "cansado"
			_t = 2.0
		p = _andar(c, p, p + (p - fuego).normalized() * 2.0 + Vector3(0, 0, 0.3), 3.4, d)
		_pisar(c, p, d)
		return
	if not j.libre:
		ciego.aviso = 0.0
		_que = "ronda"
		_t = 2.0
		_oyo = null
		ciego._anima("idle", 0.8)
		_pisar(c, p, d)
		return
	_escuchar(c, p, yo)
	var hacia := yo - p
	hacia.y = 0
	match _que:
		"ronda", "olfatea":
			if _oyo != null:
				_que = "va"
				juego.sonido.voz(ciego, "nota")
			elif _que == "ronda" and p.distance_to(RINCON) > 1.2:
				p = _andar(c, p, RINCON, 1.0, d)
			else:
				ciego._anima("eat" if _que == "olfatea" else "idle", 0.8)
				if _t <= 0.0:
					_que = "ronda"
		"va":
			var falta: Vector3 = (_oyo - p) * Vector3(1, 0, 1)
			if hacia.length() < 2.5 and (yo - _oyo).length() < 2.6:
				_que = "salta"
				_t = 0.8
				_mordio = false
				ciego.aviso = 0.8
				ciego._clip = ""
				Estado.son3d("aviso", ciego.global_position, 0.0)
				juego.sonido.voz(ciego, "ataca")
			elif falta.length() < 0.7 or p.distance_to(_dentro(c, _oyo)) < 0.3:
				# aquí sonó, pero ya no hay nadie
				_oyo = null
				_que = "olfatea"
				_t = 3.0
			else:
				p = _andar(c, p, _oyo, 2.5, d)
		"salta":
			if _t > 0.0:
				_mira(ciego, c.global_basis * (_oyo - p), d, 6.0)
				ciego._anima("stalk", 0.3)
			else:
				if ciego._clip != "attack":
					ciego._anima("attack", 1.5)
				if _t > -0.35:
					var v := Vector3(-sin(ciego._rumbo), 0, -cos(ciego._rumbo))
					p = _dentro(c, p + c.global_basis.inverse() * v * 5.0 * d)
				if not _mordio and _t < -0.12 and hacia.length() < 1.7:
					_mordio = true
					j.golpe_de(ciego, _dano(ciego))
				if _t < -0.8:
					_que = "cansado"
					_t = 3.0
		"cansado":
			# falló o mordió: se hace para atrás y vuelve a escuchar
			_oyo = null
			if _t > 1.6 and hacia.length() < 4.0:
				p = _andar(c, p, p - hacia.normalized() * 2.0, 1.6, d)
			else:
				ciego._anima("idle", 0.8)
			if _t <= 0.0:
				_que = "olfatea"
				_t = 2.0
	_pisar(c, p, d)

func _escuchar(c, p: Vector3, yo: Vector3) -> void:
	var j = juego.jugador
	for f in juego._flechas:
		if f.clavada and is_instance_valid(f.n) and not _oidas.has(f.n.get_instance_id()):
			_oidas[f.n.get_instance_id()] = true
			var q := _en_cueva(c, f.n.global_position)
			if q.length() < 7.5 and _que in ["ronda", "olfatea", "va"]:
				# una flecha contra la roca lo manda para allá
				_oyo = _dentro(c, q * Vector3(1, 0, 1))
				_que = "va"
				juego.primera("ciego_flecha", "Fue hacia la flecha. Puedo mandarlo a donde quiera.")
				return
	if _que in ["salta", "cansado"] or yo.length() > 8.0:
		return
	var anda: bool = Vector2(j.velocity.x, j.velocity.z).length() > 0.6
	var x := p.distance_to(yo)
	if anda and x < OIDO * j.ruido() * (0.35 if j.agachado else 1.0) or x < 1.3:
		_oyo = yo * Vector3(1, 0, 1)
		juego.primera("ciego", "Está ciego. Me busca por el ruido: si camino agachado no me oye.")

func _fuego_cerca(c, p: Vector3):
	for i in 3:
		if c._fuegos[i] != null:
			var f: Vector3 = c.FUEGOS[i][0]
			if Vector2(p.x - f.x, p.z - f.z).length() < LUZ:
				return Vector3(f.x, p.y, f.z)
	return null

func _dentro(_c, p: Vector3) -> Vector3:
	var v := Vector2(p.x / CUEVA.x, p.z / CUEVA.y)
	if v.length() > 1.0:
		v = v.normalized()
	return Vector3(v.x * CUEVA.x, p.y, v.y * CUEVA.y)

func _andar(c, p: Vector3, meta: Vector3, vel: float, d: float, libre := false) -> Vector3:
	var v := (meta - p) * Vector3(1, 0, 1)
	if v.length() < 0.15:
		ciego._anima("idle")
		return p
	_mira(ciego, c.global_basis * v, d, 4.0)
	if vel > 2.8:
		ciego._anima("run", 0.7)
	else:
		ciego._anima("stalk" if _que == "va" else "walk", vel / 1.6)
	var q := p + v.limit_length(vel * d)
	return q if libre else _dentro(c, q)

func _pisar(c, p: Vector3, _d: float) -> void:
	p.y = c._alt(p.x, p.z) + 0.05
	ciego.global_position = c.global_transform * p

func _irse(c, p: Vector3, yo: Vector3, d: float) -> void:
	# sale por la boca y bebe en la poza, como en la pintura
	var poza := Vector3(-1.6, 0, -9.3)
	if _que == "sale":
		# primero al centro, para no cruzar la roca
		var meta := Vector3(0, 0, -4.5) if p.z > -4.0 else (Vector3(0, 0, -8.0) if p.z > -7.6 else poza)
		p = _andar(c, p, meta, 2.0, d, true)
		if p.distance_to(poza) < 1.0 or Vector2(p.x - poza.x, p.z - poza.z).length() < 0.3:
			_que = "bebe"
			_t = 25.0
			ciego.estado = "calma"
	elif _t > 0.0:
		_mira(ciego, c.global_basis * (Vector3(0, 0, -10.5) - p), d, 2.0)
		ciego._anima("eat", 0.7)
		if c.hecho and yo.distance_to(p) < 6.0:
			juego.primera("ciego_bebe", "Bebe y no me ataca. Igual que en la pintura.")
	else:
		# ya bebió: vuelve a ser un animal más del valle y se aleja
		ciego.guion = false
		ciego.casa = ciego.global_position
		ciego.retirarse()
		ciego._retirado = true
		ciego = null
		return
	_pisar(c, p, d)

# ---------- el pantano ----------
func _borrar_marca() -> void:
	if _marca != null and is_instance_valid(_marca):
		_marca.queue_free()
	_marca = null

func _pantano(d: float, p) -> void:
	var j = juego.jugador
	var yo: Vector3 = j.global_position - p.global_position
	if hondo == null:
		if not p.hecho and not _ya("hondo_fin") and p._frase > 0 and not p.abierto and yo.length() < 20.0:
			hondo = _crear("hondo", p.global_position + Vector3(0, -3.5, 7))
			hondo.visible = false
			_paso = "abajo"
			_th = 3.0
			_callado = 0.0
		return
	if not is_instance_valid(hondo) or not hondo.vivo():
		_listo("hondo_fin")
		_borrar_marca()
		hondo = null
		juego.hud.aviso_corto("El pantano quedó tranquilo")
		return
	if yo.length() > 45.0:
		_borrar_marca()
		_quitar(hondo)
		hondo = null
		return
	# cada nota cuenta: mientras le cantas, escucha
	var toco: bool = p._voy > _voy
	_voy = p._voy
	_callado = 0.0 if p.sonando or toco else _callado + d
	_th -= d
	if p.sonando and _paso == "abajo":
		_th = maxf(_th, 2.5)
	if toco and _paso == "avisa":
		# le contestaste a tiempo: se queda abajo
		_borrar_marca()
		_paso = "abajo"
		_th = 4.0
	if p.abierto and _paso != "calmo":
		_borrar_marca()
		hondo.aviso = 0.0
		hondo.estado = "calma"
		_paso = "calmo"
		_th = 14.0
		_listo("hondo_fin")
		_asomar(p, 45.0)
		juego.hud.aviso_corto("La canción lo calmó")
	match _paso:
		"abajo":
			hondo.visible = false
			hondo.global_position = p.global_position + Vector3(0, -3.5, 7)
			var arriba: bool = yo.y > 0.3 and absf(yo.x) < 3.2 and absf(yo.z) < 3.2
			if _th <= 0.0 and arriba and juego.pelea.atacable() and not p.sonando and (_callado > 4.0 if p._voy > 0 else true):
				_avisar(p, yo)
		"avisa":
			var x := 1.0 + 0.1 * sin(_th * 14.0)
			_marca.scale = Vector3(TABLAS * x, 0.6, TABLAS * x)
			if _th < 1.0 and fmod(_th, 0.25) < d:
				juego.salpicar(_orilla(p) + Vector3(randf_range(-0.8, 0.8), 0.1, randf_range(-0.8, 0.8)), true)
			if _th <= 0.0:
				_borrar_marca()
				_paso = "sale"
				_th = 0.55
				_mordio = false
				hondo.visible = true
				hondo.aviso = 0.0
				hondo._clip = ""
				hondo._anima("attack", 1.3)
				juego.sonido.voz(hondo, "ruge")
				Estado.son3d("chapoteo", _lugar, 6.0, 0.6)
				j.temblar(0.7)
		"sale":
			_subir(p, 1.0 - clampf(_th / 0.3 - 0.8, 0.0, 1.0))
			if not _mordio and _th < 0.3:
				_mordio = true
				if Vector2(yo.x - _boca.x, yo.z - _boca.z).length() < TABLAS and yo.y < 2.2:
					j.golpe_de(hondo, _dano(hondo))
			if _th <= 0.0:
				_paso = "arriba"
				_th = 3.6
				juego.primera("hondo_arriba", "Se quedó con la cabeza sobre las tablas. Es el momento.")
		"arriba":
			_subir(p, 1.0)
			hondo._anima("idle", 0.6 if hondo.aturdido <= 0.0 else 0.2)
			if hondo.aturdido > 0.0:
				hondo.aturdido -= d
			if _th <= 0.0:
				_paso = "baja"
				_th = 0.8
				Estado.son3d("chapoteo", _lugar, 2.0, 0.7)
		"baja":
			_subir(p, clampf(_th / 0.8, 0.0, 1.0))
			if _th <= 0.0:
				_paso = "abajo"
				_th = 9.0
				juego.primera("hondo_canto", "Mientras contesto la canción no sale. La está escuchando.")
		"calmo":
			# asoma, escucha y se hunde para siempre
			_subir(p, clampf(minf((14.0 - _th) / 1.5, _th / 2.0), 0.0, 1.0) * 0.8)
			hondo.visible = true
			hondo._anima("idle", 0.4)
			if _th <= 0.0:
				_quitar(hondo)
				hondo = null

func _asomar(p, grados: float) -> void:
	# el lugar de la orilla por donde sale y hasta dónde llega su boca
	var g := deg_to_rad(grados)
	var v := Vector3(cos(g), 0, sin(g))
	var r: float = p.LADO / maxf(absf(v.x), absf(v.z))
	_boca = v * (r - 1.2)
	_lugar = p.global_position + v * (r + FUERA)
	hondo._rumbo = atan2(v.x, v.z)

func _orilla(p) -> Vector3:
	return p.global_position + _boca * 1.5

func _avisar(p, yo: Vector3) -> void:
	var g := rad_to_deg(atan2(yo.z, yo.x))
	var mejor: float = SALIDAS[0]
	for s in SALIDAS:
		if absf(angle_difference(deg_to_rad(s), deg_to_rad(g))) < absf(angle_difference(deg_to_rad(mejor), deg_to_rad(g))):
			mejor = s
	_asomar(p, mejor)
	_paso = "avisa"
	_th = 1.5
	hondo.global_position = _lugar - Vector3(0, 2.5, 0)
	_marca = juego.pelea._malla(juego.pelea.malla_onda(), p.global_position + _boca + Vector3(0, p.ALTO + 0.06, 0))
	Estado.son3d("aviso", _lugar, 2.0)
	juego.jugador.temblar(0.25)
	juego.primera("hondo", "Algo se mueve debajo de las tablas.")

func _subir(p, t: float) -> void:
	# de lado a las tablas, con el hocico arriba
	t = smoothstep(0.0, 1.0, t)
	hondo.global_position = Vector3(_lugar.x, p.global_position.y + lerpf(-2.5, 0.3, t), _lugar.z)
	hondo.quaternion = Quaternion(Vector3.UP, hondo._rumbo) * Quaternion(Vector3.RIGHT, lerpf(0.9, 0.22, t))

extends Node3D
# Animales normales y mutantes. Caminan sobre el terreno sin usar el motor de física.

const TIPOS := {
	"venado": {"modelo": "venado", "pelo": 1.0, "nombre": "Venado", "vida": 90.0, "anda": 1.0, "corre": 9.5, "alto": 0.85, "largo": 0.75, "radio": 0.5, "ve": 26.0, "xp": 18, "suelta": {"carne": 2, "cuero": 1}},
	"carpincho": {"modelo": "carpincho", "pelo": 1.0, "nombre": "Carpincho", "vida": 65.0, "anda": 0.8, "corre": 6.0, "alto": 0.42, "largo": 0.5, "radio": 0.45, "ve": 17.0, "xp": 12, "suelta": {"carne": 2}},
	"jaguar": {"modelo": "jaguar", "pelo": 1.0, "nombre": "Jaguar", "vida": 190.0, "anda": 1.2, "corre": 8.2, "alto": 0.62, "largo": 0.8, "radio": 0.5, "ve": 20.0, "xp": 35, "dano": 14.0, "alcance": 2.0, "suelta": {"cuero": 2, "carne": 1}, "caza": true},
	"caiman": {"modelo": "caiman", "nombre": "Caimán", "vida": 220.0, "anda": 0.8, "corre": 5.2, "alto": 0.3, "largo": 1.2, "radio": 0.6, "ve": 13.0, "xp": 35, "dano": 20.0, "alcance": 2.6, "suelta": {"cuero": 3, "carne": 1}, "caza": true, "agua": true},
	"jaguar_mutante": {"modelo": "jaguar_mutante", "nombre": "Jaguar mutante", "vida": 200.0, "fuerza": 1.7, "anda": 1.4, "corre": 9.0, "alto": 0.74, "largo": 0.9, "radio": 0.6, "ve": 27.0, "xp": 60, "dano": 19.0, "alcance": 2.3, "suelta": {"muestra": 1, "cuero": 1}, "caza": true, "mutante": true, "luz": 1.05},
	"cierva": {"modelo": "cierva", "pelo": 1.0, "nombre": "Cierva", "vida": 80.0, "anda": 1.0, "corre": 9.6, "alto": 0.82, "largo": 0.72, "radio": 0.5, "ve": 28.0, "xp": 16, "suelta": {"carne": 2, "cuero": 1}, "familia": "venado"},
	"cria": {"modelo": "cierva", "pelo": 1.0, "nombre": "Cervatillo", "vida": 30.0, "anda": 0.9, "corre": 8.6, "alto": 0.5, "largo": 0.42, "radio": 0.36, "ve": 24.0, "xp": 3, "suelta": {"carne": 1}, "esc": 0.6, "familia": "venado"},
	"cria_carpincho": {"modelo": "carpincho", "pelo": 1.0, "nombre": "Cría de carpincho", "vida": 22.0, "anda": 0.8, "corre": 5.6, "alto": 0.22, "largo": 0.26, "radio": 0.3, "ve": 15.0, "xp": 3, "suelta": {"carne": 1}, "esc": 0.5, "familia": "carpincho"},
	"pecari": {"modelo": "pecari", "pelo": 1.0, "nombre": "Pecarí", "vida": 85.0, "anda": 1.0, "corre": 7.2, "alto": 0.42, "largo": 0.5, "radio": 0.42, "ve": 16.0, "xp": 16, "suelta": {"carne": 2, "cuero": 1}, "esc": 0.9},
	"tapir": {"modelo": "tapir", "pelo": 0.6, "nombre": "Tapir", "vida": 240.0, "anda": 0.9, "corre": 6.8, "alto": 0.78, "largo": 0.85, "radio": 0.72, "ve": 18.0, "xp": 34, "suelta": {"carne": 4, "cuero": 3}, "esc": 1.62},
	"pantera": {"modelo": "jaguar", "piel": "pantera", "pelo": 1.0, "nombre": "Pantera", "vida": 215.0, "anda": 1.2, "corre": 8.6, "alto": 0.65, "largo": 0.84, "radio": 0.5, "ve": 23.0, "xp": 45, "dano": 16.0, "alcance": 2.1, "suelta": {"cuero": 3, "carne": 1}, "caza": true, "esc": 1.05},
	"ocelote": {"modelo": "jaguar", "piel": "ocelote", "pelo": 1.0, "nombre": "Ocelote", "vida": 60.0, "anda": 1.0, "corre": 8.8, "alto": 0.36, "largo": 0.48, "radio": 0.34, "ve": 25.0, "xp": 20, "suelta": {"cuero": 1}, "esc": 0.6},
	"ciervo_mutante": {"modelo": "venado", "piel": "ciervo_mutante", "nombre": "Ciervo de cristal", "vida": 150.0, "fuerza": 1.5, "anda": 1.2, "corre": 9.8, "alto": 0.98, "largo": 0.85, "radio": 0.55, "ve": 25.0, "xp": 48, "dano": 15.0, "alcance": 2.2, "suelta": {"muestra": 1, "cuero": 1}, "mutante": true, "embiste": true, "esc": 1.15},
	"tapir_mutante": {"modelo": "tapir", "piel": "tapir_mutante", "nombre": "Tapir coloso", "vida": 480.0, "fuerza": 1.6, "anda": 0.9, "corre": 6.4, "alto": 1.08, "largo": 1.2, "radio": 1.0, "ve": 17.0, "xp": 110, "dano": 30.0, "alcance": 3.0, "suelta": {"muestra": 2, "cuero": 4}, "mutante": true, "embiste": true, "esc": 2.2},
	"corona": {"modelo": "venado", "piel": "corona", "pelo": 1.0, "nombre": "Corona, el venado blanco", "vida": 240.0, "anda": 1.1, "corre": 11.0, "alto": 1.1, "largo": 1.0, "radio": 0.6, "ve": 36.0, "xp": 150, "suelta": {"carne": 4, "cuero": 4}, "esc": 1.3, "leyenda": true, "familia": "venado"},
	"sombra": {"modelo": "jaguar", "piel": "pantera", "pelo": 1.0, "nombre": "Sombra, la pantera", "vida": 420.0, "anda": 1.3, "corre": 9.6, "alto": 0.84, "largo": 1.05, "radio": 0.65, "ve": 26.0, "xp": 200, "dano": 24.0, "alcance": 2.6, "suelta": {"cuero": 5}, "caza": true, "esc": 1.36, "leyenda": true, "ojos": Color(1.0, 0.8, 0.2)},
	"abuelo": {"modelo": "caiman", "nombre": "El Abuelo", "vida": 600.0, "anda": 1.0, "corre": 6.4, "alto": 0.5, "largo": 1.9, "radio": 0.95, "ve": 17.0, "xp": 220, "dano": 32.0, "alcance": 3.8, "suelta": {"cuero": 7}, "caza": true, "agua": true, "esc": 1.6, "leyenda": true},
	"caiman_mutante": {"modelo": "caiman_mutante", "nombre": "Caimán mutante", "vida": 290.0, "fuerza": 1.7, "anda": 1.0, "corre": 6.0, "alto": 0.45, "largo": 1.6, "radio": 0.85, "ve": 18.0, "xp": 75, "dano": 27.0, "alcance": 3.2, "suelta": {"muestra": 2, "cuero": 2}, "caza": true, "agua": true, "mutante": true, "luz": 1.05},
	"ciego": {"modelo": "jaguar", "pelo": 1.0, "nombre": "El Ciego de la cueva", "vida": 330.0, "anda": 1.2, "corre": 6.0, "alto": 0.7, "largo": 0.9, "radio": 0.55, "ve": 0.0, "xp": 90, "dano": 18.0, "alcance": 2.2, "suelta": {"cuero": 3}, "caza": true, "esc": 1.12, "familia": "ciego", "ojos": Color(0.9, 0.95, 1.0), "luz": 1.35},
	"hondo": {"modelo": "caiman_mutante", "nombre": "El Hondo, caimán de cristal", "vida": 300.0, "fuerza": 2.2, "anda": 1.0, "corre": 6.0, "alto": 0.6, "largo": 1.9, "radio": 1.1, "ve": 0.0, "xp": 130, "dano": 24.0, "alcance": 3.2, "suelta": {"muestra": 3, "cuero": 2}, "agua": true, "mutante": true, "esc": 1.7, "luz": 1.05},
	"alfa": {"modelo": "alfa", "nombre": "El Primero", "vida": 1000.0, "fuerza": 2.4, "anda": 1.8, "corre": 10.0, "alto": 1.35, "largo": 1.7, "radio": 1.2, "ve": 90.0, "xp": 400, "dano": 30.0, "alcance": 4.0, "suelta": {}, "caza": true, "mutante": true, "ojos": Color(0.6, 0.2, 1.0), "luz": 1.05},
}

# metros por segundo a los que cada animación pisa sin resbalar: anda, corre, acecha (los da modelos/fuente/animar)
const PASO := {"jaguar": [0.75, 4.64, 0.56], "jaguar_mutante": [0.94, 5.76, 0.69], "alfa": [1.56, 9.63, 1.16], "venado": [0.82, 5.76, 0.6], "carpincho": [0.39, 2.69, 0.3], "caiman": [0.55, 3.0, 0.5], "caiman_mutante": [0.71, 3.9, 0.6]}

const RECELO := 1.4  # desde cuántas veces la distancia a la que te nota empieza a sospechar
# lo que cada mutante hace además de morder: [qué, desde qué distancia, hasta cuál]
const ESPECIALES := {
	"ciervo_mutante": [["embiste", 6.0, 18.0]], "tapir_mutante": [["embiste", 7.0, 18.0], ["pisa", 0.0, 6.0]],
	"caiman_mutante": [["escupe", 6.0, 20.0]], "jaguar_mutante": [["salta", 5.5, 9.5]],
	"alfa": [["embiste", 9.0, 24.0], ["pisa", 0.0, 7.0], ["salta", 6.0, 12.0]]}

var tipo := ""
var t: Dictionary
var juego
var vida := 1.0
var estado := "calma"  # calma, huye, alerta, persigue, ataca, muerto, atrapado, caza (persigue a otro animal), come
var alerta := 0.0
var marcado := 0.0
var fuego := 0.0
var aturdido := 0.0
var casa := Vector3.ZERO
var jefe := false
var fijo := false  # no actúa por su cuenta (escenas)

var _m: Dictionary
var _meta := Vector3.ZERO
var _espera := 0.0
var _rumbo := 0.0
var _vel := 0.0
var _golpe := 0.0
var _enfria := 0.0
var _pega := -1.0
var _saco := 0.0
var _clip := ""
var _acum := 0.0
var _embiste := 0.0
var ser = null          # su ficha en manadas.gd
var coraza := 0.0       # cristal que protege a los mutantes; al romperse quedan aturdidos
var aviso := 0.0        # > 0: está a punto de golpear
var presa = null
var _hambre := randf_range(15.0, 80.0)
var _susto_de = null    # de quién huye; null es el cazador
var _mira
var _come := 0.0
var _rapido := 1.0
var clavadas := 0       # flechas que trae encima: al despojarlo se recuperan
var sangra := 0.0       # segundos que le quedan sangrando
var _gota := 0.0
var _iner               # inercia.gd
var _esc := 1.0
var _ruge := 0.0        # segundos de rugido antes de lanzarse
var _brinco := 0.0      # velocidad del salto final
var _rumbo_a := 0.0
var llamado := false    # lo trajo el Primero: se va cuando él se rinde
var descansa := 0.0     # acaba de atacar: le deja el turno a otro
var _ronda := 1.0       # hacia qué lado rodea mientras espera
var _sin_paso := 0.0    # segundos sin poder llegar al cazador
var _retirado := false  # ya huyó herido una vez
var _especial := ""     # el golpe especial que está dando
var _descanso_esp := 1.5
var _toco := false
var _bebedero := Vector3.ZERO
var guion := false       # lo mueve guardianes.gd; los golpes sí le duelen
var _tenso := 0.0       # 0 tranquilo, 1 ya te está buscando con el cuerpo tieso
var _cae := 0.0         # segundos que le quedan para acomodarse en el suelo al morir
var _bravo := 0.0       # segundos que le quedan de plantar cara (pecaríes)

func preparar(j, que: String, p: Vector3, escala := 0.0) -> void:
	juego = j
	tipo = que
	t = TIPOS[que]
	vida = t.vida * [0.75, 1.0, 1.35][int(Estado.config.dificultad)] if t.has("dano") else t.vida
	casa = p
	_ronda = 1.0 if fposmod(p.x * 3.7 + p.z * 5.3, 2.0) < 1.0 else -1.0
	position = p
	_meta = p
	_rumbo = randf() * TAU
	_espera = randf() * 6.0
	_m = Modelo.animal(t.modelo, t)
	add_child(_m.raiz)
	_m.raiz.rotation.y = PI
	var e: float = escala if escala > 0.0 else (randf_range(0.92, 1.1) * t.get("esc", 1.0) if que != "alfa" else 1.0)
	_m.raiz.scale = Vector3.ONE * e
	_esc = e
	if t.get("mutante", false) and que != "alfa":
		coraza = coraza_total()
	var sk: Skeleton3D = _m.raiz.find_children("*", "Skeleton3D", true, false)[0]
	_iner = load("res://scripts/inercia.gd").new()
	sk.add_child(_iner)
	_iner.preparar()
	_rumbo_a = _rumbo
	_mira = load("res://scripts/mirada.gd").new()
	sk.add_child(_mira)
	_mira.preparar(["neck", "head"])
	_anima("idle")
	_m.anim.seek(randf() * 2.0)
	if juego.mundo != null and is_inside_tree():
		_pegar_suelo(1.0)

func vivo() -> bool:
	return estado != "muerto"

func centro() -> Vector3:
	return global_position + Vector3(0, t.alto, 0)

func vida_total() -> float:
	return t.vida * ([0.75, 1.0, 1.35][int(Estado.config.dificultad)] if TIPOS[tipo].has("dano") else 1.0)

func coraza_total() -> float:
	return t.vida * 0.32 if t.get("mutante", false) and tipo != "alfa" else 0.0

func herido() -> float:
	# mientras menos vida le queda, más despacio corre
	return lerpf(0.6, 1.0, clampf(vida / vida_total() * 1.25, 0.0, 1.0))

func flechazo() -> void:
	clavadas += 1
	if vivo() and not jefe and coraza <= 0:
		sangra = 14.0
		juego.primera("herido", "Va herido. Si lo sigo, caerá.")

func es_presa() -> bool:
	return vivo() and not fijo and not t.has("dano") and not t.get("leyenda", false)

func _en_agua() -> bool:
	return t.get("agua", false) and global_position.y < -0.25

func _anima(c: String, vel := 1.0) -> void:
	if c in ["walk", "run", "idle", "eat", "stalk"] and _en_agua():
		c = "swim"
		vel = clampf(_vel * 0.7 / _esc, 0.35, 2.4)
	if not _m.anim.has_animation(c):
		c = "idle"
	if _clip != c:
		_clip = c
		_m.anim.play(c)
	_m.anim.speed_scale = vel

func _process(d: float) -> void:
	var j: Vector3 = juego.jugador.global_position
	var dist := global_position.distance_to(j)
	aviso = maxf(0.0, aviso - d)
	if dist > (45.0 if Estado.movil else 80.0) and estado in ["calma", "muerto", "come"]:
		_m.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_acum += d
		if _acum < 0.12:
			return
		d = _acum
		_acum = 0.0
		_m.anim.advance(d)
	else:
		_m.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_mira.active = dist < 32.0 and vivo()
	_iner.active = dist < 32.0
	_iner.giro = lerpf(_iner.giro, angle_difference(_rumbo_a, _rumbo) / maxf(d, 0.001) if vivo() else 0.0, minf(d * 10.0, 1.0))
	_rumbo_a = _rumbo
	_mira.meta = null
	_posar(d)
	if presa != null and is_instance_valid(presa):
		_mira.meta = presa.centro()
	elif not fijo and vivo() and (estado in ["alerta", "persigue"] or (estado == "calma" and dist < 9.0 and _clip == "idle")):
		_mira.meta = j + Vector3(0, 1.4, 0)
	_golpe = maxf(0, _golpe - d * 4.0)
	marcado = maxf(0, marcado - d)
	for m in _m.mats:
		m.set_shader_parameter("golpe", _golpe)
		m.set_shader_parameter("marcado", clampf(marcado, 0, 1) if vivo() else 0.0)
		m.set_shader_parameter("aviso", clampf(aviso * 4.0, 0, 1))
	if estado == "muerto" and _cae > 0.0:
		_caer(d)
	if estado == "muerto" or fijo:
		return
	_enfria -= d
	if fuego > 0:
		fuego -= d
		recibir(7.0 * d, j, false)
		if estado == "muerto":
			return
	if sangra > 0:
		# una flecha no lo tumba, pero lo va venciendo: hay que seguir el rastro
		sangra -= d
		_gota -= d
		if _gota <= 0:
			_gota = 0.9
			juego.salpicar(centro() - Vector3(0, t.alto * 0.4, 0), false)
		recibir(1.6 * d, j, false)
		if estado == "muerto":
			return
	if guion:
		return
	if aturdido > 0:
		aturdido -= d
		_vel = 0
		if estado == "ataca":
			# aturdirlo le corta el golpe: si no, pegaría al despertar y sin avisar
			estado = "persigue"
			_pega = -1.0
			_especial = ""
			_enfria = 0.8
			aviso = 0.0
		_anima("idle", 0.4)
		_pegar_suelo(d)
		return
	descansa -= d
	_descanso_esp -= d
	if _bravo > 0.0:
		_bravo -= d
		if _bravo <= 0.0:
			_amansar()
	_pensar(d, dist, j)
	_mover(d)

func _posar(d: float) -> void:
	# su cuerpo dice cuánto sabe de ti: cuello arriba al recelar y cola parada a punto de correr; las fieras bajan la cabeza
	var hasta := 0.0
	if estado == "alerta":
		hasta = clampf(0.45 + alerta * 0.6, 0.0, 1.0)
	_tenso = move_toward(_tenso, hasta, d * (3.5 if hasta > _tenso else 1.2))
	_mira.cuello = _tenso * (-0.3 if t.get("caza", false) else 0.5)
	_iner.cola_alta = smoothstep(0.6, 1.0, _tenso) * (0.35 if t.get("caza", false) else 1.1)

func _pensar(d: float, dist: float, j: Vector3) -> void:
	var jug = juego.jugador
	var ve: float = t.ve * jug.ruido()
	if juego.noche() and t.get("mutante", false):
		ve *= 1.35
	var hacia := (j - global_position)
	hacia.y = 0
	_cazar(d, dist)
	if jug.muerto:
		if estado in ["persigue", "ataca", "alerta"]:
			estado = "calma"
	elif estado in ["calma", "alerta", "come", "caza"]:
		var fr := hacia.normalized().dot(Vector3(-sin(_rumbo), 0, -cos(_rumbo)))
		var cerca: float = ve * (1.0 if fr > 0.1 else 0.5)
		if dist < cerca:
			alerta += d * (0.3 + 1.7 * (1.0 - dist / cerca))
		elif dist < cerca * RECELO and alerta <= 0.35:
			# algo oyó: levanta la cabeza, pero todavía no sabe qué es. Si te agachas o te alejas, se le pasa
			alerta = minf(alerta + d * 0.25, 0.35)
		else:
			alerta = maxf(0, alerta - d * 0.35)
			if alerta <= 0 and estado == "alerta":
				estado = "calma"
		if estado in ["calma", "come"] and alerta > 0.08 and dist < cerca * RECELO:
			estado = "alerta"
			if not t.has("dano") and dist < 40.0:
				juego.primera("recelo", "Levantó la cabeza. Si me agacho o me alejo, se le pasa.")
		if alerta >= 1.0:
			despertar()
	match estado:
		"calma":
			_espera -= d
			if _espera <= 0:
				_espera = randf_range(4, 12)
				_meta = casa + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 15.0
				if tipo.begins_with("cria"):
					# las crías no se separan de los grandes
					_espera = randf_range(1.5, 4.0)
					for a in juego.animales:
						if a.vivo() and a.t.get("familia", a.tipo) == t.familia and not a.tipo.begins_with("cria") and a.global_position.distance_to(global_position) < 30.0:
							_meta = a.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.5
							break
				if not _se_puede(_meta):
					_meta = global_position
			_ir(_meta, t.anda * (2.0 if global_position.distance_to(_meta) > (5.0 if tipo.begins_with("cria") else 40.0) else 1.0), d, 1.2)
		"alerta":
			if t.get("caza", false) and not _en_agua() and _m.anim.has_animation("stalk") and dist > 7.0 and alerta > 0.36:
				# el felino no se queda parado: se agacha y se va acercando
				_ir(j, 0.9 * _esc, d, 6.0, "stalk")
			else:
				_vel = 0
				# primero voltea la cabeza; el cuerpo solo cuando va en serio o le quedas a la espalda
				if alerta > 0.36 or hacia.normalized().dot(Vector3(-sin(_rumbo), 0, -cos(_rumbo))) < 0.3:
					_girar(hacia, d, 3.0 if alerta > 0.36 else 1.2)
				_anima("idle", 0.5)
		"huye":
			_espera -= d
			if _susto_de != null and is_instance_valid(_susto_de) and _susto_de.vivo() and dist > 14.0:
				hacia = _susto_de.global_position - global_position
				dist = hacia.length()
				hacia.y = 0
				dist = maxf(dist, 61.0) if dist > 34.0 else dist
			else:
				_susto_de = null
			var a := atan2(-hacia.x, -hacia.z) + sin(Time.get_ticks_msec() * 0.001 + casa.x) * 0.5
			var m := global_position + Vector3(sin(a), 0, cos(a)) * 12.0
			if not _se_puede(m):
				m = global_position + Vector3(sin(a + 1.3), 0, cos(a + 1.3)) * 12.0
			_ir(m, t.corre * herido(), d, 0.5)
			if dist > 60 and _espera < 0:
				estado = "calma"
				alerta = 0
				_susto_de = null
				_meta = global_position
		"persigue":
			if not jefe and (dist > maxf(t.ve * 2.2, 45.0) or (t.get("agua", false) and global_position.distance_to(casa) > 34.0)):
				estado = "calma"
				alerta = 0
				return
			if _ruge > 0:
				# avisa que ya te vio: es tu momento de prepararte
				_ruge -= d
				_vel = 0
				_girar(hacia, d, 5.0)
				_anima("roar", 1.6)
				return
			if not juego.pelea.le_toca(self):
				_esperar(j, d, dist)
				return
			_sin_paso = 0.0
			_embiste -= d
			var vel: float = t.corre * (1.0 if jefe else lerpf(1.0, herido(), 0.5))
			if jefe and vida < vida_total() * 0.5:
				vel *= 1.18
			if _enfria <= 0 and _descanso_esp <= 0 and _elegir_especial(dist, j):
				return
			if _bravo > 0.0 and _embiste < -6.0 and dist > 6.0:
				_embiste = 1.1
				aviso = 0.35
				juego.sonido.voz(self, "ruge")
			if _embiste > 0:
				vel *= 1.45 if jefe else 1.6
			var brinca: bool = t.modelo in ["jaguar", "jaguar_mutante", "alfa"] and _embiste < -1.0 and dist > t.alcance and dist < t.alcance * 1.9
			if (dist < t.alcance or brinca) and _enfria <= 0:
				estado = "ataca"
				# primero avisa: ese medio segundo es para esquivar
				_pega = 0.52 if not jefe else 0.62
				_saco = 1.1 if not jefe else 1.31
				aviso = _pega
				if brinca and not jefe:
					_embiste = 0.0
				_brinco = clampf((dist - t.alcance * 0.55) / 0.22, 3.0, 13.0)
				Estado.son3d("aviso", global_position, -3.0)
				_vel = 0
				_clip = ""
				_anima(_golpe_de(brinca), 1.0 if not jefe else 0.84)
				juego.sonido.voz(self, "ataca")
			elif dist > t.alcance * 0.8:
				_ir(j, vel, d, t.alcance * 0.7)
			else:
				_vel = 0
				_girar(hacia, d, 5.0)
				_anima("idle", 1.4)
		"bebe":
			# se alimenta de un cristal del claro y no pelea
			_pega = -1.0
			if (_bebedero - global_position).slide(Vector3.UP).length() > 1.4:
				_ir(_bebedero, t.corre, d, 0.8)
			else:
				_vel = 0
				_girar((juego.mundo.sitios.arena - global_position) * Vector3(1, 0, 1), d, 4.0)
				_anima("eat", 1.3)
		"ataca":
			_saco -= d
			if _especial != "":
				_dar_especial(d, dist, j, hacia)
				return
			_girar(hacia, d, 4.0 if _pega > 0 else 1.0)
			if _pega > 0:
				_pega -= d
				if _pega < 0.22:
					_vel = _brinco if dist > t.alcance * 0.5 else 0.0  # el salto final
				if _pega <= 0:
					_vel = 0.0
					var fr := hacia.normalized().dot(Vector3(-sin(_rumbo), 0, -cos(_rumbo)))
					if dist < t.alcance * 1.25 and fr > 0.3 and absf(j.y - global_position.y) < 2.6:
						# nadando no hay arma con qué defenderse: muerde menos y tarda más en volver
						jug.golpe_de(self, t.dano * [0.6, 1.0, 1.4][int(Estado.config.dificultad)] * (0.65 if jug.nadando else 1.0))
			if _saco <= 0:
				estado = "persigue"
				descansa = 2.5 if not jug.nadando else 5.0
				_enfria = randf_range(0.5, 1.2) if not jefe else randf_range(0.25, 0.8)
		"caza":
			if presa == null or not is_instance_valid(presa) or not presa.vivo() or _come <= 0:
				presa = null
				estado = "calma"
				return
			_come -= d
			var lp: float = presa.global_position.distance_to(global_position)
			if lp < 10.0:
				presa.huir_de(self)
			if lp < t.alcance + 0.3:
				presa.cazado_por(self)
				presa = null
				estado = "come"
				_come = randf_range(18, 34)
				_saco = 1.0
				_clip = ""
				_anima("attack3" if _m.anim.has_animation("attack3") else "attack")
				_vel = 0
			else:
				if lp > 15.0 and presa.estado != "huye":
					_ir(presa.global_position, t.anda * 1.4, d, 0.6, "stalk" if lp < 32.0 else "walk")
				else:
					_ir(presa.global_position, t.corre * _rapido, d, 0.6)
		"come":
			_come -= d
			_saco -= d
			_vel = 0
			if _saco <= 0:
				_anima("eat")
			if _come <= 0:
				estado = "calma"
				_hambre = randf_range(90, 200)
		"atrapado":
			_espera -= d
			_vel = 0
			if not _m.anim.is_playing():
				_clip = ""
			_anima("attack3" if _m.anim.has_animation("attack3") else "attack", 0.85)  # forcejea con la trampa
			if _espera <= 0:
				estado = "calma"
				despertar()

func _cazar(d: float, dist: float) -> void:
	# los depredadores también comen: buscan una presa cercana y la persiguen
	if not t.get("caza", false) or jefe or estado != "calma":
		return
	_hambre -= d
	if _hambre > 0 or dist < 9.0:
		return
	_hambre = randf_range(10, 22)
	var mejor := 15.0 if t.get("agua", false) else 80.0
	for a in juego.animales:
		if a != self and a.es_presa():
			var x: float = a.global_position.distance_to(global_position)
			if x < mejor and (not t.get("agua", false) or a.global_position.y < 1.3):
				mejor = x
				presa = a
	if presa != null:
		estado = "caza"
		_come = 16.0
		_rapido = 1.45 if randf() < 0.6 else 1.0  # no siempre lo logra

func _elegir_especial(dist: float, j: Vector3) -> bool:
	var parte := vida / vida_total()
	var l := []
	for e in ESPECIALES.get(tipo, []):
		if dist < e[1] or dist > e[2] or (e[0] != "escupe" and absf(j.y - global_position.y) > 3.0):
			continue
		if jefe and ((e[0] == "pisa" and parte > 0.62) or (e[0] == "salta" and parte > 0.32)):
			continue  # cada vez que llama a los suyos aprende algo más
		l.append(e[0])
	if l.is_empty():
		return false
	_especial = l.pick_random()
	_descanso_esp = randf_range(5.0, 8.0) if not jefe else (randf_range(4.0, 6.0) if parte > 0.32 else randf_range(3.0, 4.5))
	estado = "ataca"
	_pega = {"embiste": 0.75, "pisa": 0.75, "escupe": 0.6, "salta": 0.65}[_especial]
	aviso = _pega
	_saco = 9.0
	_toco = false
	_vel = 0
	_clip = ""
	# cada golpe trae su propio aviso: el clip empieza con él y dura lo mismo que _pega
	_anima({"embiste": "charge", "pisa": "stomp", "escupe": "spit", "salta": "pounce"}[_especial])
	Estado.son3d("va_" + _especial, global_position, 2.0)  # el rugido va al soltarlo, para no taparlo
	juego.primera("esp_" + _especial, {"embiste": "Embiste en línea recta. Si me quito, se estrella.", "pisa": "Cuando golpea el suelo hay que saltar la onda.",
		"escupe": "Escupe agua morada. El círculo marca dónde cae.", "salta": "Se encoge antes de saltar. Hay que moverse de ahí."}[_especial])
	return true

func _dar_especial(d: float, dist: float, j: Vector3, hacia: Vector3) -> void:
	var dano: float = t.get("dano", 0.0) * [0.6, 1.0, 1.4][int(Estado.config.dificultad)]
	if _pega > 0:
		# se prepara: hasta el último momento te sigue con la mirada
		_pega -= d
		_vel = 0
		if _pega > 0.12:
			_girar(hacia, d, 5.0)
		if _pega <= 0:
			if _especial != "escupe":
				juego.sonido.voz(self, "ruge")
			match _especial:
				"embiste": _saco = 1.35
				"salta":
					_saco = 0.95
					_brinco = maxf(dist - 0.6, 1.0) / 0.5  # medio segundo en el aire
				"pisa":
					_saco = 0.8
					juego.pelea.onda(self, 7.5 if jefe else 6.5, dano * 0.7)
				"escupe":
					_saco = 0.9
					juego.pelea.escupir(self, dano * 0.6)
		return
	if _especial == "embiste" and _saco > 0.0:
		_vel = t.corre * (1.45 if jefe else 1.6)
		_anima("ram", clampf(_vel / (PASO[Modelo.BASE.get(t.modelo, t.modelo)][1] * _esc), 0.6, 2.9))
		var fr := Vector3(-sin(_rumbo), 0, -cos(_rumbo))
		if juego.pelea.choca(global_position + fr * _vel * d, t.radio, fr):
			# contra un tronco o un muro: es el momento de pegarle
			_especial = ""
			aturdido = 2.4 if not jefe else 1.6
			Estado.son3d("clava", global_position, 6.0, 0.6)
			juego.jugador.temblar(0.7)
			juego.hud.aviso_corto("Se estrelló. ¡Ahora!")
			return
	elif _especial == "salta" and _saco > 0.45:
		_vel = _brinco if dist > t.radio + 0.9 else 0.0  # cae junto al cazador, no encima
	else:
		_vel = lerpf(_vel, 0.0, minf(5.0 * d, 1.0))
		if _especial == "embiste":
			_anima("idle", 1.2)
	if _especial in ["embiste", "salta"] and (_vel > 4.0 or (_especial == "salta" and _saco > 0.4)) and not _toco and dist < t.radio + 1.0 + t.largo * 0.4 + juego.jugador.lanza.estorba(self) and absf(j.y - global_position.y) < 2.2:
		_toco = true
		juego.jugador.golpe_de(self, dano * 1.15)
	if _saco <= (-0.7 if _especial == "embiste" else 0.0):
		_especial = ""
		estado = "persigue"
		descansa = 2.5 if not juego.jugador.nadando else 5.0
		_enfria = randf_range(0.6, 1.2)

func _plantar_cara() -> bool:
	# un pecarí solo corre; la piara entera se voltea y embiste
	if tipo != "pecari" or _bravo > 0.0 or _retirado:
		return false
	var l: Array = juego.animales.filter(func(a): return a.tipo == "pecari" and a.vivo() and not a.fijo and a._bravo <= 0.0 and not a._retirado and a.global_position.distance_to(global_position) < 16.0)
	if l.size() < 3:
		return false
	for a in l:
		a.t = a.t.duplicate()
		a.t.merge({"dano": 9.0, "alcance": 1.5})
		a._bravo = randf_range(7.0, 10.0)
		a.presa = null
		a._susto_de = null
		a.alerta = 1.0
		a.estado = "persigue"
	juego.sonido.voz(self, "nota")
	juego.primera("piara", "La piara se me vino encima. Juntos no le temen a nada.")
	return true

func _amansar() -> void:
	t = TIPOS[tipo]
	_retirado = true  # una vez basta: ahora sí corren
	retirarse()

func _esperar(j: Vector3, d: float, dist: float) -> void:
	# no es su turno: rodea al cazador sin quitarle la vista, listo para entrar
	var lejos: float = 5.0 + t.alcance * 1.4
	if juego.pelea.en_casa(j) and juego.jugador.libre:
		# no entra a la estación: da vueltas afuera y al rato se cansa
		lejos = 13.0
		_sin_paso += d
		if _sin_paso > 14.0:
			_sin_paso = 0.0
			retirarse()
			return
	if dist > lejos + 6.0:
		_ir(j, t.corre * 0.8, d, 1.0)
		return
	var v := (global_position - j) * Vector3(1, 0, 1)
	var meta := j + v.normalized().rotated(Vector3.UP, 0.45 * _ronda) * lejos
	if not _se_puede(meta):
		_ronda = -_ronda
	if dist < lejos * 0.6:
		_ir(global_position + v.normalized() * 4.0, 3.2, d, 0.5)  # se abre rápido para dejar espacio
	else:
		_ir(meta, 2.3 * _esc, d, 0.6)

func beber(p: Vector3) -> void:
	estado = "bebe"
	_bebedero = p
	_especial = ""
	aturdido = 0.0
	aviso = 0.0
	for m in _m.mats:
		m.set_shader_parameter("fuerza", t.fuerza * 3.0)

func clavarse(cuanto: float, seg: float) -> void:
	# se aventó contra la lanza plantada: ahí queda, y tarda en reponerse
	_especial = ""
	estado = "persigue"
	_pega = -1.0
	aviso = 0.0
	_vel = 0.0
	_enfria = 0.8
	aturdido = seg
	recibir(cuanto, juego.jugador.global_position, true, true)

func sin_coraza(seg: float) -> void:
	estado = "persigue"
	aturdido = seg
	_enfria = 0.8
	for m in _m.mats:
		m.set_shader_parameter("fuerza", t.fuerza)

func retirarse() -> void:
	if not vivo() or fijo:
		return
	estado = "huye"
	alerta = 0.0
	aviso = 0.0
	_pega = -1.0
	_especial = ""
	_susto_de = null
	_espera = 6.0

func _golpe_de(brinca: bool) -> String:
	# de lejos se avienta; de cerca muerde o tira el zarpazo
	if brinca:
		return "attack"
	var l := []
	for c in ["attack", "attack2", "attack3"]:
		if _m.anim.has_animation(c):
			l.append(c)
	return l.pick_random()

func huir_de(quien) -> void:
	if not vivo() or fijo or estado == "atrapado":
		return
	_susto_de = quien
	if estado != "huye":
		estado = "huye"
		_espera = 3.0
		juego.avisar_grupo(self, quien)

func cazado_por(quien) -> void:
	estado = "muerto"
	marcado = 0
	_desplomar(quien.global_position)
	Estado.son3d("critico", global_position, -4.0)
	if quien.global_position.distance_to(juego.jugador.global_position) < 40.0:
		juego.primera("caceria", "Aquí todos comen. Yo solo soy uno más.")
	juego.animal_muerto(self, false)

func despertar() -> void:
	if estado in ["muerto", "huye", "persigue", "ataca", "atrapado", "bebe"] or fijo:
		return
	_susto_de = null
	alerta = 1.0
	presa = null
	if t.has("dano"):
		estado = "persigue"
		if t.get("caza", false) and not jefe and not _en_agua() and global_position.distance_to(juego.jugador.global_position) > t.alcance * 2.5:
			_ruge = 0.95
		juego.sonido.voz(self, "ruge")
	else:
		estado = "huye"
		_espera = 5.0
		juego.avisar_grupo(self)  # si uno corre, corren todos

func _se_puede(p: Vector3) -> bool:
	var h: float = juego.mundo.altura(p.x, p.z)
	if absf(p.x) > 440 or absf(p.z) > 440:
		return false
	if juego.pelea.en_casa(p, 1.5):
		return false
	return h < 1.4 and h > -3.5 if t.get("agua", false) else h > 0.5

func _girar(hacia: Vector3, d: float, vel: float) -> void:
	if hacia.length() > 0.05:
		_rumbo = rotate_toward(_rumbo, atan2(-hacia.x, -hacia.z), vel * d)

func _ir(meta: Vector3, vel: float, d: float, cerca: float, paso := "walk") -> void:
	var h := meta - global_position
	h.y = 0
	if h.length() < cerca:
		_vel = lerpf(_vel, 0, minf(6 * d, 1))
		_anima("eat" if estado == "calma" and fmod(casa.x + Time.get_ticks_msec() * 0.0001, 1.0) > 0.45 else "idle")
		return
	_girar(h, d, 5.5 if vel > 3 else 1.8)
	_vel = lerpf(_vel, vel, minf(4 * d, 1))
	var vc: Array = PASO[Modelo.BASE.get(t.modelo, t.modelo)]
	if vel > 2.6:
		_anima("run", clampf(_vel / (vc[1] * _esc), 0.6, 2.9))
	elif paso == "stalk" and _m.anim.has_animation("stalk"):
		_anima("stalk", clampf(_vel / (vc[2] * _esc), 0.5, 2.4))
	else:
		_anima("walk", clampf(_vel / (vc[0] * _esc), 0.5, 2.6))

func _mover(d: float) -> void:
	if _vel > 0.02:
		var p := global_position + Vector3(-sin(_rumbo), 0, -cos(_rumbo)) * _vel * d
		p = juego.pelea.fuera(juego.mundo.empujar(p, t.radio * 0.6), t.radio)
		var h: float = juego.mundo.altura(p.x, p.z)
		if absf(p.x) < 470 and absf(p.z) < 470 and (h > -0.6 or t.get("agua", false) or jefe):
			global_position.x = p.x
			global_position.z = p.z
	_pegar_suelo(d)

func _pegar_suelo(d: float) -> void:
	var p := global_position
	var h: float = juego.mundo.altura(p.x, p.z)
	var n := Vector3.UP
	if t.get("agua", false) and h < -0.35:
		h = -0.35 if t.modelo == "caiman" else -0.5
	else:
		n = juego.mundo.normal(p.x, p.z)
	global_position.y = lerpf(p.y, h, minf(14 * d, 1))
	var b := Basis(Vector3.UP, _rumbo)
	var q := Quaternion(Vector3.UP, n.lerp(Vector3.UP, 0.25).normalized()) * b.get_rotation_quaternion()
	quaternion = quaternion.slerp(q, minf(10 * d, 1))

func mirar(p: Vector3) -> void:
	_rumbo = atan2(-(p.x - global_position.x), -(p.z - global_position.z))
	_pegar_suelo(1.0)  # también los que no actúan se acomodan a la ladera

func animar(c: String, v := 1.0) -> void:
	_anima(c, v)

func atrapar(seg: float) -> void:
	if vivo() and not jefe and not guion:
		estado = "atrapado"
		_espera = seg

func recibir(cuanto: float, desde: Vector3, golpe := true, critico := false) -> void:
	if estado == "muerto" or fijo:
		return
	if marcado > 0 and Estado.tiene("presa"):
		cuanto *= 1.35
	if estado == "bebe":
		cuanto *= 0.12
		if golpe:
			juego.hud.aviso_corto("La coraza no cede. Rompe el cristal que brilla")
	if golpe and estado in ["calma", "alerta", "come", "caza"] and not jefe:
		cuanto *= 1.4  # ataque sorpresa
		critico = true
		juego.hud.aviso_corto("Ataque sorpresa")
	if coraza > 0 and golpe:
		# el cristal absorbe casi la mitad; la cabeza lo rompe el doble de rápido
		coraza -= cuanto * (2.0 if critico else 1.0)
		cuanto *= 0.6
		Estado.son3d("cristal", global_position, 0.0)
		if coraza <= 0:
			coraza = 0.0
			aturdido = 2.6
			aviso = 0.0
			for m in _m.mats:
				m.set_shader_parameter("fuerza", 0.25)
			Estado.son3d("rompe_cristal", global_position, 5.0)
			juego.romper_cristal(self)
	vida -= cuanto
	if golpe:
		_golpe = 1.0
		_ruge = 0.0
		_iner.sacudir(desde, clampf(cuanto / vida_total() * 3.0, 0.35, 1.5))
		juego.salpicar(centro(), t.get("mutante", false))
		juego.hud.numero(centro() + Vector3(0, t.alto * 0.5, 0), cuanto, critico)
	if vida <= 0:
		if jefe:
			vida = 1.0
			juego.jefe_vencido(self)
			return
		_morir(desde)
		return
	if golpe and not guion:
		if _plantar_cara():
			return
		despertar()
		if t.has("dano") and estado in ["caza", "come"]:
			estado = "persigue"
		if t.get("caza", false) and not _retirado and not jefe and estado != "atrapado":
			# no es una máquina: malherido prefiere vivir, y desde donde no alcanza no se queda a que le peguen
			var teme: bool = not t.get("mutante", false) and not t.get("leyenda", false) and not t.get("agua", false) and vida < vida_total() * 0.28
			if teme or (juego.pelea.en_casa(juego.jugador.global_position) and estado == "persigue"):
				_retirado = teme
				retirarse()
				if teme:
					juego.primera("se_va", "Se retira herido. También quiere vivir.")
		juego.avisar_grupo(self)

func _desplomar(desde: Vector3) -> void:
	# cae hacia donde lo empujó el golpe o cuesta abajo; si iba corriendo, rueda hacia adelante con lo que llevaba
	_cae = 2.4 if not guion else 0.0  # a los guardianes los acomoda guardianes.gd: su piso no es el del valle
	var der := Vector3(cos(_rumbo), 0, -sin(_rumbo))
	var n: Vector3 = juego.mundo.normal(global_position.x, global_position.z)
	var lado := ((global_position - desde) * Vector3(1, 0, 1)).normalized().dot(der) + n.dot(der) * 3.0
	var clip := "die" if lado >= 0.0 else "die_l"
	if not guion and _vel > t.corre * 0.45 and n.dot(der) > -0.25:
		clip = "die_run"
	_anima(clip if _m.anim.has_animation(clip) else "die")
	_vel = minf(_vel, 8.0) if _clip == "die_run" else 0.0

func _caer(d: float) -> void:
	# tendido ocupa más suelo que de pie: se acuesta sobre la ladera que tiene debajo, no sobre la de un solo punto
	_cae -= d
	if _vel > 0.05:
		_vel *= exp(-5.0 * d)
		_mover(d)
	if _en_agua():
		_pegar_suelo(d)
		return
	var p := global_position
	var f := Vector3(-sin(_rumbo), 0, -cos(_rumbo))
	var s := Vector3(-f.z, 0, f.x)
	var e: float = _esc / t.get("esc", 1.0)
	f *= t.largo * e
	s *= t.alto * 0.6 * e
	# nueve puntos debajo del cuerpo: el plano que mejor les queda, y un poco arriba si asoma un borde
	var l := []
	var medio := 0.0
	var cf := 0.0
	var cs := 0.0
	for i in 9:
		var q := p + f * (i % 3 - 1) + s * (i / 3 - 1)
		var h: float = juego.mundo.altura(q.x, q.z)
		l.append(h)
		medio += h / 9.0
		cf += h * (i % 3 - 1) / 6.0
		cs += h * (i / 3 - 1) / 6.0
	var asoma := 0.0
	for i in 9:
		asoma = maxf(asoma, l[i] - medio - cf * (i % 3 - 1) - cs * (i / 3 - 1))
	var n := (s + Vector3(0, cs, 0)).cross(f + Vector3(0, cf, 0)).normalized()
	var k := minf(9.0 * d, 1.0)
	global_position.y = lerpf(p.y, medio + minf(asoma * 0.5, t.alto * 0.2), k)
	quaternion = quaternion.slerp(Quaternion(Vector3.UP, n) * Quaternion(Vector3.UP, _rumbo), k)

func _morir(desde: Vector3) -> void:
	estado = "muerto"
	fuego = 0
	marcado = 0
	_desplomar(desde)
	Estado.son3d("critico", global_position)
	juego.animal_muerto(self)

func rendirse() -> void:
	fijo = true
	estado = "calma"
	_anima("die", 0.7)

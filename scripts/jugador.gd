extends CharacterBody3D
# El cazador

signal murio

# metros por segundo a los que cada marcha pisa sin resbalar (los da modelos/fuente/animar/cazador.py)
const MARCHA := {"walk": 1.34, "jog": 3.5, "run": 6.6, "crouch_walk": 1.7}

# gestos que ocupan las manos y dejan andar: cuánto manda cada uno
const GESTOS := {"heal": 1.2, "eat": 0.95, "touch": 0.5, "touch_l": 0.5, "pick": 0.6, "pick_l": 0.6, "push": 0.8}

var juego
var mundo
var vida := 100.0
var energia := 100.0
var arma := 1  # 0 machete, 1 arco, 2 lanza
var nadando := false
var _nadaba := false
var _izq := false
var agachado := false
var apuntando := false
var muerto := false
var libre := true  # false en escenas
var giro := 0.0
var alza := -0.12
var cam: Camera3D
var cuerpo: Node3D
var temblor := 0.0

var _m: Dictionary
var _pivote: Node3D
var _brazo: SpringArm3D
var _enfria := 0.0
var _accion := 0.0  # mientras > 0 manda un clip de acción
var _clip := ""
var _pega := -1.0
var _esquiva := 0.0
var _dir_esq := Vector3.ZERO
var _sin_dano := 0.0
var _paso := 0.0
var _aire := 0.0
var _salta := false    # en el aire por un salto (y no por una bajada)
var _atento := false   # hay algo cerca que merece la mirada
var _quieto := 0.0     # segundos parado, para voltear a ver alrededor de vez en cuando
var _mira_en := 8.0
var _combo := 0
var _lado := 0.55
var _dist := 2.9
var _alto := 1.55
var _cansado := false
var tension := 0.0     # qué tan tensado está el arco, 0 a 1
var remate := false    # el tercer golpe seguido del machete pega más
var _furia := 0.0      # tras una esquiva perfecta
var _t_combo := 0.0
var _mirada
var _pies
var _piernas
var _sacude
var _golpeado := -9.0  # acaba de recibir un golpe: da pasos hacia atrás sin dar la espalda
var _guardada := false  # las armas se guardan: el machete al curarse, las dos al empujar
var _hacia = null       # lugar de lo que usa con las manos: voltea hacia allá si está parado
var _venda: MeshInstance3D
var _gira := 0.0      # qué tan rápido da la vuelta, para inclinarse
var _plano_a := 0.0
var _pisada := 0
var _arquero
var lanza               # lanza.gd
var _posa := 0.0      # sigue en postura un momento después de soltar la flecha

func _ready() -> void:
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.5
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.78
	cs.shape = cap
	cs.position.y = 0.89
	add_child(cs)
	cuerpo = Node3D.new()
	add_child(cuerpo)
	_m = Modelo.cazador()
	cuerpo.add_child(_m.raiz)
	_m.raiz.rotation.y = PI
	var sk: Skeleton3D = _m.raiz.find_children("*", "Skeleton3D", true, false)[0]
	_piernas = load("res://scripts/piernas.gd").new()
	_piernas.anim = _m.anim
	sk.add_child(_piernas)
	if not Estado.movil:
		_pies = load("res://scripts/pies.gd").new()
		_pies.mundo = mundo
		sk.add_child(_pies)
	_sacude = load("res://scripts/sacude.gd").new()
	sk.add_child(_sacude)
	_arquero = load("res://scripts/arquero.gd").new()
	_arquero.juego = juego
	sk.add_child(_arquero)
	_mirada = load("res://scripts/mirada.gd").new()
	_mirada.tope = 0.95
	sk.add_child(_mirada)
	_mirada.preparar(["neck", "head"])
	var mano := BoneAttachment3D.new()
	mano.bone_name = "hand_r"
	sk.add_child(mano)
	_venda = MeshInstance3D.new()
	var rollo := CylinderMesh.new()
	rollo.top_radius = 0.026
	rollo.bottom_radius = 0.026
	rollo.height = 0.07
	rollo.radial_segments = 10
	rollo.rings = 0
	rollo.material = StandardMaterial3D.new()
	rollo.material.roughness = 1.0
	rollo.material.albedo_color = Color(0.86, 0.82, 0.72)
	_venda.mesh = rollo
	_venda.position = sk.get_bone_global_rest(sk.find_bone("hand_r")).affine_inverse() * (sk.get_bone_global_rest(sk.find_bone("fingers_r")).origin + Vector3(0.035, -0.02, 0.01))
	_venda.visible = false
	mano.add_child(_venda)
	lanza = load("res://scripts/lanza.gd").new()
	sk.add_child(lanza)
	lanza.preparar(self)
	_pivote = Node3D.new()
	_pivote.top_level = true
	add_child(_pivote)
	_brazo = SpringArm3D.new()
	var e := SphereShape3D.new()
	e.radius = 0.22
	_brazo.shape = e
	_brazo.margin = 0.05
	_brazo.add_excluded_object(get_rid())
	_pivote.add_child(_brazo)
	cam = Camera3D.new()
	cam.far = 1500
	cam.near = 0.08
	_brazo.add_child(cam)
	cam.make_current()
	poner_arma(1)
	_anima("idle")

func poner_arma(a: int) -> void:
	arma = a
	for n in ["machete", "mango"]:
		_m.mallas[n].visible = a == 0 and not nadando and not _guardada
	var con_arco := a == 1 and not nadando and not (_guardada and _clip == "push")
	_m.mallas.arco.visible = con_arco
	_m.mallas.cuerda.visible = false  # la cuerda que se tensa la pone arquero.gd
	_arquero.con_arco = con_arco
	lanza.ver(a == 2 and not nadando and not _guardada)
	# la lanza la lleva el mismo puño que el machete
	_piernas.arma = -1 if nadando or (_guardada and not con_arco) else a % 2

func siguiente() -> int:
	# la que sigue al cambiar: arco, machete, lanza
	return [2 if Estado.lleva("lanza") else 1, 0, 1][arma]

func ruido() -> float:
	# qué tan fácil es que lo noten
	var r := 1.0
	if agachado:
		r = 0.42
	elif Vector2(velocity.x, velocity.z).length() > 5.0:
		r = 1.35
	elif velocity.length() < 0.3:
		r = 0.75
	if juego.noche():
		r *= 0.8
	if Estado.tiene("silencio"):
		r *= 0.65
	if Estado.lleva("botas"):
		r *= 0.8
	if "trampas" in Estado.partida.encargos_hechos:
		r *= 0.88
	r *= 1.0 - 0.3 * juego.lluvia
	return r

func _anima(c: String, vel := 1.0, mezcla := 0.18) -> void:
	if _clip != c:
		# de una marcha a otra sigue en el mismo punto del paso, para no tropezarse
		var fase := -1.0
		if _clip in MARCHA and c in MARCHA and _m.anim.is_playing():
			fase = _m.anim.current_animation_position / _m.anim.current_animation_length
		elif _clip.begins_with("attack"):
			mezcla = maxf(mezcla, 0.28)
		_clip = c
		_m.anim.play(c, mezcla)
		if fase >= 0.0:
			_m.anim.seek(fase * _m.anim.current_animation_length)
	_m.anim.speed_scale = vel

func _puede_gesto() -> bool:
	return not (muerto or nadando or _aire > 0.25 or _salta or apuntando or _esquiva > 0 or (_accion > 0 and _atacando()) or lanza.plantada)

func usar_manos(que: String, donde = null) -> void:
	# que: "touch" (tocar), "push" (empujar) o "pick" (agacharse a tomar). Es solo el gesto: la cosa ya se usó
	if not _puede_gesto():
		return
	if que != "push" and arma != 1:
		que += "_l"  # la derecha lleva el machete o la lanza
	_accionar(que, GESTOS[que], 1.0)
	_posa = 0.0
	_hacia = donde
	_guardada = que == "push"
	poner_arma(arma)

func curarse(venda: bool) -> void:
	# el gesto no detiene ni frena a nadie: si anda, las piernas siguen; pelear, apuntar o esquivar lo corta
	if not _puede_gesto():
		return
	var c := "heal" if venda else "eat"
	_accionar(c, GESTOS[c], 1.0)
	_hacia = null
	_posa = 0.0
	_guardada = true
	poner_arma(arma)
	_venda.mesh.material.albedo_color = Color(0.86, 0.82, 0.72) if venda else Color(0.40, 0.22, 0.13)
	_venda.visible = true

func _atacando() -> bool:
	return _clip.begins_with("attack") or _clip == "lance"

func _gesticula() -> bool:
	return _accion > 0 and _clip in GESTOS

func _accionar(c: String, seg: float, vel: float) -> void:
	_clip = ""
	_anima(c, vel, 0.08)
	_m.anim.seek(0.0)
	_accion = seg

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.0006 + 0.000040 * Estado.config.sensibilidad
		girar(e.relative, s)

func temblar(x: float) -> void:
	if Estado.config.temblor:
		temblor = maxf(temblor, x)

func usar_furia() -> float:
	var x := 1.5 if _furia > 0 else 1.0
	_furia = 0.0
	return x

func tocar_camara(rel: Vector2) -> void:
	girar(rel, 0.0026 + 0.00007 * Estado.config.sensibilidad)

func girar(rel: Vector2, s: float) -> void:
	if apuntando:
		s *= 0.6
	giro -= rel.x * s
	alza = clampf(alza - rel.y * s * (-1.0 if Estado.config.invertir else 1.0), -1.25, 0.85)

func mirar_a(p: Vector3) -> void:
	var d := p - (global_position + Vector3(0, 1.5, 0))
	giro = atan2(-d.x, -d.z)
	alza = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.6, 0.6)

func _physics_process(d: float) -> void:
	_enfria -= d
	_accion -= d
	_sin_dano -= d
	_furia -= d
	_t_combo -= d
	_golpeado -= d
	if _guardada and (not _gesticula() or nadando or muerto):
		_guardada = false
		_venda.visible = false
		poner_arma(arma)
	if muerto:
		velocity.y -= 19.0 * d
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		if is_on_floor():
			# tendido sobre la ladera, no clavado en ella
			var n: Vector3 = cuerpo.global_basis.inverse() * mundo.normal(global_position.x, global_position.z)
			var meta := Basis(Quaternion(Vector3.UP, n.normalized())) * Basis(Vector3.UP, PI)
			_m.raiz.basis = Basis(_m.raiz.basis.get_rotation_quaternion().slerp(meta.get_rotation_quaternion(), minf(3.0 * d, 1.0)))
		_camara(d)
		return
	var mira := Input.get_vector("ver_izq", "ver_der", "ver_arr", "ver_aba")
	giro -= mira.x * (1.2 + 0.03 * Estado.config.sensibilidad) * d * (0.55 if apuntando else 1.0)
	alza = clampf(alza - mira.y * (0.9 + 0.02 * Estado.config.sensibilidad) * d * (-1.0 if Estado.config.invertir else 1.0), -1.25, 0.85)
	var ent := Input.get_vector("izquierda", "derecha", "adelante", "atras") if libre else Vector2.ZERO
	var dir := Basis(Vector3.UP, giro) * Vector3(ent.x, 0, ent.y)
	nadando = mundo.altura(global_position.x, global_position.z) < -1.15 and global_position.y < -0.75
	# sin flechas no hay nada que tensar: el arco se queda abajo y se avisa qué falta
	var quiere := libre and Input.is_action_pressed("apuntar") and arma == 1 and not nadando and _esquiva <= 0
	apuntando = quiere and (Estado.partida.inv.flechas > 0 or (apuntando and _enfria > 0))
	if quiere and Input.is_action_just_pressed("apuntar") and Estado.partida.inv.flechas <= 0:
		sin_flechas()
	if libre and Input.is_action_just_pressed("agacharse"):
		agachado = not agachado
	if nadando:
		agachado = false
	if energia <= 0:
		_cansado = true
	elif energia > 25:
		_cansado = false
	var corre: bool = libre and Input.is_action_pressed("correr") and not _cansado and dir.length() > 0.2 and not apuntando and not lanza.plantada
	if corre:
		agachado = false
	var vel := 3.5
	if corre:
		vel = 6.6
	if agachado:
		vel = 1.7
	if nadando:
		vel = (3.4 if corre else 2.2) * (1.5 if Estado.lleva("concha") else 1.0)
	if apuntando:
		vel = 1.5
	if lanza.plantada:
		vel = 1.2
	if _accion > 0 and _atacando():
		vel *= 0.45
	var gasto := 0.0
	if corre:
		gasto = 13.0 * (0.6 if Estado.tiene("corredor") else 1.0)
	if Engine.time_scale < 0.9:
		gasto = 45.0
	energia = clampf(energia + (-gasto if gasto > 0 else 17.0) * d, 0, 100)
	var firme := is_on_floor()
	var ace := 11.0 if (firme or nadando) else 2.0
	_esquiva -= d
	if _esquiva > 0:
		velocity.x = _dir_esq.x * 9.5
		velocity.z = _dir_esq.z * 9.5
	else:
		velocity.x = lerpf(velocity.x, dir.x * vel, minf(ace * d, 1))
		velocity.z = lerpf(velocity.z, dir.z * vel, minf(ace * d, 1))
	if nadando:
		velocity.y = lerpf(velocity.y, (-1.18 - global_position.y) * 3.0, minf(5 * d, 1))
		if libre and Input.is_action_just_pressed("saltar"):
			velocity.y = 3.6
	elif not firme:
		velocity.y -= 19.0 * d
	elif libre and Input.is_action_just_pressed("saltar") and _esquiva <= 0:
		velocity.y = 6.9
		agachado = false
		_salta = true
		_accion = 0.0
	if libre and Input.is_action_just_pressed("esquivar") and nadando and _esquiva <= 0 and energia > 22:
		# en el agua no se rueda: es un impulso, para quitarse de una mordida
		_dir_esq = dir.normalized() if dir.length() > 0.2 else Basis(Vector3.UP, cuerpo.rotation.y) * Vector3(0, 0, -1)
		_esquiva = 0.34
		_sin_dano = 0.4
		energia -= 22
		juego.chapoteo(global_position + Vector3(0, 1.2, 0), 1.0)
		Estado.son("esquiva", -8)
	elif libre and Input.is_action_just_pressed("esquivar") and firme and _esquiva <= 0 and energia > 15:
		var rueda := dir.length() > 0.2
		_dir_esq = dir.normalized() if rueda else Basis(Vector3.UP, cuerpo.rotation.y) * Vector3(0, 0, 1)
		_posa = 0.0
		# con dirección rueda hacia allá; parado brinca hacia atrás sin perder de vista lo que tiene enfrente
		_accionar("dodge" if rueda else "dodge_b", 0.44 if rueda else 0.6, 1.0)
		_esquiva = 0.34
		_sin_dano = 0.4
		energia -= 15
		Estado.son("esquiva", -8)
	var caia := velocity.y
	move_and_slide()
	if is_on_floor() and caia < -15.0:
		danar((-caia - 15.0) * 6.0, global_position)
	if is_on_floor():
		if (_salta or _aire > 0.2) and caia < -2.5 and not nadando:
			# recibe la caída con las rodillas, parado o corriendo; de más alto, más hondo
			_piernas.caer(clampf(-caia * 0.024, 0.08, 0.34) * (0.5 if agachado else 1.0))
			_paso = 0.0
		if caia <= 0.0:
			_salta = false
	elif nadando:
		_salta = false
	_aire = 0.0 if is_on_floor() else _aire + d
	var suelo: float = mundo.altura(global_position.x, global_position.z)
	if global_position.y < suelo - 0.8:
		global_position.y = suelo + 0.1
	global_position.x = clampf(global_position.x, -495, 495)
	global_position.z = clampf(global_position.z, -495, 495)
	var tensa: bool = apuntando and _enfria <= 0 and Estado.partida.inv.flechas > 0
	if tensa and tension == 0.0:
		Estado.son("tensa", -12)
	tension = minf(tension + d / (0.42 if Estado.tiene("tensado") else 0.7) / Engine.time_scale, 1.0) if tensa else 0.0
	if Estado.tiene("sangre"):
		vida = minf(vida + 2.2 * d, Estado.vida_max())
	if libre:
		_armas(d)
	else:
		lanza.soltar()
	if _pega > 0:
		_pega -= d
		if _pega <= 0:
			juego.golpe_machete()
	_posa -= d
	var plano := Vector2(velocity.x, velocity.z).length()
	if apuntando or _posa > 0 or lanza.de_frente():
		cuerpo.rotation.y = lerp_angle(cuerpo.rotation.y, giro, minf(16 * d, 1))
	elif _gesticula() and _hacia != null and dir.length() <= 0.2:
		var v: Vector3 = _hacia - global_position
		if Vector2(v.x, v.z).length() > 0.25:
			cuerpo.rotation.y = lerp_angle(cuerpo.rotation.y, atan2(-v.x, -v.z), minf(16 * d, 1))
	elif _accion > 0 and _clip == "dodge":
		cuerpo.rotation.y = lerp_angle(cuerpo.rotation.y, atan2(-_dir_esq.x, -_dir_esq.z), minf(28 * d, 1))
	elif _golpeado > 0 or (_accion > 0 and _clip == "dodge_b"):
		# empujado: el cuerpo no se voltea hacia donde lo avientan, solo hacia donde el jugador quiera ir
		if dir.length() > 0.2 and _esquiva <= 0:
			cuerpo.rotation.y = lerp_angle(cuerpo.rotation.y, atan2(-dir.x, -dir.z), minf(10 * d, 1))
	elif plano > 0.4:
		cuerpo.rotation.y = lerp_angle(cuerpo.rotation.y, atan2(-velocity.x, -velocity.z), minf(10 * d, 1))
	if _gesticula() and (apuntando or not firme):
		_accion = 0.0
	var frente := Vector3(-sin(cuerpo.rotation.y), 0, -cos(cuerpo.rotation.y))
	var de_lado := plano > 0.3 and frente.dot(Vector3(velocity.x, 0, velocity.z)) < plano * 0.8
	var empujado := _golpeado > 0 and dir.length() <= 0.2 and _accion <= 0
	_poner_clip(0.0 if empujado else plano)
	_inclinar(d, plano)
	_piernas.plano = plano
	_piernas.rumbo = velocity
	_piernas.perfil = move_toward(_piernas.perfil, 1.0 if apuntando or _posa > 0 else 0.0, 5.0 * d)
	_piernas.zancada = 0.62 if plano < 2.0 or empujado else 0.95
	_piernas.pasos = firme and not nadando and not agachado and _accion <= 0 and (apuntando or empujado or lanza.plantada or (_posa > 0 and de_lado))
	_piernas.marcha = ""
	if _gesticula():
		_piernas.marcha = ("crouch_walk" if plano > 0.3 else "crouch") if agachado else ("run" if plano > 5.0 else "")
	_piernas.activo = _accion > 0 and firme and (_atacando() or _gesticula())
	if _pies:
		_pies.activo = firme and plano < 1.0 and not nadando and _accion <= 0
	_arquero.apunta = (apuntando or (_posa > 0 and arma == 1)) and not nadando
	_arquero.tension = tension
	_arquero.alza = clampf(alza + 0.03, -0.95, 0.75)
	_arquero.con_flecha = Estado.partida.inv.flechas > 0
	_arquero.fuego = Estado.tiene("fuego")
	_mirar(d)
	_pasos(d, plano)
	_brazadas(d, plano)
	_camara(d)

func _mirar(_d: float) -> void:
	# la cabeza va hacia lo que importa: el animal que lo nota, el objeto a la mano o hacia donde apunta la cámara
	var m = null
	if not apuntando and _posa <= 0 and _accion <= 0 and not nadando and _golpeado <= 0.15:
		var mejor := 16.0
		for a in juego.animales:
			if a.vivo() and a.estado in ["alerta", "persigue", "ataca", "caza"]:
				var x: float = a.global_position.distance_to(global_position)
				if x < mejor:
					mejor = x
					m = a.centro()
		if m == null and juego.cerca != null:
			m = juego.cerca.pos + Vector3(0, 0.3, 0)
		_atento = m != null
		if m == null and _clip != "idle_look":
			m = cam.global_position - cam.global_basis.z * 14.0
	_mirada.meta = m

func _inclinar(d: float, plano: float) -> void:
	# el cuerpo se ladea hacia adentro de la vuelta, se echa adelante al arrancar y atrás al frenar
	var firme := is_on_floor() and not nadando and not apuntando
	var g := angle_difference(_gira, cuerpo.rotation.y) / maxf(d, 0.001)
	_gira = cuerpo.rotation.y
	var ace := (plano - _plano_a) / maxf(d, 0.001)
	_plano_a = plano
	_m.raiz.rotation.z = lerpf(_m.raiz.rotation.z, clampf(-g * plano * 0.011, -0.20, 0.20) if firme else 0.0, minf(7.0 * d, 1.0))
	_m.raiz.rotation.x = lerpf(_m.raiz.rotation.x, clampf(ace * 0.010, -0.12, 0.12) if firme else 0.0, minf(7.0 * d, 1.0))

func _poner_clip(plano: float) -> void:
	if _accion > 0:
		return
	if nadando:
		# avanza de crol; quieto se mantiene a flote
		if plano > 0.7:
			_anima("swim", clampf(plano / 2.1, 0.8, 1.5), 0.35)
		else:
			_anima("swim_idle", 1.0, 0.45)
	elif _salta or _aire > 0.25:
		if velocity.y < -9.5:
			_anima("air", 1.0, 0.3)
		elif not _clip in ["jump", "leap"]:
			# la animación dura lo que un salto en llano; al bajar de un borde entra por la mitad
			_anima("leap" if plano > 2.6 else "jump", 1.0, 0.09 if _salta and velocity.y > 5.0 else 0.2)
			_m.anim.seek(clampf((6.9 - velocity.y) / 19.0, 0.0, 0.7))
	elif agachado:
		if plano > 0.3:
			_anima("crouch_walk", clampf(plano / MARCHA.crouch_walk, 0.4, 1.3), 0.25)
		else:
			_anima("crouch", 1.0, 0.25)
	elif apuntando:
		# los brazos los pone arquero.gd, y los pasos, piernas.gd
		_anima("aim", 1.0)
	elif lanza.plantada:
		_anima(lanza.postura(), 1.0, 0.12)
	elif plano > (4.6 if _clip == "run" else 5.0):
		_anima("run", clampf(plano / MARCHA.run, 0.75, 1.3), 0.25)
	elif plano > (2.0 if _clip in ["jog", "run"] else 2.3):
		_anima("jog", clampf(plano / MARCHA.jog, 0.62, 1.4), 0.25)
	elif plano > 0.3:
		_anima("walk", clampf(plano / MARCHA.walk, 0.5, 1.7), 0.22)
	else:
		_parado()

func _parado() -> void:
	# a cada rato voltea a los lados; con un animal encima no se distrae
	if _golpeado > -2.0:  # recién golpeado no se distrae
		_quieto = 0.0
	elif _clip == "idle_look" and _m.anim.is_playing() and _mirada.meta == null:
		return
	if not _clip in ["idle", "idle_look"]:
		_quieto = 0.0
	elif _clip == "idle_look":
		_quieto = 0.0
		_mira_en = randf_range(8.0, 15.0)
	_quieto += get_physics_process_delta_time()
	if _quieto > _mira_en and _mirada.meta != null and not _atento:
		_mirada.meta = null
		_anima("idle_look", 1.0, 0.4)
	else:
		_anima("idle", 1.0, 0.35)

func _brazadas(d: float, plano: float) -> void:
	# cada brazada suena y salpica; las armas van guardadas mientras nada
	if nadando != _nadaba:
		_nadaba = nadando
		poner_arma(arma)
		juego.chapoteo(global_position + Vector3(0, 1.2, 0), 1.0 if nadando else 0.5)
	if not nadando:
		return
	_paso += d * (clampf(plano / 2.1, 0.8, 1.5) if plano > 0.7 else 0.45)
	if _paso > 0.8:
		_paso = 0.0
		var lado := Basis(Vector3.UP, cuerpo.rotation.y) * Vector3(0.3 if _izq else -0.3, 0, -0.75)
		_izq = not _izq
		juego.chapoteo(Vector3(global_position.x, 0.02, global_position.z) + (lado if plano > 0.7 else Vector3.ZERO), 0.35 if plano > 0.7 else 0.12)

func _pasos(d: float, plano: float) -> void:
	if is_on_floor() and plano > 0.6:
		_paso += plano * d
		var toca := _paso > (0.85 if agachado else 1.5)
		if _clip in MARCHA and _m.anim.is_playing():
			# suena justo cuando un pie toca el suelo: el izquierdo al empezar el ciclo y el derecho a la mitad
			var mitad := int(_m.anim.current_animation_position / _m.anim.current_animation_length * 2.0) % 2
			toca = mitad != _pisada
			_pisada = mitad
		if toca:
			_paso = 0
			juego.sonido.paso(plano, agachado)

func _armas(d: float) -> void:
	if nadando:
		return
	if Input.is_action_just_pressed("machete"):
		poner_arma(0)
		Estado.son("equipa", -12)
	elif Input.is_action_just_pressed("arco"):
		poner_arma(1)
		Estado.son("equipa", -12)
	elif Input.is_action_just_pressed("cambiar"):
		poner_arma(siguiente())
		Estado.son("equipa", -12)
	elif Input.is_action_just_pressed("lanza") and Estado.lleva("lanza"):
		poner_arma(2)
		Estado.son("equipa", -12)
	if arma == 2:
		lanza.paso(d)
		return
	if Input.is_action_pressed("atacar") and _enfria <= 0 and _esquiva <= 0:
		if arma == 0 and Input.is_action_just_pressed("atacar"):
			if energia < 8:
				return
			_combo = _combo + 1 if _t_combo > 0 else 1
			remate = _combo == 3
			_enfria = 0.72 if remate else 0.5
			_t_combo = 1.1
			energia -= 8
			_pega = 0.3 if remate else 0.2
			_accionar(["attack", "attack2", "attack3"][2 if remate else _combo - 1], 0.66 if remate else 0.5, 1.45 if remate else 1.9)
			if remate:
				_combo = 0
			agachado = false
			Estado.son("tajo_fuerte" if remate else "tajo", -6)
			if plano_dir() < 0.4:
				cuerpo.rotation.y = giro
		elif arma == 1:
			if Estado.partida.inv.flechas <= 0:
				if Input.is_action_just_pressed("atacar"):
					sin_flechas()
				return
			_enfria = 0.85 * (0.6 if Estado.tiene("tensado") else 1.0)
			cuerpo.rotation.y = giro
			juego.disparar()
			_arquero.con_flecha = Estado.partida.inv.flechas > 0
			_arquero.soltar(_enfria)
			_posa = 0.55
			tension = 0.0

func sin_flechas() -> void:
	var inv: Dictionary = Estado.partida.inv
	if inv.madera >= 2 and inv.piedra >= 1:
		juego.hud.aviso_corto("Sin flechas. " + ("Toca la mochila para fabricar más" if Estado.tactil else "Fabrica más con Tab"))
	else:
		juego.hud.aviso_corto("Sin flechas. Para ocho necesitas 2 de madera y 1 de piedra (tienes %d y %d)" % [inv.madera, inv.piedra])
	Estado.son("no", -8)

func plano_dir() -> float:
	return Vector2(velocity.x, velocity.z).length()

func _camara(d: float) -> void:
	var real := d / maxf(Engine.time_scale, 0.05)
	_lado = lerpf(_lado, 0.62 if apuntando else 0.42, minf(9 * real, 1))
	_dist = lerpf(_dist, 1.55 if apuntando else (3.6 if velocity.length() > 5.5 else 2.9), minf(6 * real, 1))
	_alto = lerpf(_alto, 1.12 if agachado else (0.95 if nadando else 1.58), minf(7 * real, 1))
	_pivote.global_position = _pivote.global_position.lerp(global_position + Vector3(0, _alto, 0), minf(20 * real, 1)) if _pivote.global_position.distance_to(global_position) < 6 else global_position + Vector3(0, _alto, 0)
	_pivote.rotation = Vector3(0, giro, 0)
	_brazo.rotation = Vector3(alza, 0, 0)
	_lado = minf(_lado, _hueco_hombro())
	_brazo.position = Vector3(_lado, 0.08, 0)
	_brazo.spring_length = _dist
	temblor = maxf(0, temblor - real * 1.6)
	cam.h_offset = sin(Time.get_ticks_msec() * 0.05) * temblor * 0.07
	cam.v_offset = cos(Time.get_ticks_msec() * 0.043) * temblor * 0.07
	var fov: float = Estado.config.fov
	cam.fov = lerpf(cam.fov, fov * 0.72 if apuntando else (fov + 5.0 if plano_dir() > 5.5 else fov), minf(8 * real, 1))
	var min_y: float = maxf(mundo.altura(cam.global_position.x, cam.global_position.z), 0.0) + 0.25
	if cam.global_position.y < min_y:
		cam.global_position.y = min_y
	else:
		cam.position.y = lerpf(cam.position.y, 0.0, minf(10 * real, 1))
	# sin espacio detrás la cámara quedaría metida en su cabeza: mientras tanto no se dibuja
	var lejos := cam.global_position.distance_to(_pivote.global_position)
	cuerpo.visible = not cam.current or lejos > (0.75 if cuerpo.visible else 0.9)

func _hueco_hombro() -> float:
	# el brazo de la cámara sale del hombro: pegado a un muro, el hombro ya quedaría del otro lado
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _brazo.shape
	q.collision_mask = _brazo.collision_mask
	q.exclude = [get_rid()]
	q.transform = _pivote.global_transform.translated_local(Vector3(0, 0.08, 0))
	q.motion = _pivote.global_basis.x * (_lado + _brazo.margin)
	return maxf((_lado + _brazo.margin) * get_world_3d().direct_space_state.cast_motion(q)[0] - _brazo.margin, 0.0)

func golpe_de(quien, cuanto: float, frena := true) -> void:
	# frena: es un cuerpo que se avienta y la lanza lo puede parar; una onda o un escupitajo, no
	if _sin_dano > 0.02 and _sin_dano <= 0.4 and _esquiva > -0.1 and not muerto and libre:
		# esquivó justo a tiempo
		_furia = 4.0
		energia = minf(energia + 25.0, 100.0)
		juego.camara_lenta(700)
		juego.hud.aviso_corto("¡Esquiva perfecta! Tu siguiente golpe pega más")
		Estado.son("perfecta", -3)
		return
	if frena and _sin_dano <= 0 and not muerto and libre:
		cuanto = lanza.frenar(quien, cuanto)
		if cuanto <= 0:
			return
	danar(cuanto, quien.global_position)

func danar(cuanto: float, desde: Vector3) -> void:
	if muerto or _sin_dano > 0 or not libre:
		return
	vida -= cuanto * (0.8 if Estado.lleva("peto") else 1.0) * (0.88 if Estado.lleva("manto") else 1.0)
	_sin_dano = 0.35
	temblar(1.0)
	Estado.son("herida", -2)
	juego.hud.herir(desde)
	var e := global_position - desde
	e.y = 0
	velocity += e.normalized() * 4.0
	if _accion <= 0 or not _clip.begins_with("dodge"):
		_golpeado = 0.45
	_sacude.golpe(-e, clampf(0.7 + cuanto / 60.0, 0.7, 1.25))
	if vida <= 0:
		if Estado.tiene("oso") and not Estado.partida.oso_usado:
			Estado.partida.oso_usado = true
			vida = Estado.vida_max() * 0.4
			_sin_dano = 2.0
			juego.hud.aviso("SEGUNDA OPORTUNIDAD", "Te levantas una vez más", "bear-face")
			return
		vida = 0
		muerto = true
		apuntando = false
		_arquero.apunta = false
		lanza.soltar()
		_accion = 0
		_piernas.activo = false
		_piernas.pasos = false
		_mirada.meta = null
		_sacude.parar()
		_m.raiz.rotation = Vector3(0, PI, 0)
		_anima("fall", 1.0, 0.12)
		murio.emit()

func revivir(p: Vector3) -> void:
	muerto = false
	vida = Estado.vida_max()
	energia = 100
	velocity = Vector3.ZERO
	global_position = p
	_golpeado = -9.0
	_m.raiz.rotation = Vector3(0, PI, 0)
	_clip = ""
	_anima("idle")

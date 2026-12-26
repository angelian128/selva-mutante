extends BoneAttachment3D
# La lanza del cazador, la tercera arma (jugador.arma == 2). Un toque da una estocada larga y derecha; si el botón sigue
# apretado se planta con la punta al frente, y al que embiste o salta contra ella lo frena y lo deja aturdido.
# Cuelga del puño derecho. Los gestos son "lance" y "lance_hold" de cazador.glb; si faltan, usa uno del machete.
# Para quitarla del juego: este archivo, su receta en estado.gd y donde diga "lanza".

const LARGO := 1.9
const PUNO := 0.6           # del regatón a la mano derecha
const AGARRE := Vector3(-0.022, -0.095, 0.06)  # en el puño, donde va el mango del machete
const RUMBO := Vector3(0, 0.17, 0.985)
const ALCANCE := 3.3
const DANO := 25.0
const ESPERA := 0.4         # con el botón apretado más que esto, se planta
const FRENAZO := 80.0       # lo que se hace solo el que embiste contra la punta

var j                       # jugador.gd
var plantada := false
var _apreta := -1.0         # segundos con el botón apretado; -1 si no
var _pega := -1.0
var _malla: MeshInstance3D

func preparar(jugador) -> void:
	j = jugador
	bone_name = "hand_r"
	var sk: Skeleton3D = get_parent()
	var h := sk.get_bone_global_rest(sk.find_bone("hand_r"))
	_malla = MeshInstance3D.new()
	_malla.mesh = malla()
	var z := RUMBO.normalized()
	_malla.transform = h.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, z.cross(Vector3.RIGHT), z), h.origin + AGARRE)
	add_child(_malla)
	ver(false)

func ver(si: bool) -> void:
	_malla.visible = si
	if not si:
		soltar()

func soltar() -> void:
	plantada = false
	_apreta = -1.0
	_pega = -1.0

func _tiene(c: String) -> bool:
	return j._m.anim.has_animation(c)

func postura() -> String:
	return "lance_hold" if _tiene("lance_hold") else "idle"

func de_frente() -> bool:
	# picando o plantado no le da la espalda, aunque camine hacia atrás
	return plantada or (j.arma == 2 and j._accion > 0 and j._atacando())

# ---------- pelear ----------
func paso(d: float) -> void:
	if j._esquiva > 0 or j._salta or j._gesticula():
		soltar()
		return
	j.juego.primera("lanza", "Un toque pica de lejos. Si la sostengo plantada, frena al que embiste.")
	if Input.is_action_just_pressed("atacar"):
		_apreta = 0.0
		if j._enfria <= 0 and j.energia >= 7:
			_estocada()
	elif Input.is_action_pressed("atacar") and _apreta >= 0.0:
		_apreta += d
	else:
		_apreta = -1.0
	var quiere: bool = (_apreta > ESPERA or (Input.is_action_pressed("apuntar") and j._accion <= 0)) and not j._cansado
	if quiere and not plantada:
		j._accion = 0.0
		j.agachado = false
		Estado.son("equipa", -10)
	plantada = quiere
	if j._cansado:
		_apreta = -1.0  # sin aire hay que soltar el botón y volver a plantarla
	if plantada:
		# aguantar la postura cansa: es para el momento de la embestida, no para vivir ahí
		j.energia = maxf(j.energia - 32.0 * d, 0.0)
	if _pega > 0:
		_pega -= d
		if _pega <= 0:
			_golpear()

func _estocada() -> void:
	j._enfria = 0.55
	j.energia -= 7
	_pega = 0.22
	if _tiene("lance"):
		j._accionar("lance", 0.55, 1.0)
	else:
		j._accionar("attack", 0.5, 1.9)
	j.agachado = false
	j.cuerpo.rotation.y = j.giro
	Estado.son("tajo", -7, 0.8)

func _frente() -> Vector3:
	return Basis(Vector3.UP, j.cuerpo.rotation.y) * Vector3(0, 0, -1)

func _golpear() -> void:
	# le da al primero que esté en la línea de la punta
	var juego = j.juego
	var o: Vector3 = j.global_position + Vector3(0, 0.9, 0)
	var fr := _frente()
	var mejor = null
	var md := 1e9
	for a in juego.animales:
		if not a.vivo() or a.fijo:
			continue
		var v: Vector3 = a.centro() - o
		if absf(v.y) > 2.2:
			continue
		v.y = 0
		var x: float = v.length()
		var ancho: float = 0.35 + a.t.radio  # qué tan lejos de la línea alcanza a rozarlo
		if x < ALCANCE + a.t.radio + a.t.largo * 0.3 and x < md and v.dot(fr) > -0.2 and v.cross(fr).length() < ancho:
			md = x
			mejor = a
	var fu: float = DANO * (1.4 if Estado.tiene("filo") else 1.0) * j.usar_furia()
	var dio := false
	if mejor != null:
		mejor.recibir(fu * randf_range(0.92, 1.1), j.global_position)
		dio = true
	else:
		for x in [1.4, 2.8]:
			if juego.historia.machete(o + fr * x, fu) or juego.pelea.machete(o + fr * x, fu):
				dio = true
				break
	if dio:
		Estado.son("corte", -3)
		juego.congelar(70)
		j.temblar(0.5)
		juego.hud.acierto = 1.0

func _de_frente(quien) -> bool:
	var v: Vector3 = (quien.global_position - j.global_position) * Vector3(1, 0, 1)
	return plantada and v.normalized().dot(_frente()) > 0.6

func estorba(quien) -> float:
	# el que viene de frente topa con la punta antes que con el cazador
	return 1.2 if _de_frente(quien) else 0.0

func frenar(quien, cuanto: float) -> float:
	# lo que queda del golpe después de la punta
	if not _de_frente(quien) or not quien.vivo():
		return cuanto
	var juego = j.juego
	juego.hud.acierto = 1.0
	if quien._especial in ["embiste", "salta"]:
		j.energia = maxf(j.energia - 20.0, 0.0)
		juego.congelar(110)
		j.temblar(1.0)
		Estado.son3d("clava", quien.global_position, 6.0, 0.7)
		quien.clavarse(FRENAZO * (0.7 if quien.jefe else 1.0) * (1.4 if Estado.tiene("filo") else 1.0), 1.4 if quien.jefe else 2.6)
		juego.hud.aviso_corto("Se clavó en la lanza. ¡Ahora!")
		return 0.0
	j.energia = maxf(j.energia - 10.0, 0.0)
	quien.recibir(12.0, j.global_position)
	return cuanto * 0.35

# ---------- cómo se ve ----------
static func malla() -> ArrayMesh:
	# el origen es el puño y la punta mira a +Z
	var m := ArrayMesh.new()
	var atras := -PUNO
	var punta := LARGO - PUNO
	# asta: apenas chueca y con nudos, no un tubo perfecto
	var asta := []
	for i in 11:
		var f := i / 10.0
		var r := lerpf(0.0165, 0.0125, f) * (1.12 if i in [3, 7] else 1.0) * (0.75 if i == 0 else 1.0)
		asta.append([lerpf(atras, punta - 0.17, f), r, Vector2(sin(f * 7.0), cos(f * 5.0)) * 0.0035 * sin(f * PI)])
	_vueltas(m, asta, 8, Color(0.30, 0.185, 0.10), 0.85, 45.0)
	# amarres: donde entra la piedra, y dos para las manos
	var tiras := []
	for q in [[punta - 0.28, punta - 0.15, 0.0185], [-0.06, 0.07, 0.0195], [0.44, 0.56, 0.0185]]:
		var t := []
		var n := 7
		for i in n + 1:
			t.append([lerpf(q[0], q[1], i / float(n)), q[2] * (1.0 if i % 2 else 0.88) if i > 0 and i < n else 0.012, Vector2.ZERO])
		tiras.append(t)
	_vueltas(m, tiras[0], 8, Color(0.52, 0.41, 0.25), 0.95, 90.0, tiras.slice(1))
	_piedra(m, punta - 0.23, punta)
	return m

static func _poner(st: SurfaceTool, p: Vector3) -> void:
	# el material de la ropa del cazador lee la posición en reposo de las UV
	st.set_uv(Vector2(p.x, p.y))
	st.set_uv2(Vector2(p.z, 0))
	st.add_vertex(p)

static func _vueltas(m: ArrayMesh, l: Array, lados: int, c: Color, asp: float, grano: float, mas := []) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for t in [l] + mas:
		for i in t.size() - 1:
			for k in lados:
				var e := []
				for q in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					var a: float = TAU * (q[1] % lados) / lados
					e.append(Vector3(t[q[0]][2].x + cos(a) * t[q[0]][1], t[q[0]][2].y + sin(a) * t[q[0]][1], t[q[0]][0]))
				for q in [0, 1, 2, 0, 2, 3]:
					_poner(st, e[q])
	_cerrar(st, m, c, asp, grano)

static func _piedra(m: ArrayMesh, z0: float, z1: float) -> void:
	# hoja de piedra tallada: filo a los lados, lomo al centro y mordidas en la orilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var an := [0.013, 0.030, 0.041, 0.038, 0.040, 0.031, 0.026, 0.014, 0.0]
	var lomo := [0.010, 0.013, 0.0145, 0.0125, 0.0135, 0.011, 0.0095, 0.006, 0.0]
	var n := an.size() - 1
	for i in n:
		for lado in [-1.0, 1.0]:
			for cara in [-1.0, 1.0]:
				var e := []
				for k in [i, i + 1]:
					var z := lerpf(z0, z1, k / float(n))
					var mordida: float = 0.004 * sin(k * 4.7 + lado) if k < n else 0.0
					e.append(Vector3(lado * (an[k] + mordida), 0, z))
					e.append(Vector3(0.004 * sin(k * 3.1) if k < n else 0.0, cara * lomo[k], z))
				var o := [0, 1, 3, 0, 3, 2]
				if lado * cara < 0:
					o = [0, 3, 1, 0, 2, 3]
				for q in o:
					_poner(st, e[q])
	_cerrar(st, m, Color(0.33, 0.34, 0.33), 0.5, 26.0)

static func _cerrar(st: SurfaceTool, m: ArrayMesh, c: Color, asp: float, grano: float) -> void:
	st.generate_normals()
	st.index()
	st.commit(m)
	m.surface_set_material(m.get_surface_count() - 1, Modelo._superficie({"color": c, "aspereza": asp, "grano": grano, "relieve": 0.5}))

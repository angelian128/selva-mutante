extends Node
# Todo lo que se oye y no depende de un botón: el ambiente según la hora y el lugar, los pasos según el suelo,
# las voces de los animales y la música que cambia entre explorar, peligro y pelea.

# de qué garganta sale cada voz: [en calma, al notarte, al atacar, al lanzarse, tono]
const VOCES := {
	"venado": ["", "venado", "", "", 1.0], "cierva": ["", "venado", "", "", 1.12], "corona": ["", "venado", "", "", 0.85],
	"cria": ["", "", "", "", 1.0], "cria_carpincho": ["", "carpincho", "", "", 1.5],
	"carpincho": ["carpincho", "carpincho", "", "", 1.0], "pecari": ["pecari", "pecari", "", "", 1.0], "tapir": ["tapir", "tapir", "", "", 1.0],
	"jaguar": ["jaguar", "ronca", "felino", "jaguar", 1.0], "pantera": ["jaguar", "ronca", "felino", "jaguar", 0.92],
	"ocelote": ["", "felino", "felino", "felino", 1.4], "sombra": ["jaguar", "ronca", "felino", "jaguar", 0.8],
	"caiman": ["", "caiman", "caiman", "caiman", 1.0], "abuelo": ["", "caiman", "caiman", "caiman", 0.72],
	"jaguar_mutante": ["ronca", "ronca", "mutante", "mutante_ruge", 1.0], "caiman_mutante": ["", "caiman", "mutante", "mutante_ruge", 0.78],
	"ciervo_mutante": ["ciervo_mutante", "ciervo_mutante", "mutante", "ciervo_mutante", 1.1], "tapir_mutante": ["", "ronca", "mutante", "mutante_ruge", 0.66],
	"ciego": ["ronca", "ronca", "felino", "jaguar", 0.72], "hondo": ["", "caiman", "mutante", "mutante_ruge", 0.62],
	"alfa": ["", "ronca", "mutante_ruge", "rugido", 0.8],
}
# lo que se oye a lo lejos: [sonido, de día, de noche, altura sobre el suelo, volumen]
const LEJOS := [
	["tucan", 3.0, 0.0, 14.0, 0.0], ["tucan_lejos", 3.0, 0.0, 16.0, 2.0], ["loro", 2.5, 0.0, 15.0, 0.0], ["guacamaya", 1.5, 0.0, 18.0, 0.0],
	["oropendola", 2.5, 0.0, 14.0, 2.0], ["tinamu", 1.5, 1.0, 1.0, 4.0], ["mono", 1.0, 0.25, 16.0, 6.0],
	["rana", 0.6, 4.0, 0.3, 0.0], ["sapo", 0.0, 3.0, 0.3, 0.0], ["nictibio", 0.0, 1.5, 10.0, 3.0], ["jaguar", 0.0, 0.4, 1.0, 6.0],
]
const LARGO_MUSICA := 80.0   # segundos que suena la música de explorar antes de dejar sola a la selva

const GRAVE := 0.88   # las líneas del cazador se guardan una sola vez; más lentas suenan más graves

var juego
var _t := 0.0
var _vol := {}
var _t_lejos := 5.0
var _t_trueno := 12.0
var _t_calma := 9.0
var _t_corazon := 0.0
var _t_lugar := 2.0
var _t_nota := 6.0
var _k_nota := 0
var calla := 1.0          # lo baja la historia cuando la selva se queda en silencio
var _lugar := ""         # cueva, estacion, ruinas, pantano o nada
var _estados := {}
var _trote := {}
var _estaba_en_aire := false
var _caida := 0.0
var _peligro := 0.0
var _t_musica := 0.0
var _descanso := 6.0
var _explora := ""
var _hubo_jefe := false
var _jefe_listo := false
var _fuego: AudioStreamPlayer3D
var _voz: AudioStreamPlayer
var _dicho := AudioStreamOggVorbis.new()
var _baja := 0.0         # 1 mientras alguien habla: música y selva le dejan lugar

func _ready() -> void:
	_voz = AudioStreamPlayer.new()
	_voz.bus = "Voces"
	add_child(_voz)
	_fuego = AudioStreamPlayer3D.new()
	_fuego.stream = Estado.en_bucle("fuego")
	_fuego.bus = "Efectos"
	_fuego.unit_size = 3.0
	_fuego.max_distance = 28.0
	add_child(_fuego)

func _process(d: float) -> void:
	if juego == null or not juego.listo:
		return
	_t -= d
	if _t < 0.0:
		_t = 0.2
		_medir()
		_animales()
		_hoguera()
	for n in _vol:
		_vol[n][0] = move_toward(_vol[n][0], _vol[n][1], d * 0.35)
	var v := {}
	_dejar_oir(d)
	for n in _vol:
		v[n] = _vol[n][0] * calla * (1.0 - 0.4 * _baja)
	Estado.ambiente(v)
	_sueltos(d)
	_cuerpo(d)

# ---------- ambiente ----------
func _medir() -> void:
	var j: Vector3 = juego.jugador.global_position
	var alt := sin((juego.hora - 0.25) * TAU)
	var dia := smoothstep(-0.06, 0.28, alt)
	var seco: float = 1.0 - juego.lluvia
	var mala: bool = juego.mundo.contaminado(j)
	var vida := 0.35 if mala else 1.0  # en lo contaminado casi no canta nada
	_lugar = lugar(j)
	var techo: float = {"cueva": 0.3, "estacion": 0.55}.get(_lugar, 1.0)  # bajo techo la selva se oye lejos
	vida *= techo
	_mete("selva_dia", 0.24 * dia * (0.3 + 0.7 * seco) * vida)
	_mete("selva_noche", 0.26 * (1.0 - dia) * (0.45 + 0.55 * seco) * vida)
	_mete("cigarras", 0.13 * smoothstep(0.55, 0.95, alt) * seco * vida)
	_mete("lluvia", 0.4 * juego.lluvia * maxf(techo, 0.5))
	_mete("viento", maxf(0.3 * smoothstep(18.0, 45.0, j.y), 0.16 if _lugar == "estacion" else 0.0))
	_mete("viento_piedra", 0.3 * smoothstep(30.0, 9.0, j.distance_to(juego.historia._ruinas.global_position)))
	_mete("contaminado", 0.4 if mala else 0.0)
	_mete("agua", 0.3 * _cerca_del_agua(j) * techo)

func _mete(n: String, v: float) -> void:
	if _vol.has(n):
		_vol[n][1] = v
	else:
		_vol[n] = [v, v]

func _cerca_del_agua(p: Vector3) -> float:
	# el río corre y se oye más; el lago apenas chapotea en la orilla
	var r := smoothstep(48.0, 9.0, juego.mundo.distancia_rio(p.x, p.z))
	for l in juego.mundo.lagos:
		r = maxf(r, 0.4 * smoothstep(l.z * 1.3 + 22.0, l.z * 0.95, Vector2(p.x - l.x, p.z - l.y).length()))
	return r * smoothstep(26.0, 6.0, p.y)

func _hoguera() -> void:
	var j: Vector3 = juego.jugador.global_position
	var mejor = null
	for f in juego._fuegos:
		if is_instance_valid(f) and (mejor == null or f.global_position.distance_to(j) < mejor.global_position.distance_to(j)):
			mejor = f
	if mejor != null and mejor.global_position.distance_to(j) < 26.0:
		_fuego.global_position = mejor.global_position
		if not _fuego.playing:
			_fuego.play()
	elif _fuego.playing:
		_fuego.stop()

func _sueltos(d: float) -> void:
	_t_lejos -= d
	if _t_lejos < 0.0:
		_t_lejos = randf_range(4.0, 13.0) * (2.5 if juego.lluvia > 0.4 else 1.0)
		if _lugar != "cueva" and not juego.mundo.contaminado(juego.jugador.global_position):
			_llamado()
	_t_trueno -= d
	if _t_trueno < 0.0:
		_t_trueno = randf_range(14.0, 38.0)
		if juego.lluvia > 0.6:
			Estado.son("trueno", randf_range(-14.0, -4.0), randf_range(0.72, 1.05))
	_del_lugar(d)

func lugar(p: Vector3) -> String:
	# los rincones que suenan distinto; las medidas son las de cada construcción
	var h = juego.historia
	var q: Vector3 = p - juego.mundo.sitios.estacion
	if absf(q.x) < 6.7 and absf(q.z) < 4.2 and absf(q.y) < 3.5:
		return "estacion"
	q = h._cueva.to_local(p)
	if Vector2(q.x / 5.7, q.z / 6.1).length() < 1.0 and absf(q.y) < 5.0:
		return "cueva"
	q = h._ruinas.to_local(p)
	if absf(q.x) < 6.0 and absf(q.z) < 5.5:
		return "ruinas"
	q = h._pantano.to_local(p)
	if absf(q.z) < 3.2 and absf(q.x) < 3.2 or absf(q.z) < 1.0 and q.x > 0.0 and q.x < 19.0:
		return "pantano"
	return ""

func _del_lugar(d: float) -> void:
	# lo que suena suelto en cada rincón: gotas, madera que cruje, burbujas
	if _lugar == "":
		return
	var j: Vector3 = juego.jugador.global_position
	_t_lugar -= d
	if _t_lugar < 0.0:
		var a := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		match _lugar:
			"cueva":
				_t_lugar = randf_range(0.8, 3.2)
				Estado.son3d("gota", juego.historia._cueva.global_position + a * randf_range(1.0, 4.5), randf_range(-6.0, 1.0))
			"estacion":
				_t_lugar = randf_range(5.0, 14.0)
				Estado.son3d("cruje", juego.mundo.sitios.estacion + a * 4.0 + Vector3(0, 2.5, 0), randf_range(-12.0, -5.0), randf_range(0.8, 1.1))
			"pantano":
				_t_lugar = randf_range(1.2, 4.5)
				Estado.son3d("burbuja", Vector3(j.x, 0, j.z) + a * randf_range(4.0, 9.0), randf_range(-10.0, -3.0), randf_range(0.7, 1.15))
			_:
				_t_lugar = 2.0
	# resuelto el reto, el pantano se queda tarareando la canción, nota por nota
	var pan = juego.historia._pantano
	if _lugar == "pantano" and pan.hecho and not pan.sonando:
		_t_nota -= d
		if _t_nota < 0.0:
			_t_nota = 1.3 if _k_nota % 7 != 6 else 14.0
			pan._nota(pan.CANTO[_k_nota % 7], -15.0)
			_k_nota += 1

func _llamado() -> void:
	var col := 2 if juego.noche() else 1
	var total := 0.0
	for e in LEJOS:
		total += e[col]
	var x := randf() * total
	for e in LEJOS:
		x -= e[col]
		if x <= 0.0 and e[col] > 0.0:
			var j: Vector3 = juego.jugador.global_position
			var p := j + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(26.0, 60.0)
			p.y = maxf(juego.mundo.altura(p.x, p.z), 0.0) + e[3]
			Estado.son3d(e[0], p, e[4])
			return

# ---------- pasos ----------
func suelo(p: Vector3) -> String:
	# los mismos límites con que mundo.gd pinta la arena, el barro y la roca
	var m = juego.mundo
	if p.y < 0.05:
		return "agua"
	if m.pendiente(p.x, p.z) > 0.25 or p.y > 73.0:
		return "roca"
	if p.y < 1.0:
		return "arena"
	if smoothstep(0.12, 0.42, m._n.get_noise_2d(p.x * 4 + 300, p.z * 4)) > 0.5:
		return "lodo"
	return "hojas"

func pisada(p: Vector3) -> String:
	match lugar(p):
		"cueva": return "roca"
		"estacion", "pantano": return "madera"
		"ruinas":
			var r = juego.historia._ruinas
			var q: Vector3 = r.to_local(p)
			return "agua" if not r.abierto and absf(q.x) < r.POZO.x and absf(q.z) < r.POZO.y and q.y < r.ALTO - 0.13 else "roca"
	return suelo(p)

func paso(rapidez: float, agachado: bool) -> void:
	var p: Vector3 = juego.jugador.global_position
	var v := -17.0 if agachado else -10.0 + minf(rapidez, 6.0) * 0.9
	Estado.son("paso_" + pisada(p), v, 0.94 if rapidez > 3.5 else 1.0)
	if rapidez > 3.5 and randf() < 0.16:
		Estado.son("roce", v - 4.0)

func _cuerpo(d: float) -> void:
	var j = juego.jugador
	if j.muerto:
		corta_voz()
		return
	var aire: bool = not j.is_on_floor() and not j.nadando
	if aire:
		_caida = minf(_caida, j.velocity.y)
	elif _estaba_en_aire:
		if _caida < -4.0:
			var agua: bool = j.global_position.y < 0.05
			Estado.son("paso_agua" if agua else "caida", clampf(-14.0 - _caida * 0.7, -12.0, -1.0))
		_caida = 0.0
	_estaba_en_aire = aire
	# con poca vida se oye el corazón
	var parte: float = j.vida / Estado.vida_max()
	_t_corazon -= d
	if parte < 0.3 and _t_corazon < 0.0:
		_t_corazon = lerpf(0.65, 1.1, parte / 0.3)
		Estado.son("corazon", -5.0)

# ---------- voces ----------
func archivo_voz(t: String) -> String:
	return "res://voces/" + t.md5_text().left(10) + ".ogg"

func habla(t: String, ines := false) -> float:
	# dice la línea si está grabada y devuelve cuánto dura; 0 si solo queda el texto
	corta_voz()
	if Estado.config.voces <= 0 or not ResourceLoader.exists(archivo_voz(t)):
		return 0.0
	# siempre se reusa la misma pista: en el navegador la línea nueva ocupa el lugar de la anterior y no se juntan en memoria
	_dicho.packet_sequence = load(archivo_voz(t)).packet_sequence
	if OS.has_feature("web"):
		AudioServer.register_stream_as_sample(_dicho)
	_voz.stream = _dicho
	_voz.pitch_scale = GRAVE if not ines and int(Estado.config.cazador) == 0 else 1.0
	_voz.play()
	return _dicho.get_length() / _voz.pitch_scale

func corta_voz() -> void:
	if _voz.playing:
		_voz.stop()

func _dejar_oir(d: float) -> void:
	var antes := _baja
	_baja = move_toward(_baja, 1.0 if _voz.playing else 0.0, d * 2.5)
	if _baja != antes:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), linear_to_db(maxf(Estado.config.musica / 100.0, 0.0001)) - 4.0 - 6.0 * _baja)

# ---------- animales ----------
func voz(a, cual: String) -> void:
	var v: Array = VOCES.get(a.tipo, ["", "", "", "", 1.0])
	var n: String = v[["calma", "nota", "ataca", "ruge"].find(cual)]
	if n != "":
		Estado.son3d(n, a.global_position, {"calma": -4.0, "nota": -1.0, "ataca": -3.0, "ruge": 0.0}[cual] + (4.0 if a.jefe else 0.0), v[4])

func _animales() -> void:
	var j: Vector3 = juego.jugador.global_position
	var vistos := {}
	var calmados := []
	var miedo := false
	for a in juego.animales:
		var id: int = a.get_instance_id()
		var antes: String = _estados.get(id, a.estado)
		vistos[id] = a.estado
		if a.t.get("leyenda", false) and a.estado == "muerto" and antes != "muerto":
			Estado.son("f_victoria", -4)
		if not a.vivo():
			continue
		var x: float = a.global_position.distance_to(j)
		if a.estado != antes and x < 55.0 and not a.fijo:
			# las presas avisan cuando te notan o huyen; las fieras, cuando te descubren
			if (a.estado == "alerta" and a.t.has("dano")) or (a.estado == "huye" and not a.t.has("dano")):
				voz(a, "nota")
		if a.t.has("dano") and x < 48.0 and (a.estado == "alerta" or (a.t.get("mutante", false) and x < 30.0)):
			miedo = true
		if a.estado == "calma" and x > 8.0 and x < 60.0:
			calmados.append(a)
		_galope(a, x, id)
	_estados = vistos
	for id in _trote.keys():
		if not vistos.has(id):
			_trote.erase(id)
	if miedo or juego.mundo.contaminado(j):
		_peligro = 7.0
	_t_calma -= 0.2
	if _t_calma < 0.0:
		_t_calma = randf_range(12.0, 30.0)
		if not calmados.is_empty():
			voz(calmados.pick_random(), "calma")

func _galope(a, x: float, id: int) -> void:
	# las pisadas de lo que corre cerca: sirven para saber por dónde viene
	if x > 24.0 or a._vel < 3.0:
		return
	_trote[id] = _trote.get(id, 0.0) + a._vel * 0.2
	if _trote[id] > 2.0:
		_trote[id] = 0.0
		var peso: float = clampf(a.t.alto, 0.3, 1.4)
		Estado.son3d("caida" if peso > 0.9 else "paso_" + suelo(a.global_position), a.global_position, -9.0 + peso * 7.0, 1.25 - peso * 0.35)

# ---------- música ----------
func musica(d: float, peleando: bool) -> void:
	_peligro -= d
	if Estado.partida.paso >= 12 and not _jefe_listo:
		# en el navegador se descomprime antes de llegar al claro, no a media pelea
		_jefe_listo = true
		if OS.has_feature("web"):
			Estado.preparar_sonido("musica_jefe.ogg")
	if juego.jefe:
		if not _hubo_jefe:
			Estado.son("f_jefe", -4)
		Estado.musica("jefe", 0.6, 1.0)
	elif peleando:
		Estado.musica("pelea", 0.5, 1.2)
	elif _peligro > 0.0:
		Estado.musica("peligro", 3.0, 3.0)
	else:
		_explorar(d)
		_hubo_jefe = false
		return
	_hubo_jefe = juego.jefe != null
	# después del susto, silencio: la selva sola
	_explora = ""
	_descanso = 14.0

func _explorar(d: float) -> void:
	var cual := "noche" if juego.noche() else "dia"
	if _explora != "" and (_explora != cual or _t_musica < 0.0):
		_explora = ""
		_descanso = randf_range(45.0, 95.0) if _t_musica < 0.0 else 8.0
	if _explora == "":
		Estado.musica("", 1.0, 6.0)
		_descanso -= d
		if _descanso < 0.0:
			_explora = cual
			_t_musica = LARGO_MUSICA
	else:
		_t_musica -= d
		Estado.musica(cual, 4.0, 4.0)

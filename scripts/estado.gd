extends Node
# Lo que se guarda entre sesiones, las habilidades, la configuración y el sonido.

signal cambio

const HABILIDADES := {
	# id: [camino, posición en la rama 1..6, costo, icono, nombre, descripción]
	"ojo": ["rastreador", 1, 1, "footprint", "Ojo de cazador", "Tu instinto dura el doble."],
	"silencio": ["rastreador", 2, 1, "hidden", "Paso silencioso", "Los animales tardan más en notarte."],
	"vista": ["rastreador", 3, 1, "semi-closed-eye", "Vista aguda", "El instinto marca presas mucho más lejos."],
	"corredor": ["rastreador", 4, 2, "sprint", "Corredor", "Correr cansa un 40% menos."],
	"manos": ["rastreador", 5, 2, "high-grass", "Manos rápidas", "Recoges el doble de recursos."],
	"presa": ["rastreador", 6, 3, "spyglass", "Presa marcada", "Lo que marcas con el instinto recibe 35% más daño."],
	"pulso": ["arquero", 1, 1, "bow-arrow", "Pulso firme", "Tus flechas hacen 20% más daño."],
	"recupera": ["arquero", 2, 1, "arrow-cluster", "Recuperar flechas", "Al despojar un animal recuperas todas tus flechas, no solo la mitad."],
	"doble": ["arquero", 3, 2, "high-shot", "Doble flecha", "Disparas dos flechas al mismo tiempo. La segunda hace la mitad del daño."],
	"fuego": ["arquero", 4, 2, "flaming-arrow", "Flecha de fuego", "Tus flechas queman durante cuatro segundos."],
	"tensado": ["arquero", 5, 2, "target-arrows", "Tensado rápido", "Disparas un 40% más rápido."],
	"tiempo": ["arquero", 6, 3, "hourglass", "Concentración", "Al apuntar, el mundo va más lento mientras tengas energía."],
	"vida": ["superviviente", 1, 1, "health-normal", "Resistencia", "Tienes 30 puntos más de vida."],
	"filo": ["superviviente", 2, 1, "stone-spear", "Filo pesado", "El machete hace 40% más daño."],
	"trampero": ["superviviente", 3, 1, "wolf-trap", "Trampero", "Tus trampas hacen el doble de daño y atrapan más tiempo."],
	"cocinero": ["superviviente", 4, 2, "campfire", "Cocinero", "La carne cura el doble."],
	"vendaje": ["superviviente", 5, 2, "bandage-roll", "Vendaje experto", "Las vendas curan toda la vida."],
	"oso": ["superviviente", 6, 3, "bear-face", "Segunda oportunidad", "Una vez por descanso, sobrevives a un golpe mortal."],
	"sangre": ["mutacion", 1, 2, "drop", "Sangre verde", "Te curas solo muy rápido, pero tienes 20 puntos menos de vida."],
	"rugido": ["mutacion", 2, 3, "sensuousness", "Rugido", "Aturdes a todos los animales cercanos."],
}
const REQUIERE := {1: [], 2: [1], 3: [1], 4: [2], 5: [2, 3], 6: [4, 5]}
const RECETAS := [
	["flechas", 8, "Flechas", "arrow-cluster", {"madera": 2, "piedra": 1}, "Para el arco."],
	["vendas", 1, "Venda", "bandage-roll", {"fibra": 3}, "Cura 45 de vida."],
	["trampas", 1, "Trampa", "wolf-trap", {"madera": 3, "piedra": 3, "fibra": 1}, "Atrapa al primero que la pise."],
	["antidoto", 1, "Antídoto", "test-tubes", {"muestra": 3, "hierba": 4}, "Alcanza para una persona."],
	# cantidad 0 = equipo que se hace una sola vez y se lleva siempre
	["arco", 0, "Arco reforzado", "bow-arrow", {"madera": 8, "cuero": 3}, "Tus flechas hacen 20% más daño."],
	["peto", 0, "Peto de cuero", "animal-hide", {"cuero": 6, "fibra": 5}, "Recibes 20% menos daño."],
	["botas", 0, "Botas suaves", "sprint", {"cuero": 3, "fibra": 4}, "Haces 20% menos ruido."],
	["filo", 0, "Filo de cristal", "machete", {"muestra": 3, "piedra": 6}, "El machete hace 30% más daño."],
]
const REGALOS := {"arco_guia": ["Arco de Tomás", "high-shot", "25% más daño con el arco."], "manto": ["Manto de leyenda", "tiger-head", "12% menos daño."], "raiz": ["Raíz del valle", "health-normal", "25 puntos más de vida."], "mano": ["Mano pintada", "grab", "Tu instinto dura más y llega más lejos."], "concha": ["Concha del lago", "drop", "Nadas más rápido."], "claro": ["Cristal claro", "crystal-growth", "El agua morada ya no te quema."]}
const RECURSOS := {
	"madera": ["Madera", "wood-pile"], "piedra": ["Piedra", "stone-pile"], "fibra": ["Fibra", "high-grass"], "hierba": ["Hierba curativa", "herbs-bundle"],
	"carne": ["Carne", "meat"], "cuero": ["Cuero", "animal-hide"], "muestra": ["Muestra mutante", "test-tubes"],
	"flechas": ["Flechas", "arrow-cluster"], "vendas": ["Vendas", "bandage-roll"], "trampas": ["Trampas", "wolf-trap"], "antidoto": ["Antídoto", "test-tubes"],
}

var partida := {}
var config := {"calidad": 2, "vegetacion": 2, "sombras": 2, "ssao": true, "niebla": true, "vsync": true, "limite": 0, "tope_visto": false, "escala": 100, "fov": 70, "completa": true,
	"general": 80, "musica": 55, "efectos": 85, "voces": 90, "cazador": 0, "sensibilidad": 50, "invertir": false, "ayuda_punteria": true, "subtitulos": true, "dificultad": 1, "temblor": true, "luz": 1, "acabado": true, "auto": true, "perfil": 0, "contador": false, "brillo": 100, "botones": 100,
	"zurdo": false, "letra": false, "lugares": {}}  # lugares: botón -> cuánto lo movió el jugador, en puntos
# perfil del celular: lo que cambia entre Fluido y Detallado
const PERFIL := [
	{"lineas": 830.0, "pasto": 11.0, "briznas": 40, "ancho": 1.55, "arbol": 26.0, "arbol_medio": 52.0, "bajas": 0.8, "sombra": 15.0, "suelo": 118.0, "animales": 12, "lejos": 85.0, "aves": 0.34, "vida": 38.0},
	{"lineas": 1050.0, "pasto": 14.0, "briznas": 52, "ancho": 1.35, "arbol": 44.0, "arbol_medio": 92.0, "bajas": 1.0, "sombra": 26.0, "suelo": 118.0, "animales": 15, "lejos": 125.0, "aves": 0.5, "vida": 52.0}]
var probando := false
var fuera := 0.0     # días que pasaron desde la última vez que se guardó la partida cargada
# la partida y su respaldo: se escribe en NUEVA, y solo si quedó completa pasa a ser la buena
const PARTIDA := "user://partida.json"
const NUEVA := "user://partida_nueva.json"
const ANTERIOR := "user://partida_anterior.json"
var recuperada := false  # la última carga salió del respaldo
var movil := OS.has_feature("web") or "--movil" in OS.get_cmdline_user_args()  # versión de navegador: todo más ligero
var tactil := "--tactil" in OS.get_cmdline_user_args()

var _musica: AudioStreamPlayer
var _musica_b: AudioStreamPlayer
var _pista := ""
var _ambiente := {}
var _cache := {}
var _guardados := []
var _ultima := {}
var _voces := 0
var _cruce: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		tactil = true
	if movil:
		config.merge({"calidad": 0, "vegetacion": 1, "sombras": 1, "ssao": false, "niebla": false, "escala": 80, "completa": false, "luz": 0, "acabado": false}, true)
		Engine.max_physics_steps_per_frame = 4
	for b in ["Musica", "Efectos", "Voces"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	_musica = _reproductor("Musica")
	_musica_b = _reproductor("Musica")
	var f := FileAccess.open("user://config.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				if config.has(k):
					config[k] = d[k]
	if movil and not config.tope_visto:
		# a 60 cuadros el teléfono trabaja el doble y se calienta: de entrada va a 30. Quien quiera lo cambia en Pantalla y ya no se le toca
		config.limite = 1
		config.tope_visto = true
	nueva()
	aplicar_config()

func _reproductor(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

# ---------- partida ----------
func nueva() -> void:
	fuera = 0.0
	partida = {"nivel": 1, "xp": 0, "puntos": 0, "habilidades": [], "paso": 0, "cuenta": 0, "hora": 0.29, "campamentos": [], "pos": [], "vida": 62.0, "notas": [],
		"bestiario": {}, "nidos": [], "final": "", "mutacion": false, "oso_usado": false,
		"version": 4, "vistos": [], "equipo": [], "encargos": {}, "encargos_hechos": [], "sigue": "", "descubierto": [], "guia": [], "mia": [], "usos": {}, "visto": 0,
		"inv": {"madera": 0, "piedra": 0, "fibra": 0, "hierba": 0, "carne": 0, "cuero": 0, "muestra": 0, "flechas": 12, "vendas": 0, "trampas": 0, "antidoto": 0}}

func hay_partida() -> bool:
	return [PARTIDA, NUEVA, ANTERIOR].any(FileAccess.file_exists)

func _leer(ruta: String) -> Dictionary:
	# vacío si no está o si quedó a medias
	if not FileAccess.file_exists(ruta):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(ruta)) != OK or not j.data is Dictionary or not j.data.has("paso"):
		return {}
	return j.data

func guardar() -> bool:
	partida.visto = int(Time.get_unix_time_from_system())
	if probando:
		return true
	return _escribir(JSON.stringify(partida))

func _escribir(texto: String) -> bool:
	var f := FileAccess.open(NUEVA, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(texto)
	f.close()
	if FileAccess.get_file_as_string(NUEVA) != texto:
		DirAccess.remove_absolute(NUEVA)
		return false
	# una partida dañada nunca reemplaza al respaldo
	if not _leer(PARTIDA).is_empty():
		DirAccess.rename_absolute(PARTIDA, ANTERIOR)
	return DirAccess.rename_absolute(NUEVA, PARTIDA) == OK

func sacar() -> String:
	# lo guardado, tal cual, para llevarlo a otro aparato
	for ruta in [PARTIDA, NUEVA, ANTERIOR]:
		if not _leer(ruta).is_empty():
			return FileAccess.get_file_as_string(ruta)
	return ""

func traer(texto: String) -> bool:
	# el archivo viene de fuera: si algo no tiene la forma de una partida, no se toca la que hay
	var j := JSON.new()
	if j.parse(texto) != OK or not _es_partida(j.data):
		return false
	return _escribir(texto)

func _es_partida(d) -> bool:
	if not d is Dictionary or not d.has("paso"):
		return false
	var antes := partida
	nueva()
	var base := partida
	partida = antes
	var num := func(v): return v is float or v is int
	for k in base:
		if d.has(k) and not (num.call(d[k]) if num.call(base[k]) else typeof(d[k]) == typeof(base[k])):
			return false
	return d.get("inv", {}).values().all(num) and d.get("pos", []).size() in [0, 3] and d.get("pos", []).all(num)

func cargar() -> bool:
	var d := {}
	recuperada = false
	for ruta in [PARTIDA, NUEVA, ANTERIOR]:
		d = _leer(ruta)
		if not d.is_empty():
			recuperada = ruta == ANTERIOR
			break
	if d.is_empty():
		return false
	nueva()
	if not d.has("version"):
		# partidas de la versión 0.3: la historia tiene dos pasos más
		d.paso = [0, 1, 2, 4, 5, 6, 7, 8, 10, 11, 12, 12, 12, 15][clampi(int(d.get("paso", 0)), 0, 13)]
	for k in d:
		if k == "inv":
			for r in d.inv:
				partida.inv[r] = int(d.inv[r])
		else:
			partida[k] = d[k]
	if not d.has("guia") and int(partida.paso) > 1:
		# partidas de antes de la guía: lo básico ya se sabe
		partida.guia = ["caminar", "mirar", "leer", "rombo", "correr", "juntar"]
	for k in ["nivel", "xp", "puntos", "paso", "cuenta"]:
		partida[k] = int(partida[k])
	if partida.visto > 0:
		fuera = (Time.get_unix_time_from_system() - partida.visto) / 86400.0
	return true

func tiene(id: String) -> bool:
	return id in partida.habilidades

func lleva(id: String) -> bool:
	return id in partida.equipo

func vida_max() -> float:
	return 100.0 + (25.0 if lleva("raiz") else 0.0) + (partida.nivel - 1) * 4.0 + (30.0 if tiene("vida") else 0.0) - (20.0 if tiene("sangre") else 0.0)

func id_de(camino: String, pos: int) -> String:
	for id in HABILIDADES:
		if HABILIDADES[id][0] == camino and HABILIDADES[id][1] == pos:
			return id
	return ""

func puede_aprender(id: String) -> bool:
	var h: Array = HABILIDADES[id]
	if tiene(id) or partida.puntos < h[2]:
		return false
	return desbloqueada(id)

func desbloqueada(id: String) -> bool:
	var h: Array = HABILIDADES[id]
	if h[0] == "mutacion":
		return partida.mutacion and (h[1] == 1 or tiene("sangre"))
	var req: Array = REQUIERE[h[1]]
	if req.is_empty():
		return true
	for p in req:
		if tiene(id_de(h[0], p)):
			return true
	return false

func aprender(id: String) -> bool:
	if not puede_aprender(id):
		son("no")
		return false
	partida.puntos -= HABILIDADES[id][2]
	partida.habilidades.append(id)
	son("f_habil", -4)
	cambio.emit()
	return true

func reasignar() -> void:
	for id in partida.habilidades:
		partida.puntos += HABILIDADES[id][2]
	partida.habilidades = []
	son("equipa")
	cambio.emit()

func xp_para(nivel: int) -> int:
	return 60 + nivel * 45

func ganar_xp(n: int) -> bool:
	partida.xp += n
	var subio := false
	while partida.xp >= xp_para(partida.nivel):
		partida.xp -= xp_para(partida.nivel)
		partida.nivel += 1
		partida.puntos += 1
		subio = true
	if subio:
		son("f_nivel", -4)
	cambio.emit()
	return subio

func dar(que: String, n: int) -> void:
	partida.inv[que] = maxi(0, partida.inv.get(que, 0) + n)
	cambio.emit()

func puede_fabricar(r: Array) -> bool:
	if r[1] == 0 and lleva(r[0]):
		return false
	for k in r[4]:
		if partida.inv.get(k, 0) < r[4][k]:
			return false
	return true

func fabricar(r: Array) -> bool:
	if not puede_fabricar(r):
		son("no")
		return false
	for k in r[4]:
		partida.inv[k] -= r[4][k]
	if r[1] == 0:
		partida.equipo.append(r[0])
	else:
		partida.inv[r[0]] += r[1]
	son("fabrica")
	cambio.emit()
	return true

# ---------- configuración ----------
func perfil(que: String) -> Variant:
	return PERFIL[clampi(int(config.perfil), 0, 1)][que]

func guardar_config() -> void:
	if not probando:
		var f := FileAccess.open("user://config.json", FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(config))
	aplicar_config()

func escala_3d() -> float:
	var e: float = config.escala / 100.0
	if movil:
		# los celulares tienen pantallas de muchísimos puntos: con unas líneas menos ya se ve nítido
		var alto := float(DisplayServer.window_get_size().y)
		e *= minf(1.0, perfil("lineas") / maxf(alto, 1.0))
	return e

func poner_tope(libre := false) -> void:
	# libre: mientras carga la selva va sin tope, para no tardar más
	var tope: int = 0 if libre else [60 if movil else 0, 30, 60, 120, 144][int(config.limite)]
	if OS.has_feature("web"):
		# el navegador marca el paso: saltar cuadros enteros allá sale parejo, y con max_fps a veces se juntan
		JavaScriptBridge.eval("window.tope=%d" % tope)
	else:
		Engine.max_fps = tope

func aplicar_config() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(config.general / 100.0, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), linear_to_db(maxf(config.musica / 100.0, 0.0001)) - 4.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efectos"), linear_to_db(maxf(config.efectos / 100.0, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voces"), linear_to_db(maxf(config.voces / 100.0, 0.0001)))
	if not probando and not movil and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if config.vsync else DisplayServer.VSYNC_DISABLED)
		var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if config.completa else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo:
			DisplayServer.window_set_mode(modo)
	poner_tope()
	var v := get_viewport()
	if v:
		var temporal: bool = int(config.calidad) == 1 and not movil
		v.scaling_3d_scale = escala_3d()
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if movil else (Viewport.SCALING_3D_MODE_FSR2 if temporal else Viewport.SCALING_3D_MODE_FSR)
		v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][int(config.calidad)]
	cambio.emit()

# ---------- sonido ----------
# Cada sonido puede tener variantes: nombre, nombre1, nombre2... El .ogg se repite sin corte; el .mp3 es de los primeros
const SE_REPITEN := ["selva_dia", "selva_noche", "cigarras", "agua", "lluvia", "viento", "contaminado", "fuego", "cascada", "viento_piedra"]
const MAX_VOCES := 18        # efectos sueltos a la vez: más que esto solo cansa al teléfono

func _archivo(n: String) -> String:
	for ext in [".ogg", ".mp3"]:
		if ResourceLoader.exists("res://sonidos/" + n + ext):
			return "res://sonidos/" + n + ext
	return ""

func _sonido(n: String) -> AudioStream:
	if not _cache.has(n):
		var lista := []
		for s in ["", "1", "2", "3", "4", "5"]:
			var ruta := _archivo(n + s)
			if ruta != "":
				lista.append(load(ruta))
		_cache[n] = lista
	var l: Array = _cache[n]
	if l.is_empty():
		return null
	# nunca la misma variante dos veces seguidas
	var i := randi() % l.size()
	if l.size() > 1 and i == _ultima.get(n, -1):
		i = (i + 1) % l.size()
	_ultima[n] = i
	return l[i]

func sonidos_por_preparar() -> Array:
	# solo el navegador descomprime el sonido entero la primera vez que se oye
	if not OS.has_feature("web"):
		return []
	var l := []
	for f in ResourceLoader.list_directory("res://sonidos"):
		if f.get_extension() in ["ogg", "mp3"] and not f.get_basename() in ["musica_tema", "musica_jefe"]:
			l.append(f)
	return l

func preparar_sonido(f: String) -> void:
	var s: AudioStream = load("res://sonidos/" + f)
	_guardados.append(s)
	if f.begins_with("musica_") or f.get_basename() in SE_REPITEN:
		s.loop = true
	if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(s):
		AudioServer.register_stream_as_sample(s)

func en_bucle(n: String) -> AudioStream:
	var s: AudioStream = load(_archivo(n))
	s.loop = true
	return s

func _suena(p: Node) -> void:
	_voces += 1
	p.tree_exiting.connect(func(): _voces -= 1)
	p.finished.connect(p.queue_free)
	p.play()

func son(n: String, db := 0.0, tono := 1.0) -> void:
	var s := _sonido(n)
	if s == null or _voces >= MAX_VOCES:
		return
	var p := _reproductor("Efectos")
	p.stream = s
	p.volume_db = db
	p.pitch_scale = tono * randf_range(0.95, 1.05)
	_suena(p)

func son3d(n: String, pos: Vector3, db := 0.0, tono := 1.0) -> void:
	var s := _sonido(n)
	var esc := get_tree().current_scene
	if s == null or esc == null or _voces >= MAX_VOCES:
		return
	var p := AudioStreamPlayer3D.new()
	p.bus = "Efectos"
	p.stream = s
	p.volume_db = db + 4.0
	p.unit_size = 9.0
	p.max_db = -3.0  # de cerca no crece sin límite: varias fieras juntas se oirían rotas
	p.max_distance = 130.0
	p.pitch_scale = tono * randf_range(0.93, 1.07)
	esc.add_child(p)
	p.global_position = pos
	_suena(p)

func musica(n: String, entra := 2.0, sale := 2.5) -> void:
	if n == _pista:
		return
	_pista = n
	if _cruce:
		_cruce.kill()
	_cruce = create_tween().set_parallel().set_ignore_time_scale()
	var otra := _musica
	_musica = _musica_b
	_musica_b = otra
	_cruce.tween_property(_musica_b, "volume_linear", 0.0, sale)
	_musica.stop()
	if n != "":
		# todas las piezas llevan el mismo compás: la nueva entra donde va la otra
		var desde := _musica_b.get_playback_position() if _musica_b.playing else 0.0
		var s := en_bucle("musica_" + n)
		_musica.stream = s
		_musica.volume_linear = 0.0
		_musica.play(fmod(desde, s.get_length()))
		_cruce.tween_property(_musica, "volume_linear", 1.0, entra)
	_cruce.chain().tween_callback(func():
		_musica_b.stop()
		_musica_b.stream = null)

func ambiente(volumenes: Dictionary) -> void:
	# lo que no se nombra se calla; lo que no se oye se detiene para no gastar
	for n in volumenes:
		if not _ambiente.has(n):
			var p := _reproductor("Efectos")
			p.stream = en_bucle(n)
			_ambiente[n] = p
	for n in _ambiente:
		var p: AudioStreamPlayer = _ambiente[n]
		var v: float = volumenes.get(n, 0.0)
		if v > 0.004:
			# solo cuando cambia: cada escritura hace que el motor cambie sus datos mientras el hilo de sonido los lee, y a veces se cae
			if absf(p.volume_linear - v) > 0.002:
				p.volume_linear = v
			if not p.playing:
				p.play()
		elif p.playing:
			p.stop()

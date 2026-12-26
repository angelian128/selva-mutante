extends Lienzo
# Enseña cada control la primera vez que hace falta, señalándolo en la pantalla. Una lección a la vez, y se va cuando ya lo hiciste.
# Las lecciones vistas se guardan en Estado.partida.guia.

const ORO := Color(0.95, 0.76, 0.3)
const HUESO := Color(0.96, 0.94, 0.88)
# id: [con el dedo, con teclado, tecla, control que señala, segundos (0 = hasta que lo haga)]. El orden es la prioridad:
# si hace falta una de más arriba, esa toma el lugar de la que está.
const LECCIONES := {
	"esquivar": ["Cuando brille en rojo, toca aquí", "esquiva cuando brille en rojo", "Alt", "esquivar", 0],
	"fogata": ["Toca el letrero para encenderla", "enciéndela", "E", "letrero", 0],
	"venda": ["Abre la mochila y fabrica la venda", "abre el inventario y fabrica la venda", "Tab", "mochila", 0],
	"curar": ["Toca la cruz para curarte", "cúrate", "H", "curar", 0],
	"antidoto": ["Ya tienes todo: fabrica el antídoto", "fabrica el antídoto", "Tab", "mochila", 0],
	"despojar": ["Toca el letrero para aprovecharlo", "aprovéchalo", "E", "letrero", 0],
	"caminar": ["Arrastra para caminar", "camina", "W A S D", "palanca", 0],
	"mirar": ["Arrastra aquí para mirar", "Mueve el ratón para mirar", "", "ver", 0],
	"leer": ["Toca el letrero para leer", "lee", "E", "letrero", 0],
	"rombo": ["Sigue el rombo dorado", "Sigue el rombo dorado", "", "rombo", 8],
	"juntar": ["Toca el letrero para recoger", "recoge", "E", "letrero", 0],
	"correr": ["Empuja hasta el fondo para correr", "corre", "Mayús", "palanca", 12],
	"agacharse": ["Agáchate para que no te oiga", "agáchate para que no te oiga", "C", "agacharse", 14],
	"arco": ["Mantén para tensar, suelta para disparar", "Mantén clic derecho para tensar y dispara con el izquierdo", "", "fuego", 0],
	"instinto": ["Toca el ojo para ver las huellas", "mira las huellas", "V", "instinto", 0],
	"flechas": ["Sin flechas: fabrica más aquí", "fabrica más flechas", "Tab", "mochila", 14],
	"machete": ["De cerca, cambia al machete", "cambia al machete", "Q", "cambiar", 8],
	"trampa": ["Pon la trampa y atrae a un animal", "pon la trampa y atrae a un animal", "T", "trampa", 12],
	"rugir": ["Ruge para aturdir a los que tengas cerca", "ruge para aturdirlos", "R", "rugir", 12],
	"habilidad": ["Tienes un punto: aprende una habilidad", "aprende una habilidad con tu punto", "K", "rama", 14],
	"viajar": ["En el mapa puedes viajar entre fogatas", "viaja entre fogatas desde el mapa", "M", "mapa", 10],
	"encargo": ["El dibujo azul es un encargo opcional", "El dibujo azul es un encargo opcional", "", "azul", 9],
}

var juego
var actual := ""
var _listo := 0.0      # > 0: se cumplió y está mostrando la palomita
var _t := 0.0
var _mira := 0.0
var _giro := 0.0
var _anduvo := 0.0
var _corrio := 0.0
var _flechas := 0
var _pos := Vector3.ZERO
var _pausa := 0.6
var _cuadro := 0.0

func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _enemigo(radio: float) -> bool:
	var j: Vector3 = juego.jugador.global_position
	return juego.animales.any(func(a): return a.vivo() and not a.fijo and a.estado in ["persigue", "ataca"] and a.global_position.distance_to(j) < radio)

func _cosa() -> bool:
	return juego.cerca != null and juego.cerca.has("que")

func _letrero(s: String) -> bool:
	return juego.cerca != null and s in juego.cerca.get("texto", "")

func _presa(radio: float) -> bool:
	var m = juego.historia.marca() if juego.historia.paso() == 4 and not juego.jugador.nadando and not juego.historia._hay_despojo() else null
	return m != null and m.distance_to(juego.jugador.global_position) < radio

func _tranquilo() -> bool:
	# lo que puede esperar no interrumpe una plática, una pelea ni un momento de la historia
	var h = juego.hud
	return h.callado() and h._corto[1] <= 0 and h.mision_nueva <= 0 and juego.jefe == null and not juego.historia.paso() in [5, 9, 12, 13, 14] and not _enemigo(40.0)

func toca(id: String) -> bool:
	# ¿hace falta ahora mismo?
	var inv: Dictionary = Estado.partida.inv
	var p: int = juego.historia.paso()
	match id:
		"esquivar": return _enemigo(16.0)
		"caminar": return true
		"mirar": return _vista("caminar")
		"leer": return _letrero("Leer")
		"rombo": return p in [1, 2] and _rombo_a() > 5.0
		"juntar": return _cosa()
		"correr": return p > 0 and _anduvo > 25.0 and _rombo_a() > 18.0
		"fogata": return p == 2 and _letrero("Encender")
		"venda": return juego.historia.pide() == "vendas"
		"curar": return juego.historia.pide() == "curar"
		"habilidad": return _tranquilo() and p >= 4 and Estado.partida.puntos > 0 and Estado.partida.habilidades.is_empty()
		"agacharse": return _presa(45.0)
		"arco": return _presa(32.0) and juego.jugador.arma == 1 and inv.flechas > 0
		"despojar": return juego.cerca != null and is_instance_valid(juego.cerca.get("animal"))
		"instinto": return p == 5
		"flechas": return inv.flechas == 0 and inv.madera >= 2 and inv.piedra >= 1
		"antidoto": return juego.historia.pide() == "antidoto"
		"machete": return _enemigo(5.0) and juego.jugador.arma == 1
		"trampa": return _tranquilo() and inv.trampas > 0
		"rugir": return Estado.tiene("rugido") and _enemigo(14.0)
		"viajar": return _tranquilo() and Estado.partida.campamentos.size() >= 2
		"encargo": return _tranquilo() and p >= 4 and juego.historia.marca_encargo() != null
	return false

func _hizo(id: String) -> bool:
	var inv: Dictionary = Estado.partida.inv
	match id:
		"esquivar", "agacharse", "trampa", "rugir": return Input.is_action_just_pressed(id)
		"caminar": return _anduvo > 1.5
		"mirar": return _mira > 0.7
		"leer": return not Estado.partida.notas.is_empty()
		"juntar": return inv.madera + inv.fibra + inv.piedra + inv.hierba > 0
		"correr": return _corrio > 1.2
		"fogata": return not Estado.partida.campamentos.is_empty()
		"venda": return inv.vendas > 0
		"curar": return juego.historia.paso() > 3
		"habilidad": return not Estado.partida.habilidades.is_empty()
		"arco": return inv.flechas < _flechas
		"despojar": return inv.carne + inv.cuero > 0
		"instinto": return juego.instinto > 0
		"flechas": return inv.flechas > 0
		"antidoto": return inv.antidoto > 0
		"machete": return juego.jugador.arma != 1
	return false

func _vista(id: String) -> bool:
	return id in Estado.partida.guia

func _rombo_a() -> float:
	var m = juego.historia.marca()
	return m.distance_to(juego.jugador.global_position) if m != null else 0.0

func _estorba() -> bool:
	var h = juego.hud
	return not juego.jugador.libre or juego.jugador.muerto or h.ocupado() or h.cine or h.caido or juego.panel.visible

func _process(d: float) -> void:
	if not juego.listo:
		return
	d /= maxf(Engine.time_scale, 0.05)
	var j = juego.jugador
	if j.libre:
		var v: float = Vector2(j.global_position.x - _pos.x, j.global_position.z - _pos.z).length()
		_anduvo += v if v < 2.0 else 0.0  # un viaje no cuenta como caminar
		_mira += absf(angle_difference(_giro, j.giro))
		if Input.is_action_pressed("correr") and v > 0.0:
			_corrio += d
	_pos = j.global_position
	_giro = j.giro
	reloj += d
	_t += d
	# lo que ya sabe hacer no se le enseña
	for id in LECCIONES:
		if not _vista(id) and (id == actual or id in ["caminar", "mirar", "juntar", "correr", "agacharse", "esquivar", "habilidad", "instinto", "arco"]) and _hizo(id):
			Estado.partida.guia.append(id)
			if id == actual:
				_listo = 0.9
				Estado.son("equipa", -10)
	_flechas = Estado.partida.inv.flechas
	if _listo > 0:
		_listo -= d
		if _listo <= 0:
			_quitar(0.7)
	elif actual != "" and (_estorba() or not toca(actual)):
		_quitar(0.2)
	elif actual != "" and LECCIONES[actual][4] > 0 and _t > LECCIONES[actual][4]:
		Estado.partida.guia.append(actual)
		_quitar(1.5)
	else:
		_pausa -= d
		if _pausa <= 0:
			_pausa = 0.25
			_elegir()
	visible = actual != ""
	_cuadro += d
	if visible and (_cuadro > 0.03 or not Estado.movil):
		_cuadro = 0.0
		queue_redraw()

func _toca_dibujar(_d: float) -> bool:
	return false

func _elegir() -> void:
	if _estorba():
		return
	for id in LECCIONES:
		if id == actual:
			return
		if not _vista(id) and toca(id) and (juego.hud._avisos.is_empty() or id in ["esquivar", "caminar"]):
			if id == "mirar":
				_mira = 0.0
			elif id == "caminar":
				_anduvo = 0.0
			actual = id
			_t = 0.0
			Estado.son("toque", -8)
			return

func _quitar(pausa: float) -> void:
	actual = ""
	_listo = 0.0
	_pausa = pausa

func _draw() -> void:
	if actual == "" or _estorba():
		return
	var l: Array = LECCIONES[actual]
	var a := clampf(_t * 4, 0, 1) * (clampf(_listo * 3, 0, 1) if _listo > 0 else 1.0)
	if Estado.tactil:
		_con_dedo(l, a)
	else:
		_con_teclas(l, a)

func _con_dedo(l: Array, a: float) -> void:
	var u: float = juego.tactil._u
	var q: Array = [juego.hud.rombo_en, 13 * u] if l[3] == "rombo" else ([juego.hud.azul_en, 13 * u] if l[3] == "azul" else juego.tactil.ancla(l[3]))
	if q.is_empty():
		return
	var c: Vector2 = q[0]
	var r: float = q[1]
	var hecho := _listo > 0
	var col := Color(0.55, 0.95, 0.6) if hecho else ORO
	# aro que late, o el dedo mostrando el gesto
	if actual in ["caminar", "correr", "mirar"] and not hecho:
		var k := fmod(reloj, 1.7) / 1.7
		var va := smoothstep(0.1, 0.6, k)
		var al := a * smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.75, 1.0, k))
		var dir := Vector2(0, -1) if actual != "mirar" else Vector2(1, 0)
		var lar: float = {"caminar": 36.0, "correr": 66.0, "mirar": 120.0}[actual] * u
		var o := c - (dir * lar / 2 if actual == "mirar" else Vector2.ZERO)
		if not (actual != "mirar" and juego.tactil._palanca != Vector2.ZERO):
			draw_line(o, o + dir * lar * va, Color(HUESO, 0.5 * al), 5 * u, true)
			load("res://scripts/panel_tactil.gd").dedo(self, o + dir * lar * va, 15 * u, al)
	elif l[3] == "letrero":
		var w: Rect2 = juego.tactil._letrero.grow((5 + 3 * sin(reloj * 6)) * u)
		var e := StyleBoxFlat.new()
		e.bg_color = Color.TRANSPARENT
		e.border_color = Color(col, a)
		e.set_border_width_all(int(3 * u))
		e.set_corner_radius_all(int(w.size.y / 2))
		draw_style_box(e, w)
	else:
		draw_arc(c, r + (9 + 3 * sin(reloj * 6)) * u, 0, TAU, 48, Color(col, a), 3.5 * u, true)
	# letrero, pegado al control y siempre dentro de la pantalla
	var fu := fuente("rajdhani-700")
	var t := int(18 * u)
	var s: String = l[0]
	var an := fu.get_string_size(s, 0, -1, t).x + 32 * u + (24 * u if hecho else 0.0)
	var alto := 38 * u
	var m: Vector4 = juego.tactil._m * u
	var abajo := c.y < size.y * 0.3
	var p := Vector2(clampf(c.x - an / 2, m.x, size.x - m.z - an), c.y + r + 24 * u if abajo else c.y - r - 24 * u - alto)
	if actual == "correr":
		p.y -= 22 * u
	if l[3] in ["rombo", "azul"]:
		p.y += 12 * u
	if l[3] in ["fuego", "esquivar", "agacharse", "instinto", "curar", "cambiar", "trampa", "rugir"]:
		# a la izquierda de los botones, para no taparlos
		var h: Vector2 = juego.tactil.hueco()
		p = Vector2(h.y - 12 * u - an if c.x > size.x / 2 else h.x + 12 * u, clampf(c.y - alto / 2, 0, size.y - m.w - 104 * u))
	var caja := Rect2(p, Vector2(an, alto))
	# nunca encima de la misión ni de lo que alguien está diciendo
	var corrido := false
	for z in ([juego.hud.caja_mision] if abajo else juego.hud.ocupa):
		if z.intersects(caja):
			corrido = true
			p.y = z.end.y + 8 * u if abajo else z.position.y - alto - 6 * u
			caja.position = p
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.07, 0.065, 0.055, 0.93 * a)
	e.border_color = Color(col, a)
	e.set_border_width_all(int(2 * u))
	e.set_corner_radius_all(int(9 * u))
	draw_style_box(e, caja)
	# línea del letrero al control
	var de := Vector2(clampf(c.x, caja.position.x + 12 * u, caja.end.x - 12 * u), caja.position.y if abajo else caja.end.y)
	if l[3] in ["fuego", "esquivar", "agacharse", "instinto", "curar", "cambiar", "trampa", "rugir"]:
		de = Vector2(caja.end.x if c.x > size.x / 2 else caja.position.x, caja.get_center().y)
	var v := c - de
	if v.length() > r + 14 * u and not (corrido and l[3] == "letrero"):
		draw_line(de, c - v.normalized() * (r + 11 * u), Color(col, a), 2.5 * u, true)
	draw_string(fu, p + Vector2(16 * u, alto / 2 + t * 0.33), s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, Color(HUESO, a))
	if hecho:
		_palomita(Vector2(caja.end.x - 22 * u, caja.get_center().y), 8 * u, a)

func _palomita(c: Vector2, r: float, a: float) -> void:
	draw_polyline(PackedVector2Array([c + Vector2(-r, 0), c + Vector2(-r * 0.25, r * 0.75), c + Vector2(r, -r * 0.8)]), Color(0.55, 0.95, 0.6, a), r * 0.42, true)

func _con_teclas(l: Array, a: float) -> void:
	empezar()
	var s: String = l[1]
	var k: String = l[2]
	var wk := maxf(40, 20 + 13 * k.length()) + 18 if k != "" else 0.0
	var w := fuente("rajdhani-700").get_string_size(s, 0, -1, 30).x + wk
	var x := 960 - w / 2
	imagen("fila.png", Rect2(x - 44, 626, w + 88, 64), Color(0, 0, 0, 0.7 * a))
	if k != "":
		tecla(Vector2(x, 639), k, "", a)
	texto(Vector2(x + wk, 668), s, 30, Color(0.55, 0.95, 0.6, a) if _listo > 0 else Color(HUESO, a))
	if _listo > 0:
		_palomita(Vector2(x + w + 26, 658), 11, a)

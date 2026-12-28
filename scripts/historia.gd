extends Node
# La historia, los campamentos, las notas, los nidos y el final

const PASOS := [
	["CAPÍTULO 1 · LA ORILLA", "Revisa lo que quedó del bote", 1],
	["CAPÍTULO 1 · LA ORILLA", "Junta madera y fibra para el refugio", 6],
	["CAPÍTULO 1 · LA ORILLA", "Enciende la fogata del campamento", 1],
	["CAPÍTULO 1 · LA ORILLA", "Fabrica una venda y cúrate las heridas", 1],
	["CAPÍTULO 1 · LA ORILLA", "Caza un venado o un carpincho y despójalo", 1],
	["CAPÍTULO 1 · LA ORILLA", "Usa tu instinto y sigue las huellas", 1],
	["CAPÍTULO 2 · EL AGUA MORADA", "Caza dos mutantes donde el agua cambia de color", 2],
	["CAPÍTULO 2 · EL AGUA MORADA", "Encuentra la estación abandonada", 1],
	["CAPÍTULO 2 · EL AGUA MORADA", "Busca respuestas dentro de la estación", 1],
	["CAPÍTULO 2 · EL AGUA MORADA", "Algo suena en la radio. Contesta", 1],
	["CAPÍTULO 3 · LOS NIDOS", "Destruye los nidos de cristal", 3],
	["CAPÍTULO 3 · LOS NIDOS", "Fabrica el antídoto en el inventario", 1],
	["CAPÍTULO 4 · EL PRIMERO", "Ve al claro del este y espera", 1],
	["CAPÍTULO 4 · EL PRIMERO", "Sobrevive al Primero", 1],
	["CAPÍTULO 4 · EL PRIMERO", "Decide para quién es el antídoto", 1],
	["EL VALLE", "El valle es tuyo. Explora, caza y mejora", 1],
]
const ENTRE_LLAMADAS := 100.0
# lo que Inés dice por la radio de mano, cada cosa una sola vez. Primero lo que toca al lugar o al momento; al final, plática
const LLAMADAS := {
	"cueva": [["Inés", "Tu voz hace eco. ¿Es la cueva de la cascada? Mi mamá dibujó esas pinturas en la pared de mi cuarto."]],
	"ruinas": [["Inés", "¿Estás junto a las tres cabezas? Mi mamá decía que cada una cuida algo distinto."]],
	"pantano": [["Inés", "Se oye raro de tu lado, como copas de vidrio. ¿Dónde te metiste?"]],
	"mirador": [["Inés", "Mi mamá me escribió de ese cerro. Decía que desde ahí el valle parece dormido."]],
	"herida": [["Inés", "Respiras raro. Siéntate un momento y véndate. Te espero."]],
	"lluvia": [["Inés", "¿Eso es lluvia? Hace once años que no oigo llover en el valle."]],
	"noche": [["Inés", "Ya es de noche por allá. Deja la radio prendida, si quieres. No tienes que hablar."]],
	"perdido": [["Inés", "Si no encuentras el camino, sigue tu brújula. Yo no me muevo de aquí."]],
	"nela": [["Inés", "¿Cómo se llama tu hermana? Cuéntame de ella."], ["Tú", "Nela. Es terca, y se ríe de sus chistes antes de terminarlos."], ["Inés", "Ya me cayó bien."]],
	"zapatos": [["Inés", "Cuando era cachorro, Primero dormía encima de mis zapatos para que no me fuera a la escuela."]],
	"azul": [["Inés", "Hoy la lectura del río salió limpia por primera vez. Lloré un poquito. No le digas a nadie."]],
}
const NOTAS := {
	"bote": ["Lo que le prometí a Nela", "Primero enfermó el río. Luego los peces, los venados y mi hermana: fiebre, y una luz morada bajo la piel.\n\nLo único nuevo eran unas huellas junto al agua. Cuatro dedos, demasiado grandes. Le prometí a Nela cazar a ese animal y volver con la cura.\n\nTres semanas río arriba. Anoche partió mi bote en dos. Tragué agua. Sabe a metal."],
	"campamento": ["Marcas en un tronco", "Alguien acampó aquí antes que yo. Dejó una fecha de hace once años y una sola frase:\n\n\"No tomes del agua que brilla\"."],
	"mirador": ["Libreta de Tomás, guía", "La doctora paga bien, pero ya no duerme. Dice que la medicina que tiró al lago iba a curar a los animales enfermos.\n\nLos curó. Y no se detuvo.\n\nMañana la dejo en la estación y me voy al oeste, siguiendo el río. Dejaré marcas, por si alguien viene a buscarme."],
	"estacion": ["Bitácora de la doctora Lea Montiel", "Día 212. El compuesto se hace cristal dentro de ellos y los nidos lo devuelven al agua. Río abajo la gente ya tiene fiebre. Fui yo.\n\nEl primero que tratamos era un cachorro herido. Todavía viene por las noches y mira la ventana. No ataca. Creo que me recuerda.\n\nEl antídoto funciona, pero solo pude juntar para uno: tres muestras y hierba azul. Si se lo diera a él, su sangre limpiaría el agua."],
	"rio": ["Papel mojado", "Los venados ya no bajan al lago grande. Ellos saben."],
	"oeste": ["Carta sin enviar", "Inés: el valle es hermoso. Quise que lo vieras y no supe cuidarlo.\n\nTu cachorro creció. Ya no cabe en la puerta. Cuando canto lo que te cantaba a ti, se acuesta y cierra los ojos.\n\nNo vengas. Pero si un día vienes, no le tengas miedo.\n\nMamá"],
	"norte": ["Dibujo de una niña", "Un cachorro negro con luces en el lomo. Al lado, una mujer con bata y una niña de trenzas. Los tres están sonriendo.\n\nAbajo, con letras chuecas: \"Primero, mamá y yo\"."],
	"cueva": ["Pintura junto al agua", "Tres animales, uno detrás de otro, bajan a beber.\n\nEl venado va primero. Lo sigue la serpiente. El jaguar espera a que no quede nadie.\n\nLas manos de quien lo pintó siguen marcadas en la roca."],
	"ruinas": ["Piedra con dibujos", "El venado mira donde nace el sol. El jaguar mira donde se mete.\n\nLa serpiente cuida la escalera.\n\nMás abajo, casi borrado, hay un estanque sin agua."],
	"pantano": ["Hoja clavada en un poste", "Los cristales guardan lo que oyen. Hoy le canté a Primero y el pantano entero me contestó.\n\nDejé la cinta junto a ellos. Hay que contestarles en el mismo orden, sin prisa.\n\nInés: si un día te hace falta mi voz, aquí se quedó."],
	"nido": ["Última página", "Quise salvar a uno y enfermé a todos. Si alguien llega hasta aquí con un arco, que antes de disparar lo mire a los ojos."],
	"tomas1": ["Cuerda cortada", "Un nudo de guía, bien hecho, cortado con prisa. Hay sangre seca en la corteza y una flecha tallada que señala al suroeste."],
	"tomas2": ["Fogata vieja", "Alguien durmió aquí varias noches. En una piedra grabó: \"Me siguen dos. No los mato: hace un mes comían de mi mano\"."],
	"tomas3": ["Marca de Tomás", "Una T y tres rayas. Debajo: \"El río del oeste sigue limpio. Los venados cruzan de noche y yo les cuido el paso\"."],
	"tomas4": ["El último guía", "Se quedó sentado mirando el río. A su lado, un arco envuelto en cuero, sin una sola grieta.\n\n\"Ya no puedo tensarlo. Si lo encuentras, es tuyo. Aquí no hace falta gente que mate mejor. Hace falta gente que sepa cuándo no\"."],
}
# encargos: se descubren explorando y se pueden hacer en cualquier orden
const ENCARGOS := {
	"trampas": ["Trampas ajenas", "wolf-trap", "Libera a los animales atrapados", 4, "Los animales te reconocen: te notan más tarde.", "Trampas de hierro, nuevas. Alguien más sabe de este valle y no viene a curarlo."],
	"tomas": ["El último guía", "footprint", "Sigue las marcas de Tomás", 4, "El arco de Tomás: 25% más daño.", "La libreta habla de un guía que se fue al oeste. Prometió dejar marcas."],
	"leyendas": ["Tres leyendas", "tiger-head", "Caza a Corona, a Sombra y al Abuelo", 3, "Manto de leyenda: 12% menos daño.", "En el pueblo contaban de tres animales que nadie ha podido cazar. Los tres viven aquí."],
	"radio": ["La voz de la antena", "spyglass", "Enciende las antenas repetidoras", 3, "Las manadas aparecen en tu mapa.", "Hay antenas apagadas en los cerros. Alguien las puso para ver el valle entero."],
	"agua": ["Agua limpia", "drop", "Cierra los barriles que gotean", 4, "Raíz del valle: 25 puntos más de vida.", "Quedaron barriles abiertos junto al agua. Cada gota llega hasta donde vive Nela."],
	"cueva": ["Detrás del agua", "campfire", "Enciende los tres fuegos en el orden de la pintura", 1, "Mano pintada: tu instinto dura más y llega más lejos.", "Hay una cueva detrás de la cascada. Alguien encendía fuegos ahí, mucho antes que la doctora."],
	"ruinas": ["Las que miran", "spiky-eclipse", "Gira las tres cabezas como dice la piedra de la entrada", 1, "Concha del lago: nadas más rápido.", "Hay una plataforma de piedra a la orilla del lago. Tres cabezas la vigilan, y ninguna mira a donde debe."],
	"pantano": ["La cinta de Lea", "crystal-growth", "Toca los cristales en el orden de la canción", 1, "Cristal claro: el agua morada ya no te quema.", "Hay una pasarela sobre el agua morada. Al final, los cristales zumban como si esperaran algo."],
	"carta": ["Carta para Inés", "notebook", "Léele la carta por la radio de la estación", 1, "150 de experiencia.", "La carta que nunca se envió es para Inés. Tiene que escucharla."],
}

var juego
var _nidos := []   # {pos, nodo, vida, luz}
var _huellas := []
var _mat_huella: ShaderMaterial
var _alfa = null
var _refugio: Node3D
var _camp := {}
var _escena := false
var _t_llamada := 60.0   # segundos tranquilos hasta la próxima llamada de Inés
var _t_sin_avance := 0.0
var _mejor_meta := [-1, 1e9]
const SOBRE_PASTO := Vector3(0, 0.9, 0)
var _t_silueta := 7.0    # segundos tranquilos antes de que aparezca la silueta
var _estacion
var _cueva
var _ruinas
var _pantano
var _ruta = preload("res://scripts/ruta.gd").new()
var _lugares := []  # {encargo, i, pos, hecho, ...}

func paso() -> int:
	return Estado.partida.paso

func dato() -> Array:
	return PASOS[mini(paso(), PASOS.size() - 1)]

var _busca = null
var _busca_t := -9999
var _busca_que := ""

func tarea() -> Array:
	# [qué hacer, consejo] según lo que ya traes: la misión nunca pide algo sin decir con qué y dónde
	var inv: Dictionary = Estado.partida.inv
	var t: bool = Estado.tactil
	var p: Array = dato()
	var s: String = p[1]
	if p[2] > 1:
		s += "   %d / %d" % [Estado.partida.cuenta, p[2]]
	var c := ""
	match paso():
		0: c = "Tu nota está junto a ti. Acércate y toca el letrero" if t else "W A S D para moverte, ratón para mirar, E para usar"
		1:
			s = "Junta madera y fibra para el refugio"
			c = "Madera %d de 4. Fibra %d de 2. El rombo dorado marca la más cercana" % [mini(inv.madera, 4), mini(inv.fibra, 2)]
		2: c = "El fuego guarda la partida y te deja descansar"
		3:
			if inv.vendas > 0:
				s = "Usa la venda para curarte"
				c = "Toca el botón de la cruz, abajo a la " + ("izquierda" if juego.tactil._donde("curar").x < juego.tactil.size.x / 2 else "derecha") if t else "Presiona H"
			elif inv.fibra < 3:
				s = "Junta fibra para una venda   %d / 3" % inv.fibra
				c = "Son las plantas amarillentas. El rombo dorado marca la más cercana"
			else:
				s = "Fabrica una venda"
				c = "Toca la mochila de arriba y luego toca Venda" if t else "Tab abre el inventario. Elige Venda"
		4:
			if _hay_despojo():
				s = "Despoja al animal que cazaste"
				c = "Acércate y toca el letrero. También recuperas flechas" if t else "Acércate y presiona E. También recuperas flechas"
			elif inv.flechas <= 0:
				c = "Sin flechas. Ocho más cuestan 2 de madera y 1 de piedra"
			elif t:
				c = "Agáchate. Mantén el arco para tensar y suéltalo. La cabeza duele el doble"
			else:
				c = "C para agacharte. Clic derecho tensa, clic izquierdo suelta. La cabeza duele el doble"
		5:
			c = "El ojo enciende tu instinto y las huellas brillan" if t else "V enciende tu instinto y las huellas brillan"
			c += ". Faltan %d m" % (ceili((_huellas.size() - _en_rastro()) * 0.19 + 1.0) * 10)
		6: c = "Cuando brillen en rojo, esquiva%s. La cabeza rompe su cristal más rápido" % ("" if t else " con Alt")
		9: c = "La radio está junto a la mesa de la estación"
		10: c = "Dispárales o golpéalos con el machete. No están solos"
		11:
			s = "Fabrica el antídoto"
			c = "Muestras %d de 3. Hierba curativa %d de 4" % [mini(inv.muestra, 3), mini(inv.hierba, 4)]
			if inv.muestra >= 3 and inv.hierba >= 4:
				c = "Ya tienes todo. Toca la mochila y luego Antídoto" if t else "Ya tienes todo. Tab abre el inventario"
		12: c = "Lleva flechas, vendas y trampas"
		14: c = "Acércate a él y toca Decidir. No hay prisa" if t else "Acércate a él y presiona E. No hay prisa"
	return [s, c]

func pide() -> String:
	# botón que toca usar ahora, para resaltarlo
	var inv: Dictionary = Estado.partida.inv
	if paso() == 3:
		return "curar" if inv.vendas > 0 else ("vendas" if inv.fibra >= 3 else "")
	return "antidoto" if paso() == 11 and inv.muestra >= 3 and inv.hierba >= 4 else ""

func _hay_despojo() -> bool:
	return juego.interactivos.any(func(u): return is_instance_valid(u.get("animal")) and juego._familia(u.animal.tipo) in ["venado", "carpincho"])

func _cerca_de(que: String, f: Callable):
	# buscar entre cientos de cosas dos veces por segundo basta
	var ya := Engine.get_physics_frames()
	if que != _busca_que or ya - _busca_t > (12 if que == "rastro" else 30):
		_busca_que = que
		_busca_t = ya
		_busca = f.call()
	return _busca

func _recurso(l: Array):
	var j: Vector3 = juego.jugador.global_position
	var ya := Time.get_ticks_msec() / 1000.0
	var md := 1e9
	var m = null
	for c in juego.cosas:
		if c.que in l and ya > c.t:
			var x: float = c.pos.distance_squared_to(j)
			if x < md:
				md = x
				m = c.pos
	return m

func _animal(l: Array):
	var x = juego.manadas.cerca(juego.jugador.global_position, l)
	return x.pos if x != null else null

func _fibra_junto_al_fuego() -> void:
	# la fogata gasta la fibra que traías y la venda pide tres: que nunca falte cerca
	var c: Vector3 = juego.mundo.sitios.campamento
	var n := 0
	for k in 40:
		var a := k * 2.4 + 0.7
		var p: Vector3 = juego.mundo.suelo(c.x + cos(a) * (6.0 + k * 0.25), c.z + sin(a) * (6.0 + k * 0.25))
		if n < 5 and p.y > 0.6 and juego.mundo.pendiente(p.x, p.z) < 0.4 and _sin_letrero(p):
			juego.agregar_cosa("fibra", p)
			n += 1

func _sin_letrero(p: Vector3) -> bool:
	return juego.interactivos.all(func(u): return u.pos.distance_to(p) > u.radio + 1.0)

func _despegar_cosas() -> void:
	# lo que se recoge y quedó pegado a un letrero se corre a un lado: ahí el botón siempre era el del letrero
	for c in juego.cosas.filter(func(x): return not _sin_letrero(x.pos)):
		for k in range(1, 60):
			var p: Vector3 = juego.mundo.suelo(c.pos.x + cos(k * 2.4) * k * 0.15, c.pos.z + sin(k * 2.4) * k * 0.15)
			if p.y > 0.3 and juego.mundo.pendiente(p.x, p.z) < 0.4 and _sin_letrero(p):
				juego.mover_cosa(c, p)
				break

func marca():
	# lugar al que apunta la brújula, o null
	var s: Dictionary = juego.mundo.sitios
	var inv: Dictionary = Estado.partida.inv
	match paso():
		1:
			var l := (["madera"] if inv.madera < 4 else []) + (["fibra"] if inv.fibra < 2 else [])
			return _cerca_de("recursos%d" % l.size(), _recurso.bind(l))
		3: return _cerca_de("fibra", _recurso.bind(["fibra"])) if inv.fibra < 3 and inv.vendas <= 0 else null
		4:
			for u in juego.interactivos:
				if is_instance_valid(u.get("animal")) and juego._familia(u.animal.tipo) in ["venado", "carpincho"]:
					return u.pos
			return _cerca_de("presa", _animal.bind(["venado", "cierva", "carpincho"]))
		11:
			if inv.hierba < 4:
				return _cerca_de("hierba", _recurso.bind(["hierba"]))
			return _cerca_de("muestra", _animal.bind(["jaguar_mutante", "ciervo_mutante"])) if inv.muestra < 3 else null
		0: return s.bote
		2: return s.campamento
		5: return _cerca_de("rastro", _rastro_adelante)
		6: return _cerca_de("mutante", _animal.bind(["jaguar_mutante", "ciervo_mutante"])) if juego.jugador.global_position.distance_to(Vector3(125, 0, 95)) < 60.0 or juego.mundo.contaminado(juego.jugador.global_position) else Vector3(125, 0, 95)
		7, 8, 9: return s.estacion
		10:
			var m = null
			var md := 1e9
			for n in _nidos:
				var d: float = n.pos.distance_to(juego.jugador.global_position)
				if d < md:
					md = d
					m = n.pos
			return m
		12: return s.arena
		14: return _alfa.global_position if is_instance_valid(_alfa) else null
	return null

func rumbo(encargo := false):
	# [a dónde apunta la brújula, metros que faltan], o null. El rastro ya trae su propio camino
	var m = marca_encargo() if encargo else marca()
	if m == null:
		return null
	if not encargo and paso() == 5:
		return [m, m.distance_to(juego.jugador.global_position)]
	var j: Vector3 = juego.jugador.global_position
	if _cueva.adentro(j) and not _cueva.adentro(m):
		# primero hay que salir: la boca es el único hueco
		var boca: Vector3 = _cueva.boca()
		return [boca, j.distance_to(boca) + boca.distance_to(m)]
	return _ruta.hacia("encargo" if encargo else "mision", juego.jugador.global_position, m)

func rumbo_mio():
	# lo mismo que rumbo(), hacia la marca que puso el jugador
	var m = marca_mia()
	return _ruta.hacia("mia", juego.jugador.global_position, m) if m != null else null

func marca_mia():
	var l: Array = Estado.partida.mia
	return juego.mundo.suelo(l[0], l[1]) if l.size() == 2 else null

func poner_marca(x: float, z: float) -> void:
	var m = juego.mundo
	var p := Vector3(clampf(x, -490, 490), 0, clampf(z, -490, 490))
	# en el agua honda o en una pared no se puede llegar: queda en la orilla más cercana
	if m.altura(p.x, p.z) < -1.0 or m.pendiente(p.x, p.z) > 0.3:
		p = m.seco(p.x, p.z)
	Estado.partida.mia = [p.x, p.z]

func marca_encargo():
	# lugar del encargo que se está siguiendo, o null
	var id: String = Estado.partida.sigue
	if id == "" or not Estado.partida.encargos.has(id):
		return null
	if id == "carta":
		return juego.mundo.sitios.estacion
	var j: Vector3 = juego.jugador.global_position
	var m = null
	var md := 1e9
	for q in _lugares:
		if q.encargo != id or q.hecho:
			continue
		var p: Vector3 = q.ser.pos if q.get("ser") != null else q.pos
		if id == "tomas":
			return p  # estas van en orden
		if p.distance_to(j) < md:
			md = p.distance_to(j)
			m = p
	return m

func montar() -> void:
	var m = juego.mundo
	var s: Dictionary = m.sitios
	# bote roto
	var b := Modelo.objeto(juego, ["bote"], true)
	b.global_position = m.suelo(s.bote.x, s.bote.z) + Vector3(0, 0.1, 0)
	b.rotation = Vector3(0.05, atan2(s.inicio.x - s.bote.x, s.inicio.z - s.bote.z) + 0.5, 0.22)
	_nota("bote", s.inicio + Vector3(1.6, 0, 0.6), "Leer tu nota")
	# campamentos: el primero se construye, los otros se encuentran
	for par in [["orilla", s.campamento, "La Orilla"], ["mirador", s.mirador, "El Mirador"], ["oeste", m.seco(-300, 120), "Lago del Oeste"], ["norte", m.seco(-60, -330), "Cumbre Norte"], ["sur", m.seco(-60, 320), "Orilla Sur"], ["claro", m.seco(285, 300), "Borde del Claro"]]:
		_campamento(par[0], par[1], par[2])
	# estación
	var e := Modelo.objeto(juego, ["muros", "marcos", "tanques", "antena"], true)
	e.global_position = s.estacion
	for p in [Vector3(-5.5, 0, 5.6), Vector3(-6.2, 0, 5.0), Vector3(6.0, 0, 5.8), Vector3(11.4, 0, 0.2)]:
		var ba := Modelo.objeto(juego, ["barril"], true)
		ba.global_position = m.suelo(s.estacion.x + p.x, s.estacion.z + p.z)
	_estacion = load("res://scripts/estacion.gd").new()
	juego.add_child(_estacion)
	_estacion.global_position = s.estacion
	_estacion.construir()
	_nota("estacion", s.estacion + _estacion.BITACORA, "Leer la bitácora", 2.6)
	_nota("campamento", s.campamento + Vector3(-3.4, 0, 1.0), "Leer las marcas", 2.6)
	_tronco_marcado(m.suelo(s.campamento.x - 4.1, s.campamento.z + 1.2))
	_nota("mirador", s.mirador + Vector3(-2.6, 0, 1.6), "Leer la libreta")
	_radio(s.estacion + _estacion.RADIO)
	_poner_encargos()
	_nota("rio", m.seco(60, -110), "Leer")
	_nota("oeste", m.seco(-330, 160), "Leer")
	_nota("norte", m.seco(-90, -350), "Leer")
	_nota("nido", s.nidos[2] + Vector3(4, 0, 2), "Leer")
	for i in 3:
		if not i in Estado.partida.nidos.map(func(x): return int(x)):
			_nido(i, s.nidos[i])
	# cristales alrededor del agua contaminada
	for k in 70:
		var a := k * 2.4
		var r := 95.0 + fmod(k * 37.0, 120.0)
		var p: Vector3 = m.suelo(m.mancha.x + cos(a) * r, m.mancha.y + sin(a) * r)
		if p.y > -0.5 and p.y < 6.0:
			var c := Modelo.objeto(juego, ["cristal"])
			c.global_position = p
			c.scale = Vector3.ONE * (0.7 + fmod(k * 0.37, 1.3))
			c.rotation.y = k
			c.add_to_group("cristales")
	# huesos del claro: columnas de cristal grandes
	for k in 9:
		var a := k * TAU / 9.0
		var p: Vector3 = m.suelo(s.arena.x + cos(a) * 30.0, s.arena.z + sin(a) * 30.0)
		var c := Modelo.objeto(juego, ["cristal"], true)
		c.global_position = p
		c.scale = Vector3.ONE * 3.6
		c.rotation.y = k * 1.7
		c.add_to_group("cristales")
		c.add_to_group("columnas")
	_cueva = load("res://scripts/cueva.gd").new()
	_cueva.juego = juego
	juego.add_child(_cueva)
	_cueva.colocar()
	_cueva.construir(_hecho("cueva", 0))
	_cueva.al_lograr = cumplir.bind("cueva", 0)
	_lugar("cueva", 0, _cueva.global_transform * Vector3(0, 0, -12), "", Callable())
	_ruinas = load("res://scripts/ruinas.gd").new()
	_ruinas.juego = juego
	juego.add_child(_ruinas)
	_ruinas.colocar()
	_ruinas.construir(_hecho("ruinas", 0))
	_ruinas.al_lograr = cumplir.bind("ruinas", 0)
	_lugar("ruinas", 0, _ruinas.global_position + Vector3(0, 0, 13), "", Callable())
	_pantano = load("res://scripts/pantano.gd").new()
	_pantano.juego = juego
	juego.add_child(_pantano)
	_pantano.colocar()
	_pantano.construir(_hecho("pantano", 0))
	_pantano.al_lograr = cumplir.bind("pantano", 0)
	_lugar("pantano", 0, _pantano.entrada(), "", Callable())
	var bultos := [Vector3(_cueva.global_position.x, _cueva.global_position.z, 8.0), Vector3(m.sitios.estacion.x - 3.5, m.sitios.estacion.z, 5.5), Vector3(m.sitios.estacion.x + 3.5, m.sitios.estacion.z, 5.5)]
	for n in m.sitios.nidos:
		bultos.append(Vector3(n.x, n.z, 2.2))
	_ruta.preparar(m, juego.manadas.seres.filter(func(x): return x.t.get("agua", false)).map(func(x): return x.pos), bultos)
	_hacer_huellas()
	_despegar_cosas()
	if paso() == 3:
		_fibra_junto_al_fuego()
	if Estado.partida.final == "antidoto":
		m.poner_mancha(Vector3(m.mancha.x, m.mancha.y, 1.0))
		_sin_cristales()

func _sin_cristales() -> void:
	get_tree().call_group("cristales", "hide")
	_estacion.luz_morada.light_energy = 0.0
	_pantano.aclarar()

func _tronco_marcado(p: Vector3) -> void:
	# tocón de pie: once rayas, una por año, y una gota tachada
	var n := Node3D.new()
	juego.add_child(n)
	n.global_position = p
	var c: Vector3 = juego.mundo.sitios.campamento - p
	n.rotation = Vector3(0.05, atan2(c.x, c.z), 0.04)
	var a = load("res://scripts/armar.gd").new()
	a.cilindro("madera_vieja", Vector3(0, 0.95, 0), 0.42, 2.3, Vector3.ZERO, Transform3D(), 0.34, 14)
	a.cilindro("madera_vieja", Vector3(0.1, 2.2, -0.08), 0.24, 0.5, Vector3(-0.15, 0, -0.1), Transform3D(), 0.02, 7)
	a.cilindro("madera_vieja", Vector3(-0.14, 2.15, 0.02), 0.16, 0.32, Vector3(0, 0, 0.12), Transform3D(), 0.02, 6)
	for k in 5:
		var g := k * TAU / 5 + 0.6
		a.cilindro("madera_vieja", Vector3(cos(g) * 0.42, 0.05, sin(g) * 0.42), 0.2, 0.7, Vector3(sin(g) * 0.7, 0, -cos(g) * -0.7), Transform3D(), 0.06, 6)
	# donde quitó la corteza se ve la madera clara
	var cara := Transform3D(Basis(Vector3.RIGHT, -0.035), Vector3(0, 1.28, 0.335))
	a.caja("madera", Vector3.ZERO, Vector3(0.4, 0.86, 0.09), Vector3.ZERO, cara)
	for k in 11:
		var f := k / 5
		if k % 5 == 4:
			a.caja("carbon", Vector3(-0.035, 0.31 - f * 0.17, 0.05), Vector3(0.27, 0.016, 0.02), Vector3(0, 0, 0.4), cara)
		else:
			a.caja("carbon", Vector3(-0.13 + (k % 5) * 0.065, 0.31 - f * 0.17, 0.05), Vector3(0.016, 0.13, 0.02), Vector3(0, 0, 0.06 * (k % 3 - 1)), cara)
	for x in [-1, 1]:
		a.caja("carbon", Vector3(x * 0.045, -0.2, 0.05), Vector3(0.018, 0.17, 0.02), Vector3(0, 0, x * 0.52), cara)
		a.caja("carbon", Vector3(x * 0.052, -0.315, 0.05), Vector3(0.018, 0.12, 0.02), Vector3(0, 0, x * -0.85), cara)
	a.caja("oxido", Vector3(0, -0.25, 0.055), Vector3(0.34, 0.024, 0.02), Vector3(0, 0, 0.75), cara)
	a.choque(Vector3(0, 1.0, 0), Vector3(0.65, 2.0, 0.65))
	a.cerrar(n, 70.0)

func _nota(id: String, p: Vector3, texto: String, radio := 2.2) -> void:
	if p.y == 0 or id in ["bote", "campamento", "mirador", "nido"] or id.begins_with("tomas"):
		p.y = juego.mundo.altura(p.x, p.z)
	var n := Node3D.new()
	juego.add_child(n)
	if id != "campamento":
		Modelo.objeto(n, ["nota"])
	n.global_position = p + Vector3(0, 0.03, 0)
	n.rotation.y = p.x
	n.scale = Vector3.ONE * 1.3
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.85, 0.5)
	l.light_energy = 0.5
	l.omni_range = 1.8
	l.position.y = 0.5
	n.add_child(l)
	var u := {"pos": p, "radio": radio, "texto": texto, "activo": true, "nota": id}
	u["usar"] = func():
		var nueva: bool = not id in Estado.partida.notas
		if nueva:
			Estado.partida.notas.append(id)
			juego.hud.xp(25, Estado.ganar_xp(25))
		l.visible = false
		juego.hud.leer(NOTAS[id][0], NOTAS[id][1])
		if id == "bote" and paso() == 0:
			_avanzar()
		if id == "estacion" and paso() in [7, 8]:
			if paso() == 7:
				_avanzar(true)
			_avanzar()
			Estado.son("radio", -4)
			juego.hud.decir("Eso... ¿es la radio?", 5)
		if id == "mirador":
			empezar_encargo("tomas")
		if id == "oeste" and paso() > 9:
			empezar_encargo("carta")
	juego.interactivos.append(u)

func _campamento(id: String, p: Vector3, nombre: String) -> void:
	var g := Node3D.new()
	juego.add_child(g)
	var n := Modelo.objeto(g, ["lona", "palos"])
	n.position = Vector3(3.6, 0, -1.2)
	n.rotation.y = 0.9
	var t := Modelo.objeto(g, ["tronco"], true)
	t.position = Vector3(-1.9, 0, 0.3)
	t.rotation.y = 1.3
	g.global_position = p
	_camp[id] = {"pos": p, "nombre": nombre, "nodo": g, "fuego": null}
	var abierto: bool = id in Estado.partida.campamentos
	if abierto:
		_camp[id].fuego = juego.fogata(p)
	else:
		var f := Modelo.objeto(g, ["fogata_piedras"])
		f.name = "Apagada"
	if id == "orilla" and not abierto:
		n.visible = false
		_refugio = n
	var u := {"pos": p, "radio": 2.8, "texto": "Descansar" if abierto else "Encender la fogata", "activo": true}
	u["usar"] = func():
		if not id in Estado.partida.campamentos:
			if id == "orilla" and paso() < 2:
				juego.hud.aviso_corto("Primero junta madera y fibra")
				return
			Estado.partida.campamentos.append(id)
			g.get_node("Apagada").queue_free()
			_camp[id].fuego = juego.fogata(p)
			n.visible = true
			u.texto = "Descansar"
			Estado.son("fuego_prende", -2)
			juego.hud.aviso("CAMPAMENTO", nombre, "campfire")
			juego.hud.xp(30, Estado.ganar_xp(30))
			if id == "orilla" and paso() == 2:
				Estado.dar("madera", -4)
				Estado.dar("fibra", -2)
				_avanzar()
				_fibra_junto_al_fuego()
				juego.hud.decir("Techo y fuego. Ahora, esta herida.", 5)
			juego.guardar()
		else:
			juego.descansar(p)
	juego.interactivos.append(u)

func campamentos_abiertos() -> Array:
	var r := []
	for id in _camp:
		if id in Estado.partida.campamentos:
			r.append(_camp[id].pos)
	return r

func campamentos() -> Dictionary:
	return _camp

func nidos() -> Array:
	return _nidos

func _nido(i: int, p: Vector3) -> void:
	var n := Modelo.objeto(juego, ["nido_base", "nido_cristales"], true)
	n.global_position = p + Vector3(0, -0.1, 0)
	n.scale = Vector3.ONE * 1.7
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.2, 1.0)
	l.light_energy = 4.0
	l.omni_range = 13.0
	juego.add_child(l)
	l.global_position = p + Vector3(0, 2.6, 0)
	_nidos.append({"i": i, "pos": p, "nodo": n, "vida": 220.0, "luz": l, "aviso": false})

func a_la_vista() -> Array:
	# lo que ninguna planta debe tapar: lo que se usa y las huellas
	return juego.interactivos.map(func(u): return u.pos) + _huellas.map(func(h): return h.global_position) + _cueva.a_la_vista() + _ruinas.a_la_vista() + _pantano.a_la_vista()

func _hacer_huellas() -> void:
	_mat_huella = ShaderMaterial.new()
	_mat_huella.shader = load("res://shaders/huella.gdshader")
	_mat_huella.set_shader_parameter("tex", load("res://ui/iconos/paw-print.svg"))
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.62)
	q.orientation = PlaneMesh.FACE_Y
	q.material = _mat_huella
	var l := _camino(juego.mundo.sitios.campamento, juego.mundo.sitios.mirador)
	for k in range(4, l.size() - 3):
		var v: Vector2 = (l[k + 1] - l[k - 1]).normalized()
		var c: Vector2 = l[k] + v.orthogonal() * (0.3 if k % 2 == 0 else -0.3)
		var p: Vector3 = juego.mundo.empujar(Vector3(c.x, 0, c.y), 0.5)
		p.y = juego.mundo.altura(p.x, p.z) + 0.07
		if p.y < 0.07:
			continue  # el agua borra las huellas
		var m := MeshInstance3D.new()
		m.mesh = q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end = 55.0
		juego.add_child(m)
		# acostada sobre la ladera, con los dedos hacia donde camina
		var n: Vector3 = juego.mundo.normal(p.x, p.z)
		m.global_transform = Transform3D(Basis.looking_at(Vector3(v.x, 0, v.y).slide(n), n), p)
		m.visible = false
		_huellas.append(m)

func _camino(a: Vector3, b: Vector3) -> PackedVector2Array:
	# por tierra firme y sin trepar cerros: el rastro se puede seguir a pie de principio a fin
	const C := 2.0
	var m = juego.mundo
	var g := AStarGrid2D.new()
	var o := Vector2i(floori(minf(a.x, b.x) / C) - 50, floori(minf(a.z, b.z) / C) - 20)
	g.region = Rect2i(o, Vector2i(ceili(absf(a.x - b.x) / C) + 65, ceili(absf(a.z - b.z) / C) + 35))
	g.cell_size = Vector2(C, C)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for z in range(g.region.position.y, g.region.end.y):
		for x in range(g.region.position.x, g.region.end.x):
			var h: float = m.altura(x * C, z * C)
			if h < 0.0:
				# el agua queda de último recurso, por si no hubiera otro paso
				g.set_point_weight_scale(Vector2i(x, z), 2000.0)
				continue
			var pe := 0.0
			for q in [Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2)]:
				pe = maxf(pe, m.pendiente(x * C + q.x, z * C + q.y))
			for t in m.troncos.get(Vector2i(floori(x * C / 16.0), floori(z * C / 16.0)), []):
				if Vector2(x * C - t.x, z * C - t.y).length() < t.z + 1.3:
					pe = maxf(pe, 0.23)  # rodea árboles y rocas
			g.set_point_weight_scale(Vector2i(x, z), 1.0 + pe * 4.0 + maxf(0.0, pe - 0.22) * 3000.0)
	var l := g.get_point_path(Vector2i(roundi(a.x / C), roundi(a.z / C)), Vector2i(roundi(b.x / C), roundi(b.z / C)))
	l[0] = Vector2(a.x, a.z)
	l[-1] = Vector2(b.x, b.z)
	for v in 3:
		var s := PackedVector2Array([l[0]])
		for i in l.size() - 1:
			s.append(l[i].lerp(l[i + 1], 0.25))
			s.append(l[i].lerp(l[i + 1], 0.75))
		s.append(l[-1])
		l = s
	# un paso cada 1.9 metros
	var r := PackedVector2Array([l[0]])
	var falta := 1.9
	for i in l.size() - 1:
		var p := l[i]
		while p.distance_to(l[i + 1]) >= falta:
			p = p.move_toward(l[i + 1], falta)
			r.append(p)
			falta = 1.9
		falta -= p.distance_to(l[i + 1])
	return r

const PIENSA := {35: "Pisa con las cuatro, pero arrastra una. Está cansado.", 90: "Aquí se echó a dormir. La hierba sigue tibia.", 145: "Pasó junto a los venados y no tocó a ninguno. No tiene hambre.", 200: "Se detiene cada tanto. Como si me esperara."}
var _pensado := {}

func _pensar() -> void:
	# lo que el cazador va leyendo en el rastro: hace compañía durante la caminata
	var k := _en_rastro()
	for c in PIENSA:
		if absi(k - c) < 6 and not _pensado.has(c) and juego.hud.callado() and _huellas[k].global_position.distance_to(juego.jugador.global_position) < 8.0:
			_pensado[c] = true
			juego.hud.decir(PIENSA[c], 5)

func _en_rastro() -> int:
	var j: Vector3 = juego.jugador.global_position
	var m := 0
	var md := 1e9
	for k in _huellas.size():
		var d: float = _huellas[k].global_position.distance_squared_to(j)
		if d < md:
			md = d
			m = k
	return m

func _rastro_adelante() -> Vector3:
	# la marca va por el rastro, no en línea recta sobre el lago
	var k := _en_rastro()
	if _huellas[k].global_position.distance_to(juego.jugador.global_position) < 30.0:
		# hasta once huellas adelante, mientras se pueda ir derecho; en las curvas la marca se acerca
		var n := k + 11
		var j := Vector2(juego.jugador.global_position.x, juego.jugador.global_position.z)
		while n > k + 3 and n < _huellas.size() and not _ruta.despejado(j, Vector2(_huellas[n].global_position.x, _huellas[n].global_position.z)):
			n -= 1
		k = n
	return _huellas[k].global_position if k < _huellas.size() else juego.mundo.sitios.mirador

func empezar() -> void:
	if paso() == 0 and Estado.partida.pos.is_empty():
		juego.jugador.libre = false
		juego.jugador.mirar_a(juego.mundo.sitios.campamento + Vector3(0, 2, 0))
		juego.hud.escena(["Primero enfermó el río. Después, mi hermana.", "Junto al agua siempre aparecían las mismas huellas.\nUn animal que nadie ha podido nombrar.", "Le prometí a Nela volver con la cura.\nLo seguí tres semanas, río arriba, hasta donde se acaban los mapas.", "Esta noche, él me encontró primero."], func():
			juego.jugador.libre = true
			juego.hud.aviso("CAPÍTULO 1", "La Orilla", "paw-print")
			juego.hud.decir("Sin bote no hay regreso. Veamos qué quedó.", 5))
	elif paso() in [13, 14]:
		Estado.partida.paso = 12

func _avanzar(callado := false) -> void:
	var antes: Array = dato()
	Estado.partida.paso = paso() + 1
	Estado.partida.cuenta = 0
	if callado:
		return
	juego.hud.xp(40, Estado.ganar_xp(40))
	Estado.son("f_mision", -5)
	var nuevo: Array = dato()
	if nuevo[0] != antes[0]:
		var s: PackedStringArray = nuevo[0].split(" · ")
		juego.hud.aviso(s[0], s[1] if s.size() > 1 else "", "paw-print")
	juego.hud.mision_nueva = 1.0
	juego.guardar()

func evento(que: String, x) -> void:
	match que:
		"recurso":
			if paso() == 1 and x in ["madera", "fibra"]:
				Estado.partida.cuenta = mini(4, Estado.partida.inv.madera) + mini(2, Estado.partida.inv.fibra)
				if Estado.partida.cuenta >= 6:
					_avanzar()
					juego.hud.decir("Con esto alcanza. Ese claro de arriba sirve.", 5)
				elif Estado.partida.inv.madera >= 4 and Estado.partida.inv.fibra < 2:
					juego.hud.aviso_corto("Falta fibra")
		"despojo":
			if paso() == 4 and juego._familia(x.tipo) in ["venado", "carpincho"]:
				_avanzar()
				juego.hud.decir("Algo grande pasó por aquí mientras cazaba. Son sus huellas.", 6)
		"cura":
			if paso() == 3 and (x == "vendas" or Estado.partida.cuenta >= 1):
				_avanzar()
				juego.hud.decir("Mejor. Con algo de comer aguanto otro día.", 5)
		"muerte":
			if x.t.get("leyenda", false):
				_leyenda(x)
			if paso() == 6 and x.t.get("mutante", false):
				Estado.partida.cuenta += 1
				if Estado.partida.cuenta >= 2:
					_avanzar()
					juego.hud.decir("Es la misma luz que Nela tiene bajo la piel. Hay una antena al norte del lago.", 7)
		"jefe":
			_alfa = x
			_avanzar()
			# el letrero sale hasta que Inés termina de hablar, y abre una pantalla donde se elige y se confirma
			var u := {"pos": x.global_position, "radio": 5.5, "texto": "Decidir", "activo": false}
			u["usar"] = func(): juego.decision.preguntar([
				["Cazarlo y curar a Nela", "Te llevas el antídoto para Nela. \"Nadie te va a culpar si es para ella\".", "bow-arrow", Color(0.78, 0.24, 0.18), _final.bind("caza", u)],
				["Darle el antídoto a él", "\"El agua se limpia. Para Nela y para todos. Solo que tarda\".", "test-tubes", Color(0.18, 0.62, 0.46), _final.bind("antidoto", u)]])
			juego.interactivos.append(u)
			juego.hud.callar()
			juego.hud.platica([["", "Está cansado. No aparta la mirada."], ["Inés", "Solo hay uno. Nadie te va a culpar si es para ella."], ["Inés", "Pero si es para él, el agua se limpia. Para Nela y para todos. Solo que tarda."]], func(): u.activo = true)
		"revive":
			if paso() == 13:
				Estado.partida.paso = 12
				if _alfa and is_instance_valid(_alfa):
					juego.animales.erase(_alfa)
					_alfa.queue_free()
				_alfa = null
				juego.jefe = null
				juego.hud.jefe = null

func _process(_d: float) -> void:
	if not juego.listo:
		return
	var j: Vector3 = juego.jugador.global_position
	var s: Dictionary = juego.mundo.sitios
	_mat_huella.set_shader_parameter("fuerza", 0.12 + 1.1 * clampf(juego.instinto / 1.5, 0, 1))
	if _huellas[0].visible != (paso() == 5):
		for h in _huellas:
			h.visible = paso() == 5
	var mia = marca_mia()
	if mia != null and juego.jugador.libre and Vector2(j.x - mia.x, j.z - mia.z).length() < 9.0:
		Estado.partida.mia = []
		juego.hud.aviso_corto("Llegaste a tu marca")
		Estado.son("equipa", -6)
	if paso() == 3:
		if Estado.partida.cuenta == 0 and Estado.partida.inv.vendas > 0:
			Estado.partida.cuenta = 1
			juego.hud.mision_nueva = 1.0
		elif juego.jugador.vida >= Estado.vida_max() - 1 and juego.jugador.libre:
			# también vale haber descansado junto al fuego
			Estado.partida.cuenta = 1
			evento("cura", null)
	if paso() == 10:
		# cuentan también los que rompiste antes de que te lo pidieran
		Estado.partida.cuenta = Estado.partida.nidos.size()
		if _nidos.is_empty():
			_avanzar()
	if paso() == 11 and Estado.partida.inv.antidoto > 0:
		_avanzar()
		juego.hud.platica([["", "Un frasco. Una dosis."], ["Inés", "Él vuelve siempre al claro del este. Ahí le enseñé a traer la pelota."]])
	if paso() == 7 and j.distance_to(s.estacion) < 24.0:
		_avanzar()
		juego.hud.decir("Paredes, en medio de la nada. Alguien trabajaba aquí.", 5)
	_ver_llamadas(_d)
	if paso() == 4 and not _escena and not Estado.partida.get("silueta", false):
		_esperar_silueta(_d)
	if paso() == 5 and Engine.get_process_frames() % 30 == 0:
		_pensar()
	if paso() == 5 and not _escena and j.distance_to(s.mirador) < 13.0:
		_encuentro()
	if paso() == 12 and not _escena and j.distance_to(s.arena) < 17.0:
		_pelea_final()
	_ver_encargos(j)
	for n in _nidos:
		if not n.aviso and n.pos.distance_to(j) < 30.0:
			n.aviso = true
			for k in 2:
				var a: float = k * PI + n.pos.x
				juego.manadas.agregar("jaguar_mutante", juego.mundo.suelo(n.pos.x + cos(a) * 9.0, n.pos.z + sin(a) * 9.0)).unico = true

func _ojo_escena(p: Vector3) -> Vector3:
	# detrás del hombro del cazador, mirando hacia p
	var j: Vector3 = juego.jugador.global_position
	var v := ((p - j) * Vector3(1, 0, 1)).normalized()
	var o := j - v * 2.3 + v.cross(Vector3.UP) * 0.95 + Vector3(0, 1.75, 0)
	o.y = maxf(o.y, juego.mundo.altura(o.x, o.z) + 0.6)
	return o

func _tapado(o: Vector3, p: Vector3) -> float:
	# qué tanto estorba el terreno, un tronco o una roca entre el ojo y un animal parado en p. 0 = se ve entero
	var m = juego.mundo
	var malo := 0.0
	for alto in [0.25, 1.3]:
		for k in range(1, 20):
			var q := o.lerp(p + Vector3(0, alto, 0), k / 20.0)
			malo += maxf(0.0, m.altura(q.x, q.z) + 0.1 - q.y)
			for t in m.troncos.get(Vector2i(floori(q.x / 16.0), floori(q.z / 16.0)), []):
				if Vector2(q.x - t.x, q.z - t.y).length() < t.z + 0.9:
					malo += 1.0
	var r := PhysicsRayQueryParameters3D.create(o, p + Vector3(0, 1.0, 0))
	r.exclude = [juego.jugador.get_rid()]
	return malo + (3.0 if not juego.get_world_3d().direct_space_state.intersect_ray(r).is_empty() else 0.0)

func _donde_se_vea() -> Vector3:
	# el claro del Mirador es plano y sin árboles: ahí se presenta, donde de verdad se vea entero
	var m = juego.mundo
	var c: Vector3 = m.sitios.mirador
	var j: Vector3 = juego.jugador.global_position
	var mejor := c
	var mp := 1e9
	for k in 120:
		var g := k * 2.4
		var r := sqrt(k / 120.0) * 11.0
		var p: Vector3 = m.suelo(c.x + cos(g) * r, c.z + sin(g) * r)
		var d := Vector2(p.x - j.x, p.z - j.z).length()
		# ni encima de la fogata, el tronco o el toldo
		if r < 2.2 or Vector2(p.x - c.x - 3.6, p.z - c.z + 1.2).length() < 3.4 or Vector2(p.x - c.x + 1.9, p.z - c.z - 0.3).length() < 2.2:
			continue
		var n: float = absf(d - 9.5) * 0.25 + m.pendiente(p.x, p.z) * 6.0
		if d < 7.0:
			n += 20.0
		if n < mp:
			n += _tapado(_ojo_escena(p), p) * 4.0
			if n < mp:
				mp = n
				mejor = p
	return mejor

func _tranquilo() -> bool:
	# el jaguar ciego ronda su cueva todo el tiempo: afuera, sin tenerlo cerca, no cuenta como pelea
	var jug = juego.jugador
	return not _escena and jug.libre and not jug.nadando and not jug.muerto and jug.is_on_floor() and not jug.apuntando and juego.hud.callado() and not juego.hud.ocupado() and not juego.hud.cine and not juego.panel.visible and not juego.animales.any(func(a): return is_instance_valid(a) and a.vivo() and a.estado in ["persigue", "ataca"] and not (a.guion and a.global_position.distance_to(jug.global_position) > 9.0))

func _ver_llamadas(d: float) -> void:
	# Inés habla de vez en cuando: nunca a media pelea, ni seguido, ni dos veces lo mismo
	if not ines_habla() or paso() in [13, 14]:
		return
	_t_sin_avance += d
	_t_llamada -= d
	if _t_llamada > 0.0 or Engine.get_process_frames() % 20 != 0 or not _tranquilo():
		return
	var id := _que_llamada()
	if id == "":
		return
	Estado.partida.get_or_add("llamadas", []).append(id)
	_t_llamada = ENTRE_LLAMADAS
	Estado.son("radio", -8)
	juego.hud.platica(LLAMADAS[id].duplicate())

func _que_llamada() -> String:
	var ya: Array = Estado.partida.get("llamadas", [])
	var j: Vector3 = juego.jugador.global_position
	var retos := {"cueva": [_cueva, 13.0], "ruinas": [_ruinas, 19.0], "pantano": [_pantano, 24.0]}
	for id in retos:
		if retos[id][0].global_position.distance_to(j) < retos[id][1]:
			if not id in ya:
				return id
			# ya comentó el lugar; lo demás estorbaría al reto
			if not retos[id][0].hecho:
				return ""
	# si lleva rato sin acercarse a su misión
	var m = marca()
	if m != null:
		var falta: float = m.distance_to(j)
		if _mejor_meta[0] != paso() or falta < _mejor_meta[1] - 15.0 or falta < 30.0:
			_mejor_meta = [paso(), falta]
			_t_sin_avance = 0.0
	var toca := {
		"herida": juego.jugador.vida < Estado.vida_max() * 0.35,
		"mirador": j.distance_to(juego.mundo.sitios.mirador) < 16.0,
		"perdido": m != null and _t_sin_avance > 240.0,
		"lluvia": juego.lluvia > 0.5,
		"noche": juego.noche(),
		"azul": Estado.partida.final == "antidoto",
		"nela": paso() < 13,
		"zapatos": paso() < 13,
	}
	for id in toca:
		if toca[id] and not id in ya:
			return id
	return ""

func _esperar_silueta(d: float) -> void:
	# solo en un momento tranquilo: en tierra, sin panel, sin nadie cerca que lo persiga
	if not _tranquilo():
		_t_silueta = maxf(_t_silueta, 3.0)
		return
	_t_silueta -= d
	if _t_silueta > 0.0:
		return
	var p = _lugar_silueta()
	if p == null:
		# aquí no hay vista; se intenta más adelante
		_t_silueta = 4.0
		return
	_silueta(p)

func _lugar_silueta():
	# un punto en tierra, a lo lejos y a la vista, de preferencia un poco más alto y hacia donde ya se está mirando. null si no hay
	var m = juego.mundo
	var j: Vector3 = juego.jugador.global_position
	var frente: Vector3 = -juego.jugador.cam.global_basis.z
	var l := []
	for k in 120:
		var g := k * 2.4
		var r := 24.0 + 16.0 * fmod(k * 0.618, 1.0)
		var p: Vector3 = m.suelo(j.x + cos(g) * r, j.z + sin(g) * r)
		# muy arriba, las copas de los árboles lo taparían
		if p.y < 0.4 or m.pendiente(p.x, p.z) > 0.12 or p.y - j.y > 4.5 or p.y - j.y < -4.0:
			continue
		var v := Vector2(p.x - j.x, p.z - j.z).normalized()
		l.append([v.dot(Vector2(frente.x, frente.z).normalized()) * 2.0 + clampf((p.y - j.y) * 0.25, -1.0, 1.5), p])
	l.sort_custom(func(a, b): return a[0] > b[0])
	for q in l.slice(0, 50):
		var o := _ojo_escena(q[1]) + SOBRE_PASTO
		if _tapado(o, q[1]) == 0.0 and _sin_ramas(o, q[1]):
			return q[1]
	return null

func _sin_ramas(o: Vector3, p: Vector3) -> bool:
	# ningún árbol pegado a la línea de vista: aunque el tronco no estorbe, las hojas sí
	var a := Vector2(o.x, o.z)
	var b := Vector2(p.x, p.z)
	for k in 9:
		var q := a.lerp(b, k / 8.0)
		for x in range(floori((q.x - 4.0) / 16.0), floori((q.x + 4.0) / 16.0) + 1):
			for z in range(floori((q.y - 4.0) / 16.0), floori((q.y + 4.0) / 16.0) + 1):
				for t in juego.mundo.troncos.get(Vector2i(x, z), []):
					if Geometry2D.get_closest_point_to_segment(Vector2(t.x, t.y), a, b).distance_to(Vector2(t.x, t.y)) < t.z + 3.2:
						return false
	return true

func _silueta(p: Vector3) -> void:
	# la selva se calla y algo con luces moradas mira desde lejos. No hay pelea: solo se va
	_escena = true
	Estado.partida.silueta = true
	var jug = juego.jugador
	create_tween().tween_property(juego.sonido, "fondo", 0.0, 1.2)
	juego.hud.decir("De pronto se callaron todos los pájaros.", 3)
	await get_tree().create_timer(2.4, false).timeout
	var a = juego.crear_animal("alfa", p)
	a.fijo = true
	a.mirar(jug.global_position)
	a.animar("idle", 0.7)
	# casi negro, solo se le ven las luces: su cara se guarda para el Mirador
	for q in a._m.mats:
		if q is ShaderMaterial:
			q.set_shader_parameter("luz", 0.1)
			q.set_shader_parameter("fuerza", 5.0)
	jug.libre = false
	jug.velocity = Vector3.ZERO
	juego.hud.cine = true
	var cam := Camera3D.new()
	juego.add_child(cam)
	cam.far = jug.cam.far
	cam.fov = jug.cam.fov
	var inicio: Transform3D = jug.cam.global_transform
	var fin := Transform3D(Basis(), _ojo_escena(p) + SOBRE_PASTO).looking_at(p + Vector3(0, 1.3, 0), Vector3.UP)
	cam.global_transform = inicio
	cam.make_current()
	Estado.son3d("ronca", p, 10.0, 0.6)
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(func(k): cam.global_transform = inicio.interpolate_with(fin, k), 0.0, 1.0, 1.3)
	t.parallel().tween_property(cam, "fov", 17.0, 2.6)
	await get_tree().create_timer(4.0, false).timeout
	# da la vuelta y se va
	a.fijo = false
	a.estado = "huye"
	a._espera = 60.0
	await get_tree().create_timer(1.5, false).timeout
	jug.mirar_a(p + Vector3(0, 1.3, 0))
	jug.cam.make_current()
	cam.queue_free()
	juego.hud.cine = false
	jug.libre = true
	_escena = false
	juego.hud.decir("Eso no era un jaguar. Los jaguares no brillan.", 5)
	create_tween().tween_property(juego.sonido, "fondo", 1.0, 5.0)
	juego.guardar()
	await get_tree().create_timer(3.0, false).timeout
	juego.animales.erase(a)
	a.queue_free()

func _encuentro() -> void:
	_escena = true
	var jug = juego.jugador
	jug.libre = false
	jug.velocity = Vector3.ZERO
	var p := _donde_se_vea()
	var a = juego.crear_animal("alfa", p)
	a.fijo = true
	a.mirar(jug.global_position)
	a.animar("idle", 0.8)
	Estado.son3d("ronca", a.global_position, 8.0, 0.7)
	juego.hud.cine = true
	var t := create_tween()
	t.tween_method(func(k): jug.mirar_a(jug.global_position + Vector3(0, 1.5, 0) + (-jug.cam.global_basis.z * Vector3(1, 0, 1)).normalized().slerp((a.global_position + Vector3(0, 1.3, 0) - jug.global_position - Vector3(0, 1.5, 0)).normalized(), k) * 10.0), 0.0, 1.0, 1.1)
	# cámara propia: primero sobre el hombro, luego de cerca
	var cam := Camera3D.new()
	juego.add_child(cam)
	cam.far = jug.cam.far
	var ojos: Vector3 = p + Vector3(0, 1.2, 0)
	var desde := _ojo_escena(p)
	var inicio: Transform3D = jug.cam.global_transform
	var fin := Transform3D(Basis(), desde).looking_at(ojos, Vector3.UP)
	cam.global_transform = inicio
	cam.fov = jug.cam.fov
	cam.make_current()
	var tc := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tc.tween_method(func(k): cam.global_transform = inicio.interpolate_with(fin, k), 0.0, 1.0, 1.4)
	tc.parallel().tween_property(cam, "fov", 40.0, 1.4)
	juego.hud.decir("Ahí estás.", 3)
	await get_tree().create_timer(4.0, false).timeout
	var cerca: Vector3 = p + (desde - p).normalized() * 5.2
	cerca.y = maxf(p.y + 1.0, juego.mundo.altura(cerca.x, cerca.z) + 0.6)
	cam.global_transform = Transform3D(Basis(), cerca).looking_at(ojos, Vector3.UP)
	a.animar("roar", 0.75)
	Estado.son3d("rugido", a.global_position, 8.0)
	await get_tree().create_timer(2.2, false).timeout
	cam.global_transform = fin
	a.fijo = false
	a.estado = "huye"
	a._espera = 60.0
	juego.hud.decir("Pudo matarme. ¿Por qué no lo hizo?", 5)
	await get_tree().create_timer(1.6, false).timeout
	jug.cam.make_current()
	cam.queue_free()
	juego.hud.cine = false
	jug.libre = true
	_escena = false
	_avanzar()
	get_tree().create_timer(9.0, false).timeout.connect(func(): empezar_encargo("leyendas"))
	await get_tree().create_timer(7.0, false).timeout
	juego.animales.erase(a)
	a.queue_free()

func _pelea_final() -> void:
	_escena = true
	_avanzar(true)
	var s: Dictionary = juego.mundo.sitios
	_alfa = juego.crear_animal("alfa", juego.mundo.suelo(s.arena.x + 16, s.arena.z + 12))
	_alfa.fijo = true
	_alfa.mirar(juego.jugador.global_position)
	_alfa.animar("roar", 0.7)
	Estado.son3d("rugido", _alfa.global_position, 9.0)
	juego.jugador.temblar(2.0)
	juego.hud.aviso("CAPÍTULO 4", "El Primero", "tiger-head")
	juego.jefe = _alfa
	juego.hud.jefe = _alfa
	await get_tree().create_timer(1.8, false).timeout
	_escena = false
	if is_instance_valid(_alfa):
		_alfa.jefe = true
		_alfa.fijo = false
		juego.pelea.empezar(_alfa)
		_alfa.estado = "persigue"
		_refuerzos(_alfa)

func _refuerzos(a) -> void:
	for parte in [0.62, 0.32]:
		while is_instance_valid(a) and a.jefe and not a.fijo and a.vida > a.vida_total() * parte:
			await get_tree().create_timer(0.4, false).timeout
		if not is_instance_valid(a) or a.fijo:
			return
		Estado.son3d("rugido", a.global_position, 8.0)
		juego.pelea.momento(a, 1 if parte > 0.5 else 2)

func _final(como: String, u: Dictionary) -> void:
	juego.interactivos.erase(u)
	Estado.partida.final = como
	juego.jugador.libre = false
	Estado.dar("antidoto", -1)
	var carta: bool = "carta" in Estado.partida.encargos_hechos
	if como == "caza":
		Estado.son("critico", 0)
		_alfa.estado = "muerto"
		var l := ["No se defendió.", "Nela abrió los ojos a los dos días.\nMe preguntó cuánto me había costado.", "No supe qué contestarle.", "El río sigue brillando. Cada semana llega alguien nuevo con fiebre,\ny ya no queda nada que darle."]
		l.append("Inés no volvió a llamar." if carta else "La radio sigue encendida. No me atrevo a contestar.")
		juego.hud.escena(l + ["FIN"], _despues)
	else:
		Estado.son("instinto", 0)
		var m = juego.mundo
		var t := create_tween()
		t.tween_method(func(r): m.poner_mancha(Vector3(m.mancha.x, m.mancha.y, r)), m.mancha.z, 1.0, 9.0)
		var l := ["Bajé el arco.", "La luz de su lomo se fue apagando, despacio,\ncomo una brasa bajo la lluvia.", "Al amanecer se levantó, me miró una última vez y se fue hacia los árboles.", "Cuando llegué a casa, el río ya bajaba claro.\nNela tardó todo el invierno en sanar. Pero sanó."]
		l.append("Inés vino en primavera, con la carta de su mamá en el bolsillo.\nTrajo una manta vieja, por si él quería volver a dormir en ella." if carta else "En el pueblo todavía preguntan si lo encontré.\nLes digo que no existe.")
		juego.hud.escena(l + ["FIN"], _despues)

func _despues() -> void:
	if _alfa and is_instance_valid(_alfa):
		juego.animales.erase(_alfa)
		_alfa.queue_free()
	_alfa = null
	if Estado.partida.final == "antidoto":
		_sin_cristales()
		for a in juego.animales.duplicate():
			if a.t.get("mutante", false) and a.ser == null:
				juego.quitar_animal(a)
		juego.manadas.sanar()
	juego.hora = 0.28
	juego.jugador.libre = true
	juego.jugador.vida = Estado.vida_max()
	_avanzar()
	juego.hud.aviso("GRACIAS POR JUGAR", "El valle sigue abierto", "paw-print")

# ---------- nidos ----------
func _danar_nido(n: Dictionary, cuanto: float) -> void:
	n.vida -= cuanto
	juego.salpicar(n.pos + Vector3(0, 1.6, 0), true)
	Estado.son3d("cristal", n.pos, 5.0)
	juego.hud.acierto = 1.0
	var t := create_tween()
	t.tween_property(n.nodo, "scale", Vector3(1.8, 1.6, 1.8), 0.06)
	t.tween_property(n.nodo, "scale", Vector3.ONE * 1.7, 0.2)
	if n.vida > 0:
		return
	_nidos.erase(n)
	Estado.partida.nidos.append(n.i)
	Estado.son3d("rompe_cristal", n.pos, 9.0)
	for k in 5:
		juego.salpicar(n.pos + Vector3(randf_range(-1, 1), randf_range(0.5, 2.5), randf_range(-1, 1)), true)
	n.nodo.queue_free()
	n.luz.queue_free()
	Estado.dar("muestra", 2)
	juego.hud.recogido([["muestra", 2]])
	juego.hud.xp(90, Estado.ganar_xp(90))
	if not Estado.partida.mutacion:
		Estado.partida.mutacion = true
		juego.hud.aviso("MUTACIÓN", "El agua que tragaste despertó. Hay un nuevo camino de habilidades", "dna2")
	if paso() == 10:
		Estado.partida.cuenta = Estado.partida.nidos.size()
		if _nidos.is_empty():
			_avanzar()
			juego.hud.platica([["Inés", "La lectura del agua está bajando. ¡Lo lograste!"], ["Inés", "Ahora el antídoto. Tres muestras y cuatro hierbas azules. Tú decides para quién."]])
		else:
			juego.hud.decir(["Dos más, y el río deja de recibir veneno.", "Uno más."][clampi(Estado.partida.nidos.size() - 1, 0, 1)], 5)

func flecha(a: Vector3, b: Vector3, dano: float) -> bool:
	for n in _nidos:
		var c := Geometry3D.get_closest_point_to_segment(n.pos + Vector3(0, 1.1, 0), a, b)
		if c.distance_to(n.pos + Vector3(0, 1.1, 0)) < 2.2:
			_danar_nido(n, dano)
			return true
	return false

func machete(p: Vector3, dano: float) -> bool:
	for n in _nidos:
		if Vector2(p.x - n.pos.x, p.z - n.pos.z).length() < 3.2:
			_danar_nido(n, dano * 1.5)
			return true
	return false

# ---------- la radio ----------
func _radio(p: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.2)
	l.light_energy = 0.7
	l.omni_range = 2.4
	juego.add_child(l)
	l.global_position = p + Vector3(0, 0.4, 0)
	var u := {"pos": p, "radio": 2.4, "texto": "Usar la radio", "activo": true}
	u["usar"] = func(): _hablar()
	juego.interactivos.append(u)

func ines_habla() -> bool:
	# ya la conoces, y no le has quitado al Primero
	return paso() > 9 and Estado.partida.final != "caza"

func _voz_antena(i: int) -> void:
	if ines_habla():
		juego.hud.platica([["Inés", ["¡Te veo! Bueno, veo un puntito verde. Hola, puntito.", "Mi mamá subió esa antena sola. Tenía miedo a las alturas.", "Desde ahí se escucha el río. Déjame oírlo un momento."][i]]])
	elif Estado.partida.final == "caza":
		juego.hud.platica([["", "La luz cambió a verde. Sé que del otro lado alguien la vio. Nadie dijo nada."]])
	else:
		juego.hud.platica([["Radio", ["...frecuencia de siempre... si alguien...", "...once años... ¿me escuchan?...", "...mamá, soy yo otra vez..."][i]], ["", ["Una voz de mujer, entre la estática. No me oye.", "Otra vez esa voz. Llama a alguien, y nadie contesta.", "Se cortó. Debe haber una radio de verdad en alguna parte."][i]]])

func _hablar() -> void:
	Estado.son("radio", -4)
	var hud = juego.hud
	if paso() < 9:
		hud.decir("Solo estática. Tal vez el cuaderno de la mesa diga algo.", 4)
		return
	if paso() == 9:
		_avanzar()
		Estado.partida.cuenta = Estado.partida.nidos.size()
		# que ningún mutante interrumpa la llamada
		for a in juego.animales:
			if a.vivo() and a.t.get("mutante", false) and a.global_position.distance_to(juego.jugador.global_position) < 30.0:
				a.estado = "huye"
				a._espera = 12.0
		var antenas := hechos("radio")
		var luces := [["Inés", "Entonces fuiste tú. En mi tablero se prendieron luces que llevaban once años apagadas."]] if antenas > 0 else []
		var faltan := _nidos.size()
		var orden: Array = [["Inés", "Son tres. Rómpelos y luego hablamos de para quién es."]]
		if faltan == 0:
			orden = [["Tú", "Había tres nidos. Ya los rompí."], ["Inés", "¿Tú solo? ...Entonces falta el antídoto. Tres muestras y cuatro hierbas azules. Luego hablamos de para quién es."]]
		elif faltan < 3:
			orden = [["Tú", "Ya rompí %s." % ("uno" if faltan == 2 else "dos")], ["Inés", "Entonces %s. Rómpelos y luego hablamos de para quién es." % "quedan dos" if faltan == 2 else "Entonces queda uno. Rómpelo y luego hablamos de para quién es."]]
		# por esto se le oye en todo el valle y no solo junto a la mesa
		orden = orden + [["Inés", "En la mesa debe haber una radio de mano. Llévatela, así te sigo escuchando."]]
		hud.platica([["Radio", "...aquí Inés Montiel, en la frecuencia de siempre. Once años llamando. Si alguien me escucha..."], ["Tú", "Te escucho."], ["Inés", "¿Quién habla? ¿Dónde está mi mamá?"], ["Tú", "Aquí no hay nadie desde hace mucho. Dejó su cuaderno."]] + luces + [["Inés", "...El cachorro que menciona dormía a los pies de mi cama. Yo le puse Primero."], ["Tú", "Mi hermana tiene la fiebre. ¿El antídoto la cura?"], ["Inés", "Sí. Pero alcanza para uno. Y mientras haya nidos, el agua va a seguir enfermando gente."]] + orden, func():
				empezar_encargo("radio")
				empezar_encargo("agua")
				if "oeste" in Estado.partida.notas:
					empezar_encargo("carta"))
		return
	if Estado.partida.final == "caza":
		if Estado.partida.encargos.has("carta"):
			hud.platica([["Tú", "Inés. No cuelgues. Encontré una carta de tu mamá."], ["Tú", "\"Tu cachorro creció. Cuando canto lo que te cantaba a ti, se acuesta y cierra los ojos\"."], ["Inés", "..."], ["Inés", "Gracias por leérmela. No vuelvas a llamar."]])
			cumplir("carta", 0)
		elif "carta" in Estado.partida.encargos_hechos:
			hud.decir("Solo estática. Del otro lado ya no hay nadie.", 5)
		else:
			hud.decir("La luz de la radio parpadea. Es ella. Bajo el volumen.", 5)
		return
	if Estado.partida.encargos.has("carta"):
		hud.platica([["Tú", "Encontré una carta de tu mamá. Dice: \"Inés: el valle es hermoso. Quise que lo vieras y no supe cuidarlo\"."], ["Tú", "\"Tu cachorro creció. Cuando canto lo que te cantaba a ti, se acuesta y cierra los ojos\"."], ["Inés", "..."], ["Inés", "Gracias. Llevaba once años preguntándome si se acordaba de mí."]])
		cumplir("carta", 0)
		return
	if hud.callado():
		var l := ["Si ves zopilotes dando vueltas, hay carne abajo. O problemas.", "Los animales bajan a beber al amanecer y al atardecer. Mi mamá los contaba desde la ventana.", "Cuando un mutante brille en rojo, quítate de enfrente. Eso me lo enseñó Tomás."]
		if paso() == 15 and Estado.partida.final == "antidoto":
			l = ["Ayer lo escuché por la radio. Estaba ronroneando.", "El agua sale limpia. Voy a ir. Esta vez sí voy a ir."]
		hud.platica([["Inés", l[randi() % l.size()]]])

# ---------- encargos ----------
func empezar_encargo(id: String) -> void:
	if Estado.partida.encargos.has(id) or id in Estado.partida.encargos_hechos:
		return
	Estado.partida.encargos[id] = []
	if Estado.partida.sigue == "":
		Estado.partida.sigue = id
	var e: Array = ENCARGOS[id]
	juego.hud.aviso("NUEVO ENCARGO", e[0], e[1])
	if id != "carta":
		juego.hud.platica([["", e[5]]])

func hechos(id: String) -> int:
	return ENCARGOS[id][3] if id in Estado.partida.encargos_hechos else Estado.partida.encargos.get(id, []).size()

func cumplir(id: String, i: int) -> void:
	# marca la parte i de un encargo; al completar todas da el premio
	empezar_encargo(id)
	var l: Array = Estado.partida.encargos.get(id, [])
	if i in l.map(func(x): return int(x)):
		return
	l.append(i)
	for q in _lugares:
		if q.encargo == id and q.i == i:
			q.hecho = true
	var e: Array = ENCARGOS[id]
	juego.hud.xp(45, Estado.ganar_xp(45))
	Estado.son("f_hallazgo", -5)
	if l.size() < e[3]:
		juego.hud.aviso_corto("%s   %d / %d" % [e[0], l.size(), e[3]])
		juego.guardar()
		return
	Estado.partida.encargos.erase(id)
	Estado.partida.encargos_hechos.append(id)
	match id:
		"tomas": Estado.partida.equipo.append("arco_guia")
		"leyendas": Estado.partida.equipo.append("manto")
		"agua": Estado.partida.equipo.append("raiz")
		"cueva": Estado.partida.equipo.append("mano")
		"ruinas": Estado.partida.equipo.append("concha")
		"pantano": Estado.partida.equipo.append("claro")
		"carta": Estado.ganar_xp(105)
	Estado.partida.puntos += 1
	juego.hud.aviso("ENCARGO CUMPLIDO", e[0], e[1])
	juego.hud.aviso("RECOMPENSA", e[4], "upgrade")
	if id == "radio":
		if ines_habla():
			juego.hud.platica([["Inés", "Puedo ver el valle entero. Es... es como en las fotos de mi mamá."], ["Inés", "Te voy marcando las manadas en el mapa."]])
	if Estado.partida.sigue == id:
		Estado.partida.sigue = ""
		for k in Estado.partida.encargos:
			Estado.partida.sigue = k
			break
	Estado.cambio.emit()
	juego.guardar()

func _hecho(id: String, i: int) -> bool:
	return id in Estado.partida.encargos_hechos or i in Estado.partida.encargos.get(id, []).map(func(x): return int(x))

func _lugar(id: String, i: int, p: Vector3, texto: String, usar: Callable, radio := 2.6) -> Dictionary:
	var q := {"encargo": id, "i": i, "pos": p, "hecho": _hecho(id, i), "ser": null, "animal": null}
	if not q.hecho and texto != "":
		var u := {"pos": p, "radio": radio, "texto": texto, "activo": true}
		u["usar"] = func():
			juego.interactivos.erase(u)
			usar.call(q)
		juego.interactivos.append(u)
	_lugares.append(q)
	return q

func _luz(p: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	juego.add_child(l)
	l.global_position = p
	return l

func _poner_encargos() -> void:
	var m = juego.mundo
	# el camino de Tomás, hacia el oeste
	var ct := [m.seco(-95, 70), m.seco(-165, 40), m.seco(-235, 85), m.seco(-255, 15)]
	for i in 4:
		var p: Vector3 = ct[i]
		var o: Node3D = Modelo.objeto(juego, [["rama"], ["fogata_piedras"], ["tronco"], ["lona", "palos"]][i])
		o.global_position = p + Vector3(0, 0.02, 0) + (Vector3(1.4, 0, -1.0) if i == 3 else Vector3.ZERO)
		var luz := _luz(p + Vector3(0, 0.7, 0), Color(1, 0.8, 0.45), 0.8 if not _hecho("tomas", i) else 0.0, 3.0)
		_lugar("tomas", i, p, ["Examinar la cuerda", "Examinar la fogata", "Leer la marca", "Acercarte"][i], func(_q):
			luz.light_energy = 0.0
			Estado.partida.notas.append("tomas%d" % (i + 1))
			juego.hud.leer(NOTAS["tomas%d" % (i + 1)][0], NOTAS["tomas%d" % (i + 1)][1])
			cumplir("tomas", i))
	# antenas repetidoras
	var ca := [m.seco(-330, -240), m.seco(370, -170), m.seco(-190, 330)]
	for i in 3:
		var p: Vector3 = ca[i]
		var a := Modelo.objeto(juego, ["antena"], true)
		a.global_position = p + Vector3(1.6, -0.2, 0)
		var on := _hecho("radio", i)
		var luz := _luz(p + Vector3(1.6, 8.6, 0), Color(1, 0.25, 0.15) if not on else Color(0.4, 1, 0.6), 3.0, 14.0)
		_lugar("radio", i, p, "Encender la antena", func(_q):
			luz.light_color = Color(0.4, 1, 0.6)
			Estado.son("radio", -2)
			revelar(p, 250.0)
			_voz_antena(i)
			cumplir("radio", i), 3.4)
	# barriles que gotean
	var cb := [Vector2(125, 110), Vector2(190, 330), Vector2(330, 120), Vector2(70, 250)]
	for i in 4:
		var p: Vector3 = _orilla_cerca(cb[i])
		var ba := Modelo.objeto(juego, ["barril"], true)
		ba.global_position = p + Vector3(0, 0.25, 0)
		ba.rotation = Vector3(PI / 2, i * 1.3, 0)
		var luz := _luz(p + Vector3(0, 0.8, 0), Color(0.6, 0.2, 1.0), 2.5 if not _hecho("agua", i) else 0.0, 7.0)
		_lugar("agua", i, p, "Cerrar el barril", func(_q):
			luz.light_energy = 0.0
			ba.rotation = Vector3(0, i * 1.3, 0)
			ba.global_position = p
			Estado.son("clava1", -2)
			cumplir("agua", i))
	# animales atrapados
	var cj := [["cria", m.seco(40, -215)], ["ocelote", m.seco(-120, -190)], ["cria_carpincho", m.seco(-70, 170)], ["jaguar", m.seco(-280, -90)]]
	for i in 4:
		var p: Vector3 = cj[i][1]
		if not _hecho("trampas", i):
			Modelo.objeto(juego, ["trampa"]).global_position = p + Vector3(0, 0.03, 0)
		var q := _lugar("trampas", i, p, "Liberar", func(q):
			if q.animal:
				q.animal.fijo = false
				q.animal.t = q.animal.t.duplicate()
				q.animal.t.erase("dano")
				q.animal.estado = "huye"
				q.animal._espera = 4.0
				var a = q.animal
				get_tree().create_timer(14.0, false).timeout.connect(func():
					if is_instance_valid(a) and a in juego.animales and a.estado != "muerto":
						juego.quitar_animal(a))
			Estado.son("clava", -2)
			if i == 3:
				juego.hud.decir("Me miró. No atacó. Creo que entendió.", 5)
			cumplir("trampas", i))
		q.que = cj[i][0]
	# leyendas
	var cl := [["corona", m.seco(-375, -40)], ["sombra", m.seco(-110, 385)], ["abuelo", _orilla_cerca(Vector2(-300, 165))]]
	for i in 3:
		var q := _lugar("leyendas", i, cl[i][1], "", Callable())
		if not q.hecho:
			q.ser = juego.manadas.agregar(cl[i][0], cl[i][1])
			q.ser.unico = true

func _orilla_cerca(c: Vector2) -> Vector3:
	var m = juego.mundo
	for k in 900:
		var a := k * 2.4
		var r := sqrt(k) * 4.0
		var h: float = m.altura(c.x + cos(a) * r, c.y + sin(a) * r)
		if h > 0.3 and h < 0.8:
			return Vector3(c.x + cos(a) * r, h, c.y + sin(a) * r)
	return m.suelo(c.x, c.y)

func _leyenda(a) -> void:
	cumplir("leyendas", ["corona", "sombra", "abuelo"].find(a.tipo))
	juego.hud.aviso("LEYENDA", a.t.nombre, "tiger-head")

func muestras() -> Array:
	return _cueva.muestras() + _ruinas.muestras() + _pantano.muestras()

func leer_nota(id: String) -> void:
	if not id in Estado.partida.notas:
		Estado.partida.notas.append(id)
		juego.hud.xp(25, Estado.ganar_xp(25))
	juego.hud.leer(NOTAS[id][0], NOTAS[id][1])

func _ver_encargos(j: Vector3) -> void:
	if paso() > 2 and not _escena and _cueva.global_position.distance_to(j) < 13.0:
		empezar_encargo("cueva")
	if paso() > 2 and not _escena and _ruinas.global_position.distance_to(j) < 19.0:
		empezar_encargo("ruinas")
	if paso() > 2 and not _escena and _pantano.global_position.distance_to(j) < 24.0:
		empezar_encargo("pantano")
	for q in _lugares:
		if q.hecho or q.encargo != "trampas":
			continue
		var d: float = q.pos.distance_to(j)
		if q.animal == null and d < 46.0:
			q.animal = juego.crear_animal(q.que, q.pos)
			q.animal.fijo = true
			q.animal.casa = q.pos
			q.animal.animar("attack", 0.45)
		elif q.animal != null and d > 70.0:
			juego.quitar_animal(q.animal)
			q.animal = null
		if d < 15.0 and not Estado.partida.encargos.has("trampas") and paso() > 2:
			empezar_encargo("trampas")
	if Engine.get_process_frames() % 40 == 0:
		revelar(j, 62.0)

# ---------- mapa que se va descubriendo ----------
const LADO_MAPA := 32
var _desc := {}
var tex_niebla: ImageTexture

func revelar(p: Vector3, radio: float) -> void:
	if _desc.is_empty():
		for k in Estado.partida.descubierto:
			_desc[int(k)] = true
	var nuevo := tex_niebla == null
	var c := TAM_MAPA / LADO_MAPA
	for j in LADO_MAPA:
		for i in LADO_MAPA:
			var k := j * LADO_MAPA + i
			if not _desc.has(k) and Vector2((i + 0.5) * c - 512 - p.x, (j + 0.5) * c - 512 - p.z).length() < radio:
				_desc[k] = true
				Estado.partida.descubierto.append(k)
				nuevo = true
	if nuevo:
		var im := Image.create(LADO_MAPA, LADO_MAPA, false, Image.FORMAT_RGBA8)
		for k in LADO_MAPA * LADO_MAPA:
			im.set_pixel(k % LADO_MAPA, k / LADO_MAPA, Color(0.05, 0.045, 0.035, 0.0 if _desc.has(k) else 0.94))
		tex_niebla = ImageTexture.create_from_image(im)
const TAM_MAPA := 1024.0

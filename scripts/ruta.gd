extends RefCounted
# Por dónde ir a pie: la brújula guía por tierra y cruza el agua por donde menos se nada.
# Cuadros de 4 m sobre todo el valle; se arma una vez, al cargar

const C := 4
const PIE := 26.0        # a qué distancia adelante se pone la marca
const HONDO := -1.05     # desde aquí se nada
const PARADO := 1.1      # inclinación que ya no se sube; el cazador aguanta 1.19
const VUELTAS := 40
const CERCA := 15        # cuadros de holgura al corregir un pedazo

var mundo
var _g := AStarGrid2D.new()
var _rutas := {}         # quién pregunta -> {"meta", "l", "t"}
var _bultos := []        # lo que estorba y no es árbol: nidos, la estación, la cueva. Vector3(x, z, radio)
var _tramos := {}        # [de, a] -> si hay que trepar; el terreno no cambia, así que se mide una vez

func preparar(m, caimanes: Array, bultos: Array) -> void:
	mundo = m
	_bultos = bultos
	var n := int(m.TAM) / C
	_g.region = Rect2i(0, 0, n, n)
	_g.cell_size = Vector2(C, C)
	_g.offset = Vector2.ONE * (C - m.TAM) / 2.0
	_g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_g.update()
	var paso := int(m.PASO)
	var ancho: int = m.N
	var alt: PackedFloat32Array = m.alturas
	for z in n:
		for x in n:
			var hondo := 0
			var bajo := 0
			var sube := 0.0
			for k in 2:
				for q in 2:
					var i := (z * C / paso + k) * ancho + x * C / paso + q
					var h := alt[i]
					if h < HONDO:
						hondo += 1
					elif h < 0.0:
						bajo += 1
					sube = maxf(sube, Vector2(alt[i + 1] - h, alt[i + ancho] - h).length())
			# las cuestas se evitan; lo que de plano no se puede subir lo quita _repasar
			_g.set_point_weight_scale(Vector2i(x, z), 1.0 + hondo * 25.0 + bajo * 0.5 + maxf(0.0, sube - 0.7) * 30.0)
	# árboles y rocas: el cuadro donde están se rodea
	for l in m.troncos.values():
		for t in l:
			if t.z > 0.2:
				var r: float = t.z + 0.5
				var de := _celda(Vector3(t.x - r, 0, t.y - r))
				var a := _celda(Vector3(t.x + r, 0, t.y + r))
				for z in range(de.y, a.y + 1):
					for x in range(de.x, a.x + 1):
						var c := Vector2i(x, z)
						# lo grande tapa el cuadro entero; un tronco solo estorba
						var tapa: bool = (_g.offset + Vector2(c) * C).distance_to(Vector2(t.x, t.y)) < r
						_g.set_point_weight_scale(c, _g.get_point_weight_scale(c) + (60.0 if tapa and t.z > 1.5 else 4.0))
	for t in bultos:
		var de := _celda(Vector3(t.x - t.z, 0, t.y - t.z))
		var a := _celda(Vector3(t.x + t.z, 0, t.y + t.z))
		for z in range(de.y, a.y + 1):
			for x in range(de.x, a.x + 1):
				if (_g.offset + Vector2(x, z) * C).distance_to(Vector2(t.x, t.y)) < t.z + 1.5:
					_g.set_point_weight_scale(Vector2i(x, z), _g.get_point_weight_scale(Vector2i(x, z)) + 60.0)
	# por donde viven caimanes no conviene ni mojarse
	for p in caimanes:
		var o := _celda(p)
		for z in range(-8, 9):
			for x in range(-8, 9):
				var c := o + Vector2i(x, z)
				if _g.region.has_point(c) and Vector2(x, z).length() < 8.8 and m.altura(_g.offset.x + c.x * C, _g.offset.y + c.y * C) < -0.3:
					_g.set_point_weight_scale(c, _g.get_point_weight_scale(c) + 120.0)

func _celda(p: Vector3) -> Vector2i:
	return Vector2i((Vector2(p.x, p.z) - _g.offset + Vector2.ONE * C / 2.0) / C).clamp(Vector2i.ZERO, _g.region.size - Vector2i.ONE)

func _trepa(a: Vector2, b: Vector2) -> bool:
	# de a hacia b hay que subir por una cara más parada de lo que aguanta el cazador (50 grados). Bajarla sí se puede
	var dir := (b - a).normalized()
	var n := ceili(a.distance_to(b))
	for k in n:
		for lado in [0.0, 0.6, -0.6]:
			# a los lados también: con el hombro contra una pared no se avanza
			var p: Vector2 = a.lerp(b, (k + 0.5) / n) + dir.orthogonal() * lado
			var h: float = mundo.altura(p.x, p.y)
			if h < HONDO:
				break
			var g := Vector2(mundo.altura(p.x + 0.1, p.y) - h, mundo.altura(p.x, p.y + 0.1) - h) * 10.0
			if g.length() > PARADO and g.dot(dir) > 0.15:
				return true
	return false

func _repasar(r: Dictionary, j: Vector3, meta: Vector3) -> void:
	# si el camino sube por donde no se puede, cierra esos cuadros para este viaje y busca otro. Una vuelta por llamada, para no frenar el juego
	var l: PackedVector2Array = r.l
	var primero := -1
	var ultimo := -1
	var malos := 0
	for k in l.size() - 1:
		var tramo := [l[k], l[k + 1]]
		if not _tramos.has(tramo):
			_tramos[tramo] = _trepa(l[k], l[k + 1])
		if _tramos[tramo]:
			malos += 1
			for q in [l[k], l[k + 1]]:
				var c := _celda(Vector3(q.x, 0, q.y))
				if k > 0 and k < l.size() - 2 or q == l[k + 1] and k == 0 or q == l[k] and k > 0:
					# cada vez que reincide pesa más, hasta que rodear nadando salga mejor
					r.cierra[c] = minf(r.cierra.get(c, 100.0) * 4.0, 6400.0)
			if primero < 0:
				primero = k
			if k - primero < CERCA:
				ultimo = k + 1
	r.vueltas += 1
	if malos < r.malos:
		r.malos = malos
		r.mejor = l
	r.listo = r.vueltas >= VUELTAS or primero < 0 and (r.entero or r.cierra.is_empty())
	if r.listo and malos > r.malos:
		# hay lugares a los que solo se llega por una cuesta difícil: se queda con el camino menos malo
		r.l = r.mejor
		r.i = 0
		r.va = 0
		return
	if primero < 0:
		if not r.listo:
			# corregidos los pedazos, una búsqueda completa quita las vueltas de más
			r.entero = true
			r.l = camino(j, meta, r.cierra)
			r.i = 0
			r.va = 0
		return
	# solo se vuelve a buscar el pedazo malo, con holgura a los lados: buscar el viaje entero cada vez se notaría
	var de := maxi(0, primero - CERCA)
	var a := mini(l.size() - 1, ultimo + CERCA)
	var medio := camino(Vector3(l[de].x, 0, l[de].y), Vector3(l[a].x, 0, l[a].y), r.cierra)
	r.l = _sin_lazos(l.slice(0, de) + medio + l.slice(a + 1))
	r.i = mini(r.i, de)
	r.va = r.i

func _sin_lazos(l: PackedVector2Array) -> PackedVector2Array:
	# si pasa dos veces por el mismo cuadro, lo de en medio sobra
	var sale := PackedVector2Array()
	var visto := {}
	for p in l:
		if visto.has(p):
			for q in sale.slice(visto[p] + 1):
				visto.erase(q)
			sale.resize(visto[p] + 1)
		else:
			visto[p] = sale.size()
			sale.append(p)
	return sale

func camino(a: Vector3, b: Vector3, cierra := {}) -> PackedVector2Array:
	var antes := {}
	for c in cierra:
		antes[c] = _g.get_point_weight_scale(c)
		_g.set_point_weight_scale(c, antes[c] + cierra[c])
	var l := _g.get_point_path(_celda(a), _celda(b))
	for c in antes:
		_g.set_point_weight_scale(c, antes[c])
	if l.size() > 1:
		l[0] = Vector2(a.x, a.z)
		l[-1] = Vector2(b.x, b.z)
	return l

func despejado(a: Vector2, b: Vector2) -> bool:
	# en línea recta no hay que nadar, trepar ni topar con un árbol o una roca
	for t in _bultos:
		if Geometry2D.get_closest_point_to_segment(Vector2(t.x, t.y), a, b).distance_to(Vector2(t.x, t.y)) < t.z:
			return false
	var n := ceili(a.distance_to(b) / 2.0)
	var antes: float = mundo.altura(a.x, a.y)
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		var h: float = mundo.altura(p.x, p.y)
		if h < HONDO or absf(h - antes) > 1.7 or mundo.normal(p.x, p.y).y < 0.78:
			return false
		for t in mundo.troncos.get(Vector2i(floori(p.x / 16.0), floori(p.y / 16.0)), []):
			if Vector2(p.x - t.x, p.y - t.y).length() < t.z + 0.5:
				return false
		antes = h
	return not _trepa(a, b)

func hacia(quien: String, j: Vector3, meta: Vector3) -> Array:
	# [a dónde apunta la brújula, metros que faltan por ese camino]
	var a := Vector2(j.x, j.z)
	var b := Vector2(meta.x, meta.z)
	var recto := a.distance_to(b)
	var r: Dictionary = _rutas.get(quien, {})
	var ya := Engine.get_physics_frames()
	# cinco veces por segundo basta
	if r.has("sale") and ya - r.sale_t < 12 and r.meta.distance_to(b) < 0.5:
		return r.sale
	if r.is_empty() or r.meta.distance_to(b) > 24.0 or r.lejos and ya - r.t > 90:
		# al volver a calcular el mismo viaje se acuerda de lo que ya encontró cerrado
		var cierra: Dictionary = r.cierra if r.has("cierra") and r.meta.distance_to(b) <= 24.0 else {}
		r = {"meta": b, "l": camino(j, meta, cierra), "t": ya, "lejos": false, "cierra": cierra, "vueltas": 0, "listo": false, "entero": false, "i": 0, "va": 0, "malos": 99999, "mejor": null}
		_rutas[quien] = r
	elif not r.listo:
		_repasar(r, j, meta)
	var l: PackedVector2Array = r.l
	r.sale_t = ya
	if l.size() < 2 or recto < 6.0 or recto < PIE and despejado(a, b):
		r.sale = [meta, recto]
		return r.sale
	# por dónde va. Un punto cercano no cuenta si queda del otro lado de una pared: el camino a veces da la vuelta a un cerro
	var i := 0
	var md := 1e9
	for k in range(maxi(0, r.i - 4), mini(l.size(), maxi(r.i + 12, r.va + 3))):
		var d := l[k].distance_squared_to(a)
		if d <= md and (k <= r.i + 1 or not _trepa(a, l[k])):
			md = d
			i = k
	r.i = i
	r.lejos = md > 400.0
	var falta := 0.0
	for k in range(i, l.size() - 1):
		falta += l[k].distance_to(l[k + 1])
	falta += sqrt(md)
	# lo más adelante que se alcanza sin nadar ni trepar; si nada está despejado, unos pasos más del camino
	var va := i
	while va < l.size() - 1 and (va == i or l[va].distance_to(a) < 6.0):
		va += 1
	for k in range(va, l.size()):
		if l[k].distance_to(a) > PIE:
			break
		if despejado(a, l[k]):
			va = k
	r.va = va
	r.sale = [Vector3(l[va].x, mundo.altura(l[va].x, l[va].y), l[va].y), maxf(falta, recto)]
	return r.sale

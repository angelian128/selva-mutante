extends RefCounted
# Por dónde ir a pie: la brújula guía por tierra y cruza el agua por donde menos se nada.
# Cuadros de 4 m sobre todo el valle; se arma una vez, al cargar

const C := 4
const PIE := 26.0        # a qué distancia adelante se pone la marca
const HONDO := -1.05     # desde aquí se nada

var mundo
var _g := AStarGrid2D.new()
var _rutas := {}         # quién pregunta -> {"meta", "l", "t"}

func preparar(m, caimanes: Array) -> void:
	mundo = m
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
			# las cuestas se evitan, y desde 40 grados se rodean: el cazador sube hasta 50
			_g.set_point_weight_scale(Vector2i(x, z), 1.0 + hondo * 25.0 + bajo * 0.5 + maxf(0.0, sube - 1.0) * 14.0 + (60.0 if sube > 1.7 else 0.0))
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

func camino(a: Vector3, b: Vector3) -> PackedVector2Array:
	var l := _g.get_point_path(_celda(a), _celda(b))
	if l.size() > 1:
		l[0] = Vector2(a.x, a.z)
		l[-1] = Vector2(b.x, b.z)
	return l

func despejado(a: Vector2, b: Vector2) -> bool:
	# en línea recta no hay que nadar, trepar ni topar con un árbol o una roca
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
	return true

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
		r = {"meta": b, "l": camino(j, meta), "t": ya, "lejos": false}
		_rutas[quien] = r
	var l: PackedVector2Array = r.l
	r.sale_t = ya
	if l.size() < 2 or recto < PIE:
		r.sale = [meta, recto]
		return r.sale
	# el tramo más cercano; buscar entre unas decenas de puntos no cuesta
	var i := 0
	var md := 1e9
	for k in l.size():
		var d := l[k].distance_squared_to(a)
		if d <= md:
			md = d
			i = k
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
	r.sale = [Vector3(l[va].x, mundo.altura(l[va].x, l[va].y), l[va].y), maxf(falta, recto)]
	return r.sale

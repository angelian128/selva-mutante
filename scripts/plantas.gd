class_name Plantas
# Árboles y palmas hechos por código con hojas fotografiadas; el resto viene de Poly Haven

static var _mats := {}
static var perchas := {}  # semilla -> puntos sobre las ramas donde se puede parar un ave o un mono

static func hojas(textura: String, copa := 0.0, viento := 1.0, tinte := Color.WHITE, luz := 0.0) -> ShaderMaterial:
	var clave := "%s_%s_%s_%s" % [textura, copa, viento, tinte]
	if not _mats.has(clave):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/hojas.gdshader")
		m.set_shader_parameter("tex", load("res://" + textura))
		m.set_shader_parameter("copa", copa)
		m.set_shader_parameter("viento", viento)
		m.set_shader_parameter("tinte", tinte)
		m.set_shader_parameter("luz", luz)
		m.set_shader_parameter("apaga", 1.0 if Estado.movil else 0.0)
		var nr := "res://" + textura.replace(".webp", "_n.webp")
		if textura.begins_with("plantas/") and not Estado.movil and ResourceLoader.exists(nr):
			m.set_shader_parameter("relieve", load(nr))
			m.set_shader_parameter("con_relieve", 1.0)
		_mats[clave] = m
	return _mats[clave]

static func mancha(v: Vector3) -> void:
	for k in _mats:
		if _mats[k] is ShaderMaterial:
			_mats[k].set_shader_parameter("mancha", v)

static func corteza(c := Color(0.62, 0.55, 0.47), textura := "corteza") -> StandardMaterial3D:
	var clave := "%s%s" % [textura, c]
	if not _mats.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.albedo_texture = load("res://texturas/%s.webp" % textura)
		m.normal_enabled = true
		m.normal_scale = 1.4
		m.normal_texture = load("res://texturas/%s_n.webp" % textura)
		m.roughness = 0.95
		_mats[clave] = m
	return _mats[clave]

static func _tubo(st: SurfaceTool, pts: Array, radios: Array, lados: int, aletas := 0, fase := 0.0, vuelo := 1.7) -> void:
	var filas := []
	var largo := 0.0
	for i in pts.size():
		var dir: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := dir.cross(Vector3(0.13, 0.05, 1)).normalized()
		var y := dir.cross(x)
		if i > 0:
			largo += pts[i].distance_to(pts[i - 1])
		var fila := []
		for k in lados + 1:
			var a := TAU * k / lados
			var r: float = radios[i]
			if aletas > 0:
				r *= 1.0 + vuelo * exp(-maxf(pts[i].y, 0.0) * 0.95) * pow(absf(cos(a * aletas / 2.0 + fase)), 3.0)
			var n := x * cos(a) + y * sin(a)
			fila.append([pts[i] + n * r, n, Vector2(float(k) / lados * maxf(1.0, roundf(radios[0] * TAU * 0.6)), largo * 0.6)])
			if i > 0:
				# el largo se mide sobre la pared, no por el centro: en las raíces abiertas la corteza ya no se estira
				fila[k][2].y = filas[i - 1][k][2].y + fila[k][0].distance_to(filas[i - 1][k][0]) * 0.6
		if aletas > 0:
			for k in lados + 1:
				# la cara de cada raíz mira hacia donde de verdad está inclinada
				var t: Vector3 = fila[(k + 1) % lados][0] - fila[posmod(k - 1, lados)][0]
				fila[k][1] = (fila[k][1] * 0.35 + t.cross(dir).normalized() * signf(t.cross(dir).dot(fila[k][1])) * 0.65).normalized()
		filas.append(fila)
	for i in filas.size() - 1:
		for k in lados:
			for q in [[i, k], [i + 1, k], [i, k + 1], [i, k + 1], [i + 1, k], [i + 1, k + 1]]:
				var v: Array = filas[q[0]][q[1]]
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])

static func _racimo(st: SurfaceTool, p: Vector3, n: Vector3, tam: float, tipo: int, sombra: float, normal: Vector3, r: RandomNumberGenerator) -> void:
	var u := n.cross(Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5)).normalized() * tam
	var w := n.cross(u)
	var o := Vector2((tipo % 2) * 0.5, (tipo / 2) * 0.5)
	st.set_color(Color(sombra, sombra, sombra))
	for q in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
		st.set_normal(normal)
		st.set_uv(o + Vector2(q[0] * 0.24 + 0.25, q[1] * 0.24 + 0.25))
		# se curva un poco hacia abajo en las orillas
		st.add_vertex(p + u * q[0] + w * q[1])

# Las seis especies del juego, de a0 a a5: [alto, tipo]. Si cambia una, se vuelven a sacar las fotos lejanas (fotos_arbol.gd)
enum {COMUN, LISO, MATAPALO, GUARUMO, CEIBA}
const ESPECIES := [[17.0, COMUN], [18.0, MATAPALO], [14.0, LISO], [25.0, COMUN], [15.0, GUARUMO], [24.0, CEIBA]]
const TINTES := [Color(0.78, 0.95, 0.62), Color(1.0, 1.0, 0.62), Color(0.66, 0.86, 0.56), Color(0.98, 1.08, 0.72), Color(0.84, 1.0, 0.6)]
const RAMITAS := [[0, 1], [1, 3], [0, 2], [2, 2], [1, 1]]  # cuáles dos dibujos de racimos.webp usa cada tipo
const CORTEZAS := [Color(0.66, 0.58, 0.5), Color(0.66, 0.58, 0.5), Color(0.6, 0.55, 0.49), Color(0.86, 0.84, 0.78), Color(0.76, 0.73, 0.66)]

static func especie(k: int, lod: int) -> ArrayMesh:
	return arbol(k * 31 + 5, ESPECIES[k][0], ESPECIES[k][1], lod)

# Cómo se abren las ramas de los árboles con silueta propia: por cada rama, [altura en el tronco, largo, cuánto sube, tamaño de la copa]
static func _porte(tipo: int, b: int, r: RandomNumberGenerator) -> Array:
	match tipo:
		CEIBA: # tronco limpio y un paraguas ancho hasta arriba
			return [0.80 + 0.025 * b, r.randf_range(0.27, 0.36), r.randf_range(0.18, 0.34), r.randf_range(0.105, 0.14)]
		GUARUMO: # candelabro: pocas ramas desnudas que terminan en un plato de hojas
			return [0.56 + 0.065 * b, 0.27 - 0.022 * b, 0.75, 0.105]
	# matapalo: ramas bajas y muy tendidas, copa ancha
	return [0.44 + 0.065 * b, r.randf_range(0.31, 0.42) * (1.0 - 0.055 * b), r.randf_range(0.28, 0.45), r.randf_range(0.14, 0.18)]

static func arbol(semilla: int, alto: float, tipo: int, lod: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	var rad := []
	var inc := Vector3(r.randf_range(-0.12, 0.12), 0, r.randf_range(-0.12, 0.12))
	var seg: int = [12, 6, 4][lod]
	var grueso := alto * r.randf_range(0.020, 0.028)
	match tipo:
		MATAPALO: grueso = alto * 0.031
		GUARUMO: grueso = alto * 0.0125
		CEIBA:
			grueso = alto * 0.024
			inc *= 0.4
	for i in seg + 1:
		var t := pow(float(i) / seg, 1.35)
		pts.append(Vector3(inc.x * alto * t * t + sin(t * 5.0 + semilla) * 0.25 * t, alto * 0.86 * t - 0.6, inc.z * alto * t * t + cos(t * 4.0 + semilla) * 0.25 * t))
		rad.append(grueso * (1.0 - 0.68 * t))
	_tubo(st, pts, rad, [18, 8, 5][lod], {LISO: 0, GUARUMO: 0, CEIBA: 4}.get(tipo, 5), r.randf() * 3.0, 2.5 if tipo == CEIBA else 1.7)
	var copas := []
	var ramas_ := []
	var ramas := r.randi_range(6, 9)
	var propio := tipo >= MATAPALO
	if propio:
		ramas = {MATAPALO: 7, GUARUMO: 6, CEIBA: 7}[tipo]
	for b in ramas:
		var t := lerpf(0.52, 0.98, float(b) / (ramas - 1))
		var a := b * 2.4 + r.randf_range(-0.4, 0.4)
		var i0 := clampf(t, 0, 0.999) * seg
		var base: Vector3 = pts[int(i0)].lerp(pts[int(i0) + 1], i0 - int(i0))
		var l := alto * lerpf(0.34, 0.16, float(b) / (ramas - 1)) * r.randf_range(0.8, 1.15)
		var fin := base + Vector3(cos(a), r.randf_range(0.35, 0.65), sin(a)) * l
		var copa := 0.0
		if propio:
			var q := _porte(tipo, b, r)
			i0 = q[0] * seg
			base = pts[int(i0)].lerp(pts[int(i0) + 1], i0 - int(i0))
			l = alto * q[1]
			fin = base + Vector3(cos(a), q[2], sin(a)) * l
			copa = alto * q[3]
		if lod < 2:
			var medio := base.lerp(fin, 0.5) + Vector3(0, (-0.22 if tipo == GUARUMO else -0.12) * l, 0)
			ramas_.append(medio + Vector3(0, grueso * 0.2, 0))
			_tubo(st, [base, medio, fin], [grueso * 0.30, grueso * 0.2, grueso * 0.08] if tipo != GUARUMO else [grueso * 0.55, grueso * 0.45, grueso * 0.3], [7, 5][lod])
			if tipo == MATAPALO and b < 5:
				# raíces que bajan de las ramas y se vuelven troncos delgados
				var baja := base.lerp(medio, 0.75 + 0.12 * (b % 3))
				var pie := Vector3(baja.x * 0.86, -0.6, baja.z * 0.86)
				_tubo(st, [baja, baja.lerp(pie, 0.5) + Vector3(sin(b * 2.0), 0, cos(b * 2.0)) * 0.18, pie], [grueso * 0.08, grueso * 0.11, grueso * 0.17], [6, 4][lod])
		copas.append([fin, copa if propio else alto * r.randf_range(0.125, 0.185)])
	copas.append([pts[-1] + Vector3(0, alto * 0.05, 0), alto * {GUARUMO: 0.115, CEIBA: 0.15}.get(tipo, 0.19)])
	if lod < 2:
		perchas[semilla] = ramas_.slice(0, 5)
	st.generate_tangents()
	var malla := st.commit()
	malla.surface_set_material(0, corteza(CORTEZAS[tipo]))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var centro := Vector3.ZERO
	for c in copas:
		centro += c[0]
	centro /= copas.size()
	# en el celular las copas cercanas llevan más racimos y más chicos: con pocos y grandes se veían como parches
	var por: int = [58, 32 if Estado.movil else 20, 12 if Estado.movil else 8][lod]
	var tam: float = alto * [0.042, 0.056 if Estado.movil else 0.068, 0.094 if Estado.movil else 0.112][lod]
	if tipo == GUARUMO:
		_platos(st, copas, tam, por / 2, r)
		copas = []
	var plano := 0.40 if tipo == CEIBA else 0.62
	for c in copas:
		for k in por:
			var d := Vector3(r.randfn(), r.randfn() * 0.62, r.randfn()).normalized()
			var rr: float = c[1] * pow(r.randf(), 0.35)
			var p: Vector3 = c[0] + Vector3(d.x, d.y * plano, d.z) * rr
			var fuera := (p - centro).normalized()
			var ao := clampf(0.42 + 0.5 * (rr / c[1]) * (0.55 + 0.45 * d.y) + 0.25 * fuera.y, 0.25, 1.15)
			var n := (d + Vector3(r.randf_range(-0.8, 0.8), r.randf_range(-0.2, 1.0), r.randf_range(-0.8, 0.8))).normalized()
			_racimo(st, p, n, tam * r.randf_range(0.75, 1.3), RAMITAS[tipo][r.randi() % 2], ao, (d * 0.55 + fuera * 0.6 + Vector3(0, 0.45, 0)).normalized(), r)
	# lianas que cuelgan
	if (lod == 0 and tipo != GUARUMO) or (lod == 1 and tipo == MATAPALO and Estado.movil):
		for k in 7 if lod == 0 else 4:
			var c: Array = copas[r.randi() % copas.size()]
			var arriba: Vector3 = c[0] + Vector3(r.randf_range(-1, 1), -0.2, r.randf_range(-1, 1)) * c[1] * 0.6
			var largo := r.randf_range(0.25, 0.6) * arriba.y
			for q in int(largo / 0.5):
				_racimo(st, arriba - Vector3(sin(q * 0.4) * 0.15, q * 0.5, 0), Vector3(r.randf() - 0.5, 0.15, r.randf() - 0.5).normalized(), 0.3, 0, 0.6, Vector3(0.3, 0.7, 0.3).normalized(), r)
	st.commit(malla)
	malla.surface_set_material(1, hojas("texturas/racimos.webp", 1.0, 0.45, TINTES[tipo]))
	return malla

# hojas grandes en rueda, un plato por rama: es lo que hace distinto al guarumo de lejos
static func _platos(st: SurfaceTool, copas: Array, tam: float, por: int, r: RandomNumberGenerator) -> void:
	for c in copas:
		for k in por:
			var a := k * 2.4 + r.randf_range(-0.2, 0.2)
			var lejos_ := sqrt((k + 0.5) / por)
			var fuera := Vector3(cos(a), 0, sin(a))
			var p: Vector3 = c[0] + fuera * c[1] * lejos_ + Vector3(0, c[1] * (0.32 - 0.5 * lejos_ * lejos_), 0)
			var n := (Vector3.UP + fuera * (0.25 + 0.75 * lejos_) + Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))).normalized()
			_racimo(st, p, n, tam * r.randf_range(0.95, 1.3), 2, 0.62 + 0.4 * lejos_, (n + Vector3.UP * 0.4).normalized(), r)

static func arbusto() -> ArrayMesh:
	# mata redonda de un metro de radio, con los mismos racimos de las copas
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 22:
		var a := k * 2.4
		var sube := (k + 0.5) / 22.0
		var d := Vector3(cos(a) * sqrt(1.0 - sube * sube), sube, sin(a) * sqrt(1.0 - sube * sube))
		var p := d * Vector3(0.8, 0.72, 0.8) * r.randf_range(0.75, 1.1) + Vector3(0, 0.12, 0)
		var n := (d + Vector3(r.randf_range(-0.6, 0.6), r.randf_range(0.0, 0.7), r.randf_range(-0.6, 0.6))).normalized()
		_racimo(st, p, n, r.randf_range(0.30, 0.46), r.randi() % 4, 0.45 + 0.6 * sube, (d + Vector3(0, 0.5, 0)).normalized(), r)
	var malla := st.commit()
	malla.surface_set_material(0, hojas("texturas/racimos.webp", 1.0, 0.45, Color(0.78, 0.95, 0.62)))
	return malla

static func helecho() -> ArrayMesh:
	# mata de helecho de metro y cuarto de radio: frondas que salen del centro y se doblan
	var r := RandomNumberGenerator.new()
	r.seed = 41
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 9:
		var a := f * 2.4 + r.randf_range(-0.2, 0.2)
		var fuera := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-sin(a), 0, cos(a)) * r.randf_range(0.23, 0.31)
		var largo := r.randf_range(1.2, 1.6)
		var ang := lerpf(1.25, 0.65, f / 8.0)
		var p := fuera * 0.05
		var ant := []
		for k in 4:
			var t := k / 3.0
			var fila := [p + lado, p - lado, 0.98 - t * 0.96, (Vector3.UP * cos(ang) - fuera * sin(ang) + Vector3.UP * 0.5).normalized(), Color.WHITE * (0.5 + 0.55 * t)]
			if k > 0:
				for q in [[ant, 0], [fila, 0], [ant, 1], [ant, 1], [fila, 0], [fila, 1]]:
					st.set_color(q[0][4])
					st.set_normal(q[0][3])
					st.set_uv(Vector2(q[1], q[0][2]))
					st.add_vertex(q[0][q[1]])
			ant = fila
			p += (fuera * cos(ang) + Vector3(0, sin(ang), 0)) * largo / 3.0
			ang -= 0.75
	var malla := st.commit()
	malla.surface_set_material(0, hojas("texturas/fronda.webp", 1.0, 0.7, Color(0.9, 1.08, 0.72)))
	return malla

static func palma(semilla: int, alto: float, lod: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	var rad := []
	var ca := r.randf() * TAU
	var curva := r.randf_range(0.12, 0.3)
	var seg: int = [14, 6][lod]
	for i in seg + 1:
		var t := float(i) / seg
		pts.append(Vector3(cos(ca), 0, sin(ca)) * alto * curva * t * t + Vector3(0, alto * t - 0.4, 0))
		rad.append((0.17 + 0.16 * exp(-t * 9.0) - 0.05 * t) * (1.0 + (0.08 if i % 2 == 0 else 0.0)))
	_tubo(st, pts, rad, [10, 5][lod])
	st.generate_tangents()
	var malla := st.commit()
	malla.surface_set_material(0, corteza(Color(1.0, 0.9, 0.78), "palma"))
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cima: Vector3 = pts[-1]
	var frondas: int = [19, 11][lod]
	for f in frondas:
		var a := f * 2.4 + r.randf() * 0.4
		var sube := lerpf(1.05, -0.35, float(f) / frondas) + r.randf_range(-0.1, 0.1)
		var largo := r.randf_range(2.9, 3.9)
		var lado := Vector3(-sin(a), 0, cos(a))
		var p := cima
		var ang := sube
		var pasos: int = [8, 4][lod]
		var ant := []
		for k in pasos + 1:
			var t := float(k) / pasos
			var ancho := 0.72 * (0.35 + 0.65 * sin(PI * clampf(t * 0.85 + 0.12, 0, 1)))
			var cae := Vector3(0, -0.35 * ancho, 0)
			var arr := [p + lado * ancho + cae, p, p - lado * ancho + cae]
			var nn := Vector3(-cos(a) * sin(ang), cos(ang), -sin(a) * sin(ang)).normalized()
			if k > 0:
				var t0 := float(k - 1) / pasos
				for h in 2:
					var s: float = 0.65 + 0.4 * t
					st.set_color(Color(s, s, s))
					var uv0 := h * 0.5
					for q in [[ant[h], uv0, t0], [arr[h], uv0, t], [ant[h + 1], uv0 + 0.5, t0], [ant[h + 1], uv0 + 0.5, t0], [arr[h], uv0, t], [arr[h + 1], uv0 + 0.5, t]]:
						st.set_normal((nn + lado * (0.4 if h == 0 else -0.4)).normalized())
						st.set_uv(Vector2(q[1], 0.98 - q[2] * 0.96))
						st.add_vertex(q[0])
			ant = arr
			p += Vector3(cos(a) * cos(ang), sin(ang), sin(a) * cos(ang)) * largo / pasos
			ang -= 1.5 / pasos * (0.6 + t)
	st.commit(malla)
	malla.surface_set_material(1, hojas("texturas/fronda.webp", 1.0, 0.8, Color(0.95, 1.1, 0.75)))
	return malla

static func de_archivo(nombre: String, mats: Dictionary) -> Array:
	if Estado.movil:
		var m: Mesh = ligera(nombre, 0).duplicate()
		for i in m.get_surface_count():
			m.surface_set_material(i, mats[""])
		return [m]
	# mats: {pedazo del nombre del material: material}
	var raiz: Node = load("res://plantas/%s.glb" % nombre).instantiate()
	var l := []
	Modelo._mallas(raiz, l)
	var salida := []
	for m in l:
		for i in m.mesh.get_surface_count():
			var n: String = m.mesh.surface_get_material(i).resource_name if m.mesh.surface_get_material(i) else ""
			for k in mats:
				if k == "" or n.contains(k):
					m.mesh.surface_set_material(i, mats[k])
					break
		salida.append(m.mesh)
	raiz.free()
	return salida

static func solido(nombre: String, c := Color.WHITE) -> StandardMaterial3D:
	var clave := "s_%s%s" % [nombre, c]
	if not _mats.has(clave):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.albedo_texture = load("res://plantas/%s.webp" % nombre)
		m.normal_enabled = true
		m.normal_texture = load("res://plantas/%s_n.webp" % nombre)
		m.roughness = 0.92
		_mats[clave] = m
	return _mats[clave]

static func pasto(briznas := 62, ancho := 1.0, lejos := false) -> ArrayMesh:
	# lejos: cada hoja es un rombo doblado de dos triángulos, para verla solo a más de 15 m
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in briznas:
		var p := Vector3(r.randf_range(-0.6, 0.6), 0, r.randf_range(-0.6, 0.6))
		var a := r.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var eje := Vector3(-d.z, 0, d.x)
		var lado := eje * r.randf_range(0.010, 0.021) * ancho
		var h := r.randf_range(0.28, 1.0)
		var dobla := r.randf_range(0.12, 0.62) * h
		var m := p + Vector3(0, h * 0.58, 0) + d * dobla * 0.34
		var t := p + Vector3(0, h * 0.96, 0) + d * dobla
		var azar := r.randf()
		# cada hoja es redonda: la normal se abre hacia los lados
		for v in ([[p, 0], [m, 1], [m, -1], [m, -1], [m, 1], [t, 0]] if lejos else [[p, -1], [p, 1], [m, -0.85], [m, -0.85], [p, 1], [m, 0.85], [m, -0.85], [m, 0.85], [t, 0]]):
			st.set_normal((d + eje * v[1] * 1.3).normalized())
			st.set_uv(Vector2(azar, 0))
			st.add_vertex(v[0] + lado * v[1])
	return st.commit()

# ---------- árboles lejanos: una foto con relieve en lugar de miles de hojas ----------
const FOTOS := {"a0": [0, 9], "a1": [1, 10], "a2": [2, 11], "a3": [3, 12], "a4": [4, 13], "a5": [5, 14], "p0": [6, 6], "p1": [7, 7], "p2": [8, 8]}
const LADO := {"a0": 19.0, "a1": 19.5, "a2": 16.0, "a3": 27.0, "a4": 16.5, "a5": 26.0, "p0": 9.6, "p1": 11.6, "p2": 13.6}  # metros que cubre cada foto

static func semilla(clave: String) -> int:
	var k := int(clave.substr(1))
	return k * 7 + 2 if clave[0] == "p" else k * 31 + 5

static func lejano(clave: String, tr: Transform3D) -> Array:
	# [transformación, número de foto] para un árbol visto de lejos
	var l: float = LADO[clave]
	var e := tr.basis.get_scale()
	return [Transform3D(Basis().scaled(Vector3(l * e.x, l * e.y, l * e.x)), tr.origin), FOTOS[clave][int(absf(tr.origin.x)) % 2]]

static func mat_lejano() -> ShaderMaterial:
	if not _mats.has("lejano"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/lejano.gdshader")
		m.set_shader_parameter("tex", load("res://texturas/lejos.webp"))
		m.set_shader_parameter("relieve", load("res://texturas/lejos_n.webp"))
		m.set_shader_parameter("apaga", 1.0 if Estado.movil else 0.0)
		_mats["lejano"] = m
	return _mats["lejano"]

static func ligera(nombre: String, k: int) -> Mesh:
	return load("res://plantas/ligero/%s_%d.res" % [nombre, k])

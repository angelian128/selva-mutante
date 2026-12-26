extends RefCounted
# Junta muchas piezas simples en una sola malla por material: un cuarto lleno de cosas cuesta unas pocas órdenes de dibujo

var _st := {}   # material -> SurfaceTool
var _choques := []

func pieza(mat: String, m: Mesh, t: Transform3D) -> void:
	if not _st.has(mat):
		_st[mat] = SurfaceTool.new()
		_st[mat].begin(Mesh.PRIMITIVE_TRIANGLES)
	_st[mat].append_from(m, 0, t)

func caja(mat: String, p: Vector3, tam: Vector3, giro := Vector3.ZERO, base := Transform3D()) -> void:
	var m := BoxMesh.new()
	m.size = tam
	pieza(mat, m, base * Transform3D(Basis.from_euler(giro), p))

func cilindro(mat: String, p: Vector3, r: float, alto: float, giro := Vector3.ZERO, base := Transform3D(), r2 := -1.0, lados := 10) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r2 < 0.0 else r2
	m.height = alto
	m.radial_segments = lados
	m.rings = 1
	pieza(mat, m, base * Transform3D(Basis.from_euler(giro), p))

func bola(mat: String, p: Vector3, tam: Vector3, giro := Vector3.ZERO, base := Transform3D(), lados := 10) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = lados
	m.rings = lados / 2
	pieza(mat, m, base * Transform3D(Basis.from_euler(giro).scaled_local(tam), p))

func choque(p: Vector3, tam: Vector3) -> void:
	_choques.append([p, tam])

func cerrar(padre: Node3D, lejos := 60.0) -> void:
	for mat in _st:
		var n := MeshInstance3D.new()
		n.mesh = _st[mat].commit()
		n.material_override = Modelo._mat_objeto(mat)
		if Estado.movil:
			n.visibility_range_end = lejos
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		padre.add_child(n)
	if _choques.is_empty():
		return
	var c := StaticBody3D.new()
	for q in _choques:
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = q[1]
		s.position = q[0]
		c.add_child(s)
	padre.add_child(c)

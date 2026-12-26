extends SceneTree
# Estudio: retrata animaciones con los materiales del juego, sin cargar el valle. Lee los .glb directo del disco (no hace falta importar).
# ESTUDIO = archivo .json: {"sal", "ancho", "alto", "vistas": [{"glb", "tipo", "clip", "ang", "alza", "esc", "centro", "vel", "ritmo", "arma"}], "cuadros": n | "fps", "seg"}
# "cadena" en lugar de "clip" encadena varios.
#  tira (con "cuadros"): una fila por vista y n momentos del clip.   película (con "fps" y "seg"): un .jpg por cuadro con las vistas una junto a otra.
# "vel" en m/s mueve el piso, para ver si la pata resbala.
const PISO := "shader_type spatial; render_mode unshaded; uniform float corre=0.0; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 q=vec2(w.x,w.z+corre)*2.0; vec2 f=abs(fract(q)-0.5); float l=step(0.47,max(f.x,f.y)); ALBEDO=mix(vec3(0.16,0.19,0.15),vec3(0.42,0.45,0.36),l*(1.0-smoothstep(3.0,7.0,length(w.xz))));}"
var mo
var cam: Camera3D
var cuadro: SubViewport
var piso: ShaderMaterial
var sol: DirectionalLight3D
var cosas := {}
func modelo(v: Dictionary) -> Dictionary:
	var k: String = v.glb + v.get("tipo", "") + str(v.get("arma", 0))
	if cosas.has(k): return cosas[k]
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(v.glb, st); var r: Node3D = doc.generate_scene(st, 60.0); cuadro.add_child(r); mo._limpiar(r)
	var lista := []; mo._mallas(r, lista); var ref: Dictionary; var mats := {}
	if v.get("tipo", "") == "": ref = mo.cazador()
	else: var k2: Dictionary = load("res://scripts/animal.gd").TIPOS[v.tipo]; ref = mo.animal(k2.modelo, k2)
	for m in ref.lista:
		for i in m.mesh.get_surface_count(): mats[m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)] = m.get_surface_override_material(i)
	ref.raiz.free()
	for m in lista:
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, mats.get(m.mesh.surface_get_material(i).resource_name.get_slice(".", 0)))
		if String(m.name) in ["machete", "mango"]: m.visible = v.get("arma", 0) == 0
		if String(m.name) in ["arco", "cuerda"]: m.visible = v.get("arma", 0) == 1
	if v.get("lanza", false):
		# un palo de 1.9 m con las medidas de la lanza, para ver si las manos la agarran
		var sk: Skeleton3D = r.find_children("*", "Skeleton3D", true, false)[0]; var ba := BoneAttachment3D.new(); ba.bone_name = "hand_r"; sk.add_child(ba); var pa := MeshInstance3D.new(); var ci := CylinderMesh.new(); ci.top_radius = 0.004; ci.bottom_radius = 0.016; ci.height = 1.9; pa.mesh = ci; ba.add_child(pa)
		var eje := Vector3(0, 0.17, 0.985).normalized(); pa.transform = Transform3D(sk.get_bone_global_rest(sk.find_bone("hand_r")).basis.inverse()) * Transform3D(Basis(Quaternion(Vector3.UP, eje)), Vector3(-0.022, -0.095, 0.06) + eje * 0.35)
		for m in lista: if String(m.name) in ["machete", "mango", "arco", "cuerda"]: m.visible = false
	cosas[k] = {"raiz": r, "anim": r.find_children("*", "AnimationPlayer", true, false)[0]}
	return cosas[k]
func toma(v: Dictionary, t: float) -> Image:
	var m := modelo(v)
	for x in cosas.values(): x.raiz.visible = x == m
	var clip: String = v.get("clip", ""); var u: float = t * v.get("ritmo", 1.0)
	if v.has("cadena"):
		# varios clips seguidos: [[nombre, segundos, ritmo], ...]
		for q in v.cadena:
			clip = q[0]
			if u < q[1]: u *= q[2]; break
			u -= q[1]
	var a: Animation = m.anim.get_animation(clip)
	m.anim.play(clip, 0); m.anim.speed_scale = 0.0; m.anim.seek(fposmod(u, a.length) if v.get("vel", 0.0) > 0 or v.get("ciclo", false) else minf(u, a.length - 0.001), true)
	piso.set_shader_parameter("corre", t * v.get("vel", 0.0))
	var an := deg_to_rad(v.get("ang", 90.0)); var al: float = v.get("alza", 0.15); var c := Vector3(0, v.get("centro", 0.95), v.get("cz", 0.0)); cam.size = v.get("esc", 2.2)
	cam.position = c + Vector3(sin(an) * cos(al), sin(al), cos(an) * cos(al)) * 9.0; cam.look_at(c)
	sol.rotation = Vector3(-0.8, an - 0.7, 0)
	await process_frame; await RenderingServer.frame_post_draw
	return cuadro.get_texture().get_image()
func _initialize():
	mo = load("res://scripts/modelo.gd"); var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("ESTUDIO"))); var w := int(e.get("ancho", 240)); var h := int(e.get("alto", 240))
	cuadro = SubViewport.new(); cuadro.size = Vector2i(w, h); cuadro.msaa_3d = Viewport.MSAA_4X; cuadro.render_target_update_mode = SubViewport.UPDATE_ALWAYS; cuadro.own_world_3d = true; root.add_child(cuadro); root.disable_3d = true; await process_frame
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cuadro.add_child(cam); cam.make_current()
	var we := WorldEnvironment.new(); we.environment = Environment.new(); we.environment.background_mode = Environment.BG_COLOR; we.environment.background_color = Color(0.36, 0.42, 0.40); we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; we.environment.ambient_light_color = Color(0.8, 0.88, 1.0); we.environment.ambient_light_energy = 0.75; cuadro.add_child(we)
	sol = DirectionalLight3D.new(); sol.light_energy = 1.7; cuadro.add_child(sol)
	var p := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); p.mesh = pm; piso = ShaderMaterial.new(); piso.shader = Shader.new(); piso.shader.code = PISO; p.material_override = piso; cuadro.add_child(p)
	if e.has("cuadros"):
		var n := int(e.cuadros); var o := Image.create(w * n, h * e.vistas.size(), false, Image.FORMAT_RGB8)
		for i in e.vistas.size():
			var v: Dictionary = e.vistas[i]; var L: float = modelo(v).anim.get_animation(v.clip).length
			for k in n:
				var im: Image = await toma(v, (v.get("de", 0.0) + (v.get("a", L) - v.get("de", 0.0)) * k / (n if v.get("vel", 0.0) > 0 else maxi(n - 1, 1))) / v.get("ritmo", 1.0)); im.convert(Image.FORMAT_RGB8); o.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(k * w, i * h))
		o.save_jpg(e.sal, 0.9)
	else:
		for f in int(e.fps * e.seg):
			var o := Image.create(w * e.vistas.size(), h, false, Image.FORMAT_RGB8)
			for i in e.vistas.size(): var im: Image = await toma(e.vistas[i], f / float(e.fps)); im.convert(Image.FORMAT_RGB8); o.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(i * w, 0))
			o.save_jpg("%s_%04d.jpg" % [e.sal, f], 0.92)
	quit()

extends SceneTree
# Los golpes especiales vistos de lado sobre un piso liso, dentro del juego, con el cazador enfrente.
# ATAQUES = animal:golpe:metros, separados con comas ; CADA = cuadros entre foto y foto (30 por segundo) ; TOTAL = fotos. Fotos en $S/ataque_<animal>_<golpe>_00.jpg
const PISO := "shader_type spatial; render_mode unshaded; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 q=w.xz*2.0; vec2 f=abs(fract(q)-0.5); float l=step(0.47,max(f.x,f.y)); ALBEDO=mix(vec3(0.16,0.19,0.15),vec3(0.42,0.45,0.36),l);}"
var E
var g
func cuadros(n): for i in n: await process_frame
func foto(n):
	root.disable_3d = false; RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); im.save_jpg(OS.get_environment("S") + "/ataque_" + n + ".jpg", 0.92); RenderingServer.render_loop_enabled = false; root.disable_3d = true
func _initialize():
	E = root.get_node("Estado"); E.probando = true; root.mode = Window.MODE_WINDOWED; var alto := int(OS.get_environment("ALTO")); root.size = Vector2i(alto * 16 / 9, alto); E.nueva(); RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://juego.tscn"); await cuadros(2); g = current_scene
	while not g.listo: await process_frame
	root.disable_3d = true; g.hud.visible = false; g._t_clima = 9999; g.hora = 0.42; g.hud._linea = -1
	if g.get("tactil") != null: g.tactil.visible = false
	if g.get("guia") != null: g.guia.visible = false; g.guia.process_mode = Node.PROCESS_MODE_DISABLED
	var j = g.jugador; j.libre = true; var cam := Camera3D.new(); root.add_child(cam); cam.fov = 26; var luz := DirectionalLight3D.new(); luz.light_energy = 1.1; root.add_child(luz); seed(5); var p := Vector3.ZERO
	for a in g.animales.duplicate(): g.quitar_animal(a)
	for i in 9000:
		var x := randf_range(-350, 350); var z := randf_range(-350, 350); var h: float = g.mundo.altura(x, z); var plano := h > 1.0
		for k in 9: plano = plano and absf(g.mundo.altura(x + (k % 3 - 1) * 4.0, z + (k / 3 - 1) * 4.0) - h) < 0.25 and g.mundo.empujar(Vector3(x + (k % 3 - 1) * 2.0, h, z + (k / 3 - 1) * 2.0), 0.8).distance_to(Vector3(x + (k % 3 - 1) * 2.0, h, z + (k / 3 - 1) * 2.0)) < 0.01
		if plano: p = Vector3(x, h, z); break
	for n in g.get_children(): if n is Node3D and n != j and not n is DirectionalLight3D: n.visible = false
	var pi_ := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); pi_.mesh = pm; var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = PISO; pi_.material_override = sm; g.add_child(pi_)
	g.manadas.set_process(false); g.manadas.set_physics_process(false)
	var cada := int(OS.get_environment("CADA"))
	for q in OS.get_environment("ATAQUES").split(","):
		var f: PackedStringArray = q.split(":"); var lejos := float(f[2])
		for a in g.animales.duplicate(): g.quitar_animal(a)
		g.pelea.despedir(true); j.revivir(p + Vector3(0, 0.05, 0)); j.giro = -PI / 2; j.cuerpo.rotation.y = -PI / 2; j.poner_arma(1); pi_.global_position = Vector3(p.x, g.mundo.altura(p.x, p.z) + 0.02, p.z); j._sin_dano = 1e9
		for n in g.get_children(): if n is Node3D and n != j and n != pi_ and not n is DirectionalLight3D: n.visible = false
		var a = g.crear_animal(f[0], g.mundo.suelo(p.x + lejos, p.z)); a.jefe = f[0] == "alfa"; a.casa = p; a.estado = "persigue"; a.alerta = 1.0; a.mirar(j.global_position); a.fijo = true; a._anima("idle"); await cuadros(25); a.fijo = false; a._enfria = 99.0; a._descanso_esp = 99.0
		if a.jefe: a.vida = a.vida_total() * 0.3
		var n := 0
		while a._especial != f[1] and n < 90: n += 1; a._especial = ""; a.estado = "persigue"; a._elegir_especial(lejos, j.global_position)
		var ancho := (lejos + 3.5) if f[1] != "pisa" else lejos + 4.0; var c := p + Vector3(lejos * 0.5, ancho * 0.16, 0)
		for i in int(OS.get_environment("TOTAL")):
			if i > 0: await cuadros(cada)
			cam.global_position = c + Vector3(0, ancho * 0.12, ancho * 1.25); cam.look_at(c); luz.global_basis = cam.global_basis * Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.UP, 0.5); cam.make_current(); await foto("%s_%s_%02d" % [f[0], f[1], i])
	quit()

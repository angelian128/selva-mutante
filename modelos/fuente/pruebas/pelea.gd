extends SceneTree
# El cazador peleando, visto de cerca y sobre un piso liso, con todo lo que el juego le pone encima (golpes, pasos, arco).
# PELEA = frente,espalda,lado,trota,salto,maroma,maroma_lado,venda,venda_trota,come,muere,izq,der,atras,diag,quieto,mira,tensa,brinca,brinca_corre,alto,toca,toca_izq,empuja,recoge,recoge_trota ; CADA = cuadros entre foto y foto (30 por segundo)
const PISO := "shader_type spatial; render_mode unshaded; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 q=w.xz*2.0; vec2 f=abs(fract(q)-0.5); float l=step(0.47,max(f.x,f.y)); ALBEDO=mix(vec3(0.16,0.19,0.15),vec3(0.42,0.45,0.36),l);}"
var E
var g
func cuadros(n): for i in n: await process_frame
func foto(n):
	root.disable_3d = false; RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; var im := root.get_texture().get_image(); var l := im.get_height(); im = im.get_region(Rect2i((im.get_width() - l) / 2, 0, l, l)); im.save_jpg(OS.get_environment("S") + "/pelea_" + n + ".jpg", 0.92); RenderingServer.render_loop_enabled = false; root.disable_3d = true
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
	var cada := int(OS.get_environment("CADA")); var CLAVE := {"izq": ["izquierda"], "der": ["derecha"], "atras": ["atras"], "diag": ["adelante", "derecha"]}
	for q in OS.get_environment("PELEA").split(","):
		j.revivir(p + Vector3(0, 0.05, 0)); j.giro = 0.0; j.cuerpo.rotation.y = 0.0; E.partida.inv.flechas = 20; E.partida.inv.vendas = 5; E.partida.oso_usado = true; j._sin_dano = 0.0; j.poner_arma(0 if q in ["maroma", "venda_trota", "espalda"] else 1); await cuadros(25)
		pi_.global_position = Vector3(p.x, g.mundo.altura(p.x, p.z), p.z); var suelta := []; var total := 10
		var ang := 90.0; if OS.get_environment("TOTAL") != "": total = int(OS.get_environment("TOTAL"))
		if q in ["trota", "venda_trota", "recoge_trota"]: Input.action_press("adelante"); suelta = ["adelante"]; await cuadros(20)
		if q == "brinca_corre": Input.action_press("adelante"); Input.action_press("correr"); await cuadros(25)
		if CLAVE.has(q):
			Input.action_press("apuntar"); await cuadros(15); suelta = CLAVE[q] + ["apuntar"]; ang = 160.0
			for a in CLAVE[q]: Input.action_press(a)
			await cuadros(12)
		var u: Vector3 = j.global_position
		match q:
			"frente", "trota": j.danar(20, u + Vector3(0, 0, -2))
			"espalda": j.danar(20, u + Vector3(0, 0, 2))
			"lado": j.danar(20, u + Vector3(2, 0, 0)); ang = 180.0
			"muere": j.danar(9999, u + Vector3(0, 0, -2)); total = 12
			"venda", "venda_trota": j.vida = 30; g.curar(); ang = 155.0; total = 12
			"come": j.vida = 30; E.partida.inv.vendas = 0; E.partida.inv.carne = 3; g.curar(); ang = 155.0
			"toca", "toca_izq": ang = 125.0; j.poner_arma(0 if q == "toca_izq" else 1); g.jugador.usar_manos("touch")
			"empuja": ang = 115.0; j.usar_manos("push")
			"recoge", "recoge_trota": j.usar_manos("pick"); ang = 115.0
			"quieto": ang = 200.0
			"mira": ang = 200.0; if j._m.anim.has_animation("idle_look"): j._mirada.meta = null; j._anima("idle_look")
			"tensa": Input.action_press("apuntar"); suelta = ["apuntar"]; ang = 150.0
			"brinca": Input.action_press("saltar"); suelta = ["saltar"]; total = 12
			"brinca_corre": Input.action_press("saltar"); suelta = ["saltar", "adelante", "correr"]; total = 12
			"alto": j.global_position.y += 5.0; total = 12
			"salto": Input.action_press("esquivar")
			"maroma": Input.action_press("adelante"); Input.action_press("esquivar"); suelta = ["adelante"]
			"maroma_lado": Input.action_press("derecha"); Input.action_press("esquivar"); suelta = ["derecha"]; ang = 180.0
		for i in total * (4 / mini(cada, 4)) if cada < 4 else total:
			if i > 0: await cuadros(cada)
			Input.action_release("esquivar")
			if i * cada >= 8 and q.begins_with("maroma"): for a in suelta: Input.action_release(a)
			var c: Vector3 = j._pivote.global_position; c = Vector3(j.global_position.x, (p.y if not q.begins_with("brinca") else p.y + 0.45) + 0.85 if q != "alto" else j.global_position.y + 0.85, j.global_position.z); var lejos := 5.2
			if q.begins_with("brinca"): lejos = 8.6; c.y += 0.25
			if q == "muere": c.z -= 0.55; lejos = 6.6
			cam.global_position = c + Vector3(sin(deg_to_rad(ang)), 0.22, cos(deg_to_rad(ang))) * lejos; cam.look_at(c); luz.global_basis = cam.global_basis * Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.UP, 0.5); cam.make_current(); await foto("%s_%02d" % [q, i])
		for a in suelta: Input.action_release(a)
		await cuadros(20)
	quit()

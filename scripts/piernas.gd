extends SkeletonModifier3D
# Encima de la animación del cazador: la mano que lleva un arma se cierra, y si da machetazos en movimiento
# las piernas siguen andando mientras el tronco golpea (o se cura). Cuando el cuerpo mira a un lado y avanza hacia
# otro (apuntando, o echado atrás por un golpe) da los pasos hacia donde de verdad se mueve.
# Las piernas solo se calculan mientras hacen falta.

const HUESOS := ["hips", "thigh_l", "shin_l", "foot_l", "toes_l", "thigh_r", "shin_r", "foot_r", "toes_r"]

var anim: AnimationPlayer
var activo := false
var marcha := ""       # animación que ponen las piernas mientras el tronco hace lo suyo; vacía = andar o trotar
var pasos := false     # pasos hacia cualquier lado
var zancada := 0.62    # lo más largo que recorre un pie apoyado
var rumbo := Vector3.ZERO  # hacia dónde se mueve, en el mundo
var plano := 0.0       # metros por segundo sobre el suelo
var arma := 0          # 0 machete (mano derecha), 1 arco (mano izquierda), -1 manos libres
var _peso := 0.0
var _fase := 0.0       # 0 a 1 dentro del paso
var perfil := 0.0      # 1 = pasos con los pies en postura de tiro
var _hunde := 0.0     # cuánto baja el cuerpo al caer de un salto
var _t_hunde := 9.0
var _p_pasos := 0.0
var _f_pasos := 0.0
var _dir := Vector3(0, 0, 1)
var _r := {}
var _pistas := {}      # animación -> [hueso, pista de giro, pista de lugar]
var _puno := []        # [dedos, giro cerrado, dedos a medias, giro] de cada mano

func caer(hondo: float) -> void:
	# las rodillas reciben la caída, encima de la animación que siga
	_hunde = hondo
	_t_hunde = 0.0

func _montar(sk: Skeleton3D) -> void:
	for q in [["r", 1.95], ["l", -2.3]]:
		var h: int = sk.find_bone("fingers_" + q[0])
		var medio: int = sk.find_bone("fingers_%s_half" % q[0])
		var mano: Basis = sk.get_bone_global_rest(sk.find_bone("hand_" + q[0])).basis
		var g: Quaternion = (mano.inverse() * Basis(Vector3.BACK, q[1]) * sk.get_bone_global_rest(h).basis).get_rotation_quaternion()
		_puno.append([h, g, medio, sk.get_bone_rest(medio).basis.get_rotation_quaternion().slerp(g, 0.5)])

func _leer(sk: Skeleton3D, c: String) -> Array:
	if not _pistas.has(c):
		var a := anim.get_animation(c)
		var por := {}
		for i in a.get_track_count():
			var tipo := a.track_get_type(i)
			if tipo == Animation.TYPE_ROTATION_3D or tipo == Animation.TYPE_POSITION_3D:
				por[[String(a.track_get_path(i).get_concatenated_subnames()), tipo]] = i
		var l := []
		for n in HUESOS:
			for m in [n, n + "_half"]:
				if sk.find_bone(m) >= 0:
					l.append([sk.find_bone(m), por.get([m, Animation.TYPE_ROTATION_3D], -1), por.get([m, Animation.TYPE_POSITION_3D], -1)])
		_pistas[c] = l
	return _pistas[c]

func _process_modification_with_delta(d: float) -> void:
	var sk := get_skeleton()
	if _puno.is_empty():
		_montar(sk)
	if arma >= 0:
		var p: Array = _puno[arma]
		sk.set_bone_pose_rotation(p[0], p[1])
		sk.set_bone_pose_rotation(p[2], p[3])
	_peso = move_toward(_peso, 1.0 if activo and (plano > 0.9 or marcha != "") else 0.0, d * 9.0)
	if _peso > 0.0:
		_con_clip(sk, d)
	var anda := pasos and plano > 0.3
	if anda and _p_pasos <= 0.0:
		_f_pasos = 0.3  # empieza con los pies juntos
		_dir = Vector3.ZERO
	_p_pasos = move_toward(_p_pasos, 1.0 if anda else 0.0, d * (10.0 if anda else 5.0))
	if _p_pasos > 0.0:
		_con_pasos(sk, d)
	_t_hunde += d
	if _t_hunde < 0.7:
		_recibir(sk)

func _con_clip(sk: Skeleton3D, d: float) -> void:
	var c := marcha if marcha != "" else ("walk" if plano < 2.2 else "jog")
	var a := anim.get_animation(c)
	var suya: float = {"walk": 1.34, "jog": 3.5, "run": 6.6, "crouch_walk": 1.7}.get(c, 0.0)
	_fase = fposmod(_fase + d * (clampf(plano / suya, 0.5, 1.6) if suya > 0.0 else 1.0) / a.length, 1.0)
	var t := _fase * a.length
	var tronco := sk.find_bone("spine")
	var antes := sk.get_bone_global_pose(tronco).basis
	for q in _leer(sk, c):
		if q[1] >= 0:
			sk.set_bone_pose_rotation(q[0], sk.get_bone_pose_rotation(q[0]).slerp(a.rotation_track_interpolate(q[1], t), _peso))
		if q[2] >= 0:
			sk.set_bone_pose_position(q[0], sk.get_bone_pose_position(q[0]).lerp(a.position_track_interpolate(q[2], t), _peso))
	# el tronco conserva el golpe aunque la cadera ahora lleve el paso
	var p := sk.get_bone_global_pose(tronco)
	p.basis = antes
	sk.set_bone_global_pose(tronco, p)

func _reposo(sk: Skeleton3D) -> void:
	if _r.is_empty():
		for n in ["hips", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r"]:
			_r[n] = sk.get_bone_global_rest(sk.find_bone(n))

func _recibir(sk: Skeleton3D) -> void:
	# baja rápido y sube despacio; los pies se quedan donde los puso la animación
	_reposo(sk)
	var u := _t_hunde / 0.09
	var h := _hunde * u * exp(1.0 - u) * (1.0 - smoothstep(0.5, 0.7, _t_hunde))
	var pies := []
	for l in ["l", "r"]:
		pies.append(sk.get_bone_global_pose(sk.find_bone("foot_" + l)))
	var hc := sk.find_bone("hips")
	var pc := sk.get_bone_global_pose(hc)
	pc.origin += Vector3(0, -h, -0.35 * h)
	pc.basis = Basis(Vector3.RIGHT, h * 0.7) * pc.basis
	sk.set_bone_global_pose(hc, pc)
	for k in 2:
		_pierna(sk, ["l", "r"][k], pies[k].origin, pies[k].basis, 1.0)
	for q in [["spine", 0.6], ["chest", 0.5], ["neck", -0.8]]:
		var i := sk.find_bone(q[0])
		var p := sk.get_bone_global_pose(i)
		p.basis = Basis(Vector3.RIGHT, h * q[1]) * p.basis
		sk.set_bone_global_pose(i, p)

func _con_pasos(sk: Skeleton3D, d: float) -> void:
	# cada pie se queda clavado en el suelo mientras carga y luego vuela hacia donde se mueve el cuerpo
	_reposo(sk)
	var v: Vector3 = sk.global_basis.inverse() * rumbo
	v.y = 0.0
	if v.length() > 0.2:
		_dir = v.normalized() if _dir == Vector3.ZERO else _dir.lerp(v.normalized(), minf(d * 12.0, 1.0))
	var lado := absf(_dir.x)
	var apoyo := 0.6
	var largo := clampf(plano * lerpf(0.92, 0.66, lado) * apoyo, 0.12, zancada)
	_f_pasos = fposmod(_f_pasos + d * plano * apoyo / largo, 1.0)
	var w := smoothstep(0.0, 1.0, _p_pasos)
	var tronco := sk.find_bone("spine")
	var antes := sk.get_bone_global_pose(tronco).basis
	var hc := sk.find_bone("hips")
	var pc := sk.get_bone_global_pose(hc)
	var carga := sin(TAU * (_f_pasos - 0.05))  # +1 con el peso en la izquierda
	var c: Vector3 = _r.hips.origin + Vector3(0.018 * carga, -0.055 - 0.05 * lado * largo + 0.012 * cos(2.0 * TAU * (_f_pasos - 0.3)), 0.0)
	pc.origin = pc.origin.lerp(c, w)
	var hacia := clampf(_dir.x * (1.0 if _dir.z > -0.2 else -1.0), -1.0, 1.0)
	pc.basis = Basis(pc.basis.get_rotation_quaternion().slerp((Basis(Vector3.UP, 0.30 * hacia - 0.40 * perfil) * _r.hips.basis).get_rotation_quaternion(), w))
	sk.set_bone_global_pose(hc, pc)
	for l in ["l", "r"]:
		var m := 1.0 if l == "l" else -1.0
		var f := fposmod(_f_pasos + (0.0 if l == "l" else 0.5), 1.0)
		var q := 0.0
		var alza := 0.0
		var punta := 0.0
		if f < apoyo:
			q = 0.5 - f / apoyo
		else:
			var u := (f - apoyo) / (1.0 - apoyo)
			q = -0.5 + u * u * (3.0 - 2.0 * u)
			alza = sin(PI * u) * (0.06 + 0.07 * largo)
			punta = sin(PI * u) * 0.45 * (1.0 - u * 0.7)
		var r: Transform3D = _r["foot_" + l]
		# de lado los pies van más abiertos y uno pasa por delante del otro
		var meta := Vector3(m * (0.11 + 0.08 * lado), r.origin.y + alza + 0.03 * punta, r.origin.z + 0.03 + m * (0.07 * lado + 0.12 * perfil * (1.0 - 0.4 * lado))) + _dir * q * largo
		_pierna(sk, l, meta, Basis(Vector3.UP, m * 0.10 + 0.25 * hacia - perfil * (0.25 if l == "l" else 0.55)) * Basis(Vector3.RIGHT, punta) * r.basis, w)
	var p := sk.get_bone_global_pose(tronco)
	p.basis = antes
	sk.set_bone_global_pose(tronco, p)

func _pierna(sk: Skeleton3D, l: String, meta: Vector3, pie: Basis, w: float) -> void:
	var it := sk.find_bone("thigh_" + l)
	var ie := sk.find_bone("shin_" + l)
	var ip := sk.find_bone("foot_" + l)
	var qs := [sk.get_bone_pose_rotation(it), sk.get_bone_pose_rotation(ie), sk.get_bone_pose_rotation(ip)]
	var a := sk.get_bone_global_pose(it).origin
	var ra: Vector3 = _r["shin_" + l].origin - _r["thigh_" + l].origin
	var rb: Vector3 = _r["foot_" + l].origin - _r["shin_" + l].origin
	var v := meta - a
	var largo := clampf(v.length(), 0.2, ra.length() + rb.length() - 0.004)
	v = v.normalized()
	var polo := Vector3(0.12 if l == "l" else -0.12, 0, 1)
	polo = (polo - v * polo.dot(v)).normalized()
	var co := clampf((ra.length_squared() + largo * largo - rb.length_squared()) / (2.0 * ra.length() * largo), -1.0, 1.0)
	var rodilla := a + v * ra.length() * co + polo * ra.length() * sqrt(1.0 - co * co)
	var u := (rodilla - a).normalized()
	var f := (a + v * largo - rodilla).normalized()
	var n := v.cross(polo).normalized() * -1.0
	if n.x < 0.0:
		n = -n
	for q in [[it, "thigh_" + l, ra, u, a], [ie, "shin_" + l, rb, f, rodilla]]:
		var r0: Vector3 = q[2].normalized()
		var n0 := (Vector3.RIGHT - r0 * r0.x).normalized()
		var n1: Vector3 = (n - q[3] * n.dot(q[3])).normalized()
		var b := Basis(q[3], n1, q[3].cross(n1)) * Basis(r0, n0, r0.cross(n0)).inverse()
		sk.set_bone_global_pose(q[0], Transform3D(b * _r[q[1]].basis, q[4]))
	var pp := sk.get_bone_global_pose(ip)
	pp.basis = pie
	sk.set_bone_global_pose(ip, pp)
	var h := [it, ie, ip]
	var nom := ["thigh_", "shin_", "foot_"]
	for k in 3:
		var q: Quaternion = qs[k].slerp(sk.get_bone_pose_rotation(h[k]), w)
		sk.set_bone_pose_rotation(h[k], q)
		var medio := sk.find_bone(nom[k] + l + "_half")
		if medio >= 0:
			sk.set_bone_pose_rotation(medio, sk.get_bone_rest(h[k]).basis.get_rotation_quaternion().slerp(q, 0.5))

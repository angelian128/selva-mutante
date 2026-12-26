extends SkeletonModifier3D
# Encima de la animación del cazador: la mano que lleva un arma se cierra, y si da machetazos en movimiento
# las piernas siguen andando mientras el tronco golpea. Las piernas solo se calculan mientras hacen falta.

const HUESOS := ["hips", "thigh_l", "shin_l", "foot_l", "toes_l", "thigh_r", "shin_r", "foot_r", "toes_r"]

var anim: AnimationPlayer
var activo := false
var plano := 0.0       # metros por segundo sobre el suelo
var arma := 0          # 0 machete (mano derecha), 1 arco (mano izquierda), -1 manos libres
var _peso := 0.0
var _fase := 0.0       # 0 a 1 dentro del paso
var _pistas := {}      # animación -> [hueso, pista de giro, pista de lugar]
var _puno := []        # [dedos, giro cerrado, dedos a medias, giro] de cada mano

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
	_peso = move_toward(_peso, 1.0 if activo and plano > 0.9 else 0.0, d * 9.0)
	if _peso <= 0.0:
		return
	var c := "walk" if plano < 2.2 else "jog"
	var a := anim.get_animation(c)
	_fase = fposmod(_fase + d * clampf(plano / (1.34 if c == "walk" else 3.5), 0.5, 1.6) / a.length, 1.0)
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

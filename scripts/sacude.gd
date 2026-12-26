extends SkeletonModifier3D
# Lo que un golpe le hace al cuerpo, encima de cualquier animación: de frente se dobla, por la espalda se arquea,
# de lado se ladea, y la cabeza y los brazos llegan un poco tarde. Es un resorte: al volver se pasa tantito y se asienta.
# En reposo no calcula nada.

const RESORTE := 11.0
const FRENO := 0.55

var _ang := Vector2.ZERO    # x = doblarse adelante (+) o atrás, y = ladearse a su derecha (+)
var _vel := Vector2.ZERO
var _tarde := Vector2.ZERO  # lo mismo, con retraso, para cabeza y brazos
var _h := {}

func golpe(desde: Vector3, fuerza: float) -> void:
	# desde: hacia dónde está quien pega, en el mundo
	var v: Vector3 = get_skeleton().global_basis.inverse() * desde
	v.y = 0.0
	v = v.normalized() if v.length() > 0.01 else Vector3(0, 0, 1)
	_vel += Vector2(v.z, v.x) * 16.0 * fuerza

func quieto() -> bool:
	return _ang.length() < 0.003 and _vel.length() < 0.03 and _tarde.length() < 0.003

func parar() -> void:
	_ang = Vector2.ZERO
	_vel = Vector2.ZERO
	_tarde = Vector2.ZERO

func _process_modification_with_delta(d: float) -> void:
	if quieto():
		return
	var sk := get_skeleton()
	if _h.is_empty():
		for n in ["spine", "chest", "neck", "head", "arm_l", "arm_r"]:
			_h[n] = sk.find_bone(n)
	var n := maxi(1, ceili(d * 120.0))
	for i in n:
		_vel += (-_ang * RESORTE * RESORTE - _vel * 2.0 * FRENO * RESORTE) * d / n
		_ang += _vel * d / n
	_ang = _ang.limit_length(0.75)
	_tarde = _tarde.lerp(_ang, minf(d * 13.0, 1.0))
	_gira(sk, "spine", _ang * 0.45)
	_gira(sk, "chest", _ang * 0.45)
	_gira(sk, "neck", _tarde * 0.35)
	_gira(sk, "head", _tarde * 0.45)
	var abre := _tarde.length()
	for l in ["l", "r"]:
		var i: int = _h["arm_" + l]
		var p := sk.get_bone_global_pose(i)
		p.basis = Basis(Vector3.BACK, abre * (0.55 if l == "l" else -0.55)) * Basis(Vector3.RIGHT, -_tarde.x * 0.6) * p.basis
		sk.set_bone_global_pose(i, p)

func _gira(sk: Skeleton3D, n: String, a: Vector2) -> void:
	var p := sk.get_bone_global_pose(_h[n])
	p.basis = Basis(Vector3.RIGHT, a.x) * Basis(Vector3.BACK, a.y) * p.basis
	sk.set_bone_global_pose(_h[n], p)

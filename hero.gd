class_name Hero
extends Node3D
## 수묵 무협 시험 인물: 도형 조각으로 만든 검객과 코드로 짠 동작(대기·달리기·공격·막기·경공 도약),
## 이차 움직임(치마폭·소매·머리끈·검수)과 검 궤적. 인물은 +Z 를 본다. 오른쪽 = -X.
## 관절 회전(도): 팔·다리 x 음수 = 앞으로 듦, 팔꿈치 x 음수 = 앞으로 굽힘, 무릎 x 양수 = 뒤로 굽힘,
## 몸통·골반 x 양수 = 앞으로 숙임, y 양수 = 왼쪽(+X)으로 돎, 오른팔 z 음수 = 바깥으로 벌림.

signal event(name: String, pos: Vector3)

const ROBE := Color(0.86, 0.89, 0.93)
const ROBE_IN := Color(0.26, 0.31, 0.38)
const INK := Color(0.07, 0.07, 0.08)
const SKIN := Color(0.92, 0.80, 0.68)
const RED := Color(0.78, 0.12, 0.09)
const STEEL := Color(0.80, 0.84, 0.88)
const BLEND := 0.16
const JOINTS := ["hips", "chest", "head", "sh_l", "el_l", "wr_l", "sh_r", "el_r", "wr_r", "hip_l", "kn_l", "hip_r", "kn_r"]
const LEN := {"attack": 2.1, "block": 1.35, "leap": 2.35, "dash": 1.1, "qi": 1.35, "dodge": 0.95, "finger": 1.25, "plunge": 1.9, "hit": 1.75}
const GHOST := ["dash", "dodge", "plunge", "leap"]   # 잔상을 남기는 동작
const EVENTS := {
	"dash": [[0.18, "dust"]],
	"qi": [[0.47, "qi"]],
	"dodge": [[0.1, "skid"], [0.52, "dust"]],
	"finger": [[0.38, "bolt"]],
	"plunge": [[0.3, "dust"], [1.06, "slam"]],
	"hit": [[0.04, "hitspark"]],
	"attack": [[1.78, "dust"]],
	"block": [[0.32, "spark"], [0.5, "skid"]],
	"leap": [[0.36, "dust"], [1.88, "dust"]],
}

var outline: Material
var cam: Camera3D
var J := {}
var mover: Node3D
var mats := {}
var queue: Array = []
var action := "idle"
var t := 0.0
var length := -1.0
var blend_t := 99.0
var from_pose := {}
var last_pose := {}
var panels: Array = []
var skirt_im := ImmediateMesh.new()
var skirt_mat: StandardMaterial3D
const SKIRT_ROWS := [[0.0, ROBE], [0.26, ROBE], [0.5, ROBE], [0.7, ROBE], [0.71, ROBE_IN], [0.8, ROBE_IN]]
var strands: Array = []
var trail: Array = []
var trail_im := ImmediateMesh.new()
var trail_mat: StandardMaterial3D
var trail_alpha := 0.0
var blade := []   # 그림 검 [밑, 끝] (컷아웃일 때)
var prev_tip := Vector3.ZERO
var prev_hip := Vector3.ZERO
var hip_vel := Vector3.ZERO
var spin_rate := 0.0
var prev_spin := 0.0
var keys := {}


static func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func rest() -> Dictionary:
	return {
		"pos": Vector3.ZERO, "pivot": Vector3.ZERO,
		"hips": Vector3.ZERO, "chest": Vector3.ZERO, "head": Vector3.ZERO,
		"sh_l": V(0, 0, 8), "el_l": V(-10, 0, 0), "wr_l": Vector3.ZERO,
		"sh_r": V(0, 0, -8), "el_r": V(-10, 0, 0), "wr_r": V(-40, 0, 0),
		"hip_l": Vector3.ZERO, "kn_l": Vector3.ZERO, "hip_r": Vector3.ZERO, "kn_r": Vector3.ZERO,
	}


static func over(base: Dictionary, add: Dictionary) -> Dictionary:
	var d := base.duplicate()
	for k in add:
		d[k] = add[k]
	return d


# ---------------------------------------------------------------- body

func _mat(c: Color) -> Material:
	if not mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.roughness = 1.0
		m.next_pass = outline
		mats[c] = m
	return mats[c]


func _flat(c: Color) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _mesh(parent: Node3D, mesh: Mesh, c: Color, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _joint(parent: Node3D, n: String, pos: Vector3) -> Node3D:
	var j := Node3D.new()
	j.name = n
	j.position = pos
	parent.add_child(j)
	J[n] = j
	return j


static func _capsule(r: float, h: float) -> Mesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 14
	m.rings = 4
	return m


static func _cyl(top: float, bot: float, h: float) -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bot
	m.height = h
	m.radial_segments = 14
	return m


static func _box(s: Vector3) -> Mesh:
	var m := BoxMesh.new()
	m.size = s
	return m


static func _sphere(r: float, hemi := false) -> Mesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r if hemi else r * 2.0
	m.is_hemisphere = hemi
	m.radial_segments = 16
	m.rings = 8
	return m


func build(outline_mat: Material) -> void:
	outline = outline_mat
	mover = Node3D.new()
	add_child(mover)
	var pivot := _joint(mover, "pivot", V(0, 0.95, 0))
	var hips := _joint(pivot, "hips", Vector3.ZERO)
	_mesh(hips, _cyl(0.15, 0.16, 0.16), ROBE_IN, Vector3.ZERO, Vector3.ZERO, V(1, 1, 0.8))
	_mesh(hips, _cyl(0.165, 0.165, 0.07), INK, V(0, 0.07, 0), Vector3.ZERO, V(1, 1, 0.8))  # 허리띠
	var chest := _joint(hips, "chest", V(0, 0.05, 0))
	_mesh(chest, _capsule(0.16, 0.56), ROBE, V(0, 0.26, 0), Vector3.ZERO, V(1, 1, 0.72))
	_mesh(chest, _box(V(0.05, 0.3, 0.02)), ROBE_IN, V(0.03, 0.36, 0.11), V(0, 0, 22))  # 깃
	var head := _joint(chest, "head", V(0, 0.56, 0))
	_mesh(head, _cyl(0.04, 0.045, 0.1), SKIN, V(0, 0.02, 0))
	_mesh(head, _sphere(0.105), SKIN, V(0, 0.15, 0.01), Vector3.ZERO, V(0.9, 1.05, 1.0))
	_mesh(head, _sphere(0.113, true), INK, V(0, 0.15, -0.012), V(-28, 0, 0), V(0.93, 1.05, 1.0))  # 머리
	_mesh(head, _sphere(0.045), INK, V(0, 0.27, -0.03))  # 상투
	_mesh(head, _cyl(0.103, 0.103, 0.022), RED, V(0, 0.19, -0.005), V(-14, 0, 0), V(0.94, 1, 1.03))  # 머리띠
	for side in [["l", 1.0], ["r", -1.0]]:
		var s: String = side[0]
		var sx: float = side[1]
		var sh := _joint(chest, "sh_" + s, V(0.2 * sx, 0.47, 0))
		_mesh(sh, _sphere(0.066), ROBE)
		_mesh(sh, _capsule(0.056, 0.32), ROBE, V(0, -0.14, 0))
		var el := _joint(sh, "el_" + s, V(0, -0.28, 0))
		_mesh(el, _cyl(0.06, 0.12, 0.27), ROBE, V(0, -0.13, 0))  # 넓은 소매
		var wr := _joint(el, "wr_" + s, V(0, -0.27, 0))
		_mesh(wr, _sphere(0.042), SKIN, V(0, -0.04, 0))
		if s == "r":
			var sw := _joint(wr, "sword", V(0, -0.04, 0))
			_mesh(sw, _cyl(0.015, 0.015, 0.17), INK)
			_mesh(sw, _box(V(0.12, 0.025, 0.045)), INK, V(0, -0.095, 0))
			_mesh(sw, _box(V(0.036, 0.82, 0.008)), STEEL, V(0, -0.52, 0))
			_mesh(sw, _sphere(0.022), INK, V(0, 0.095, 0))
		var hp := _joint(hips, "hip_" + s, V(0.1 * sx, -0.02, 0))
		_mesh(hp, _capsule(0.07, 0.46), ROBE_IN, V(0, -0.21, 0))
		var kn := _joint(hp, "kn_" + s, V(0, -0.44, 0))
		_mesh(kn, _capsule(0.056, 0.44), ROBE_IN, V(0, -0.2, 0))
		_mesh(kn, _box(V(0.09, 0.07, 0.2)), INK, V(0, -0.45, 0.04))
	# 치마폭: 허리 둘레 24 줄기가 저마다 용수철로 벌어지고, 한 장의 천 면으로 이어 그린다
	var n := 24
	for i in n:
		panels.append({"a": TAU * i / n, "ang": 0.15, "vel": 0.0})
	skirt_mat = StandardMaterial3D.new()
	skirt_mat.vertex_color_use_as_albedo = true
	skirt_mat.vertex_color_is_srgb = true
	skirt_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	skirt_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	skirt_mat.roughness = 1.0
	skirt_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	skirt_mat.next_pass = outline
	var smi := MeshInstance3D.new()
	smi.mesh = skirt_im
	hips.add_child(smi)
	# 끈·소매·머리꼬리
	strands.append(Strand.new(head, V(0, 0.27, -0.06), 8, 0.075, 0.07, 0.015, _flat(INK)))
	strands.append(Strand.new(head, V(0.03, 0.19, -0.1), 7, 0.07, 0.035, 0.028, _flat(RED)))
	strands.append(Strand.new(head, V(-0.03, 0.19, -0.1), 6, 0.08, 0.035, 0.028, _flat(RED)))
	strands.append(Strand.new(J.wr_l, V(0, 0.06, 0), 4, 0.07, 0.2, 0.15, _flat(ROBE)))
	strands.append(Strand.new(J.wr_r, V(0, 0.06, 0), 4, 0.07, 0.2, 0.15, _flat(ROBE)))
	strands.append(Strand.new(hips, V(0.07, 0.07, 0.14), 6, 0.075, 0.05, 0.04, _flat(INK)))
	strands.append(Strand.new(hips, V(0.1, 0.07, 0.12), 5, 0.075, 0.05, 0.04, _flat(INK)))
	strands.append(Strand.new(J.sword, V(0, 0.11, 0), 5, 0.05, 0.03, 0.02, _flat(RED)))
	for st in strands:
		var mi := MeshInstance3D.new()
		mi.mesh = st.im
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.transform = Transform3D.IDENTITY
	trail_mat = StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.vertex_color_use_as_albedo = true
	trail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tmi := MeshInstance3D.new()
	tmi.mesh = trail_im
	tmi.top_level = true
	tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tmi)
	tmi.transform = Transform3D.IDENTITY
	_make_keys()
	last_pose = p_idle(0.0)
	_apply(last_pose)
	prev_hip = J.pivot.global_position


# ---------------------------------------------------------------- poses

func p_idle(tt: float) -> Dictionary:
	var b := sin(tt * 2.4)
	return over(rest(), {
		"pos": V(0, -0.03 - 0.006 * b, 0),
		"hips": V(0, -15, 0), "chest": V(2 + b, 20, 0), "head": V(0, -8, 0),
		"hip_l": V(-14, 0, 5), "kn_l": V(16, 0, 0), "hip_r": V(10, 0, -6), "kn_r": V(8, 0, 0),
		"sh_r": V(15, 0, -18), "el_r": V(-15, 0, 0), "wr_r": V(-45, 0, 0),
		"sh_l": V(-45, -30, 5), "el_l": V(-105, 0, 0),
	})


func _run_dist(tt: float) -> float:
	var sp := 6.0
	var ramp := 0.25
	return sp * tt * tt / (2.0 * ramp) if tt < ramp else sp * (tt - ramp * 0.5)


func p_run(tt: float) -> Dictionary:
	var ph := tt * 11.0
	var s := sin(ph)
	var c := cos(ph)
	var k := clampf(tt / 0.25, 0.0, 1.0)
	return over(rest(), {
		"pos": V(0, -0.07 + 0.06 * absf(s) * k, _run_dist(tt)),
		"hips": V(6, 8 * s, 0), "chest": V(22 * k, -10 * s, 0), "head": V(-18 * k, 8 * s, 0),
		"hip_l": V((-48 * s - 6) * k, 0, 3), "kn_l": V(20 + 70 * maxf(0.0, c) * k, 0, 0),
		"hip_r": V((48 * s - 6) * k, 0, -3), "kn_r": V(20 + 70 * maxf(0.0, -c) * k, 0, 0),
		"sh_r": V(60 * k, 0, -25), "el_r": V(-10, 0, 0), "wr_r": V(lerpf(-40, 15, k), 0, 0),
		"sh_l": V(30 * s * k + 25 * k, 0, 18), "el_l": V(-45, 0, 0),
	})


func _make_keys() -> void:
	var R := rest()
	var lunge := {"hip_r": V(-65, 0, -5), "kn_r": V(70, 0, 0), "hip_l": V(35, 0, 5), "kn_l": V(15, 0, 0)}
	var horse := {"hip_l": V(-25, 0, 22), "kn_l": V(40, 0, 0), "hip_r": V(-25, 0, -22), "kn_r": V(40, 0, 0)}
	var guard := over(R, {
		"pos": V(0, -0.12, 0), "hips": V(0, 10, 0), "chest": V(0, 15, 0),
		"sh_r": V(-55, 35, -10), "el_r": V(-75, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(-55, -35, 0), "el_l": V(-80, 0, 0),
		"hip_l": V(-20, 0, 8), "kn_l": V(30, 0, 0), "hip_r": V(15, 0, -8), "kn_r": V(25, 0, 0)})
	var thrust := over(over(R, lunge), {
		"pos": V(0, -0.25, 0.75), "hips": V(0, 15, 0), "chest": V(10, 25, 0), "head": V(0, -20, 0),
		"sh_r": V(-88, -5, 0), "el_r": V(0, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(40, 0, 55), "el_l": V(-15, 0, 0)})
	var land := over(R, {
		"pos": V(0, -0.22, 1.5), "chest": V(15, 10, 0),
		"hip_l": V(-45, 0, 6), "kn_l": V(70, 0, 0), "hip_r": V(15, 0, -6), "kn_r": V(50, 0, 0),
		"sh_r": V(10, 0, -60), "el_r": V(-10, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(-50, -30, 10), "el_l": V(-100, 0, 0)})
	keys["attack"] = [
		[0.0, p_idle(0.0)],
		[0.14, over(R, {"pos": V(0, -0.1, 0), "hips": V(0, -20, 0), "chest": V(0, -25, 0),
			"sh_r": V(35, 0, -20), "el_r": V(-95, 0, 0), "wr_r": V(-10, 0, 0),
			"sh_l": V(-60, -20, 0), "el_l": V(-60, 0, 0),
			"hip_l": V(-20, 0, 4), "kn_l": V(25, 0, 0), "hip_r": V(10, 0, -4), "kn_r": V(20, 0, 0)})],
		[0.26, thrust],
		[0.42, over(thrust, {"pos": V(0, -0.23, 0.8)})],
		[0.56, over(over(R, horse), {"pos": V(0, -0.18, 0.9), "chest": V(5, -40, 0), "hips": V(0, -25, 0),
			"sh_r": V(-80, -85, 0), "el_r": V(-10, 0, 0), "wr_r": V(0, 0, 0),
			"sh_l": V(-50, -30, 20), "el_l": V(-90, 0, 0)})],
		[0.72, over(over(R, horse), {"pos": V(0, -0.18, 1.05), "chest": V(5, 45, 0), "hips": V(0, 25, 0),
			"sh_r": V(-85, 75, 0), "el_r": V(-5, 0, 0), "wr_r": V(0, 0, 0),
			"sh_l": V(20, 0, 60), "el_l": V(-20, 0, 0)})],
		[0.86, over(over(R, horse), {"pos": V(0, -0.18, 1.08), "chest": V(0, 55, 0), "hips": V(0, 25, 0),
			"sh_r": V(-60, 95, 0), "el_r": V(-5, 0, 0), "wr_r": V(0, 0, 0),
			"sh_l": V(20, 0, 60), "el_l": V(-20, 0, 0)})],
		[1.02, over(R, {"pos": V(0, -0.36, 1.1), "chest": V(25, -20, 0), "hips": V(10, -10, 0),
			"sh_r": V(30, 0, -50), "el_r": V(-20, 0, 0), "wr_r": V(30, 0, 0),
			"sh_l": V(-30, -30, 30), "el_l": V(-80, 0, 0),
			"hip_l": V(-60, 0, 8), "kn_l": V(110, 0, 0), "hip_r": V(-40, 0, -8), "kn_r": V(90, 0, 0)})],
		[1.2, over(R, {"pos": V(0, 0.5, 1.3), "chest": V(-10, 0, 0),
			"sh_r": V(-170, 0, -15), "el_r": V(-5, 0, 0), "wr_r": V(0, 0, 0),
			"sh_l": V(-20, 0, 70), "el_l": V(-20, 0, 0),
			"hip_l": V(-60, 0, 0), "kn_l": V(100, 0, 0), "hip_r": V(10, 0, 0), "kn_r": V(30, 0, 0)})],
		[1.42, over(R, {"pos": V(0, 0.75, 1.4), "chest": V(-5, 0, 0),
			"sh_r": V(-150, 0, -50), "el_r": V(-5, 0, 0), "wr_r": V(0, 0, 0),
			"sh_l": V(-20, 0, 80), "el_l": V(-20, 0, 0),
			"hip_l": V(-60, 0, 0), "kn_l": V(100, 0, 0), "hip_r": V(10, 0, 0), "kn_r": V(30, 0, 0)})],
		[1.62, over(R, {"pos": V(0, 0.1, 1.45), "chest": V(5, 0, 0),
			"sh_r": V(-100, -40, -20), "el_r": V(-5, 0, 0), "wr_r": V(0, 0, 0),
			"sh_l": V(-30, 0, 60), "el_l": V(-30, 0, 0),
			"hip_l": V(-30, 0, 4), "kn_l": V(30, 0, 0), "hip_r": V(5, 0, -4), "kn_r": V(10, 0, 0)})],
		[1.78, land],
		[2.1, over(land, {"pos": V(0, -0.1, 1.5)})],
	]
	keys["block"] = [
		[0.0, p_idle(0.0)],
		[0.15, guard],
		[0.31, guard],
		[0.45, over(guard, {"pos": V(0, -0.2, -0.45), "chest": V(-12, 20, 0), "head": V(-12, 0, 0),
			"sh_r": V(-45, 40, -10), "el_r": V(-85, 0, 0),
			"hip_l": V(-30, 0, 8), "kn_l": V(50, 0, 0), "hip_r": V(30, 0, -8), "kn_r": V(40, 0, 0)})],
		[0.62, over(guard, {"pos": V(0, -0.18, -0.6), "chest": V(-4, 18, 0),
			"hip_l": V(-28, 0, 8), "kn_l": V(45, 0, 0), "hip_r": V(25, 0, -8), "kn_r": V(38, 0, 0)})],
		[0.9, over(p_idle(0.0), {"pos": V(0, -0.08, -0.6), "sh_r": V(-40, 0, -20), "el_r": V(-40, 0, 0), "wr_r": V(-20, 0, 0)})],
		[1.35, over(p_idle(0.0), {"pos": V(0, -0.03, -0.6)})],
	]
	var tuck := over(R, {"chest": V(40, 0, 0), "head": V(20, 0, 0),
		"sh_r": V(-60, 0, -60), "el_r": V(-60, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(-60, 0, 60), "el_l": V(-60, 0, 0),
		"hip_l": V(-100, 0, 0), "kn_l": V(140, 0, 0), "hip_r": V(-100, 0, 0), "kn_r": V(140, 0, 0)})
	var float_pose := over(R, {"chest": V(5, 10, 0),
		"sh_r": V(-10, 0, -85), "el_r": V(-10, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(-20, 0, 80), "el_l": V(-30, 0, 0),
		"hip_l": V(-35, 0, 6), "kn_l": V(60, 0, 0), "hip_r": V(-15, 0, -6), "kn_r": V(45, 0, 0)})
	var crouch := over(R, {"pos": V(0, -0.42, 0), "chest": V(30, 0, 0),
		"sh_r": V(50, 0, -30), "el_r": V(-10, 0, 0), "wr_r": V(40, 0, 0),
		"sh_l": V(50, 0, 30), "el_l": V(-10, 0, 0),
		"hip_l": V(-70, 0, 6), "kn_l": V(120, 0, 0), "hip_r": V(-70, 0, -6), "kn_r": V(120, 0, 0)})
	keys["leap"] = [
		[0.0, p_idle(0.0)],
		[0.28, crouch],
		[0.42, over(R, {"chest": V(-10, 0, 0),
			"sh_r": V(-150, 0, -30), "el_r": V(-10, 0, 0), "wr_r": V(0, 0, 0),
			"sh_l": V(-160, 0, 30), "el_l": V(-10, 0, 0),
			"hip_l": V(10, 0, 0), "kn_l": V(10, 0, 0), "hip_r": V(15, 0, 0), "kn_r": V(15, 0, 0)})],
		[0.62, tuck],
		[1.12, tuck],
		[1.35, float_pose],
		[1.75, over(float_pose, {"sh_r": V(0, 0, -70), "chest": V(10, 5, 0),
			"hip_l": V(-18, 0, 5), "kn_l": V(22, 0, 0), "hip_r": V(-8, 0, -5), "kn_r": V(16, 0, 0)})],
		[1.9, over(crouch, {"pos": V(0, -0.38, 0), "chest": V(25, 0, 0),
			"hip_l": V(-55, 0, 8), "kn_l": V(95, 0, 0), "hip_r": V(-42, 0, -8), "kn_r": V(88, 0, 0),
			"sh_r": V(20, 0, -50), "wr_r": V(0, 0, 0), "sh_l": V(-40, -20, 40), "el_l": V(-90, 0, 0)})],
		[2.35, p_idle(0.0)],
	]
	var idle := p_idle(0.0)
	# 질풍참: 낮게 웅크렸다 쏜살같이 지나가며 올려 벤다
	var low := over(R, {"pos": V(0, -0.3, 0), "chest": V(35, 0, 0), "head": V(-25, 0, 0),
		"sh_r": V(45, 0, -20), "el_r": V(-15, 0, 0), "wr_r": V(40, 0, 0),
		"sh_l": V(-40, -20, 10), "el_l": V(-100, 0, 0),
		"hip_l": V(-50, 0, 5), "kn_l": V(90, 0, 0), "hip_r": V(15, 0, -5), "kn_r": V(60, 0, 0)})
	var dashp := over(low, {"pos": V(0, -0.22, 0), "chest": V(50, 0, 0), "head": V(-35, 0, 0),
		"hip_l": V(-55, 0, 5), "kn_l": V(30, 0, 0), "hip_r": V(45, 0, -5), "kn_r": V(40, 0, 0), "sh_r": V(60, 0, -15)})
	var cutp := over(over(R, lunge), {"pos": V(0, -0.25, 0), "chest": V(10, 15, 0),
		"sh_r": V(-125, 0, -10), "el_r": V(0, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(40, 0, 50), "el_l": V(-20, 0, 0)})
	keys["dash"] = [[0.0, idle], [0.16, low], [0.3, dashp], [0.5, dashp], [0.58, cutp],
		[0.8, over(cutp, {"sh_r": V(-140, 0, -10)})], [1.1, idle]]
	# 검기: 머리 위로 크게 들었다 내리치며 먹빛 초승달을 날린다
	var wind := over(R, {"pos": V(0, -0.08, 0), "chest": V(-15, 0, 0), "head": V(-5, 0, 0),
		"sh_r": V(-165, 0, -12), "el_r": V(-50, 0, 0), "wr_r": V(-40, 0, 0),
		"sh_l": V(-85, 0, 5), "el_l": V(-15, 0, 0),
		"hip_l": V(-35, 0, 6), "kn_l": V(30, 0, 0), "hip_r": V(25, 0, -6), "kn_r": V(15, 0, 0)})
	var down := over(over(R, lunge), {"pos": V(0, -0.26, 0.35), "chest": V(35, 0, 0), "head": V(-20, 0, 0),
		"sh_r": V(-35, 0, -10), "el_r": V(0, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(30, 0, 55), "el_l": V(-20, 0, 0)})
	keys["qi"] = [[0.0, idle], [0.3, wind], [0.4, wind], [0.5, down], [0.85, down], [1.35, over(idle, {"pos": V(0, -0.03, 0.35)})]]
	# 뒤로 피하기
	var push := over(R, {"pos": V(0, -0.18, 0), "chest": V(-10, 0, 0),
		"hip_l": V(-30, 0, 5), "kn_l": V(50, 0, 0), "hip_r": V(-20, 0, -5), "kn_r": V(45, 0, 0),
		"sh_r": V(20, 0, -30), "sh_l": V(-50, -20, 10), "el_l": V(-100, 0, 0)})
	var air := over(R, {"pos": V(0, 0.5, -1.3), "chest": V(-25, 0, 0), "head": V(-15, 0, 0),
		"hip_l": V(-70, 0, 8), "kn_l": V(100, 0, 0), "hip_r": V(-40, 0, -8), "kn_r": V(110, 0, 0),
		"sh_r": V(-20, 0, -70), "el_r": V(-10, 0, 0), "wr_r": V(-20, 0, 0), "sh_l": V(-20, 0, 70), "el_l": V(-20, 0, 0)})
	var landb := over(crouch, {"pos": V(0, -0.36, -2.0), "chest": V(20, 0, 0),
		"sh_r": V(10, 0, -50), "wr_r": V(0, 0, 0), "sh_l": V(-50, -20, 20), "el_l": V(-100, 0, 0)})
	keys["dodge"] = [[0.0, idle], [0.1, push], [0.32, air], [0.52, landb], [0.95, over(idle, {"pos": V(0, -0.03, -2.0)})]]
	# 검지 기공: 왼손 검지로 찔러 기를 쏜다
	var draw := over(R, {"pos": V(0, -0.08, 0), "chest": V(0, -30, 0), "hips": V(0, -15, 0),
		"sh_l": V(-30, 0, 10), "el_l": V(-125, 0, 0), "sh_r": V(25, 0, -25), "wr_r": V(-30, 0, 0),
		"hip_l": V(-25, 0, 6), "kn_l": V(30, 0, 0), "hip_r": V(15, 0, -6), "kn_r": V(20, 0, 0)})
	var poke := over(R, {"pos": V(0, -0.24, 0.35), "chest": V(10, 30, 0), "hips": V(0, 15, 0),
		"sh_l": V(-92, 0, 0), "el_l": V(-5, 0, 0), "sh_r": V(45, 0, -30), "el_r": V(-10, 0, 0), "wr_r": V(30, 0, 0),
		"hip_l": V(-60, 0, 5), "kn_l": V(65, 0, 0), "hip_r": V(35, 0, -5), "kn_r": V(15, 0, 0)})
	keys["finger"] = [[0.0, idle], [0.25, draw], [0.38, poke], [0.8, poke], [1.25, over(idle, {"pos": V(0, -0.03, 0.35)})]]
	# 공중 내려찍기
	var up := over(R, {"chest": V(-10, 0, 0), "sh_r": V(-175, 0, -10), "el_r": V(-5, 0, 0), "wr_r": V(0, 0, 0),
		"sh_l": V(-30, 0, 60), "el_l": V(-30, 0, 0),
		"hip_l": V(-80, 0, 5), "kn_l": V(120, 0, 0), "hip_r": V(-10, 0, -5), "kn_r": V(60, 0, 0)})
	var dive := over(R, {"chest": V(50, 0, 0), "head": V(-30, 0, 0),
		"sh_r": V(-20, 0, -5), "el_r": V(-10, 0, 0), "wr_r": V(-10, 0, 0),
		"sh_l": V(10, 0, 70), "el_l": V(-10, 0, 0),
		"hip_l": V(30, 0, 5), "kn_l": V(40, 0, 0), "hip_r": V(40, 0, -5), "kn_r": V(60, 0, 0)})
	var slam := over(crouch, {"pos": V(0, -0.45, 0), "chest": V(55, 0, 0), "head": V(-30, 0, 0),
		"sh_r": V(-20, 0, -5), "el_r": V(-15, 0, 0), "wr_r": V(-15, 0, 0), "sh_l": V(0, 0, 75), "el_l": V(-10, 0, 0),
		"hip_l": V(-80, 0, 8), "kn_l": V(120, 0, 0), "hip_r": V(-10, 0, -8), "kn_r": V(130, 0, 0)})
	keys["plunge"] = [[0.0, idle], [0.22, crouch], [0.36, over(R, {"sh_r": V(-150, 0, -20), "sh_l": V(-150, 0, 20)})],
		[0.55, up], [0.85, up], [0.98, dive], [1.06, slam], [1.45, slam], [1.9, idle]]
	# 피격: 맞고 밀려나 무릎 꿇었다 일어난다
	var recoil := over(R, {"pos": V(0, -0.06, -0.25), "chest": V(-32, 0, 0), "head": V(-25, 0, 0),
		"sh_r": V(-35, 0, -55), "el_r": V(-20, 0, 0), "wr_r": V(-20, 0, 0), "sh_l": V(-45, 0, 55), "el_l": V(-30, 0, 0),
		"hip_l": V(-20, 0, 5), "kn_l": V(15, 0, 0), "hip_r": V(15, 0, -5), "kn_r": V(10, 0, 0)})
	var stagger := over(recoil, {"pos": V(0, -0.18, -0.75), "chest": V(-12, 0, 0), "head": V(-5, 0, 0),
		"hip_l": V(-35, 0, 5), "kn_l": V(50, 0, 0), "hip_r": V(25, 0, -5), "kn_r": V(45, 0, 0),
		"sh_r": V(0, 0, -35), "sh_l": V(-20, 0, 35)})
	var kneel := over(R, {"pos": V(0, -0.52, -0.85), "chest": V(28, 0, 0), "head": V(20, 0, 0),
		"hip_l": V(-85, 0, 6), "kn_l": V(85, 0, 0), "hip_r": V(5, 0, -6), "kn_r": V(95, 0, 0),
		"sh_r": V(-50, 0, -15), "el_r": V(-35, 0, 0), "wr_r": V(55, 0, 0),
		"sh_l": V(-25, 0, 10), "el_l": V(-60, 0, 0)})
	keys["hit"] = [[0.0, idle], [0.07, recoil], [0.3, stagger], [0.55, kneel], [1.25, kneel],
		[1.75, over(idle, {"pos": V(0, -0.03, -0.85)})]]


static func _sm(w: float) -> float:
	return w * w * (3.0 - 2.0 * w)


static func mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var d := {}
	for k in b:
		d[k] = lerp(a.get(k, b[k]), b[k], w)
	return d


func kpose(tt: float, ks: Array) -> Dictionary:
	if tt <= ks[0][0]:
		return ks[0][1].duplicate()
	for i in range(1, ks.size()):
		if tt <= ks[i][0]:
			var w: float = (tt - ks[i - 1][0]) / (ks[i][0] - ks[i - 1][0])
			return mix(ks[i - 1][1], ks[i][1], _sm(w))
	return ks[-1][1].duplicate()


func pose(n: String, tt: float) -> Dictionary:
	match n:
		"run":
			return p_run(tt)
		"attack":
			var p := kpose(tt, keys.attack)
			p.pivot = V(0, fposmod(360.0 * _sm(clampf((tt - 1.08) / 0.45, 0, 1)), 360.0), 0)
			return p
		"leap":
			var p := kpose(tt, keys.leap)
			var u := clampf((tt - 0.36) / 1.5, 0.0, 1.0)
			p.pos += V(0, 2.8 * 4.0 * u * (1.0 - u), 6.0 * u)
			p.pivot = V(fposmod(360.0 * _sm(clampf((tt - 0.55) / 0.62, 0, 1)), 360.0), 0, 0)
			return p
		"dash":
			var p := kpose(tt, keys.dash)
			p.pos += V(0, 0, 5.0 * _sm(clampf((tt - 0.18) / 0.42, 0.0, 1.0)))
			return p
		"plunge":
			var p := kpose(tt, keys.plunge)
			var y := 0.0
			if tt > 0.3 and tt < 0.8:
				y = 3.0 * sin(PI * 0.5 * (tt - 0.3) / 0.5)
			elif tt >= 0.8 and tt < 0.86:
				y = 3.0
			elif tt >= 0.86 and tt < 1.06:
				y = 3.0 * (1.0 - pow((tt - 0.86) / 0.2, 2.0))
			p.pos += V(0, y, 2.5 * _sm(clampf((tt - 0.3) / 0.76, 0.0, 1.0)))
			return p
		"qi", "dodge", "finger", "hit", "block":
			return kpose(tt, keys[n])
	return p_idle(tt)


# ---------------------------------------------------------------- play

func play(n: String, dur := -1.0) -> void:
	_bake()
	action = n
	t = 0.0
	length = dur if dur > 0.0 else LEN.get(n, -1.0)
	blend_t = 0.0


func _bake() -> void:
	var end_pos: Vector3 = last_pose.pos
	var flat := Vector3(end_pos.x, 0, end_pos.z)
	position += basis * flat
	from_pose = last_pose.duplicate()
	from_pose.pos = end_pos - flat
	from_pose.pivot = Vector3.ZERO
	prev_spin = 0.0


func step(dt: float) -> void:
	var t0 := t
	t += dt
	if length > 0.0 and t >= length:
		if queue.is_empty():
			play("idle")
		else:
			var nx: Array = queue.pop_front()
			play(nx[0], nx[1])
		t0 = -1.0
		t = 0.0
	for e in EVENTS.get(action, []):
		if t0 < e[0] and e[0] <= t:
			event.emit(e[1], _event_pos(e[1]))
	var p := pose(action, t)
	if blend_t < BLEND:
		p = mix(from_pose, p, _sm(blend_t / BLEND))
		blend_t += dt
	_apply(p)
	last_pose = p
	_secondary(dt, p)


func _event_pos(n: String) -> Vector3:
	var fwd := global_basis.z
	if n == "qi":
		return (blade[0] + blade[1]) * 0.5 if blade.size() == 2 else J.sword.global_transform * V(0, -0.55, 0)
	if n == "bolt":
		return J.wr_l.global_position + fwd * 0.15
	if n == "hitspark":
		return J.chest.global_position + V(0, 0.3, 0) + fwd * 0.25
	if n == "slam":
		var tip: Vector3 = blade[1] if blade.size() == 2 else J.sword.global_transform * V(0, -0.93, 0)
		return Vector3(tip.x, 0.02, tip.z)
	if n == "spark":
		return J.sword.global_transform * V(0, -0.55, 0)
	var f: Vector3 = (J.kn_l.global_transform * V(0, -0.45, 0) + J.kn_r.global_transform * V(0, -0.45, 0)) * 0.5
	return Vector3(f.x, 0.02, f.z)


func _apply(p: Dictionary) -> void:
	mover.position = p.pos
	J.pivot.rotation_degrees = p.pivot
	for j in JOINTS:
		J[j].rotation_degrees = p[j]


# ---------------------------------------------------------------- secondary motion

func _secondary(dt: float, p: Dictionary) -> void:
	var hp: Vector3 = J.pivot.global_position
	hip_vel = hip_vel.lerp((hp - prev_hip) / maxf(dt, 0.0001), 0.5)
	prev_hip = hp
	var spin: float = p.pivot.y + p.pivot.x
	var ds := wrapf(spin - prev_spin, -180.0, 180.0)
	spin_rate = lerpf(spin_rate, ds / maxf(dt, 0.0001), 0.5)
	prev_spin = spin
	_panels(dt)
	for st in strands:
		st.step(dt)
		if cam:
			st.draw(cam.global_position)
	_trail(dt)


func _panels(dt: float) -> void:
	var hips: Node3D = J.hips
	var inv := hips.global_transform.affine_inverse()
	var binv := hips.global_transform.basis.inverse()
	var want := binv * (V(0, -1, 0) - hip_vel * 0.07)
	var fling := minf(0.6, absf(spin_rate) / 1200.0)
	var legs := []
	for s in ["l", "r"]:
		var kn: Node3D = J["kn_" + s]
		legs.append(inv * kn.global_position)
		legs.append(inv * (kn.global_transform * V(0, -0.42, 0)))
	for pn in panels:
		var d := Vector3(sin(pn.a), 0, cos(pn.a))
		var target := atan2(want.dot(d), -want.y) + 0.14 + fling
		var need := -1.0
		for lp in legs:
			var hz := Vector2(lp.x, lp.z)
			if hz.length() < 0.03 or -lp.y > 0.88:
				continue
			var side := hz.normalized().dot(Vector2(d.x, d.z))
			if side < 0.55:
				continue
			var reach: float = hz.dot(Vector2(d.x, d.z)) + 0.07 - 0.135
			need = maxf(need, atan2(reach, maxf(0.08, -lp.y - 0.04)) * smoothstep(0.55, 0.85, side))
		target = clampf(maxf(target, need), -0.2, 1.35)
		pn.vel += ((target - pn.ang) * 160.0 - pn.vel * 16.0) * dt
		pn.ang += pn.vel * dt
		if pn.ang < need:
			pn.ang = need
			pn.vel = maxf(pn.vel, 0.0)
	_draw_skirt()


func _draw_skirt() -> void:
	var n := panels.size()
	var cols := []
	for i in n:
		# 이웃 줄기와 조금 섞어 천이 이어져 보이게
		var ang: float = panels[i].ang * 0.6 + (panels[(i + 1) % n].ang + panels[(i - 1 + n) % n].ang) * 0.2
		var a: float = panels[i].a
		var d := Vector3(sin(a), 0, cos(a))
		var dir := d * sin(ang) - Vector3.UP * cos(ang)
		var nor := d * cos(ang) + Vector3.UP * sin(ang)
		cols.append([d * 0.135 + V(0, 0.05, 0), dir, nor])
	skirt_im.clear_surfaces()
	skirt_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, skirt_mat)
	for i in n:
		var c0: Array = cols[i]
		var c1: Array = cols[(i + 1) % n]
		for r in SKIRT_ROWS.size() - 1:
			var s0: float = SKIRT_ROWS[r][0]
			var s1: float = SKIRT_ROWS[r + 1][0]
			var q := [
				[c0[0] + c0[1] * s0, c0[2], SKIRT_ROWS[r][1]],
				[c1[0] + c1[1] * s0, c1[2], SKIRT_ROWS[r][1]],
				[c1[0] + c1[1] * s1, c1[2], SKIRT_ROWS[r + 1][1]],
				[c0[0] + c0[1] * s1, c0[2], SKIRT_ROWS[r + 1][1]],
			]
			for k in [0, 1, 2, 0, 2, 3]:
				skirt_im.surface_set_color(q[k][2])
				skirt_im.surface_set_normal(q[k][1])
				skirt_im.surface_add_vertex(q[k][0])
	skirt_im.surface_end()


func _trail(dt: float) -> void:
	var sw: Node3D = J.sword
	var b := sw.global_transform * V(0, -0.25, 0)
	var tip := sw.global_transform * V(0, -0.93, 0)
	if blade.size() == 2:
		b = blade[0]
		tip = blade[1]
	trail.push_front([b, tip])
	if trail.size() > 7:
		trail.pop_back()
	var sp := (tip - prev_tip).length() / maxf(dt, 0.0001)
	prev_tip = tip
	trail_alpha = lerpf(trail_alpha, clampf((sp - 5.0) / 6.0, 0.0, 1.0), 0.5)
	trail_im.clear_surfaces()
	if trail_alpha < 0.03 or trail.size() < 2:
		return
	trail_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, trail_mat)
	for i in trail.size():
		var a := trail_alpha * (1.0 - float(i) / (trail.size() - 1)) * 0.45
		trail_im.surface_set_color(Color(0.12, 0.13, 0.17, a))
		trail_im.surface_add_vertex(trail[i][0])
		trail_im.surface_set_color(Color(0.12, 0.13, 0.17, a))
		trail_im.surface_add_vertex(trail[i][1])
	trail_im.surface_end()


class Strand:
	var anchor: Node3D
	var off: Vector3
	var seg: float
	var w0: float
	var w1: float
	var pts: Array[Vector3] = []
	var old: Array[Vector3] = []
	var im := ImmediateMesh.new()
	var mat: Material

	func _init(a: Node3D, o: Vector3, n: int, s: float, wa: float, wb: float, m: Material) -> void:
		anchor = a
		off = o
		seg = s
		w0 = wa
		w1 = wb
		mat = m
		var p := a.global_transform * o
		for i in n:
			pts.append(p + Vector3(0, -s * i, 0))
			old.append(p + Vector3(0, -s * i, 0))

	func step(dt: float) -> void:
		pts[0] = anchor.global_transform * off
		old[0] = pts[0]
		var g := Vector3(0, -9.8, 0) * dt * dt
		for i in range(1, pts.size()):
			var v := (pts[i] - old[i]) * 0.93
			old[i] = pts[i]
			pts[i] += v + g
		for k in 3:
			for i in range(1, pts.size()):
				var d := pts[i] - pts[i - 1]
				var l := d.length()
				if l > 0.0001:
					pts[i] = pts[i - 1] + d / l * seg
		for i in pts.size():
			if pts[i].y < 0.01:
				pts[i].y = 0.01

	func draw(cam_pos: Vector3) -> void:
		im.clear_surfaces()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
		var n := pts.size()
		for i in n:
			var dir := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var side := dir.cross((cam_pos - pts[i]).normalized()).normalized()
			var w := lerpf(w0, w1, float(i) / (n - 1)) * 0.5
			im.surface_add_vertex(pts[i] - side * w)
			im.surface_add_vertex(pts[i] + side * w)
		im.surface_end()

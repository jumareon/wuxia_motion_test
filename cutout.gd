class_name Cutout
extends Node3D
## 종이인형(컷아웃) 시험: 입상 그림 한 장을 조각낸 판들을 Hero 의 3D 뼈대에 붙인다.
## 각 조각의 각도 = 뼈대 뼈를 카메라 평면에 비춘 각도 - 그림 속 같은 뼈의 각도.
## 위치는 부모 조각에서 이어 붙인다(그림 비율 그대로). 3D 인형은 그림자만 드리운다.

const K := 0.0016            # 그림 1px = 0.0016m (삿갓 포함 키 약 1.8m)
const RISE := 0.19           # 그림 다리가 뼈대보다 길어 골반을 이만큼 올린다
const LEG := 1.08            # 신발 위치: 골반→발목 3D 거리에 곱함 (그림 골반→신발목 0.95m / 뼈대 0.88m)
const ORDER := ["hair", "shin_b", "shin_f", "boot_b", "boot_f", "skirt_m", "skirt_b", "skirt_f", "torso", "head", "arm_f", "sword", "arm_s"]
const HIP_IMG := Vector2(480, 455)

var hero: Hero
var cam: Camera3D
var meta := {}
var parts := {}
var R := Vector3.RIGHT
var U := Vector3.UP
var s := 1.0
var origin := Vector3.ZERO


func setup(h: Hero, c: Camera3D) -> void:
	hero = h
	cam = c
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://parts/parts.json"))
	for i in ORDER.size():
		var n: String = ORDER[i]
		var m: Dictionary = meta[n]
		var sz := Vector2(m.size[0], m.size[1])
		var pv := Vector2(m.pivot[0], m.pivot[1])
		var q := QuadMesh.new()
		q.size = sz
		q.center_offset = Vector3(sz.x * 0.5 - pv.x, -(sz.y * 0.5 - pv.y), 0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = load("res://parts/%s.png" % m.get("tex", n))
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.render_priority = 10 + i
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi)
		parts[n] = mi
	for v in VIEWS:
		_load_view(v)
	# 3D 인형은 그림자만
	_shadow_only(hero.mover)
	for c2 in hero.get_children():
		if c2 is MeshInstance3D and c2.mesh != hero.trail_im:
			c2.visible = false


func _shadow_only(n: Node) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for c in n.get_children():
		_shadow_only(c)


static func _img(v: Vector2) -> Vector2:
	return Vector2(v.x, -v.y)  # 그림 좌표(아래로 +) → 위로 +


func _pv(n: String) -> Vector2:
	return _img(Vector2(meta[n].pivot_img[0], meta[n].pivot_img[1]))


func _proj(d: Vector3) -> Vector2:
	return Vector2(s * d.dot(R), d.dot(U))


func _ang3(a: Vector3, b: Vector3) -> float:
	return _proj(b - a).angle()


func _ang_img(a: Vector2, b: Vector2) -> float:
	return (_img(b) - _img(a)).angle()


static func _rot(a: float) -> Transform2D:
	return Transform2D(a, Vector2.ZERO)


func _bone(j: String, local := Vector3(0, -1, 0)) -> Array:
	var n: Node3D = hero.J[j]
	return [n.global_position, n.global_transform * local]


var ghosts: Array = []
var _gc := 0


## 잔상: 지금 조각들을 먹빛으로 복사해 두고 서서히 지운다
func _ghost() -> void:
	var list: Array = parts.values() if view == "side" else vparts[view].values()
	for src: MeshInstance3D in list:
		var g := MeshInstance3D.new()
		g.mesh = src.mesh
		var m: StandardMaterial3D = src.material_override.duplicate()
		m.albedo_color = Color(0.45, 0.5, 0.6, 0.32)
		m.render_priority = 2
		g.material_override = m
		g.top_level = true
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		g.global_transform = src.global_transform
		ghosts.append([g, m, 0.0])


func _fade(dt: float) -> void:
	for gh in ghosts.duplicate():
		gh[2] += dt
		var k: float = gh[2] / 0.32
		if k >= 1.0:
			gh[0].queue_free()
			ghosts.erase(gh)
			continue
		gh[1].albedo_color.a = 0.32 * (1.0 - k)


func update(dt := 1.0 / 60.0) -> void:
	_fade(dt)
	_gc += 1
	if hero.action in Hero.GHOST and hero.hip_vel.length() > 2.5 and _gc % 3 == 0:
		_ghost()
	R = cam.global_basis.x
	U = cam.global_basis.y
	var hips: Node3D = hero.J.hips
	var fwd: Vector3 = hips.global_basis.z
	# 보는 방향: 카메라 쪽이면 앞모습, 반대면 뒷모습, 그 밖엔 옆모습
	var toward := Vector3(fwd.x, 0, fwd.z).normalized().dot(Vector3(cam.global_basis.z.x, 0, cam.global_basis.z.z).normalized())
	view = "front" if toward > 0.75 else ("back" if toward < -0.75 else "side")
	for n in parts:
		parts[n].visible = view == "side"
	for v in vparts:
		for n in vparts[v]:
			vparts[v][n].visible = view == v
	if view != "side":
		_update_fb(VIEWS[view])
		return
	s = 1.0 if fwd.dot(R) >= 0.0 else -1.0
	origin = hips.global_position + Vector3.UP * RISE
	var X := {}   # 이름 → Transform2D (그림 px, 위로+ → 인물 평면 m)
	# 골반 기준 각
	var hb := _bone("hips")
	var root_rot := _ang3(hb[0], hb[1]) + PI * 0.5
	# 몸통
	var ch: Node3D = hero.J.chest
	var hd: Node3D = hero.J.head
	var tr := _ang3(ch.global_position, hd.global_position) - _ang_img(Vector2(500, 455), Vector2(490, 232))
	X.torso = _place(Vector2.ZERO, tr, _img(Vector2(500, 455)))
	# 도포 앞뒤: 골반 각 + 다리 각의 60%
	var ar := _ankle("r")
	var al := _ankle("l")
	var lr := _ang3(hero.J.hip_r.global_position, ar) - _ang_img(HIP_IMG, Vector2(365, 1050))
	var ll := _ang3(hero.J.hip_l.global_position, al) - _ang_img(HIP_IMG, Vector2(545, 1040))
	X.skirt_b = _place(Vector2.ZERO, lerp_angle(root_rot, lr, 0.85), _img(HIP_IMG))
	X.skirt_f = _place(Vector2.ZERO, lerp_angle(root_rot, ll, 0.85), _img(HIP_IMG))
	# 가운데 자락: 두 다리 각의 가운데, 벌어진 만큼 옆으로 넓힌다
	var mid := lerp_angle(lerp_angle(root_rot, lr, 0.85), lerp_angle(root_rot, ll, 0.85), 0.5)
	var spread := absf(angle_difference(lr, ll))
	var wide := Transform2D(Vector2(1.0 + spread * 0.3, 0), Vector2(0, 1), Vector2.ZERO)
	X.skirt_m = _place(Vector2.ZERO, mid, _img(HIP_IMG), wide)
	# 머리·머리카락 (몸통에 이어 붙임)
	var neck := _at(X.torso, _pv("head"))
	var hu := _bone("head", Vector3(0, 1, 0))
	var hr := _ang3(hu[0], hu[1]) - PI * 0.5
	X.head = _place(neck, hr, _pv("head"))
	X.hair = _place(neck, hr, _pv("hair"))
	# 칼 든 팔: 어깨→손목 방향, 팔꿈치 굽힘만큼 길이를 줄인다
	var shp := _at(X.torso, _pv("arm_s"))
	var sh: Node3D = hero.J.sh_r
	var wr: Node3D = hero.J.wr_r
	var arot := _ang3(sh.global_position, wr.global_position) - _ang_img(Vector2(425, 275), Vector2(315, 600))
	var st := clampf(sh.global_position.distance_to(wr.global_position) / 0.55, 0.7, 1.12)
	var u := (_img(Vector2(315, 600)) - _img(Vector2(425, 275))).normalized()
	var stretch := Transform2D(Vector2(1, 0) + u * u.x * (st - 1.0), Vector2(0, 1) + u * u.y * (st - 1.0), Vector2.ZERO)
	X.arm_s = _place(shp, arot, _pv("arm_s"), stretch)
	# 검지 세운 앞팔: 윗팔(어깨→팔꿈치) 방향을 따른다
	var fsh := _at(X.torso, _pv("arm_f"))
	var frot := _ang3(hero.J.sh_l.global_position, hero.J.el_l.global_position) - _ang_img(Vector2(560, 275), Vector2(650, 430))
	X.arm_f = _place(fsh, frot, _pv("arm_f"))
	# 검: 손에 이어 붙임
	var grip := _at(X.arm_s, _pv("sword"))
	var sb := _bone("sword")
	var srot := _ang3(sb[0], sb[1]) - _ang_img(Vector2(312, 605), Vector2(12, 1012))
	X.sword = _place(grip, srot, _pv("sword"))
	# 신발: 3D 발목 자리에, 정강이 방향으로
	var hp3 := hips.global_position
	for side in [["r", "boot_b"], ["l", "boot_f"]]:
		var a := _ankle(side[0])
		var kb := _bone("kn_" + side[0])
		var brot := _ang3(kb[0], kb[1]) + PI * 0.5
		var bp := _proj(a - hp3) * LEG
		X[side[1]] = _place(bp, brot, _pv(side[1]))
		# 바지 다리: 신발목에서 무릎까지 늘인 먹빛 띠 (도포 아래 빈틈을 메움)
		var kp := _proj(hero.J["kn_" + side[0]].global_position - hp3) * LEG + Vector2(0, 0.12)
		var top: Vector2 = X[side[1]] * _img(Vector2(meta[side[1]].pivot_img[0], meta[side[1]].pivot_img[1] + 4))
		var v: Vector2 = kp - top
		var sn: String = "shin_" + side[1].substr(5)
		var sl := clampf(minf(v.length(), 0.22) / (230.0 * K), 0.2, 2.0)   # 도포 자락 아래만 잇는다
		X[sn] = _place(top, v.angle() - PI * 0.5, _pv(sn), Transform2D(Vector2(1, 0), Vector2(0, sl), Vector2.ZERO))
	for n in ORDER:
		_put(parts[n], X[n])
	# 검 궤적은 그림 속 검을 따라
	var t: Transform2D = X.sword
	hero.blade = [_world(t * _img(Vector2(250, 690))), _world(t * _img(Vector2(12, 1012)))]


func _ankle(side: String) -> Vector3:
	var kn: Node3D = hero.J["kn_" + side]
	return kn.global_transform * Vector3(0, -0.42, 0)


## pos: 이 조각의 기준점이 놓일 인물 평면 좌표(m), rot: 회전, pivot: 그림 속 기준점(위로+ px)
func _place(pos: Vector2, rot: float, pivot: Vector2, extra := Transform2D.IDENTITY) -> Transform2D:
	var m := _rot(rot) * extra
	m = Transform2D(m.x * K, m.y * K, Vector2.ZERO)
	m.origin = pos - m.basis_xform(pivot)
	return m


func _at(t: Transform2D, p: Vector2) -> Vector2:
	return t * p


func _world(p: Vector2) -> Vector3:
	return origin + R * (s * p.x) + U * p.y


func _put(mi: MeshInstance3D, t: Transform2D) -> void:
	# 사각형은 기준점이 원점이므로, 조각의 기준점 = t * pivot
	var n := ""
	for k in parts:
		if parts[k] == mi:
			n = k
	var pv := _pv(n)
	var o := t * pv
	var bx := R * (s * t.x.x) + U * t.x.y
	var by := R * (s * t.y.x) + U * t.y.y
	var bz := bx.cross(by).normalized() * K
	mi.global_transform = Transform3D(Basis(bx, by, bz), _world(o))


# ---------------------------------------------------------------- 앞모습·뒷모습 (위·아래 방향)

## 그림마다 다른 기준점: 골반·목·팔(어깨→끝, 끝 관절, 길이)·검(손잡이→끝)·신발목·골반 올림·다리 배율
const VIEWS := {
	"front": {"name": "front", "rise": 0.154, "leg": 1.04, "hip": Vector2(440, 470), "neck": Vector2(440, 228),
		"boot_a": Vector2(340, 1038), "boot_b": Vector2(535, 1038),
		"arm_r": [Vector2(335, 270), Vector2(215, 600), "wr_r", 0.55], "arm_l": [Vector2(545, 270), Vector2(640, 440), "el_l", 0.28],
		"sword": [Vector2(215, 610), Vector2(22, 1075)], "hair": false},
	"back": {"name": "back", "rise": 0.21, "leg": 1.09, "hip": Vector2(440, 470), "neck": Vector2(430, 215),
		"boot_a": Vector2(505, 1068), "boot_b": Vector2(360, 1068),
		"arm_r": [Vector2(530, 265), Vector2(615, 630), "wr_r", 0.55], "arm_l": [Vector2(330, 265), Vector2(240, 640), "wr_l", 0.55],
		"sword": [Vector2(620, 622), Vector2(770, 1010)], "hair": true},
}
const VORDER := ["skirt_m", "shin_a", "shin_b", "boot_a", "boot_b", "skirt_a", "skirt_b", "torso", "hair", "head", "sword", "arm_r", "arm_l"]
var view := "side"
var vparts := {}
var vmeta := {}


func _load_view(v: String) -> void:
	var md: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://parts/%s/parts.json" % v))
	vmeta[v] = md
	vparts[v] = {}
	for i in VORDER.size():
		var n: String = VORDER[i]
		if not md.has(n):
			continue
		var m: Dictionary = md[n]
		var sz := Vector2(m.size[0], m.size[1])
		var pv := Vector2(m.pivot[0], m.pivot[1])
		var q := QuadMesh.new()
		q.size = sz
		q.center_offset = Vector3(sz.x * 0.5 - pv.x, -(sz.y * 0.5 - pv.y), 0)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = load("res://parts/%s.png" % (m.tex if m.has("tex") else v + "/" + n))
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mat.render_priority = 10 + i
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		mi.visible = false
		add_child(mi)
		vparts[v][n] = mi


func _vpv(v: String, n: String) -> Vector2:
	var m: Dictionary = vmeta[v][n]
	return _img(Vector2(m.pivot_img[0], m.pivot_img[1]))


## 비춘 길이 / 실제 길이 → 그림을 그 뼈 방향으로 줄이거나 늘인다 (앞뒤로 뻗은 팔·검이 짧아 보이게)
func _squash(dir_img: Vector2, k: float) -> Transform2D:
	var u := dir_img.normalized()
	return Transform2D(Vector2(1, 0) + u * u.x * (k - 1.0), Vector2(0, 1) + u * u.y * (k - 1.0), Vector2.ZERO)


func _limb(v: String, X: Dictionary, n: String, spec: Array, a3: Vector3, b3: Vector3, parent: Transform2D, lo: float, hi: float) -> void:
	var p0: Vector2 = spec[0]
	var p1: Vector2 = spec[1]
	var d := _proj(b3 - a3)
	var rest := _ang_img(p0, p1)
	var k := clampf(d.length() / maxf(b3.distance_to(a3), 0.001), lo, hi)
	var rot := (d.angle() - rest) if d.length() > 0.04 else 0.0
	X[n] = _place(parent * _img(p0), rot, _img(p0), _squash(_img(p1) - _img(p0), k))


func _update_fb(V: Dictionary) -> void:
	var v: String = V.name
	s = 1.0
	var hips: Node3D = hero.J.hips
	var hp3 := hips.global_position
	origin = hp3 + Vector3.UP * V.rise
	var X := {}
	var hipi: Vector2 = V.hip
	var hb := _bone("hips")
	var root_rot := _ang3(hb[0], hb[1]) + PI * 0.5
	# 몸통
	var tr := _ang3(hero.J.chest.global_position, hero.J.head.global_position) - _ang_img(hipi, V.neck)
	X.torso = _place(Vector2.ZERO, tr, _img(hipi))
	# 도포: a = 오른다리, b = 왼다리
	var ar := _ankle("r")
	var al := _ankle("l")
	var lr := _ang3(hero.J.hip_r.global_position, ar) - _ang_img(hipi, V.boot_a)
	var ll := _ang3(hero.J.hip_l.global_position, al) - _ang_img(hipi, V.boot_b)
	var ra := lerp_angle(root_rot, lr, 0.85)
	var rb := lerp_angle(root_rot, ll, 0.85)
	X.skirt_a = _place(Vector2.ZERO, ra, _img(hipi))
	X.skirt_b = _place(Vector2.ZERO, rb, _img(hipi))
	var wide := Transform2D(Vector2(1.0 + absf(angle_difference(lr, ll)) * 0.3, 0), Vector2(0, 1), Vector2.ZERO)
	X.skirt_m = _place(Vector2.ZERO, lerp_angle(ra, rb, 0.5), _img(hipi), wide)
	# 머리
	var neck: Vector2 = X.torso * _img(V.neck)
	var hu := _bone("head", Vector3(0, 1, 0))
	var hd := _proj(hu[1] - hu[0])
	var hr := (hd.angle() - PI * 0.5) if hd.length() > 0.3 else 0.0
	X.head = _place(neck, hr, _vpv(v, "head"))
	if V.hair:
		X.hair = _place(neck, hr, _vpv(v, "hair"))
	# 팔: 비춘 길이만큼 줄여 앞뒤로 뻗은 팔이 짧아 보이게
	var sr: Node3D = hero.J.sh_r
	var sl: Node3D = hero.J.sh_l
	_limb(v, X, "arm_r", V.arm_r, sr.global_position, hero.J[V.arm_r[2]].global_position, X.torso, 0.3, 1.15)
	_limb(v, X, "arm_l", V.arm_l, sl.global_position, hero.J[V.arm_l[2]].global_position, X.torso, 0.35, 1.15)
	# 검: 손잡이를 팔 조각에 이어 붙임
	var sw: Node3D = hero.J.sword
	var g0: Vector2 = V.sword[0]
	var g1: Vector2 = V.sword[1]
	var bd := _proj(sw.global_transform * Vector3(0, -0.8, 0) - sw.global_position)
	var srot := (bd.angle() - _ang_img(g0, g1)) if bd.length() > 0.05 else 0.0
	var grip: Vector2 = X.arm_r * _img(g0)
	X.sword = _place(grip, srot, _img(g0), _squash(_img(g1) - _img(g0), clampf(bd.length() / 0.8, 0.12, 1.0)))
	# 신발·바지
	for side in [["r", "a"], ["l", "b"]]:
		var a := _ankle(side[0])
		var kb := _bone("kn_" + side[0])
		var bn: String = "boot_" + side[1]
		var kd := _proj(kb[1] - kb[0])
		var brot := (kd.angle() + PI * 0.5) if kd.length() > 0.2 else 0.0
		X[bn] = _place(_proj(a - hp3) * V.leg, brot, _vpv(v, bn))
		var kp: Vector2 = _proj(hero.J["kn_" + side[0]].global_position - hp3) * V.leg + Vector2(0, 0.12)
		var top: Vector2 = X[bn] * (_vpv(v, bn) + Vector2(0, -4))
		var w: Vector2 = kp - top
		var sn: String = "shin_" + side[1]
		var sl2 := clampf(minf(w.length(), 0.22) / (230.0 * K), 0.2, 2.0)
		X[sn] = _place(top, w.angle() - PI * 0.5, _vpv(v, sn), Transform2D(Vector2(1, 0), Vector2(0, sl2), Vector2.ZERO))
	# 팔이 몸보다 카메라 쪽이면 몸 위에, 아니면 몸 뒤에 그린다
	var back_z: Vector3 = cam.global_basis.z
	var chest_d: float = hero.J.chest.global_position.dot(back_z)
	for arm in [["arm_r", "wr_r", 21], ["arm_l", "wr_l", 22]]:
		var front: bool = hero.J[arm[1]].global_position.dot(back_z) > chest_d - 0.06
		vparts[v][arm[0]].material_override.render_priority = arm[2] if front else 5
		if arm[0] == "arm_r":
			vparts[v].sword.material_override.render_priority = 20 if front else 4
	for n in vparts[v]:
		_put2(vparts[v][n], X[n], _vpv(v, n))
	var t: Transform2D = X.sword
	hero.blade = [_world(t * _img(g0.lerp(g1, 0.25))), _world(t * _img(g1))]


func _put2(mi: MeshInstance3D, t: Transform2D, pv: Vector2) -> void:
	var o := t * pv
	var bx := R * (s * t.x.x) + U * t.x.y
	var by := R * (s * t.y.x) + U * t.y.y
	var bz := bx.cross(by).normalized() * K
	mi.global_transform = Transform3D(Basis(bx, by, bz), _world(o))

extends Node3D
## 수묵 무협 동작 시험 (2.5D: 3D 인형을 옆에서 비스듬히 찍고 수묵 후처리).
## 키: 1 대기 2 달리기 3 공격 4 막기 5 경공 도약. 아무것도 안 누르면 시연을 되풀이한다.
## 찍기: Godot --path . -- --capture=<폴더>  (30fps 고정 간격으로 jpg 를 저장하고 시연이 끝나면 닫힘)

const PAPER := Color(0.88, 0.85, 0.77)
const SEQ := [["run", 1.6], ["idle", 0.4], ["attack", -1.0], ["idle", 0.3], ["dash", -1.0], ["idle", 0.3],
	["qi", -1.0], ["idle", 0.3], ["finger", -1.0], ["idle", 0.3], ["dodge", -1.0], ["idle", 0.3],
	["block", -1.0], ["idle", 0.3], ["plunge", -1.0], ["idle", 0.3], ["hit", -1.0], ["idle", 0.4],
	["leap", -1.0], ["idle", 1.0]]

var hero: Hero
var cam: Camera3D
var noise: NoiseTexture2D
var capture_dir := ""
var frame := 0
var warm := 20
var focus := Vector3(0, 0.9, 0)
var fx: Array = []
var rng := RandomNumberGenerator.new()
var done_at := -1.0
var cut: Cutout
var look := "cutout"
var facing := "side"   # side(오른쪽) / down(카메라 쪽) / up(카메라 반대쪽)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			facing = a.get_slice("=", 1)
		if a.begins_with("--look="):
			look = a.get_slice("=", 1)
		if a.begins_with("--capture="):
			capture_dir = a.get_slice("=", 1)
	if capture_dir != "":
		DirAccess.make_dir_recursive_absolute(capture_dir)
	rng.seed = 7
	noise = _make_noise()
	_environment()
	_scenery()
	var outline := ShaderMaterial.new()
	outline.shader = load("res://shaders/outline_hull.gdshader")
	outline.set_shader_parameter("grow", 0.011)
	hero = Hero.new()
	add_child(hero)
	hero.build(outline)
	if facing != "side":
		var to_cam := Vector2(-4.6, 1.9).normalized()   # 카메라 자리(_follow) 쪽
		hero.rotation.y = atan2(to_cam.x, to_cam.y) + (PI if facing == "up" else 0.0)
	hero.event.connect(_on_event)
	cam = Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.current = true
	hero.cam = cam
	_follow(1.0)
	if look == "cutout":
		cut = Cutout.new()
		add_child(cut)
		cut.setup(hero, cam)
		cut.update()
	add_child(_post())
	_queue_demo()


func _queue_demo() -> void:
	hero.queue = []
	for s in SEQ:
		hero.queue.append(s)
	hero.length = 1.0  # 지금 대기 1초 뒤 시연 시작
	hero.t = 0.0


func _process(delta: float) -> void:
	var dt := delta
	if capture_dir != "":
		dt = 1.0 / 30.0
		if warm > 0:
			warm -= 1
			return
	hero.step(dt)
	_follow(dt)
	if cut:
		cut.update(dt)
	_update_fx(dt)
	if hero.queue.is_empty() and hero.length < 0.0:
		if done_at < 0.0:
			done_at = 0.0
		done_at += dt
		if done_at > 1.0:
			if capture_dir != "":
				get_tree().quit()
				return
			done_at = -1.0
			_queue_demo()
	if capture_dir != "":
		var n := frame
		frame += 1
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(capture_dir.path_join("f%04d.jpg" % n), 0.9)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		var m := {KEY_1: "idle", KEY_2: "run", KEY_3: "attack", KEY_4: "block", KEY_5: "leap",
			KEY_6: "dash", KEY_7: "qi", KEY_8: "dodge", KEY_9: "finger", KEY_0: "plunge", KEY_H: "hit"}
		if m.has(e.keycode):
			hero.queue = [["idle", 3.0]]
			hero.play(m[e.keycode], 1.6 if m[e.keycode] == "run" else -1.0)


func _follow(dt: float) -> void:
	var p: Vector3 = hero.J.pivot.global_position
	var tgt := Vector3(p.x, 0.9 + maxf(0.0, p.y - 0.95) * 0.9, p.z)
	focus = focus.lerp(tgt, 1.0 - exp(-dt * 12.0))
	cam.global_position = focus + Vector3(-4.6, 0.55, 1.9)
	cam.look_at(focus + Vector3(0, 0.1, 0))


# ---------------------------------------------------------------- world

func _make_noise() -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.012
	n.fractal_octaves = 5
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = n
	return t


func _environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/ink_sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", noise)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.76, 0.72)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = PAPER
	env.fog_density = 0.014
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -125, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


func _toon(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	return m


func _scenery() -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	g.mesh = pm
	g.material_override = _toon(Color(0.80, 0.77, 0.68))
	add_child(g)
	# 대숲 (인물 뒤편 +X)
	var stalk := _toon(Color(0.44, 0.56, 0.36))
	var leaf := _toon(Color(0.28, 0.40, 0.26))
	for i in 46:
		var x := rng.randf_range(2.2, 10.0)
		var z := rng.randf_range(-8.0, 34.0)
		var h := rng.randf_range(4.5, 7.5)
		if facing != "side":
			# 위·아래 방향 시연: 인물이 지나는 길과 카메라 사이엔 대나무를 두지 않는다
			var dirv := Vector2(-4.6, 1.9).normalized() * (-1.0 if facing == "up" else 1.0)
			var p := Vector2(x, z)
			var along := p.dot(dirv)
			var off := (p - dirv * along).length()
			if off < 3.0 and along > -4.0:
				continue
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.045
		cm.height = h
		cm.radial_segments = 8
		c.mesh = cm
		c.material_override = stalk
		c.position = Vector3(x, h * 0.5, z)
		c.rotation_degrees = Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		add_child(c)
		for k in 7:
			var l := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.07, 0.008, 0.42)
			l.mesh = lm
			l.material_override = leaf
			l.position = Vector3(x + rng.randf_range(-0.25, 0.25), rng.randf_range(h * 0.45, h), z + rng.randf_range(-0.25, 0.25))
			l.rotation_degrees = Vector3(rng.randf_range(-35, 35), rng.randf_range(0, 360), rng.randf_range(-20, 20))
			add_child(l)
	# 바위
	var rock := _toon(Color(0.50, 0.50, 0.49))
	for i in 12:
		var r := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		r.mesh = sm
		r.material_override = rock
		var s := rng.randf_range(0.4, 1.6)
		r.scale = Vector3(s * rng.randf_range(1.0, 1.8), s * 0.6, s)
		r.position = Vector3(rng.randf_range(1.5, 12.0), 0.05, rng.randf_range(-8.0, 34.0))
		add_child(r)
	# 먼 산
	var mount := _toon(Color(0.52, 0.58, 0.63))
	for i in 9:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rng.randf_range(0.5, 3.0)
		cm.bottom_radius = rng.randf_range(14.0, 26.0)
		cm.height = rng.randf_range(18.0, 40.0)
		cm.radial_segments = 7
		m.mesh = cm
		m.material_override = mount
		m.position = Vector3(rng.randf_range(55.0, 110.0), cm.height * 0.5 - 2.0, rng.randf_range(-50.0, 70.0))
		m.rotation_degrees = Vector3(0, rng.randf_range(0, 360), 0)
		add_child(m)


func _post() -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ink_post.gdshader")
	mat.set_shader_parameter("noise_tex", noise)
	mat.set_shader_parameter("paper", PAPER)
	mat.render_priority = -100
	mi.material_override = mat
	return mi


# ---------------------------------------------------------------- effects

func _fxmat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


func _add_fx(mesh: Mesh, c: Color, pos: Vector3, life: float, vel := Vector3.ZERO, grow := 0.0, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := _fxmat(c)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos
	mi.scale = scl
	fx.append({"n": mi, "m": m, "life": 0.0, "max": life, "vel": vel, "grow": grow, "a0": c.a, "s0": scl})
	return mi


func _on_event(n: String, pos: Vector3) -> void:
	match n:
		"spark":
			var sm := SphereMesh.new()
			sm.radius = 0.1
			sm.height = 0.2
			_add_fx(sm, Color(1.0, 0.97, 0.86, 0.95), pos, 0.16, Vector3.ZERO, 3.5)
			for i in 14:
				var bm := BoxMesh.new()
				bm.size = Vector3(0.018, 0.018, 0.26)
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1), rng.randf_range(-1.0, 0.4)).normalized()
				var mi := _add_fx(bm, Color(0.08, 0.08, 0.09, 0.9), pos, 0.32, d * rng.randf_range(3.0, 6.0))
				mi.look_at(pos + d * 2.0 + Vector3(0.001, 0.0013, 0))
		"qi":
			_add_fx(_crescent(0.9, 0.28), Color(0.04, 0.04, 0.05, 0.97), pos, 0.6, hero.global_basis.z * 13.0, 0.9)
			_add_fx(_crescent(1.05, 0.45), Color(0.35, 0.4, 0.5, 0.22), pos - hero.global_basis.z * 0.15, 0.6, hero.global_basis.z * 12.5, 0.9)
		"bolt":
			var bm := BoxMesh.new()
			bm.size = Vector3(0.03, 0.03, 0.9)
			var b := _add_fx(bm, Color(0.08, 0.08, 0.1, 0.9), pos + hero.global_basis.z * 0.5, 0.35, hero.global_basis.z * 20.0)
			b.look_at(b.global_position + hero.global_basis.z, Vector3.UP)
			var tm := TorusMesh.new()
			tm.inner_radius = 0.06
			tm.outer_radius = 0.1
			var r := _add_fx(tm, Color(0.1, 0.1, 0.12, 0.8), pos, 0.3, Vector3.ZERO, 3.0)
			r.rotation_degrees = Vector3(90, 0, 0)
		"hitspark":
			_on_event("spark", pos)
			_on_event("skid", Vector3(pos.x, 0.02, pos.z))
		"slam":
			_on_event("dust", pos)
			var cm := CylinderMesh.new()
			cm.top_radius = 0.3
			cm.bottom_radius = 0.3
			cm.height = 0.01
			_add_fx(cm, Color(0.06, 0.06, 0.07, 0.7), pos, 1.2, Vector3.ZERO, 5.0)
			for i in 16:
				var sm := BoxMesh.new()
				sm.size = Vector3(0.03, 0.03, 0.35)
				var a := TAU * i / 16.0
				var d := Vector3(cos(a), rng.randf_range(0.5, 1.4), sin(a)).normalized()
				var mi := _add_fx(sm, Color(0.06, 0.06, 0.07, 0.9), pos + Vector3(0, 0.1, 0), 0.45, d * rng.randf_range(4.0, 7.0))
				mi.look_at(mi.global_position + d + Vector3(0.001, 0, 0.001), Vector3.UP)
		"dust", "skid":
			var k := 1.0 if n == "dust" else 0.6
			var tm := TorusMesh.new()
			tm.inner_radius = 0.25
			tm.outer_radius = 0.36
			_add_fx(tm, Color(0.30, 0.29, 0.27, 0.55), pos, 0.6, Vector3.ZERO, 3.0 * k, Vector3(1, 0.12, 1))
			for i in 8:
				var sm := SphereMesh.new()
				sm.radius = 0.12
				sm.height = 0.24
				var a := TAU * i / 8.0
				var v := Vector3(cos(a), 0.25, sin(a)) * 1.6 * k
				_add_fx(sm, Color(0.42, 0.40, 0.37, 0.45), pos + Vector3(0, 0.08, 0), 0.7, v, 1.6)


## 검기 초승달: 앞(+Z)으로 볼록한 활 모양, 가운데가 두껍다
func _crescent(r: float, w: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	var pts := []
	for i in n + 1:
		var a := lerpf(-1.25, 1.25, float(i) / n)
		var th := w * pow(cos(a * 1.2), 2.0)
		var o := Vector3(0, r * sin(a), r * cos(a) - r)
		var inn := Vector3(0, (r - th) * sin(a), (r - th) * cos(a) - r + th * 0.3)
		pts.append([o, inn])
	for i in n:
		var a0: Vector3 = pts[i][0]
		var b0: Vector3 = pts[i][1]
		var a1: Vector3 = pts[i + 1][0]
		var b1: Vector3 = pts[i + 1][1]
		for v in [a0, a1, b1, a0, b1, b0]:
			st.add_vertex(v)
	return st.commit()


func _update_fx(dt: float) -> void:
	for f in fx.duplicate():
		f.life += dt
		var k: float = f.life / f.max
		if k >= 1.0:
			f.n.queue_free()
			fx.erase(f)
			continue
		f.n.global_position += f.vel * dt
		f.vel *= 0.9
		if f.grow > 0.0:
			f.n.scale = f.s0 * (1.0 + f.grow * k)
		var c: Color = f.m.albedo_color
		c.a = f.a0 * (1.0 - k)
		f.m.albedo_color = c

extends Control
## 도트 뷰어: PixelSprite 가 코드로 찍은 그림을 방향 × 동작으로 늘어놓고 움직인다.
## 기본 쪽(대기·걷기 48x48)과 전투 쪽(베기·찌르기·검기 96x64)을 Tab 으로 바꾼다.
## 맞는 장에서는 칸이 흔들리고 바탕이 번쩍인다(역경직은 장마다 시간으로).
## 그림은 레이어 3장(뒤 이펙트 / 유닛 / 앞 이펙트)을 겹쳐 보인다. 레이어 쪽에서는 따로 늘어놓는다.
## 키: Tab 쪽 바꾸기(기본→전투→레이어), G 격자, Space 멈춤, ←→ 한 장씩, +/- 빠르기, B/U/F 뒤·유닛·앞 레이어 켜고 끄기
## 인자: --page=battle|basic|react|layers  --shot=폴더 [--frames=N] (1/15초 간격으로 N장 저장하고 끝)

const DIRS := ["down", "left", "right", "up"]
const DIR_KO := {"down": "아래(앞)", "left": "왼쪽", "right": "오른쪽", "up": "위(뒤)"}
const ANIM_KO := {"idle": "대기", "walk": "걷기", "slash": "베기", "thrust": "찌르기", "wave": "검기", "combo": "연타", "hurt": "피격", "win": "승리"}
const PAPER := Color8(236, 230, 214)
const CELL := Color8(246, 242, 232)
const LOOP_GAP := 0.35   # 한 바퀴 뒤 쉬는 시간(초)
const LAYERS := ["back", "unit", "front"]
const LAYER_KO := {"back": "뒤 이펙트", "unit": "유닛", "front": "앞 이펙트"}
const PAGES := ["basic", "battle", "react", "layers"]

var spr := PixelSprite.new()
var frames := {}        # "dir/anim/layer" → [ImageTexture]
var show_layer := {"back": true, "unit": true, "front": true}
var hits := {}          # "dir/anim" → [bool]
var cells := []         # {tex, panel, key, base}
var page := "battle"
var t := 0.0
var speed := 1.0
var paused := false
var step_i := 0
var grid := false
var font: SystemFont
var shot_dir := ""
var shot_n := 60


func _ready() -> void:
	font = SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "sans-serif"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_dir = a.get_slice("=", 1)
		elif a.begins_with("--page="):
			page = a.get_slice("=", 1)
		elif a.begins_with("--frames="):
			shot_n = int(a.get_slice("=", 1))
	_bake()
	_save_sheets()
	_build()
	if shot_dir != "":
		_shoot()


func _bake() -> void:
	for d in DIRS:
		for an in PixelSprite.MOVES:
			var list := []
			var hl := []
			for f in PixelSprite.MOVES[an].n:
				spr.draw(d, an, f)
				for ly in LAYERS:
					list.append([ly, ImageTexture.create_from_image(spr.layers[ly].duplicate())])
				hl.append(spr.meta.hit)
			for ly in LAYERS:
				frames[d + "/" + an + "/" + ly] = list.filter(func(e: Array) -> bool: return e[0] == ly).map(func(e: Array) -> ImageTexture: return e[1])
			hits[d + "/" + an] = hl


## 기본 시트: 줄=방향, 칸=대기4·걷기6 (480x192) / 전투 시트: 줄=동작×방향, 칸=장 (576x768)
func _save_sheets() -> void:
	var a := Image.create(48 * 10, 48 * 4, false, Image.FORMAT_RGBA8)
	var b := Image.create(96 * 6, 64 * 12, false, Image.FORMAT_RGBA8)
	for r in DIRS.size():
		var col := 0
		for an in PixelSprite.BASIC:
			for f in PixelSprite.MOVES[an].n:
				a.blit_rect(spr.draw(DIRS[r], an, f), Rect2i(0, 0, 48, 48), Vector2i(col * 48, r * 48))
				col += 1
		for mi in PixelSprite.BATTLE.size():
			var an: String = PixelSprite.BATTLE[mi]
			for f in PixelSprite.MOVES[an].n:
				b.blit_rect(spr.draw(DIRS[r], an, f), Rect2i(0, 0, 96, 64), Vector2i(f * 96, (mi * 4 + r) * 64))
	a.save_png("res://pixel/swordsman_basic.png")
	b.save_png("res://pixel/swordsman_battle.png")
	# 반응 시트: 줄=동작×방향(연타·피격·승리), 칸=장
	var rs := Image.create(96 * 9, 64 * 12, false, Image.FORMAT_RGBA8)
	for r in DIRS.size():
		for mi in PixelSprite.REACT.size():
			var an: String = PixelSprite.REACT[mi]
			for f in PixelSprite.MOVES[an].n:
				rs.blit_rect(spr.draw(DIRS[r], an, f), Rect2i(0, 0, 96, 64), Vector2i(f * 96, (mi * 4 + r) * 64))
	rs.save_png("res://pixel/swordsman_react.png")
	# 레이어별 전투 시트 (게임에서 유닛 시트와 이펙트 시트를 따로 쓰도록)
	for ly in LAYERS:
		var c := Image.create(96 * 6, 64 * 12, false, Image.FORMAT_RGBA8)
		for r in DIRS.size():
			for mi in PixelSprite.BATTLE.size():
				var an: String = PixelSprite.BATTLE[mi]
				for f in PixelSprite.MOVES[an].n:
					spr.draw(DIRS[r], an, f)
					c.blit_rect(spr.layers[ly], Rect2i(0, 0, 96, 64), Vector2i(f * 96, (mi * 4 + r) * 64))
		c.save_png("res://pixel/swordsman_battle_%s.png" % ly)


func _label(text: String, pos: Vector2, size := 18, col := Color8(40, 38, 36)) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	add_child(l)


func _cell(key: String, pos: Vector2, sz: Vector2, zoom: int, only := "") -> void:
	var panel := ColorRect.new()
	panel.color = CELL
	panel.position = pos
	panel.size = sz
	add_child(panel)
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = pos
	clip.size = sz
	add_child(clip)
	var holder := Control.new()
	holder.size = sz
	clip.add_child(holder)
	var trs := {}
	for ly in LAYERS:
		var tr := TextureRect.new()
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.size = sz
		holder.add_child(tr)
		trs[ly] = tr
	var g := GridOverlay.new()
	g.size = sz
	g.step = zoom
	g.visible = grid
	g.add_to_group("grid")
	clip.add_child(g)
	cells.append({"tex": holder, "layers": trs, "panel": panel, "key": key, "zoom": zoom, "only": only})


func _build() -> void:
	for c in get_children():
		c.queue_free()
	cells.clear()
	var bg := ColorRect.new()
	bg.color = PAPER
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var battle := page != "basic"
	var title := {"basic": "기본 동작 48×48", "battle": "전투 동작 96×64", "layers": "레이어 나눠 보기 (오른쪽 방향)", "react": "연타·피격·승리 96×64"}
	_label("코드로 점을 찍은 3등신 무협 검객 · " + title[page], Vector2(24, 8), 24)
	var on := ""
	for ly in LAYERS:
		on += ("■" if show_layer[ly] else "□") + LAYER_KO[ly] + " "
	_label("Tab 기본/전투/반응/레이어 · B/U/F 레이어 켜고 끄기 [" + on.strip_edges() + "] · G 격자 · Space 멈춤 · ←→ 한 장씩 · +/- 빠르기", Vector2(24, 42), 14, Color8(110, 100, 90))
	var rows: Array = PixelSprite.BATTLE if battle else PixelSprite.BASIC
	if page == "react":
		rows = PixelSprite.REACT
	var zoom := 3 if battle else 4
	var cs := Vector2(96, 64) * zoom if battle else Vector2(48, 48) * zoom
	var gap := 10.0 if battle else 16.0
	var x0 := 84.0
	var y0 := 92.0
	if page == "layers":
		var heads := ["뒤 이펙트", "유닛", "앞 이펙트", "합성 (뒤→유닛→앞)"]
		var only := ["back", "unit", "front", ""]
		for c in 4:
			_label(heads[c], Vector2(x0 + c * (cs.x + gap) + cs.x * 0.5 - 40, y0 - 24), 16)
		for r in rows.size():
			var an: String = rows[r]
			var y := y0 + r * (cs.y + gap)
			_label(ANIM_KO[an], Vector2(16, y + cs.y * 0.5 - 12), 18)
			for c in 4:
				_cell("right/" + an, Vector2(x0 + c * (cs.x + gap), y), cs, zoom, only[c])
		_label("이펙트는 유닛과 따로 찍은 도트입니다. 몸을 감싸는 칼자국·고리는 어깨 높이 위는 뒤, 아래는 앞 레이어로 나뉩니다.", Vector2(24, 694), 14, Color8(110, 100, 90))
		_show()
		return
	for c in DIRS.size():
		_label(DIR_KO[DIRS[c]], Vector2(x0 + c * (cs.x + gap) + cs.x * 0.5 - 30, y0 - 24), 16)
	for r in rows.size():
		var an: String = rows[r]
		var y := y0 + r * (cs.y + gap)
		_label(ANIM_KO[an], Vector2(16, y + cs.y * 0.5 - 12), 18)
		for c in DIRS.size():
			_cell(DIRS[c] + "/" + an, Vector2(x0 + c * (cs.x + gap), y), cs, zoom)
	if not battle:
		# 실제 크기(1배·2배)
		var rx := x0 + DIRS.size() * (cs.x + gap) + 24
		_label("실제 크기", Vector2(rx, y0 - 24), 16)
		for c in DIRS.size():
			for k in 2:
				var sc := 1 + k
				_cell(DIRS[c] + "/" + ["idle", "walk"][k], Vector2(rx + k * 64, y0 + c * 104), Vector2(48, 48) * sc, sc)
		_label("대기 4장 · 걷기 6장 × 4방향\n팔레트 25색 · 그림 파일 0개", Vector2(rx, y0 + 420), 14, Color8(110, 100, 90))
	elif page == "react":
		_label("연타 9장(촤·촤·촥) · 피격 4장 · 승리 5장 × 4방향 · 맞는 장마다 흔들림·번쩍", Vector2(24, 694), 14, Color8(110, 100, 90))
	else:
		_label("베기 6장 · 찌르기 5장 · 검기 6장 × 4방향 · 맞는 장은 흔들림·번쩍·역경직", Vector2(24, 694), 14, Color8(110, 100, 90))
	_show()


## 동작마다 장 시간이 달라 칸마다 따로 고른다
func _frame_at(an: String, time: float) -> int:
	var ms: Array = PixelSprite.MOVES[an].ms
	var total := LOOP_GAP
	for m in ms:
		total += m / 1000.0
	var u := fmod(time, total)
	for i in ms.size():
		u -= ms[i] / 1000.0
		if u < 0.0:
			return i
	return ms.size() - 1


func _show() -> void:
	for c in cells:
		var an: String = c.key.get_slice("/", 1)
		var f: int = _frame_at(an, t) if not paused else step_i % int(PixelSprite.MOVES[an].n)
		var tr: Control = c.tex
		for ly in LAYERS:
			var lt: TextureRect = c.layers[ly]
			lt.texture = frames[c.key + "/" + ly][f]
			lt.visible = (ly == c.only) if c.only != "" else show_layer[ly]
		var hit: bool = hits[c.key][f]
		# 맞는 장: 칸이 흔들리고 바탕이 번쩍
		var z: int = c.zoom
		tr.position = Vector2(z * (1 if int(t * 40) % 2 == 0 else -1), -z) if hit else Vector2.ZERO
		c.panel.color = Color8(255, 255, 250) if hit else CELL


func _process(dt: float) -> void:
	if shot_dir != "" or paused:
		return
	t += dt * speed
	_show()


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed):
		return
	match e.keycode:
		KEY_TAB:
			page = PAGES[(PAGES.find(page) + 1) % PAGES.size()]
			_build()
		KEY_B, KEY_U, KEY_F:
			var ly: String = {KEY_B: "back", KEY_U: "unit", KEY_F: "front"}[e.keycode]
			show_layer[ly] = not show_layer[ly]
			_build()
		KEY_G:
			grid = not grid
			for g in get_tree().get_nodes_in_group("grid"):
				g.visible = grid
		KEY_SPACE:
			paused = not paused
			_show()
		KEY_RIGHT:
			paused = true
			step_i += 1
			_show()
		KEY_LEFT:
			paused = true
			step_i = maxi(step_i - 1, 0)
			_show()
		KEY_EQUAL, KEY_KP_ADD:
			speed = minf(speed * 1.5, 4.0)
		KEY_MINUS, KEY_KP_SUBTRACT:
			speed = maxf(speed / 1.5, 0.25)


func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(shot_dir)
	for i in 6:
		await get_tree().process_frame
	for k in shot_n:
		t = k / 15.0
		_show()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_dir + "/v%03d.png" % k)
	get_tree().quit()


class GridOverlay extends Control:
	var step := 4

	func _draw() -> void:
		var c := Color(0, 0, 0, 0.07)
		var i := 0
		while i * step <= size.x:
			draw_line(Vector2(i * step, 0), Vector2(i * step, size.y), c)
			i += 1
		i = 0
		while i * step <= size.y:
			draw_line(Vector2(0, i * step), Vector2(size.x, i * step), c)
			i += 1

class_name PixelSprite
extends RefCounted
## 3등신 무협 검객: 그림 파일 없이 점(픽셀) 색을 코드로 직접 찍는다.
## 기본 동작(대기·걷기)은 48x48, 전투 동작(베기·찌르기·검기)은 96x64 판에 그린다.
## 인물은 늘 48x48 좌표로 그리고, 큰 판에서는 ox·oy 만큼 밀어 둔다(남는 자리에 효과).
## 방향 down(앞) / up(뒤) / right / left(오른쪽을 뒤집음).

# ---- 색표 (먹빛 테두리·삿갓·피부·머리·흰 도포·먹 번짐·검·효과)
const OUT := Color8(25, 21, 41)     # 보랏빛 먹 테두리 (순검정보다 부드럽게)
const SHADOW := Color(0.1, 0.08, 0.16, 0.32)
const SEAM := Color8(150, 140, 132)  # 소매·몸 사이 안쪽 선
const HAT := Color8(214, 182, 118)
const HAT2 := Color8(160, 124, 70)
const HAT3 := Color8(112, 84, 46)
const RED := Color8(196, 44, 52)
const RED2 := Color8(130, 26, 34)
const SKIN := Color8(244, 214, 184)
const SKIN2 := Color8(214, 170, 140)
const HAIR := Color8(30, 30, 38)
const HAIR2 := Color8(62, 64, 80)
const ROBE := Color8(240, 235, 222)
const ROBE2 := Color8(205, 197, 178)
const ROBE3 := Color8(160, 152, 136)
const INK := Color8(40, 40, 46)
const INK2 := Color8(92, 92, 100)
const SASH := Color8(34, 34, 40)
const BOOT := Color8(38, 38, 44)
const STEEL := Color8(232, 238, 245)
const STEEL2 := Color8(140, 154, 170)
const HILT := Color8(92, 60, 34)
const FX := Color8(255, 255, 255)
const FX2 := Color8(170, 205, 235)
const FX3 := Color8(96, 140, 190)
const VEIL := Color8(200, 196, 186)
const DUST := Color8(196, 186, 164)
## 명암 단계: 색 → [밝은 쪽(위·왼 가장자리), 어두운 쪽(오른·아래 가장자리)]. 빛은 왼쪽 위에서.
const RAMP := {
	0xf0ebdeff: [0xfffcf2ff, 0xcdc5b2ff],   # ROBE
	0xcdc5b2ff: [0xf0ebdeff, 0xa09888ff],   # ROBE2
	0xd6b676ff: [0xf2d898ff, 0xa07c46ff],   # HAT
	0xa07c46ff: [0xd6b676ff, 0x70542eff],   # HAT2
	0xf4d6b8ff: [0xfff0dcff, 0xd6aa8cff],   # SKIN
	0x1e1e26ff: [0x3e4050ff, 0x1e1e26ff],   # HAIR
	0x26262cff: [0x4a4658ff, 0x26262cff],   # BOOT
	0xc42c34ff: [0xe85a50ff, 0x821a22ff],   # RED
}
## 얼굴 도장 키: # 눈·입 테두리, h 눈썹, w 흰자, k 그늘, q 입 안, r 혀
const FACE_INK := {"#": Color8(25, 21, 41), "h": Color8(30, 30, 38), "w": Color8(255, 252, 240), "k": Color8(214, 170, 140), "q": Color8(99, 36, 53), "r": Color8(211, 65, 66)}
## 앞모습 얼굴(x 20~27, 눈썹 줄부터)
const FACE_FRONT := {
	"": [".h....h.", ".#....#.", ".#....#.", "........", "...kk..."],
	"focus": ["h......h", ".h#..#h.", "..#..#..", "........", "...##..."],
	"shout": ["h......h", ".h#..#h.", "..#..#..", "..####..", "..#qr#..", "...##..."],
	"pain": ["#......#", ".##..##.", "........", "..####..", "..#qq#..", "...##..."],
	"smile": ["........", ".#....#.", "#.#..#.#", "........", "..#..#..", "...##..."],
}
## 옆모습 얼굴(x cx+1~cx+4, 눈썹 줄부터)
const FACE_SIDE := {
	"": ["..h.", "..#.", "..#.", "....", ".k.."],
	"focus": ["....", ".hh.", "..#.", "....", "..#."],
	"shout": ["....", ".hh.", "..#.", "....", ".###", ".#q."],
	"pain": ["....", "#...", ".##.", "....", ".###", ".#q."],
	"smile": ["....", "..#.", ".#.#", "....", "..#.", "..##"],
}

## 동작표: 장 수, 큰 판 여부, 장마다 보여 줄 시간(ms). 큰 판 동작의 맞는 순간은 길게 멈춘다(역경직).
const MOVES := {
	"idle": {"n": 4, "big": false, "ms": [220, 220, 220, 220]},
	"walk": {"n": 6, "big": false, "ms": [110, 110, 110, 110, 110, 110]},
	"slash": {"n": 6, "big": true, "ms": [200, 50, 160, 90, 110, 160]},
	"thrust": {"n": 5, "big": true, "ms": [220, 60, 170, 110, 170]},
	"wave": {"n": 6, "big": true, "ms": [150, 150, 60, 80, 90, 200]},
	"combo": {"n": 9, "big": true, "ms": [130, 70, 40, 70, 110, 180, 100, 140, 200]},
	"hurt": {"n": 4, "big": true, "ms": [70, 160, 150, 200]},
	"win": {"n": 5, "big": true, "ms": [160, 160, 420, 200, 300]},
}
const BASIC := ["idle", "walk"]
const BATTLE := ["slash", "thrust", "wave"]
const REACT := ["combo", "hurt", "win"]
const BIG := Vector2i(96, 64)
const BIG_OFS := Vector2i(24, 16)

var img: Image
var ox := 0
var oy := 0
var mirror := false   # 뒷모습: 앞모습 자세를 좌우로 뒤집어 쓴다 (효과 좌표도)
var meta := {}        # 마지막 장의 정보 (hit: 맞는 순간 → 뷰어가 흔들고 번쩍)
## 레이어 3장: back(유닛 뒤 이펙트) / unit(인물) / front(유닛 앞 이펙트)
var layers := {}
var split_on := false   # 켜면 split_y 보다 위는 뒤 레이어, 아래는 앞 레이어 (몸을 감싸는 칼자국·고리)
var split_y := 0.0
var depth_mix := false  # 켜면 반짝이를 하나씩 앞뒤로 나눠 찍는다


# ---------------------------------------------------------------- 점 찍는 도구

func px(x: int, y: int, c: Color) -> void:
	var target := img
	if split_on:
		target = layers.back if y < split_y else layers.front
	x += ox
	y += oy
	if x >= 0 and y >= 0 and x < target.get_width() and y < target.get_height():
		target.set_pixel(x, y, c)


func _L(name: String) -> void:
	split_on = false
	depth_mix = false
	img = layers[name]


func _S(y: float) -> void:
	split_on = true
	split_y = y


func rect(x0: int, y0: int, w: int, h: int, c: Color) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			px(x, y, c)


func line(a: Vector2i, b: Vector2i, c: Color) -> void:
	var d := b - a
	var n := maxi(absi(d.x), absi(d.y))
	for i in n + 1:
		var t := float(i) / maxf(n, 1)
		px(roundi(a.x + d.x * t), roundi(a.y + d.y * t), c)


func thick(a: Vector2i, b: Vector2i, r: float, col: Callable) -> void:
	var lo := Vector2i(mini(a.x, b.x) - ceili(r), mini(a.y, b.y) - ceili(r))
	var hi := Vector2i(maxi(a.x, b.x) + ceili(r), maxi(a.y, b.y) + ceili(r))
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := Vector2(x, y)
			var q := Geometry2D.get_closest_point_to_segment(p, Vector2(a), Vector2(b))
			if p.distance_to(q) <= r:
				px(x, y, col.call(x, y))


## 다각형 채우기: 칸 중심이 안에 들면 col(x, y) 색
func poly(pts: PackedVector2Array, col: Callable) -> void:
	var lo := Vector2(999, 999)
	var hi := Vector2(-999, -999)
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	for y in range(floori(lo.y), ceili(hi.y) + 1):
		for x in range(floori(lo.x), ceili(hi.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
				px(x, y, col.call(x, y))


func ellipse(cx: float, cy: float, rx: float, ry: float, col: Callable) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var u := (x + 0.5 - cx) / rx
			var v := (y + 0.5 - cy) / ry
			if u * u + v * v <= 1.0:
				px(x, y, col.call(x, y))


static func solid(c: Color) -> Callable:
	return func(_x: int, _y: int) -> Color: return c


## 명암: 왼쪽·위가 비면 밝게, 오른쪽·아래가 비면 어둡게 (한 칸 가장자리만)
func shade() -> void:
	var src: Image = img.duplicate()
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := src.get_pixel(x, y)
			if c.a == 0.0:
				continue
			var key := c.to_rgba32()
			if not RAMP.has(key):
				continue
			var empty := func(q: Vector2i) -> bool:
				return q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or src.get_pixel(q.x, q.y).a == 0.0
			if empty.call(Vector2i(x + 1, y)) or empty.call(Vector2i(x, y + 1)):
				img.set_pixel(x, y, Color.hex(RAMP[key][1]))
			elif empty.call(Vector2i(x - 1, y)) or empty.call(Vector2i(x, y - 1)):
				img.set_pixel(x, y, Color.hex(RAMP[key][0]))


func stamp(o: Vector2i, rows: Array) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != ".":
				px(o.x + x, o.y + y, FACE_INK[row[x]])


## 표정: 맞는 장·내지르는 장은 기합, 기를 모으는 장은 집중, 피격은 아픔, 승리는 웃음
static func face_of(anim: String, p: Dictionary) -> String:
	if anim == "win":
		return "smile"
	if anim == "hurt":
		return "pain" if p.hit or p.b == 2 else ""
	if p.hit or p.fx in ["smear", "lunge", "wave1"]:
		return "shout"
	if p.fx in ["glint", "glint2", "charge1", "charge2"]:
		return "focus"
	return ""


## 바깥 테두리: 빈 칸 중 채워진 칸과 맞닿은 곳을 먹빛으로
func outline() -> void:
	var src := img.duplicate()
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and src.get_pixel(q.x, q.y).a > 0.0:
					img.set_pixel(x, y, OUT)
					break


# ---------------------------------------------------------------- 인물 조각

## 도포 아랫자락: 위 너비 → 아래로 퍼지고, 밑단은 먹 번짐
func robe_skirt(top_l: int, top_r: int, y0: int, bot_l: int, bot_r: int, y1: int, light_left := true) -> void:
	var pts := PackedVector2Array([Vector2(top_l, y0), Vector2(top_r + 1, y0), Vector2(bot_r + 1, y1 + 1), Vector2(bot_l, y1 + 1)])
	var mid := (top_l + top_r + bot_l + bot_r) * 0.25
	poly(pts, func(x: int, y: int) -> Color:
		var dark := (x > mid + 3) if light_left else (x < mid - 3)
		var c := ROBE2 if dark else ROBE
		if x % 4 == 1 and y > y0 + 4 and y < y1 - 2:
			c = ROBE2   # 세로 주름
		var hem := y1 - y
		if hem == 0:
			c = INK
		elif hem == 1:
			c = INK if x % 2 == 0 else INK2
		elif hem == 2:
			c = INK2 if x % 3 != 1 else c
		elif hem == 3 and (x * 5) % 4 == 0:
			c = INK2
		return c)


func boot(x: int, y: int, w: int) -> void:
	rect(x, y - 1, w, 5, BOOT)
	px(x, y - 1, INK2)


## 검: 손에서 각도(도, 0=오른쪽, 90=아래)로 길이만큼. 길이가 짧으면 앞뒤로 뻗은 검(원근)
func sword(hand: Vector2i, ang: float, length := 16, glow := false) -> void:
	var d := Vector2.from_angle(deg_to_rad(ang))
	var h := Vector2(hand)
	var g := Vector2(-d.y, d.x)
	line(Vector2i((h - d * 3).round()), Vector2i((h - d).round()), HILT)
	line(Vector2i((h + d - g * 1.6).round()), Vector2i((h + d + g * 1.6).round()), HAT3)
	var tip := Vector2i((h + d * length).round())
	if glow:
		thick(Vector2i((h + d * 2).round()), tip, 1.4, solid(FX2))
	line(Vector2i((h + d * 2).round()), tip, FX if glow else STEEL)
	if length > 8:
		line(Vector2i((h + d * 2 + g).round()), Vector2i((h + d * (length - 2) + g).round()), FX2 if glow else STEEL2)
	px(tip.x, tip.y, FX)
	var tx := roundi(h.x - d.x * 3)
	var ty := roundi(h.y - d.y * 3)
	px(tx, ty + 1, RED)
	px(tx, ty + 2, RED2)


func hand(p: Vector2i, back := false) -> void:
	if back:
		rect(p.x - 1, p.y - 1, 2, 2, SKIN2)
		px(p.x - 1, p.y - 1, SKIN)
	else:
		rect(p.x - 1, p.y - 1, 2, 2, SKIN)
		px(p.x, p.y, SKIN2)


func sleeve(a: Vector2i, h: Vector2i, r: float, col: Callable) -> void:
	# 손에서 2칸 못 미치게: 소매가 손을 덮어 뭉치지 않도록
	var d := Vector2(h - a)
	var e := Vector2(a) + d * maxf(0.0, 1.0 - 2.5 / maxf(d.length(), 0.1))
	# 안쪽 선을 먼저 한 겹 두르면 팔이 몸통과 갈라져 보인다
	thick(a, Vector2i(e.round()), r + 0.9, solid(SEAM))
	thick(a, Vector2i(e.round()), r, col)


## 삿갓: 꼭대기 → 챙. 살 무늬와 붉은 띠, 상투
func hat(cx: int, top: int, half: int, tilt := 0) -> void:
	var brim := top + 7
	poly(PackedVector2Array([Vector2(cx + 0.5, top), Vector2(cx + half + 1, brim + tilt), Vector2(cx + half + 1, brim + 2 + tilt),
		Vector2(cx - half, brim + 2 - tilt), Vector2(cx - half, brim - tilt)]), func(x: int, y: int) -> Color:
		var c := HAT
		if (x - cx) % 3 == 0:
			c = HAT2
		if y >= brim + 1:
			c = HAT2 if x > cx else HAT
		if x > cx + half * 0.5 and y < brim:
			c = HAT2
		return c)
	rect(cx - 2, top + 3, 5, 1, RED)
	px(cx + 3, top + 4, RED2)
	rect(cx - 1, top - 2, 3, 2, HAIR)
	px(cx, top - 3, HAIR)


func veil(cx: int, y: int, half: int, sway: int) -> void:
	for x in range(cx - half + 1, cx + half + 1, 3):
		for k in 3:
			if (x + k) % 2 == 0:
				px(x + (sway if k == 2 else 0), y + k, VEIL)


# ---------------------------------------------------------------- 효과 (테두리 뒤에 찍는다)

func _m(p: Vector2) -> Vector2:
	return Vector2(47 - p.x, p.y) if mirror else p


func _ma(a: float) -> float:
	return 180.0 - a if mirror else a


## 초승달 칼자국: 바깥 테두리 먹선 + 흰 속 + 옅은 푸른 가장자리. 가운데가 가장 두껍다.
func crescent(c: Vector2, r: float, th: float, a0: float, a1: float, fade := 0.0) -> void:
	c = _m(c)
	a0 = _ma(a0)
	a1 = _ma(a1)
	var lo_a := minf(a0, a1)
	var span := absf(a1 - a0)
	for y in range(floori(c.y - r - 1), ceili(c.y + r + 2)):
		for x in range(floori(c.x - r - 1), ceili(c.x + r + 2)):
			var v := Vector2(x + 0.5, y + 0.5) - c
			var d := v.length()
			var a := fposmod(rad_to_deg(v.angle()) - lo_a, 360.0)
			if a > span:
				continue
			var t := a / span
			var w := th * pow(sin(PI * t), 0.8)
			var depth := r - d
			if depth < -0.5 or depth > w + 0.5:
				continue
			if fade > 0.0 and fmod(x * 7.0 + y * 3.0, 10.0) < fade * 10.0:
				continue
			var col := FX
			if depth < 0.6:
				col = INK if fade < 0.5 else INK2
			elif depth > w - 0.6:
				col = FX3 if w > 2.0 else FX2
			elif depth > w * 0.55:
				col = FX2
			px(x, y, col)


## 번쩍: 네 갈래 별 + 흩어지는 불티
func star(p: Vector2, s: int, sparks := 6, seed := 1) -> void:
	p = _m(p)
	var c := Vector2i(p.round())
	for k in range(-s, s + 1):
		var col := FX if absi(k) < s - 1 else FX2
		px(c.x + k, c.y, col)
		px(c.x, c.y + k, col)
	for k in range(-s / 2, s / 2 + 1):
		px(c.x + k, c.y + k, FX2)
		px(c.x + k, c.y - k, FX2)
	rect(c.x - 1, c.y - 1, 3, 3, FX)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in sparks:
		var a := rng.randf() * TAU
		var r0 := s + 2 + rng.randf() * 3.0
		var dv := Vector2.from_angle(a)
		line(Vector2i((Vector2(c) + dv * r0).round()), Vector2i((Vector2(c) + dv * (r0 + 3)).round()), FX if i % 2 == 0 else FX3)


func ring(p: Vector2, r: float, dotted := false) -> void:
	p = _m(p)
	for i in 48:
		if dotted and i % 2 == 1:
			continue
		var q := p + Vector2.from_angle(TAU * i / 48.0) * Vector2(r, r * 0.55)
		px(roundi(q.x), roundi(q.y), FX2)


## 속도선: 진행 반대쪽으로 끌리는 가로 먹선
func speed(x0: int, x1: int, ys: Array) -> void:
	for i in ys.size():
		var y: int = ys[i]
		var a := Vector2(x0 + (i * 3) % 5, y)
		var b := Vector2(x1 - (i * 5) % 7, y)
		var pa := _m(a)
		var pb := _m(b)
		line(Vector2i(pa), Vector2i(pb), INK2 if i % 2 == 0 else FX2)


## 터짐: c 둘레로 뻗는 짧은 선 (맞은 자리)
func burst(c: Vector2, r0: float, r1: float, n: int, rot := 0.3) -> void:
	c = _m(c)
	for k in n:
		var a := TAU * k / n + rot
		var q := c + Vector2.from_angle(a) * r0
		var q2 := c + Vector2.from_angle(a) * r1
		line(Vector2i(q.round()), Vector2i(q2.round()), INK2 if k % 2 == 0 else FX2)


## 흙먼지: 발치에 뭉게 피어오르는 둥근 덩이
func dust(p: Vector2, s: float, toward := -1) -> void:
	p = _m(p)
	var dir := -toward if mirror else toward
	for k in 3:
		var q := p + Vector2(dir * k * s * 1.1, -k * 0.6)
		var rr := s * (1.0 - k * 0.22)
		ellipse(q.x, q.y, rr, rr * 0.7, func(x: int, y: int) -> Color:
			return DUST if (x + y) % 3 != 0 else VEIL)


## 기 모으기: 검 둘레 반짝이
func charge(h: Vector2, ang: float, n: int, seed: int) -> void:
	h = _m(h)
	ang = _ma(ang)
	var d := Vector2.from_angle(deg_to_rad(ang))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in n:
		var q := h + d * rng.randf_range(4, 17) + Vector2(-d.y, d.x) * rng.randf_range(-4, 4)
		var c := Vector2i(q.round())
		if depth_mix:
			img = layers.back if i % 2 == 1 else layers.front
		px(c.x, c.y, FX)
		if i % 3 == 0:
			px(c.x + 1, c.y, FX2)
			px(c.x - 1, c.y, FX2)
			px(c.x, c.y + 1, FX2)
			px(c.x, c.y - 1, FX2)


## 날아가는 검기: 활 모양 먹빛 칼날(가로/세로). dir: 진행 방향(도)
func wave(c: Vector2, size: float, dir_deg: float, fade := 0.0) -> void:
	# c 에서 진행 방향으로 size 만큼 떨어진 곳에 볼록한 초승달
	crescent(c, size, maxf(3.0, size * 0.42), dir_deg - 75, dir_deg + 75, fade)
	# 뒤로 흩날리는 먹 방울
	var d := Vector2.from_angle(deg_to_rad(dir_deg))
	var g := Vector2(-d.y, d.x)
	for k in 6:
		var q := c + d * (size * 0.55 - k * 1.5) + g * ((k * 7) % 11 - 5) * size * 0.07
		var m := _m(q)
		px(roundi(m.x), roundi(m.y), INK if k % 2 == 0 else INK2)


## 먹 튀김: 맞은 자리 둘레로 튀는 먹 방울 (수묵 느낌)
func splash(p: Vector2, r: float, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in 14:
		var a := rng.randf() * TAU
		var q := _m(p + Vector2.from_angle(a) * rng.randf_range(r * 0.6, r * 1.3))
		var c := Vector2i(q.round())
		px(c.x, c.y, INK)
		if i % 3 == 0:
			px(c.x + 1, c.y, INK)
			px(c.x, c.y + 1, INK2)


# ---------------------------------------------------------------- 자세표

## 앞모습 기준 자세. b=몸 낮춤, rf/lf=발 올림, hand=칼 든 손, sa=검 각도, sl=검 길이, lh=빈손, sw=흔들림, fx=효과
## 몸 전체 움직임(전투 동작): ux·uy=몸 이동, lean=허리 위 기울기(+ 앞으로), sy=세로 눌림(웅크림 <1, 늘어남 >1), ghost=먹 잔상
const BODY := {"ux": 0, "uy": 0, "lean": 0.0, "sy": 1.0, "ghost": false}


## 앞모습 기준 자세. b=몸 낮춤, rf/lf=발 올림, hand=칼 든 손, sa=검 각도, sl=검 길이, lh=빈손, sw=흔들림, fx=효과
static func pose_front(anim: String, f: int) -> Dictionary:
	var p := {"b": 0, "sp": 0, "rf": 0, "lf": 0, "hand": Vector2i(14, 31), "sa": 112.0, "sl": 16, "lh": Vector2i(31, 30), "sw": 0, "fx": "", "hit": false, "glow": false}
	p.merge(BODY)
	match anim:
		"idle":
			var b: int = [0, 0, 1, 1][f]
			p.merge({"b": b, "hand": Vector2i(14, 31 + b), "lh": Vector2i(31, 30 + b), "sw": [0, 0, 1, 1][f]}, true)
		"walk":
			var b: int = [0, 1, 1, 0, 1, 1][f]
			p.merge({"b": b, "lf": [-2, -1, 0, 0, 0, 0][f], "rf": [0, 0, 0, -2, -1, 0][f],
				"hand": Vector2i(14, [31, 31, 32, 33, 33, 32][f] + b), "sa": 108.0, "lh": Vector2i(32, [33, 33, 32, 31, 31, 32][f] + b - 2),
				"sw": [1, 1, 0, -1, -1, 0][f]}, true)
		"slash":
			# 칼 쪽으로 몸을 젖혀 웅크렸다가, 반대로 크게 틀며 비스듬히 내려벤다
			p.merge([
				{"b": 1, "sp": 2, "hand": Vector2i(12, 17), "sa": -125.0, "lh": Vector2i(35, 30), "sw": 2, "fx": "glint", "lean": -0.15, "sy": 0.9, "ux": 1},
				{"b": 2, "sp": 4, "lf": -2, "hand": Vector2i(29, 30), "sa": 30.0, "lh": Vector2i(37, 25), "sw": -2, "fx": "smear", "lean": 0.18, "sy": 0.94, "ux": -2, "ghost": true},
				{"b": 2, "sp": 5, "hand": Vector2i(33, 33), "sa": 55.0, "lh": Vector2i(38, 24), "sw": -3, "fx": "impact", "hit": true, "lean": 0.22, "sy": 0.9, "ux": -2},
				{"b": 2, "sp": 5, "hand": Vector2i(34, 35), "sa": 80.0, "lh": Vector2i(37, 26), "sw": -3, "fx": "tail", "lean": 0.22, "sy": 0.9, "ux": -2},
				{"b": 1, "sp": 2, "hand": Vector2i(20, 32), "sa": 100.0, "lh": Vector2i(33, 29), "sw": -1, "lean": 0.08, "ux": -1},
				{"b": 0, "hand": Vector2i(15, 31), "sa": 110.0, "lh": Vector2i(31, 30), "sw": 0},
			][f], true)
		"thrust":
			# 크게 웅크렸다 보는 쪽으로 튀어나온다 (아래로 내려오며 커지는 느낌)
			p.merge([
				{"b": 2, "hand": Vector2i(15, 26), "sa": -100.0, "sl": 11, "lh": Vector2i(31, 24), "sw": 1, "fx": "glint", "sy": 0.86, "uy": -1, "lean": -0.12},
				{"b": 2, "lf": -2, "hand": Vector2i(23, 31), "sa": 95.0, "sl": 6, "lh": Vector2i(36, 26), "sw": -2, "fx": "lunge", "hit": true, "sy": 1.1, "uy": 4, "ghost": true},
				{"b": 2, "hand": Vector2i(23, 31), "sa": 95.0, "sl": 6, "lh": Vector2i(36, 26), "sw": -2, "fx": "ring", "sy": 1.06, "uy": 4},
				{"b": 1, "hand": Vector2i(17, 31), "sa": 110.0, "lh": Vector2i(32, 29), "sw": 0, "uy": 2},
				{"b": 0, "hand": Vector2i(15, 31), "sa": 110.0, "lh": Vector2i(31, 30), "sw": 0, "uy": 1},
			][f], true)
		"wave":
			# 웅크려 기를 모았다가 뛰어올라 공중에서 내려베고 착지
			p.merge([
				{"b": 2, "hand": Vector2i(22, 14), "sa": -88.0, "lh": Vector2i(31, 24), "sw": 0, "fx": "charge1", "glow": true, "sy": 0.88},
				{"b": 0, "rf": -2, "lf": -3, "hand": Vector2i(22, 11), "sa": -90.0, "lh": Vector2i(33, 22), "sw": 2, "fx": "charge2", "glow": true, "uy": -13, "sy": 1.08, "ghost": true},
				{"b": 1, "rf": -1, "lf": -2, "hand": Vector2i(23, 32), "sa": 92.0, "lh": Vector2i(36, 27), "sw": -2, "fx": "wave1", "glow": true, "uy": -7, "lean": 0.1},
				{"b": 2, "hand": Vector2i(23, 33), "sa": 92.0, "lh": Vector2i(36, 28), "sw": -2, "fx": "wave2", "hit": true, "sy": 0.86},
				{"b": 1, "hand": Vector2i(20, 32), "sa": 100.0, "lh": Vector2i(33, 29), "sw": -1, "fx": "wave3", "sy": 0.95},
				{"b": 0, "hand": Vector2i(15, 31), "sa": 110.0, "lh": Vector2i(31, 30), "sw": 0},
			][f], true)
		"combo":
			# 3연타 촤·촤·촥: 내려베기 → 되올려베기 → 높이 들어 크게 내려찍기
			p.merge([
				{"b": 1, "sp": 2, "hand": Vector2i(12, 17), "sa": -125.0, "lh": Vector2i(35, 30), "sw": 2, "fx": "glint", "lean": -0.1, "sy": 0.92},
				{"b": 2, "sp": 4, "hand": Vector2i(32, 32), "sa": 50.0, "lh": Vector2i(37, 24), "sw": -2, "fx": "c1", "hit": true, "lean": 0.15, "sy": 0.92, "ux": -1, "ghost": true},
				{"b": 2, "sp": 4, "hand": Vector2i(30, 35), "sa": 100.0, "lh": Vector2i(37, 26), "sw": -2, "lean": 0.12, "ux": -1},
				{"b": 1, "sp": 4, "hand": Vector2i(12, 20), "sa": -150.0, "lh": Vector2i(35, 28), "sw": 2, "fx": "c2", "hit": true, "lean": -0.15, "ux": 1, "ghost": true},
				{"b": 0, "sp": 2, "hand": Vector2i(22, 11), "sa": -90.0, "lh": Vector2i(31, 22), "sw": 0, "fx": "glint2", "glow": true, "uy": -3, "sy": 1.04},
				{"b": 2, "sp": 5, "hand": Vector2i(23, 33), "sa": 92.0, "lh": Vector2i(35, 27), "sw": -1, "fx": "c3", "hit": true, "glow": true, "sy": 0.86, "ghost": true},
				{"b": 2, "sp": 5, "hand": Vector2i(23, 34), "sa": 95.0, "lh": Vector2i(35, 28), "sw": -1, "fx": "c3t", "sy": 0.88},
				{"b": 1, "sp": 2, "hand": Vector2i(18, 32), "sa": 105.0, "lh": Vector2i(33, 29), "sw": 0},
				{"b": 0, "hand": Vector2i(15, 31), "sa": 110.0, "lh": Vector2i(31, 30), "sw": 0},
			][f], true)
		"hurt":
			# 앞(보는 쪽)에서 맞아 뒤로 곧게 밀림: 두 팔이 벌어지고 몸이 눌림 → 주저앉듯 버팀 → 추스름
			# 뒷모습에서는 반대로 보는 쪽으로 밀려 나온다(_pose 에서 uy 를 뒤집음)
			p.merge([
				{"b": 1, "sp": 1, "hand": Vector2i(10, 29), "sa": 150.0, "lh": Vector2i(38, 28), "sw": 0, "fx": "hurt", "hit": true, "uy": -3, "sy": 0.9},
				{"b": 2, "sp": 2, "hand": Vector2i(12, 33), "sa": 125.0, "lh": Vector2i(36, 32), "sw": 0, "sy": 0.88, "uy": -2},
				{"b": 1, "sp": 1, "hand": Vector2i(14, 32), "sa": 112.0, "lh": Vector2i(32, 30), "sw": 0, "uy": -1},
				{"b": 0, "hand": Vector2i(15, 31), "sa": 110.0, "lh": Vector2i(31, 30), "sw": 0},
			][f], true)
		"win":
			# 검을 휘돌려 하늘로 세우고(번쩍) 잠시 멈췄다가 거둔다
			p.merge([
				{"b": 1, "hand": Vector2i(11, 28), "sa": -150.0, "lh": Vector2i(31, 30), "sw": 1, "fx": "glint", "sy": 0.95},
				{"b": 0, "hand": Vector2i(10, 15), "sa": -84.0, "sl": 15, "lh": Vector2i(31, 29), "sw": 0, "fx": "win", "uy": -2, "sy": 1.04},
				{"b": 0, "hand": Vector2i(10, 15), "sa": -84.0, "sl": 15, "lh": Vector2i(31, 29), "sw": 1, "fx": "win2", "uy": -1},
				{"b": 1, "hand": Vector2i(17, 30), "sa": 100.0, "lh": Vector2i(31, 30), "sw": 1},
				{"b": 0, "hand": Vector2i(15, 31), "sa": 110.0, "lh": Vector2i(31, 30), "sw": 0},
			][f], true)
	return p


## 옆모습(오른쪽 보기). dx=허리 앞쏠림, fs=앞발 x, bs=뒷발 x, fy/by=발 들림, sw=머리칼·끈 날림(클수록 뒤로 눕는다)
static func pose_side(anim: String, f: int) -> Dictionary:
	var p := {"b": 0, "dx": 0, "fs": 2, "bs": -2, "fy": 0, "by": 0, "hand": Vector2i(28, 31), "sa": 75.0, "sl": 16, "sw": 0, "lh": Vector2i(21, 30), "fx": "", "hit": false, "glow": false}
	p.merge(BODY)
	match anim:
		"idle":
			var b: int = [0, 0, 1, 1][f]
			p.merge({"b": b, "hand": Vector2i(28, 31 + b), "lh": Vector2i(21, 30 + b), "sw": [0, 0, 1, 1][f]}, true)
		"walk":
			var b: int = [0, 1, 1, 0, 1, 1][f]
			var fs: int = [4, 2, -1, -4, -2, 1][f]
			p.merge({"b": b, "fs": fs, "bs": -fs, "fy": [0, 0, 0, 0, -1, -1][f], "by": [0, -1, -1, 0, 0, 0][f],
				"hand": Vector2i(27 - fs / 2, 31 + b), "sa": 72.0, "sw": [1, 2, 2, 1, 2, 2][f], "lh": Vector2i(21 + fs / 2, 30 + b)}, true)
		"slash":
			# 뒤로 젖혀 웅크림 → 크게 내딛으며 앞으로 숙여 벰 → 더 숙여 따라감 → 일어남
			p.merge([
				{"b": 1, "dx": -1, "fs": 4, "bs": -7, "hand": Vector2i(16, 16), "sa": -150.0, "lh": Vector2i(30, 26), "sw": 1, "fx": "glint", "lean": -0.2, "sy": 0.9, "ux": -3},
				{"b": 2, "dx": 1, "fs": 10, "bs": -9, "hand": Vector2i(35, 26), "sa": 0.0, "lh": Vector2i(17, 25), "sw": 7, "fx": "smear", "lean": 0.22, "sy": 0.94, "ux": 5, "ghost": true},
				{"b": 2, "dx": 1, "fs": 11, "bs": -10, "hand": Vector2i(36, 31), "sa": 35.0, "lh": Vector2i(16, 26), "sw": 8, "fx": "impact", "hit": true, "lean": 0.28, "sy": 0.9, "ux": 7},
				{"b": 2, "dx": 1, "fs": 11, "bs": -10, "hand": Vector2i(34, 35), "sa": 72.0, "lh": Vector2i(16, 27), "sw": 6, "fx": "tail", "lean": 0.3, "sy": 0.9, "ux": 7},
				{"b": 1, "dx": 1, "fs": 6, "bs": -6, "hand": Vector2i(30, 32), "sa": 80.0, "lh": Vector2i(19, 29), "sw": 4, "lean": 0.1, "ux": 6},
				{"b": 0, "dx": 0, "fs": 3, "bs": -3, "hand": Vector2i(28, 31), "sa": 76.0, "lh": Vector2i(21, 30), "sw": 2, "ux": 4},
			][f], true)
		"thrust":
			# 활처럼 뒤로 당겨 웅크림 → 몸을 거의 눕혀 쏘아 나감(잔상) → 멈춰 버팀 → 회수
			p.merge([
				{"b": 2, "dx": -2, "fs": 2, "bs": -6, "hand": Vector2i(18, 27), "sa": 0.0, "lh": Vector2i(30, 23), "sw": 1, "fx": "glint", "lean": -0.32, "sy": 0.88, "ux": -4},
				{"b": 2, "dx": 4, "fs": 11, "bs": -9, "hand": Vector2i(39, 27), "sa": 0.0, "sl": 19, "lh": Vector2i(17, 24), "sw": 9, "fx": "lunge", "hit": true, "lean": 0.55, "sy": 0.96, "ux": 9, "ghost": true},
				{"b": 2, "dx": 4, "fs": 11, "bs": -9, "hand": Vector2i(39, 27), "sa": 0.0, "sl": 19, "lh": Vector2i(17, 24), "sw": 7, "fx": "ring", "lean": 0.5, "sy": 0.96, "ux": 10},
				{"b": 1, "dx": 2, "fs": 6, "bs": -5, "hand": Vector2i(32, 29), "sa": 15.0, "lh": Vector2i(19, 28), "sw": 4, "lean": 0.2, "ux": 8},
				{"b": 0, "dx": 0, "fs": 3, "bs": -3, "hand": Vector2i(28, 31), "sa": 76.0, "lh": Vector2i(21, 30), "sw": 2, "ux": 5},
			][f], true)
		"wave":
			# 웅크려 기 모음 → 뛰어오름(다리 접고 머리칼 아래로) → 공중에서 몸을 접어 내려벰 → 착지하며 검기
			p.merge([
				{"b": 2, "dx": -1, "fs": 2, "bs": -4, "hand": Vector2i(23, 13), "sa": -100.0, "lh": Vector2i(29, 25), "sw": 0, "fx": "charge1", "glow": true, "lean": -0.15, "sy": 0.86},
				{"b": 0, "dx": -1, "fs": 3, "bs": -1, "fy": -3, "by": -2, "hand": Vector2i(21, 10), "sa": -110.0, "lh": Vector2i(29, 23), "sw": 3, "fx": "charge2", "glow": true, "lean": -0.22, "sy": 1.08, "uy": -14, "ux": 1, "ghost": true},
				{"b": 1, "dx": 2, "fs": 6, "bs": -3, "fy": -2, "by": -1, "hand": Vector2i(34, 30), "sa": 40.0, "lh": Vector2i(18, 25), "sw": 6, "fx": "wave1", "glow": true, "lean": 0.4, "uy": -8, "ux": 4},
				{"b": 2, "dx": 2, "fs": 8, "bs": -6, "hand": Vector2i(34, 32), "sa": 50.0, "lh": Vector2i(18, 27), "sw": 5, "fx": "wave2", "hit": true, "lean": 0.35, "sy": 0.86, "ux": 5},
				{"b": 1, "dx": 1, "fs": 5, "bs": -4, "hand": Vector2i(30, 32), "sa": 80.0, "lh": Vector2i(20, 29), "sw": 3, "fx": "wave3", "lean": 0.12, "sy": 0.95, "ux": 5},
				{"b": 0, "dx": 0, "fs": 3, "bs": -3, "hand": Vector2i(28, 31), "sa": 76.0, "lh": Vector2i(21, 30), "sw": 1, "ux": 4},
			][f], true)
		"combo":
			p.merge([
				{"b": 1, "fs": 4, "bs": -6, "hand": Vector2i(18, 18), "sa": -140.0, "lh": Vector2i(30, 26), "sw": 1, "fx": "glint", "lean": -0.15, "sy": 0.92, "ux": -1},
				{"b": 2, "dx": 1, "fs": 8, "bs": -8, "hand": Vector2i(35, 30), "sa": 40.0, "lh": Vector2i(17, 25), "sw": 5, "fx": "c1", "hit": true, "lean": 0.2, "sy": 0.92, "ux": 3, "ghost": true},
				{"b": 2, "dx": 1, "fs": 8, "bs": -8, "hand": Vector2i(33, 34), "sa": 115.0, "lh": Vector2i(17, 26), "sw": 4, "lean": 0.15, "ux": 3},
				{"b": 1, "dx": 2, "fs": 10, "bs": -8, "hand": Vector2i(36, 20), "sa": -50.0, "lh": Vector2i(17, 27), "sw": 6, "fx": "c2", "hit": true, "lean": 0.18, "ux": 6, "ghost": true},
				{"b": 0, "dx": 1, "fs": 8, "bs": -7, "hand": Vector2i(26, 12), "sa": -110.0, "lh": Vector2i(18, 24), "sw": 3, "fx": "glint2", "glow": true, "lean": -0.1, "uy": -3, "ux": 6},
				{"b": 2, "dx": 2, "fs": 12, "bs": -10, "hand": Vector2i(37, 31), "sa": 60.0, "lh": Vector2i(16, 26), "sw": 8, "fx": "c3", "hit": true, "glow": true, "lean": 0.3, "sy": 0.88, "ux": 9, "ghost": true},
				{"b": 2, "dx": 2, "fs": 12, "bs": -10, "hand": Vector2i(35, 35), "sa": 85.0, "lh": Vector2i(16, 27), "sw": 6, "fx": "c3t", "lean": 0.3, "sy": 0.9, "ux": 9},
				{"b": 1, "dx": 1, "fs": 6, "bs": -6, "hand": Vector2i(30, 32), "sa": 80.0, "lh": Vector2i(19, 29), "sw": 3, "lean": 0.1, "ux": 7},
				{"b": 0, "fs": 3, "bs": -3, "hand": Vector2i(28, 31), "sa": 76.0, "lh": Vector2i(21, 30), "sw": 1, "ux": 5},
			][f], true)
		"hurt":
			# 앞에서 맞아 뒤로 밀림(앞발 들림, 머리칼은 앞으로) → 뒷발로 버팀 → 다시 섬
			p.merge([
				{"b": 1, "dx": -2, "fs": 5, "bs": -3, "fy": -2, "hand": Vector2i(24, 25), "sa": -35.0, "lh": Vector2i(15, 24), "sw": -2, "fx": "hurt", "hit": true, "lean": -0.42, "ux": -3, "uy": -1},
				{"b": 2, "dx": -1, "fs": 3, "bs": -6, "hand": Vector2i(27, 31), "sa": 55.0, "lh": Vector2i(17, 29), "sw": -1, "lean": -0.22, "sy": 0.9, "ux": -6},
				{"b": 1, "dx": 0, "fs": 3, "bs": -4, "hand": Vector2i(28, 31), "sa": 70.0, "lh": Vector2i(20, 30), "sw": 1, "lean": -0.06, "ux": -5},
				{"b": 0, "dx": 0, "fs": 2, "bs": -2, "hand": Vector2i(28, 31), "sa": 75.0, "lh": Vector2i(21, 30), "sw": 0, "ux": -3},
			][f], true)
		"win":
			p.merge([
				{"b": 1, "hand": Vector2i(31, 24), "sa": -40.0, "lh": Vector2i(21, 30), "sw": 1, "fx": "glint", "sy": 0.95},
				{"b": 0, "hand": Vector2i(37, 14), "sa": -82.0, "sl": 15, "lh": Vector2i(20, 28), "sw": 1, "fx": "win", "uy": -2, "sy": 1.04},
				{"b": 0, "hand": Vector2i(37, 14), "sa": -82.0, "sl": 15, "lh": Vector2i(20, 28), "sw": 2, "fx": "win2", "uy": -1},
				{"b": 1, "hand": Vector2i(29, 30), "sa": 80.0, "lh": Vector2i(21, 30), "sw": 1},
				{"b": 0, "hand": Vector2i(28, 31), "sa": 76.0, "lh": Vector2i(21, 30), "sw": 0},
			][f], true)
	return p


# ---------------------------------------------------------------- 방향별 그림

var lean_now := 0.0
var waist_now := 28.0


func _pose(dir: String, anim: String, f: int) -> Dictionary:
	var p := pose_side(anim, f) if dir == "left" or dir == "right" else pose_front(anim, f)
	p.face = face_of(anim, p)
	if dir == "up":
		p.lean = -p.lean
		p.ux = -p.ux
		if anim == "hurt":
			p.uy = -p.uy / 3   # 판 아래쪽 여유가 적어 조금만 내려온다
	return p


## 기울이기: 허리 위를 한 덩어리로 밀어 옮긴다(행마다 밀면 삿갓·얼굴이 평행사변형으로 비틀린다).
## 허리 바로 위 3줄만 이어지게 조금씩 민다.
static func lean_dx(lean: float, waist: float, y: float) -> int:
	if y >= waist:
		return 0
	var s := lean * 9.0
	if y > waist - 3.0:
		s *= (waist - y) / 3.0
	return roundi(s)


## 유닛 한 장: 그림을 찍고 테두리를 두른 뒤, 허리 위를 기울이고(행마다 밀기) 발 기준으로 눌러 옮긴다
func _unit(dir: String, p: Dictionary, sz: Vector2i) -> Image:
	img = Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	split_on = false
	mirror = false
	match dir:
		"down":
			_front(p)
		"up":
			_back(p)
		_:
			_side(p)
	var src := img
	var lean: float = p.lean
	var sy: float = p.sy
	if lean == 0.0 and sy == 1.0 and p.ux == 0 and p.uy == 0:
		return src
	var out := Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	var feet := 46.0 + oy
	var waist: float = 28.0 + p.b + oy
	for y in sz.y:
		# 거꾸로 짚기: 결과 칸 → 원래 칸 (구멍 없이)
		var yy: float = feet + (y - p.uy - feet) / sy
		var sy_i := roundi(yy)
		if sy_i < 0 or sy_i >= sz.y:
			continue
		var shift := lean_dx(lean, waist, yy)
		for x in sz.x:
			var sx: int = x - p.ux - shift
			if sx >= 0 and sx < sz.x:
				var c := src.get_pixel(sx, sy_i)
				if c.a > 0.0:
					out.set_pixel(x, y, c)
	return out

func draw(dir: String, anim: String, f: int) -> Image:
	var big: bool = MOVES[anim].big
	var sz := BIG if big else Vector2i(48, 48)
	layers = {}
	for n in ["back", "unit", "front"]:
		layers[n] = Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	split_on = false
	depth_mix = false
	ox = BIG_OFS.x if big else 0
	oy = BIG_OFS.y if big else 0
	var p := _pose(dir, anim, f)
	# 유닛: 그린 뒤 몸 전체를 기울이고·누르고·옮긴다
	layers.unit = _unit(dir, p, sz)
	# 발밑 그림자: 땅에 남아 있고, 뛰어오르면 작아진다
	var gx: float = 24.0 + float(p.get("dx", 0)) * 0.5 + p.ux + ox
	if dir == "up":
		gx = 24.0 + p.ux + ox
	var gr: float = 10.0 + mini(p.uy, 0) * 0.35
	for y in range(-2, 3):
		for x in range(floori(gx - gr), ceili(gx + gr) + 1):
			var u := (x + 0.5 - gx) / gr
			var v := y / 2.4
			if u * u + v * v <= 1.0 and 46 + oy + y < sz.y:
				layers.back.set_pixel(x, 46 + oy + y, SHADOW)
	# 잔상: 바로 앞 장의 유닛을 먹빛으로 뒤 레이어에
	if p.ghost and f > 0:
		var g := _unit(dir, _pose(dir, anim, f - 1), sz)
		for y in sz.y:
			for x in sz.x:
				if g.get_pixel(x, y).a > 0.0:
					layers.back.set_pixel(x, y, Color(0.35, 0.4, 0.52, 0.38))
	# 이펙트: 몸이 옮겨 간 자리에서 감기도록 같은 만큼 옮긴다
	lean_now = p.lean
	waist_now = 28.0 + p.b
	var fxl := {"back": Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8), "front": Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)}
	var keep_back: Image = layers.back
	layers.back = fxl.back
	layers.front = fxl.front
	img = layers.front
	mirror = dir == "up"
	match dir:
		"down":
			_fx_front(p)
		"up":
			_fx_back(p)
		_:
			_fx_side(p)
	split_on = false
	mirror = false
	var mv := Vector2i(p.ux, p.uy)
	keep_back.blend_rect(fxl.back, Rect2i(Vector2i.ZERO, sz), mv)
	layers.back = keep_back
	var fr := Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	fr.blend_rect(fxl.front, Rect2i(Vector2i.ZERO, sz), mv)
	layers.front = fr
	if dir == "left":
		for n in layers:
			layers[n].flip_x()
	meta = {"hit": p.hit}
	# 합친 그림 (시트용): 뒤 이펙트 → 유닛 → 앞 이펙트
	var comp: Image = layers.back.duplicate()
	var r := Rect2i(Vector2i.ZERO, sz)
	comp.blend_rect(layers.unit, r, Vector2i.ZERO)
	comp.blend_rect(layers.front, r, Vector2i.ZERO)
	img = comp
	return comp


func _front(p: Dictionary) -> void:
	var b: int = p.b
	var sw: int = p.sw
	var raised: bool = p.hand.y < 22
	rect(17, 15 + b, 14, 12, HAIR)
	var sp: int = p.get("sp", 0)   # 다리 벌림
	boot(19 - sp, 42 + p.rf, 4)
	boot(25 + sp, 42 + p.lf, 4)
	# 벌린 다리: 도포 자락을 조금 올리고 그 아래로 바짓가랑이가 보인다
	if sp > 0:
		thick(Vector2i(22, 36), Vector2i(21 - sp, 41 + p.rf), 1.3, solid(SASH))
		thick(Vector2i(26, 36), Vector2i(27 + sp, 41 + p.lf), 1.3, solid(SASH))
	robe_skirt(18, 29, 28 + b, 15 + sw - sp / 2, 32 + sw + sp / 2, 40 - sp / 2)
	rect(18, 20 + b, 12, 9, ROBE)
	rect(26, 21 + b, 3, 7, ROBE2)
	line(Vector2i(21, 20 + b), Vector2i(26, 26 + b), INK2)
	px(23, 20 + b, SKIN)
	px(24, 20 + b, SKIN)
	px(24, 21 + b, SKIN2)
	rect(18, 26 + b, 12, 2, SASH)
	line(Vector2i(26, 28 + b), Vector2i(27 + sw, 33 + b), SASH)
	var sl := func(x: int, _y: int) -> Color: return ROBE2 if x > 28 else ROBE
	sleeve(Vector2i(28, 22 + b), p.lh, 2.6, sl)
	hand(p.lh)
	# 들어 올린 칼팔은 얼굴 뒤로 (얼굴 앞에서 뭉치지 않게)
	if raised:
		sword(p.hand, p.sa, p.sl, p.glow)
		sleeve(Vector2i(19, 22 + b), p.hand, 2.2, sl)
		hand(p.hand)
	_face_front(b, sw, p.face)
	if not raised:
		sleeve(Vector2i(19, 22 + b), p.hand, 2.6, sl)
		if p.sa < 0:
			sword(p.hand, p.sa, p.sl, p.glow)
			hand(p.hand)
		else:
			hand(p.hand)
			sword(p.hand, p.sa, p.sl, p.glow)
	shade()
	outline()


func _face_front(b: int, sw: int, face: String) -> void:
	ellipse(24, 15.5 + b, 5.2, 5.0, solid(SKIN))
	rect(19, 11 + b, 10, 3, HAIR)
	rect(18, 12 + b, 2, 8, HAIR)
	rect(28, 12 + b, 2, 8, HAIR)
	px(22, 14 + b, HAIR2)
	px(27, 17 + b, SKIN2)
	stamp(Vector2i(20, 15 + b), FACE_FRONT[face])
	hat(24, 3 + b, 12)
	veil(24, 12 + b, 12, sw)


func _back(p: Dictionary) -> void:
	var b: int = p.b
	var sw: int = p.sw
	var hd := Vector2i(47 - p.hand.x, p.hand.y)
	var lh := Vector2i(47 - p.lh.x, p.lh.y)
	var sa: float = 180.0 - p.sa
	var away: bool = p.fx != "" and p.fx != "glint"   # 앞쪽(보는 이 반대)으로 휘두르는 중이면 검이 몸 뒤로 숨는다
	var sp: int = p.get("sp", 0)
	boot(19 - sp, 42 + p.lf, 4)
	boot(25 + sp, 42 + p.rf, 4)
	if sp > 0:
		thick(Vector2i(22, 36), Vector2i(21 - sp, 41 + p.lf), 1.3, solid(SASH))
		thick(Vector2i(26, 36), Vector2i(27 + sp, 41 + p.rf), 1.3, solid(SASH))
	if away:
		sword(hd, sa, p.sl, p.glow)
	robe_skirt(18, 29, 28 + b, 15 - sw - sp / 2, 32 - sw + sp / 2, 40 - sp / 2, false)
	rect(18, 20 + b, 12, 9, ROBE)
	rect(18, 21 + b, 3, 7, ROBE2)
	rect(18, 26 + b, 12, 2, SASH)
	poly(PackedVector2Array([Vector2(18, 11 + b), Vector2(30, 11 + b), Vector2(29 - sw, 31 + b), Vector2(19 - sw, 31 + b)]),
		func(x: int, _y: int) -> Color: return HAIR2 if x % 3 == 0 else HAIR)
	ellipse(24, 15.5 + b, 5.6, 5.2, func(x: int, y: int) -> Color: return HAIR2 if x % 3 == 0 and y > 13 else HAIR)
	line(Vector2i(24, 12 + b), Vector2i(24 - sw, 30 + b), RED)
	line(Vector2i(25, 12 + b), Vector2i(26 - sw, 22 + b), RED2)
	hat(24, 3 + b, 12)
	veil(24, 12 + b, 12, -sw)
	# 팔은 머리칼 위로 (어깨에서 바깥으로 뻗는다)
	var sl := func(x: int, _y: int) -> Color: return ROBE2 if x < 20 else ROBE
	sleeve(Vector2i(19, 22 + b), lh, 2.6, sl)
	hand(lh, true)
	if not away and p.sa < 0:
		sword(hd, sa, p.sl, p.glow)
	sleeve(Vector2i(28, 22 + b), hd, 2.6, sl)
	hand(hd, true)
	if not away and p.sa >= 0:
		sword(hd, sa, p.sl, p.glow)
	shade()
	outline()


func _side(p: Dictionary) -> void:
	var b: int = p.b
	var dx: int = p.dx
	var sw: int = p.sw
	var cx := 24 + dx
	var lift := maxi(sw - 3, 0) * 2   # 세게 날릴수록 머리칼 끝이 들린다
	poly(PackedVector2Array([Vector2(cx - 4, 12 + b), Vector2(cx, 12 + b), Vector2(cx - 2 - sw, 28 + b - lift), Vector2(cx - 6 - sw, 27 + b - lift)]),
		func(x: int, _y: int) -> Color: return HAIR2 if x % 3 == 0 else HAIR)
	line(Vector2i(cx - 3, 13 + b), Vector2i(cx - 7 - sw * 3 / 2, 24 + b - lift + (sw % 2)), RED)
	line(Vector2i(cx - 3, 14 + b), Vector2i(cx - 5 - sw * 4 / 3, 26 + b - lift - (sw % 2)), RED2)
	sleeve(Vector2i(cx - 1, 22 + b), p.lh, 2.3, solid(ROBE3))
	hand(p.lh)
	boot(22 + p.bs, 42 + p.by, 5)
	# 다리를 크게 벌리면 자락을 올리고 두 다리를 그린다 (천막처럼 퍼지지 않게)
	var spr: int = maxi(p.fs - p.bs - 8, 0) / 2
	if spr > 0:
		thick(Vector2i(cx - 2, 35), Vector2i(24 + p.bs, 41 + p.by), 1.4, solid(SASH))
		thick(Vector2i(cx + 1, 35), Vector2i(24 + p.fs, 41 + p.fy), 1.4, solid(SASH))
	robe_skirt(cx - 5, cx + 4, 28 + b, 17 + dx - mini(sw, 5) + maxi(mini(p.bs + 2, 0), -3), 31 + dx + clampi(p.fs - dx, 0, 5 - spr / 2), 40 - spr * 2 / 3)
	boot(22 + p.fs, 42 + p.fy, 5)
	px(27 + p.fs, 45 + p.fy, BOOT)
	rect(cx - 5, 20 + b, 10, 9, ROBE)
	rect(cx - 5, 21 + b, 2, 7, ROBE2)
	line(Vector2i(cx + 1, 20 + b), Vector2i(cx + 4, 25 + b), INK2)
	rect(cx - 5, 26 + b, 10, 2, SASH)
	line(Vector2i(cx - 5, 28 + b), Vector2i(cx - 7 - sw, 32 + b), SASH)
	ellipse(cx + 0.5, 15.5 + b, 5.0, 5.0, solid(SKIN))
	rect(cx - 5, 11 + b, 5, 9, HAIR)
	rect(cx - 5, 11 + b, 10, 3, HAIR)
	px(cx, 14 + b, HAIR)
	px(cx, 15 + b, HAIR)
	px(cx - 2, 13 + b, HAIR2)
	px(cx + 5, 16 + b, SKIN)
	stamp(Vector2i(cx + 1, 15 + b), FACE_SIDE[p.face])
	hat(cx, 3 + b, 12, 1)
	veil(cx, 12 + b, 12, -1 - sw)
	var sl := func(x: int, _y: int) -> Color: return ROBE2 if x < cx else ROBE
	if p.sa < -90:
		sword(p.hand, p.sa, p.sl, p.glow)
	sleeve(Vector2i(cx + 1, 22 + b), p.hand, 2.6, sl)
	hand(p.hand)
	if p.sa >= -90:
		sword(p.hand, p.sa, p.sl, p.glow)
	shade()
	outline()


# ---------------------------------------------------------------- 방향별 효과 (레이어 배치)
## _L("back") 유닛 뒤 / _L("front") 유닛 앞 / _S(y) 그 높이 위는 뒤·아래는 앞 (몸을 감싸는 것)

func _tip(p: Dictionary) -> Vector2:
	var t: Vector2 = Vector2(p.hand) + Vector2.from_angle(deg_to_rad(p.sa)) * p.sl
	# 몸 기울기만큼 (이동은 레이어째 옮긴다). 뒷모습은 좌우가 뒤집혀 있으므로 거꾸로
	var k := -1.0 if mirror else 1.0
	t.x += k * lean_dx(lean_now, waist_now, t.y)
	return t


func _charge(p: Dictionary, n: int, seed: int, big_star: bool) -> void:
	_L("front")
	depth_mix = true
	charge(Vector2(p.hand), p.sa, n, seed)
	_L("front")
	if big_star:
		star(_tip(p), 4, 4, seed + 1)


func _fx_front(p: Dictionary) -> void:
	match p.fx:
		"glint":
			_L("front")
			star(_tip(p), 2, 0)
		"smear":
			_L("back")
			speed(-12, 2, [18, 23, 28, 33])
			_S(24)
			crescent(Vector2(24, 27), 22, 9, -150, 45)
		"impact":
			_L("back")
			dust(Vector2(17, 46), 3.0, -1)
			dust(Vector2(31, 46), 3.0, 1)
			_S(24)
			crescent(Vector2(24, 27), 22, 5, -90, 55, 0.35)
			_L("front")
			splash(Vector2(41, 38), 9, 21)
			star(Vector2(41, 38), 8, 10, 3)
		"tail":
			_L("front")
			crescent(Vector2(24, 27), 21, 2, 10, 70, 0.6)
			star(Vector2(40, 38), 3, 4, 5)
		"lunge":
			_L("back")
			for k in 8:
				var a := TAU * k / 8.0 + 0.3
				var q := Vector2(23, 38) + Vector2.from_angle(a) * 15
				var q2 := Vector2(23, 38) + Vector2.from_angle(a) * 21
				line(Vector2i(q.round()), Vector2i(q2.round()), INK2 if k % 2 == 0 else FX2)
			dust(Vector2(16, 46), 3.5, -1)
			dust(Vector2(32, 46), 3.5, 1)
			_L("front")
			splash(_tip(p) + Vector2(0, 2), 10, 24)
			star(_tip(p) + Vector2(0, 2), 8, 10, 7)
		"ring":
			_L("front")
			star(_tip(p) + Vector2(0, 2), 3, 0)
			_S(_tip(p).y + 3)
			ring(_tip(p) + Vector2(0, 3), 12)
			ring(_tip(p) + Vector2(0, 3), 18, true)
		"charge1":
			_charge(p, 8, 11, false)
		"charge2":
			_charge(p, 14, 12, true)
		"wave1":
			_S(26)
			crescent(Vector2(24, 20), 24, 5, 50, 130)
			_L("front")
			wave(Vector2(24, 22), 16, 90)
		"wave2":
			_L("back")
			dust(Vector2(14, 46), 3.5, -1)
			dust(Vector2(34, 46), 3.5, 1)
			_L("front")
			wave(Vector2(24, 22), 25, 90)
			splash(Vector2(24, 46), 10, 26)
		"wave3":
			_L("front")
			wave(Vector2(24, 20), 33, 90, 0.5)
		"hurt":
			# 보는 쪽에서 날아온 일격: 가슴 한가운데서 터지고 사방으로 뻗는다
			_L("back")
			burst(Vector2(24, 25), 13, 19, 10)
			_L("front")
			splash(Vector2(24, 26), 8, 31)
			star(Vector2(24, 25), 6, 8, 9)
		"c1":
			_S(24)
			crescent(Vector2(24, 27), 20, 7, -150, 40)
			_L("front")
			star(Vector2(37, 38), 5, 6, 41)
		"c2":
			_S(24)
			crescent(Vector2(24, 25), 19, 6, 20, 200)
			_L("front")
			star(Vector2(10, 21), 5, 6, 42)
		"glint2":
			_charge(p, 10, 43, true)
		"c3":
			_L("back")
			burst(Vector2(24, 44), 12, 20, 12, 0.0)
			dust(Vector2(13, 46), 3.5, -1)
			dust(Vector2(35, 46), 3.5, 1)
			_L("front")
			crescent(Vector2(24, 18), 26, 9, 50, 130)
			splash(Vector2(24, 44), 11, 44)
			star(Vector2(24, 44), 9, 10, 45)
		"c3t":
			_L("front")
			crescent(Vector2(24, 18), 25, 2, 60, 120, 0.6)
		"win":
			_L("back")
			ring(_tip(p), 7)
			_L("front")
			star(_tip(p), 5, 8, 13)
		"win2":
			_L("front")
			depth_mix = true
			charge(Vector2(p.hand), p.sa, 10, 15)
			_L("front")
			star(_tip(p), 2, 0)


func _fx_back(p: Dictionary) -> void:
	# 뒷모습: 앞모습 효과를 좌우로 뒤집고, 앞(보는 이 반대)으로 날아가는 것은 위쪽·유닛 뒤로
	match p.fx:
		"glint":
			_L("front")
			star(_tip(p), 2, 0)
		"smear":
			_S(24)
			crescent(Vector2(24, 27), 22, 9, -150, 45)
		"impact":
			_L("back")
			splash(Vector2(38, 18), 8, 25)
			star(Vector2(38, 18), 7, 8, 3)
			_S(24)
			crescent(Vector2(24, 27), 22, 5, -90, 55, 0.35)
			_L("front")
			dust(Vector2(17, 46), 3.0, -1)
			dust(Vector2(31, 46), 3.0, 1)
		"tail":
			_L("back")
			crescent(Vector2(24, 27), 21, 2, 10, 70, 0.6)
		"lunge":
			_L("back")
			star(Vector2(24, 8), 6, 10, 7)
			_L("front")
			speed(-12, -2, [14, 20, 26, 32])
			speed(50, 60, [16, 22, 28])
			dust(Vector2(16, 46), 3.5, -1)
			dust(Vector2(32, 46), 3.5, 1)
		"ring":
			_L("back")
			ring(Vector2(24, 8), 10)
			ring(Vector2(24, 8), 15, true)
		"charge1":
			_charge(p, 8, 11, false)
		"charge2":
			_charge(p, 14, 12, true)
		"wave1":
			_L("back")
			wave(Vector2(24, 14), 16, -90)
		"wave2":
			_L("back")
			wave(Vector2(24, 4), 12, -90)
			_L("front")
			dust(Vector2(14, 46), 3.5, -1)
			dust(Vector2(34, 46), 3.5, 1)
		"wave3":
			_L("back")
			wave(Vector2(24, -4), 9, -90, 0.5)
		"hurt":
			# 보는 이 반대쪽(앞)에서 맞음: 터짐은 몸 너머(뒤 레이어)에서 어깨 위로 비치고, 몸은 이쪽으로 밀려 나온다
			_L("back")
			burst(Vector2(24, 22), 12, 19, 10)
			splash(Vector2(24, 18), 9, 31)
			star(Vector2(24, 18), 7, 8, 9)
			_L("front")
			speed(16, 32, [48, 50])
		"c1":
			_S(24)
			crescent(Vector2(24, 27), 20, 7, -150, 40)
			_L("back")
			star(Vector2(37, 20), 5, 6, 41)
		"c2":
			_S(24)
			crescent(Vector2(24, 25), 19, 6, 20, 200)
			_L("back")
			star(Vector2(10, 20), 5, 6, 42)
		"glint2":
			_charge(p, 10, 43, true)
		"c3":
			_L("back")
			crescent(Vector2(24, 26), 24, 8, -130, -50)
			star(Vector2(24, 6), 8, 10, 45)
			splash(Vector2(24, 6), 10, 44)
			_L("front")
			dust(Vector2(13, 46), 3.5, -1)
			dust(Vector2(35, 46), 3.5, 1)
		"c3t":
			_L("back")
			crescent(Vector2(24, 26), 23, 2, -120, -60, 0.6)
		"win":
			_L("back")
			ring(_tip(p), 7)
			_L("front")
			star(_tip(p), 5, 8, 13)
		"win2":
			_L("front")
			depth_mix = true
			charge(Vector2(p.hand), p.sa, 10, 15)
			_L("front")
			star(_tip(p), 2, 0)


func _fx_side(p: Dictionary) -> void:
	var cx: int = 24 + p.dx
	match p.fx:
		"glint":
			_L("front")
			star(_tip(p), 2, 0)
		"smear":
			_L("back")
			speed(-22, -4, [20, 25, 30, 35, 40])
			_S(22)
			crescent(Vector2(cx + 2, 28), 23, 10, -120, 60)
		"impact":
			_L("back")
			dust(Vector2(14 + p.bs, 46), 3.5, -1)
			_S(22)
			crescent(Vector2(cx + 2, 28), 23, 5, -40, 70, 0.35)
			_L("front")
			splash(Vector2(53, 33), 10, 22)
			star(Vector2(53, 33), 9, 10, 3)
		"tail":
			_L("front")
			crescent(Vector2(cx + 2, 28), 22, 2, 20, 80, 0.6)
			star(Vector2(52, 33), 3, 5, 5)
		"lunge":
			_L("back")
			speed(-22, 8, [18, 22, 26, 30, 34, 38])
			dust(Vector2(12 + p.bs, 46), 4.0, -1)
			_L("front")
			splash(_tip(p), 8, 23)
			star(_tip(p), 8, 10, 7)
		"ring":
			_L("back")
			speed(-18, 6, [20, 26, 32])
			_L("front")
			star(_tip(p), 3, 0)
			for r in [6, 10]:
				var t := _tip(p)
				for i in 20:
					var a := lerpf(-PI * 0.45, PI * 0.45, i / 19.0)
					var q := t + Vector2(cos(a) * r * 0.45, sin(a) * r)
					px(roundi(q.x), roundi(q.y), FX2 if r == 6 else FX3)
		"charge1":
			_charge(p, 8, 11, false)
		"charge2":
			_charge(p, 14, 12, true)
		"wave1":
			_S(22)
			crescent(Vector2(cx + 2, 28), 22, 6, -110, 50)
			_L("front")
			wave(Vector2(36, 30), 14, 0)
		"wave2":
			_L("back")
			speed(20, 40, [22, 30, 38])
			dust(Vector2(14 + p.bs, 46), 3.5, -1)
			_L("front")
			wave(Vector2(41, 30), 19, 0)
			splash(Vector2(58, 30), 8, 27)
		"wave3":
			_L("front")
			wave(Vector2(46, 30), 22, 0, 0.5)
		"c1":
			_L("back")
			speed(-16, -2, [22, 28, 34])
			_S(22)
			crescent(Vector2(cx + 2, 28), 22, 8, -90, 60)
			_L("front")
			star(Vector2(51, 36), 5, 6, 41)
		"c2":
			_S(22)
			crescent(Vector2(cx + 4, 32), 20, 7, -100, 20)
			_L("front")
			star(Vector2(50, 18), 5, 6, 42)
		"glint2":
			_charge(p, 10, 43, true)
		"c3":
			_L("back")
			speed(-22, 0, [18, 24, 30, 36, 42])
			dust(Vector2(12 + p.bs, 46), 4.0, -1)
			_S(22)
			crescent(Vector2(cx + 2, 26), 26, 10, -80, 80)
			_L("front")
			splash(Vector2(55, 38), 11, 44)
			star(Vector2(55, 38), 9, 10, 45)
		"c3t":
			_L("front")
			crescent(Vector2(cx + 2, 26), 25, 2, 20, 80, 0.6)
		"hurt":
			_L("back")
			speed(-2, 14, [18, 24, 30, 36])
			_L("front")
			splash(Vector2(cx + 7, 23), 7, 32)
			star(Vector2(cx + 7, 23), 6, 8, 9)
		"win":
			_L("back")
			ring(_tip(p), 7)
			_L("front")
			star(_tip(p), 5, 8, 13)
		"win2":
			_L("front")
			depth_mix = true
			charge(Vector2(p.hand), p.sa, 10, 15)
			_L("front")
			star(_tip(p), 2, 0)


# ---------------------------------------------------------------- 16방향 돌려 보기 (대기)
## deg: 몸이 향한 각도. 0=보는 쪽(아래), 90=오른쪽, 180=뒤, 270=왼쪽. f: 대기 장(0~3)
## 몸 둘레의 부위를 각도 φ(0=앞, -90=오른쪽 옆구리, +90=왼쪽)에 두고
## 화면 x = 반지름·sin(deg+φ), 깊이 = cos(deg+φ) 로 옮긴 뒤 깊이 순서대로 찍는다.
const TURN_SIZE := 64
const TURN_OFS := 8


static func _ang_x(deg: float, phi: float, r: float) -> float:
	return r * sin(deg_to_rad(deg + phi))


static func _ang_d(deg: float, phi: float) -> float:
	return cos(deg_to_rad(deg + phi))


func draw_turn(deg: float, f: int) -> Image:
	img = Image.create(TURN_SIZE, TURN_SIZE, false, Image.FORMAT_RGBA8)
	layers = {}
	split_on = false
	mirror = false
	ox = TURN_OFS
	oy = TURN_OFS
	var b: int = [0, 0, 1, 1][f]
	var sw: int = [0, 0, 1, 1][f]
	var s := sin(deg_to_rad(deg))
	var c := cos(deg_to_rad(deg))
	var cx := 24.0
	var hw := lerpf(5.0, 6.0, absf(c))          # 몸통 반너비: 옆은 좁고 앞뒤는 넓다
	# 깊이 순서로 찍을 조각들 [깊이, 함수]
	var items := []
	# 뒤로 늘어진 긴 머리채 (φ=180)
	var hair_x := cx + _ang_x(deg, 180, 2.0)
	var hair_w := lerpf(3.0, 6.0, absf(c))
	items.append([_ang_d(deg, 180) * 0.9, func() -> void:
		poly(PackedVector2Array([Vector2(hair_x - hair_w, 12 + b), Vector2(hair_x + hair_w + 1, 12 + b),
			Vector2(hair_x + hair_w + 1 - sw, 31 + b), Vector2(hair_x - hair_w - sw, 31 + b)]),
			func(x: int, _y: int) -> Color: return HAIR2 if x % 3 == 0 else HAIR)
		if c < 0.3:
			line(Vector2i(roundi(hair_x), 12 + b), Vector2i(roundi(hair_x) - sw, 29 + b), RED)
	])
	# 두 발 (옆을 보면 앞뒤로 겹친다)
	for phi in [-90.0, 90.0]:
		var fx := cx + _ang_x(deg, phi, 3.0) + s * 0.8 - 2.0
		items.append([_ang_d(deg, phi) * 0.5 - 0.2, func() -> void: boot(roundi(fx), 42, 4)])
	# 도포 자락·몸통·띠
	items.append([0.0, func() -> void:
		var light_left := s >= 0.0
		robe_skirt(roundi(cx - hw), roundi(cx + hw - 1), 28 + b, roundi(cx - hw - 3 - sw - absf(s) * 1.0 + minf(s, 0) * 1.5), roundi(cx + hw + 2 + sw + maxf(s, 0) * 1.5), 40, light_left)
		rect(roundi(cx - hw), 20 + b, roundi(hw * 2), 9, ROBE)
		# 그늘진 쪽 옆구리
		var shade_x := roundi(cx + hw - 3) if s >= 0.0 else roundi(cx - hw)
		rect(shade_x, 21 + b, 3, 7, ROBE2)
		if c > -0.25:
			# 앞섶: 깃이 엇갈리는 선, 목
			var nx := cx + _ang_x(deg, 0, 3.0)
			line(Vector2i(roundi(nx - 2.5 * c), 20 + b), Vector2i(roundi(nx + 2.5 * c + s * 1.5), 26 + b), INK2)
			px(roundi(nx), 20 + b, SKIN)
		rect(roundi(cx - hw), 26 + b, roundi(hw * 2), 2, SASH)
		# 띠 매듭 끈: 왼쪽 앞(φ=40)에 달린다
		if _ang_d(deg, 40) > -0.3:
			var kx := cx + _ang_x(deg, 40, hw)
			line(Vector2i(roundi(kx), 28 + b), Vector2i(roundi(kx) + sw, 33 + b), SASH)
	])
	# 두 팔: 오른손(φ=-90)은 검을 쥐고, 왼손(φ=+90)은 옆으로 늘어뜨린다
	var arms := [[-90.0, 9.5, true], [90.0, 7.0, false]]
	for a: Array in arms:
		var phi: float = a[0]
		var reach: float = a[1]
		var holds: bool = a[2]
		var d := _ang_d(deg, phi)
		var sh := Vector2i(roundi(cx + _ang_x(deg, phi, hw - 0.5)), 22 + b)
		var hd := Vector2i(roundi(cx + _ang_x(deg, phi, reach) + s * 1.0), 31 + b)
		var sl := func(x: int, _y: int) -> Color: return ROBE2 if (d < 0.0 or (x > cx) == (s < 0.0)) else ROBE
		items.append([d * 0.8 + 0.05, func() -> void:
			if holds:
				# 검: 아래로, 몸 바깥·앞쪽으로 조금 벌어진다 (3차원 방향을 화면에 투영)
				var out_x := _ang_x(deg, phi, 0.35) + s * 0.25
				var v := Vector2(out_x, 1.0)
				var ang := rad_to_deg(v.angle())
				var depth_tip := _ang_d(deg, phi) * 0.35 + c * 0.25
				var length := roundi(16.0 * clampf(v.length() / sqrt(v.length_squared() + depth_tip * depth_tip), 0.75, 1.0))
				if d < 0.0:
					sword(hd, ang, length)
				sleeve(sh, hd, 2.6, sl)
				hand(hd, d < 0.0)
				if d >= 0.0:
					sword(hd, ang, length)
			else:
				sleeve(sh, hd, 2.6, sl)
				hand(hd, d < 0.0)
		])
	# 머리: 피부 공 위에 머리칼을 각도에 맞춰 덮는다
	items.append([2.0, func() -> void:
		var hcx := cx + s * 0.6
		var hy := 15.5 + b
		ellipse(hcx, hy, 5.2, 5.0, func(x: int, y: int) -> Color:
			var xl := clampf((x + 0.5 - hcx) / 5.2, -1.0, 1.0)
			# 화면 x 에서 머리 표면의 각도 → 그 점이 얼굴(앞)인지 뒤통수인지
			var phi := rad_to_deg(asin(xl)) - deg
			var front := cos(deg_to_rad(phi))
			if front < 0.2 or y < 12 + b or (y < 14 + b and front < 0.75):
				return HAIR2 if (x + y) % 5 == 0 else HAIR
			return SKIN)
		# 옆얼굴: 코끝이 앞으로 한 칸
		if absf(s) > 0.55 and c > -0.5:
			px(roundi(hcx + 5.4 * signf(s)), 16 + b, SKIN)
		# 눈 (φ=±28), 입(φ=0)
		for phi in [-28.0, 28.0]:
			if _ang_d(deg, phi) > 0.25:
				var ex := roundi(hcx + _ang_x(deg, phi, 4.4))
				px(ex, 15 + b, HAIR)
				px(ex, 16 + b, OUT)
				px(ex, 17 + b, OUT)
		if _ang_d(deg, 0) > 0.35:
			px(roundi(hcx + _ang_x(deg, 0, 4.6)), 19 + b, SKIN2)
		# 귀밑 머리 (앞에서 보면 얼굴 양옆으로 내려온다)
		for phi in [-80.0, 80.0]:
			if _ang_d(deg, phi) > -0.2 and c > -0.3:
				var lx := roundi(hcx + _ang_x(deg, phi, 5.3))
				rect(lx - 1, 13 + b, 2, 7, HAIR)
		hat(roundi(cx + s * 0.6), 3 + b, 12, roundi(s * 1.2))
		veil(roundi(cx), 12 + b, 12, roundi(-s * 1.5) - sw)
	])
	items.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	for it: Array in items:
		(it[1] as Callable).call()
	shade()
	outline()
	# 발밑 그림자
	var out := Image.create(TURN_SIZE, TURN_SIZE, false, Image.FORMAT_RGBA8)
	for y in range(-2, 3):
		for x in range(-10, 11):
			var u := x / 10.5
			var v := y / 2.4
			if u * u + v * v <= 1.0:
				out.set_pixel(roundi(cx) + x + ox, 46 + oy + y, SHADOW)
	out.blend_rect(img, Rect2i(0, 0, TURN_SIZE, TURN_SIZE), Vector2i.ZERO)
	ox = 0
	oy = 0
	return out

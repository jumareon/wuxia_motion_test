extends SceneTree
## 16방향 대기 그림을 한 장에: 줄=방향(0°부터 22.5°씩 시계방향), 칸=대기 4장. 64x64 칸.
## 실행: godot --headless --path . --script res://pixel/turn.gd
const Sprite = preload("res://pixel/sprite.gd")

func _initialize() -> void:
	var spr = Sprite.new()
	var sheet := Image.create(64 * 4, 64 * 16, false, Image.FORMAT_RGBA8)
	for i in 16:
		for f in 4:
			var im: Image = spr.draw_turn(i * 22.5, f)
			sheet.blit_rect(im, Rect2i(0, 0, 64, 64), Vector2i(f * 64, i * 64))
	sheet.save_png("res://pixel/swordsman_turn16.png")
	print("turn16 ok")
	quit()

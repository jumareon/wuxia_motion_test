[한국어](../../README.md) · 繁體中文

# 武俠動作測試

這是一項測試工作，用兩種方式驗證武俠風格的單位可以怎麼製作。Godot 4.7.2。

| | 2.5D 武林俠客（剪紙人偶） | 2D 三頭身武俠單位 |
|---|---|---|
| 方式 | 把水墨立繪切成碎塊，貼到 3D 骨架上的剪紙人偶 | 不用影像檔，由程式碼直接逐點上色的像素畫（點陣圖） |
| 圖片來源 | 用 NovelAI 產生的 3 張立繪（側·前·後） | 無（全部由程式碼產生） |
| 動作 | 3D 關節關鍵姿勢 + 次級運動 | 逐影格姿勢表 + 全身傾斜·蹲縮·位移 |
| 特效 | 3D 特效 + 水墨後製處理 | 逐點繪製的特效，後/前圖層 |
| 文件 | [1_2.5D_wuxia_swordsman.md](1_2.5D_wuxia_swordsman.md) | [2_2D_chibi_wuxia_unit.md](2_2D_chibi_wuxia_unit.md) |

![2.5D](../../samples/2.5d/side_moves_1.gif)

![正面](../../samples/2.5d/front_view.gif)

![2D](../../samples/2d/combo_hurt_win.gif)

![360度旋轉](../../samples/2d/turn_360.gif)

![待機・行走](../../samples/2d/idle_walk.gif)

## 資料夾結構

```
main.tscn / main.gd   2.5D 場景：攝影機·背景·特效·水墨後製處理
hero.gd               2.5D 3D 骨架與動作
cutout.gd             2.5D 把圖片碎塊貼到骨架上
parts/                2.5D 碎塊圖片（側 · front · back）+ parts.json
shaders/              天空·墨色描邊·水墨後製處理
source_art/           NovelAI 立繪原圖（已去背）· 產生前/後視圖時用的參考圖
pixel/                2D 像素畫：sprite.gd（繪製）· viewer（檢視）· turn.gd（16 方向）· 圖集 png
tools/                圖片產生·切塊·GIF 製作腳本
samples/2.5d, 2d      成果 GIF·整理圖
docs/                 方式說明
```

## 快速檢視

```bash
# 2.5D（按鍵 1~5，視角：-- --dir=side|down|up）
Godot_v4.7.2 --path .
# 2D 像素畫檢視器（按 Tab 切換 基本/戰鬥/反應/圖層）
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```

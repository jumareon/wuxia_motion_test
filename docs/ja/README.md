[한국어](../../README.md) · 日本語

# 武侠モーションテスト

武侠風のユニットをどのような方式で作れるかを、2通りの方法で試した作業である。Godot 4.7.2。

| | 2.5D 武林の侠客(切り絵人形) | 2D 3頭身 武侠ユニット |
|---|---|---|
| 方式 | 水墨の立ち絵を切り分けて 3D の骨格に貼り付けた切り絵人形 | 画像ファイルを使わず、コードでピクセルの色を直接打ったドット絵 |
| 絵の出所 | NovelAI で作った立ち絵 3枚(横・前・後ろ) | なし(すべてコード) |
| 動き | 3D 関節のキーポーズ + 二次モーション | コマごとのポーズ表 + 体全体の傾き・しゃがみ・移動 |
| エフェクト | 3D エフェクト + 水墨ポストプロセス | ピクセルで打ったエフェクト、後ろ/前レイヤー |
| 文書 | [1_2.5D_wuxia_swordsman.md](1_2.5D_wuxia_swordsman.md) | [2_2D_chibi_wuxia_unit.md](2_2D_chibi_wuxia_unit.md) |

![2.5D](../../samples/2.5d/side_moves_1.gif)

![正面](../../samples/2.5d/front_view.gif)

![2D](../../samples/2d/combo_hurt_win.gif)

![360度回転](../../samples/2d/turn_360.gif)

![待機・歩き](../../samples/2d/idle_walk.gif)

## フォルダ

```
main.tscn / main.gd   2.5D シーン: カメラ・背景・エフェクト・水墨ポストプロセス
hero.gd               2.5D の 3D 骨格と動作
cutout.gd             2.5D の絵のパーツを骨格に貼り付ける
parts/                2.5D のパーツ画像 (横 · front · back) + parts.json
shaders/              空・墨の輪郭線・水墨ポストプロセス
source_art/           NovelAI 立ち絵の原本(背景除去) · 前後の生成に使った参考画像
pixel/                2D ドット絵: sprite.gd(描画) · viewer(表示) · turn.gd(16方向) · シート png
tools/                画像生成・パーツ切り分け・GIF 作成スクリプト
samples/2.5d, 2d      結果 GIF・まとめ画像
docs/                 方式の説明
```

## すぐに見る

```bash
# 2.5D (キー 1~5、視点: -- --dir=side|down|up)
Godot_v4.7.2 --path .
# 2D ドット絵ビューア (Tab で 基本/戦闘/反応/レイヤー)
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```

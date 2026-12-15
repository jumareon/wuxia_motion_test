[한국어](../../README.md) · 简体中文

# 武侠动作测试

这是一项测试工作，用两种方式验证武侠风格的单位可以怎样制作。Godot 4.7.2。

| | 2.5D 武林侠客（剪纸人偶） | 2D 三头身武侠单位 |
|---|---|---|
| 方式 | 把水墨立绘切成碎块，贴到 3D 骨架上的剪纸人偶 | 不用图像文件，由代码直接逐点上色的像素画 |
| 图片来源 | 用 NovelAI 生成的 3 张立绘（侧·前·后） | 无（全部由代码生成） |
| 动作 | 3D 关节关键姿势 + 次级运动 | 逐帧姿势表 + 全身倾斜·蹲缩·位移 |
| 特效 | 3D 特效 + 水墨后期处理 | 逐点绘制的特效，后/前图层 |
| 文档 | [1_2.5D_wuxia_swordsman.md](1_2.5D_wuxia_swordsman.md) | [2_2D_chibi_wuxia_unit.md](2_2D_chibi_wuxia_unit.md) |

![2.5D](../../samples/2.5d/side_moves_1.gif)

![正面](../../samples/2.5d/front_view.gif)

![2D](../../samples/2d/combo_hurt_win.gif)

![360度旋转](../../samples/2d/turn_360.gif)

![待机・行走](../../samples/2d/idle_walk.gif)

## 目录结构

```
main.tscn / main.gd   2.5D 场景：摄像机·背景·特效·水墨后期处理
hero.gd               2.5D 3D 骨架与动作
cutout.gd             2.5D 把图片碎块贴到骨架上
parts/                2.5D 碎块图片（侧 · front · back）+ parts.json
shaders/              天空·墨色描边·水墨后期处理
source_art/           NovelAI 立绘原图（已去背景）· 生成前/后视图时用的参考图
pixel/                2D 像素画：sprite.gd（绘制）· viewer（查看）· turn.gd（16 方向）· 图集 png
tools/                图片生成·切块·GIF 制作脚本
samples/2.5d, 2d      结果 GIF·整理图
docs/                 方式说明
```

## 快速查看

```bash
# 2.5D（按键 1~5，视角：-- --dir=side|down|up）
Godot_v4.7.2 --path .
# 2D 像素画查看器（按 Tab 切换 基本/战斗/反应/图层）
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```

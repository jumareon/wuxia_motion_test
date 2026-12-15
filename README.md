한국어 · [English](docs/en/README.md) · [日本語](docs/ja/README.md) · [简体中文](docs/zh-CN/README.md) · [繁體中文](docs/zh-TW/README.md) · [Español](docs/es/README.md) · [Français](docs/fr/README.md) · [Deutsch](docs/de/README.md)

# 무협 동작 시험

무협풍 유닛을 어떤 방식으로 만들 수 있는지 두 가지로 시험한 작업이다. Godot 4.7.2.

| | 2.5D 무림 협객 | 2D 3등신 무협 유닛 |
|---|---|---|
| 방식 | 수묵 입상 그림을 조각내어 3D 뼈대에 붙인 종이인형 | 이미지 파일 없이 코드로 점 색을 직접 찍은 도트 |
| 그림 출처 | NovelAI 로 만든 입상 3장(옆·앞·뒤) | 없음 (전부 코드) |
| 움직임 | 3D 관절 키 자세 + 이차 움직임 | 장별 자세표 + 몸 전체 기울이기·웅크림·이동 |
| 효과 | 3D 효과 + 수묵 후처리 | 점으로 찍은 이펙트, 뒤/앞 레이어 |
| 문서 | [docs/1_2.5D_무림협객.md](docs/1_2.5D_무림협객.md) | [docs/2_2D_3등신_무협유닛.md](docs/2_2D_3등신_무협유닛.md) |

![2.5D](samples/2.5d/side_moves_1.gif)

![정면](samples/2.5d/front_view.gif)

![2D](samples/2d/combo_hurt_win.gif)

![360도 회전](samples/2d/turn_360.gif)

![대기·걷기](samples/2d/idle_walk.gif)

## 폴더

```
main.tscn / main.gd   2.5D 장면: 카메라·배경·효과·수묵 후처리
hero.gd               2.5D 3D 뼈대와 동작
cutout.gd             2.5D 그림 조각을 뼈대에 붙임
parts/                2.5D 조각 그림 (옆 · front · back) + parts.json
shaders/              하늘·먹 테두리·수묵 후처리
source_art/           NovelAI 입상 원본(배경 제거) · 앞뒤 생성에 쓴 참고 그림
pixel/                2D 도트: sprite.gd(그리기) · viewer(보기) · turn.gd(16방향) · 시트 png
tools/                그림 생성·조각내기·GIF 만들기 스크립트
samples/2.5d, 2d      결과 GIF·정리 그림
docs/                 방식 설명
```

## 바로 보기

```bash
# 2.5D (키 1~5, 시점: -- --dir=side|down|up)
Godot_v4.7.2 --path .
# 2D 도트 뷰어 (Tab 으로 기본/전투/반응/레이어)
Godot_v4.7.2 --path . res://pixel/viewer.tscn
```

import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
OUTR = "../parts/"
def M(p, W=832, H=1216):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(p, fill=255); return m
sub = ImageChops.subtract; uni = ImageChops.lighter; inter = ImageChops.multiply
def fill(img, mask):
    """mask 안을 주변 색으로 번지게 메운다 (가려진 몸)"""
    src = np.asarray(img).astype(np.float32); rgb = src[..., :3].copy()
    m = np.asarray(mask) > 127
    ring = (np.asarray(mask.filter(ImageFilter.MaxFilter(31))) > 127) & ~m
    lum = rgb.mean(2); work = rgb.copy()
    work[ring & (lum < 150)] = [224, 219, 208]
    work[m] = [224, 219, 208]
    def relax(o, mm, n):
        for _ in range(n):
            a = (np.roll(o,1,0)+np.roll(o,-1,0)+np.roll(o,1,1)+np.roll(o,-1,1))/4; o[mm] = a[mm]
        return o
    sm = np.asarray(Image.fromarray(work.astype(np.uint8)).resize((208,304), Image.BILINEAR)).astype(np.float32)
    ms = np.asarray(mask.resize((208,304), Image.BILINEAR)) > 20
    sm = relax(sm, ms, 400)
    up = np.asarray(Image.fromarray(sm.astype(np.uint8)).resize((832,1216), Image.BILINEAR)).astype(np.float32)
    o = work.copy(); o[m] = up[m]; o = relax(o, m, 150)
    out = rgb.copy(); out[m] = o[m]
    a = src[..., 3].copy(); a[m] = 255
    return Image.fromarray(np.dstack([out.clip(0,255), a]).astype(np.uint8), "RGBA")

def build(view, src_path, spec, fillmask):
    out = OUTR + view + "/"; os.makedirs(out, exist_ok=True)
    orig = Image.open(src_path).convert("RGBA")
    body = fill(orig, fillmask)
    meta = {}
    for name, (which, m, pv) in spec.items():
        img = body if which == "body" else orig
        m = m.filter(ImageFilter.GaussianBlur(1.0))
        piece = img.copy()
        if name == "skirt_m":
            piece = Image.eval(piece.convert("RGB"), lambda v: int(v * 0.86)).convert("RGBA")
        piece.putalpha(inter(img.split()[3], m))
        bb = piece.split()[3].getbbox()
        piece = piece.crop(bb); piece.save(out + name + ".png")
        meta[name] = {"pivot": [pv[0]-bb[0], pv[1]-bb[1]], "size": [bb[2]-bb[0], bb[3]-bb[1]], "origin": [bb[0], bb[1]], "pivot_img": list(pv)}
    for n in ("shin_a", "shin_b"):
        meta[n] = {"pivot": [25, 230], "size": [50, 230], "origin": [0, 0], "pivot_img": [25, 230], "tex": "../shin"}
    json.dump(meta, open(out + "parts.json", "w"), indent=1)
    return meta

# ---- 앞모습 (아래 방향)
HEAD=[(285,20),(610,20),(610,150),(560,215),(470,240),(420,240),(330,215),(285,150)]
AR=[(300,245),(345,262),(355,330),(352,420),(335,520),(325,600),(300,640),(250,650),(190,630),(180,560),(180,455),(230,330),(270,265)]
AL=[(425,232),(485,232),(520,250),(560,262),(640,310),(705,380),(705,535),(650,530),(600,480),(560,430),(530,370),(490,340),(440,320),(425,290)]
SW=[(195,582),(245,582),(280,705),(250,705),(42,1085),(14,1085),(188,650)]
BODY=[(350,215),(530,215),(555,260),(560,330),(545,450),(560,520),(620,700),(700,850),(730,1050),(195,1050),(230,850),(270,700),(330,520),(345,450),(330,330),(340,260)]
arms_out = sub(uni(uni(M(AR), M(AL)), M(SW)), M(BODY))
front = {
 "skirt_m": ("body", sub(sub(M([(150,430),(760,430),(760,1060),(150,1060)]), M(SW)), arms_out), (440,470)),
 "skirt_a": ("body", sub(sub(M([(150,430),(470,430),(450,1060),(150,1060)]), M(SW)), arms_out), (440,470)),   # 오른다리 쪽(그림 왼쪽)
 "skirt_b": ("body", sub(sub(M([(410,430),(760,430),(760,1060),(430,1060)]), M(SW)), arms_out), (440,470)),   # 왼다리 쪽
 "torso":   ("body", sub(sub(M([(280,200),(600,200),(600,495),(280,495)]), M(HEAD)), arms_out), (440,470)),
 "head":    ("orig", sub(M(HEAD), M(AL)), (440,228)),
 "arm_r":   ("orig", M(AR), (335,270)),
 "arm_l":   ("orig", M(AL), (545,270)),
 "sword":   ("orig", M(SW), (215,610)),
 "boot_a":  ("orig", M([(290,1025),(390,1025),(390,1165),(290,1165)]), (340,1038)),
 "boot_b":  ("orig", M([(495,1025),(630,1025),(630,1165),(495,1165)]), (535,1038)),
}
build("front", "../source_art/wx_down_nobg.png", front, inter(uni(M(AR), M(AL)).filter(ImageFilter.MaxFilter(9)), M(BODY)))
# ---- 뒷모습 (위 방향)
HEAD=[(250,5),(610,5),(610,215),(250,215)]
HAIR=[(370,110),(470,110),(560,200),(720,350),(710,375),(600,300),(580,420),(560,545),(470,545),(420,420),(375,300)]
AL=[(330,235),(360,300),(355,420),(350,600),(300,665),(230,660),(150,610),(150,500),(200,430),(260,300),(300,245)]
AR=[(520,240),(570,270),(610,330),(700,440),(710,560),(680,600),(645,645),(590,645),(545,600),(530,540),(520,420)]
SW=[(600,600),(640,600),(775,1012),(760,1015),(615,650)]
BODY=[(340,205),(520,205),(545,300),(540,420),(545,560),(600,700),(640,850),(665,1075),(210,1075),(240,850),(280,700),(345,560),(350,420),(330,300)]
arms_out = sub(uni(uni(M(AR), M(AL)), M(SW)), M(BODY))
back = {
 "skirt_m": ("body", sub(sub(M([(150,430),(760,430),(760,1080),(150,1080)]), M(SW)), arms_out), (440,470)),
 "skirt_a": ("body", sub(sub(M([(410,430),(760,430),(760,1080),(430,1080)]), M(SW)), arms_out), (440,470)),   # 오른다리 쪽(그림 오른쪽)
 "skirt_b": ("body", sub(sub(M([(150,430),(470,430),(450,1080),(150,1080)]), M(SW)), arms_out), (440,470)),   # 왼다리 쪽
 "torso":   ("body", sub(sub(M([(260,200),(600,200),(600,495),(260,495)]), M(HEAD)), arms_out), (440,470)),
 "head":    ("orig", M(HEAD), (430,215)),
 "hair":    ("orig", sub(M(HAIR), M(HEAD)), (430,215)),
 "arm_r":   ("orig", M(AR), (530,265)),
 "arm_l":   ("orig", M(AL), (330,265)),
 "sword":   ("orig", M(SW), (620,622)),
 "boot_a":  ("orig", M([(465,1055),(545,1055),(545,1200),(465,1200)]), (505,1068)),
 "boot_b":  ("orig", M([(290,1055),(400,1055),(400,1200),(290,1200)]), (360,1068)),
}
build("back", "../source_art/wx_up_nobg.png", back, inter(uni(M(AR), M(AL)).filter(ImageFilter.MaxFilter(9)), M(BODY)))
# 확인: 다시 모으기 + 팔 없이
for view, order in (("front", ["skirt_m","boot_a","boot_b","skirt_a","skirt_b","torso","head","sword","arm_r","arm_l"]),
                    ("back", ["skirt_m","boot_a","boot_b","skirt_a","skirt_b","torso","head","hair","sword","arm_r","arm_l"])):
    meta = json.load(open(OUTR + view + "/parts.json"))
    a = Image.new("RGBA", (832,1216), (255,255,255,255)); b = a.copy()
    for n in order:
        p = Image.open(OUTR + view + "/" + n + ".png"); a.alpha_composite(p, tuple(meta[n]["origin"]))
        if not n.startswith("arm") and n != "sword": b.alpha_composite(p, tuple(meta[n]["origin"]))
    c = Image.new("RGB", (832, 608), "white"); c.paste(a.convert("RGB").resize((416,608)), (0,0)); c.paste(b.convert("RGB").resize((416,608)), (416,0))
    c.save(f"cut_{view}_check.jpg")
print("ok")

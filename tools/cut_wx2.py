import json, os
from PIL import Image, ImageDraw, ImageFilter, ImageChops
orig = Image.open("../source_art/wx2_0_nobg.png").convert("RGBA")
body = Image.open("../source_art/wx2_0_body.png").convert("RGBA")
W, H = orig.size
OUT = "../parts/"
os.makedirs(OUT, exist_ok=True)
SLEEVE=[(430,250),(448,300),(432,420),(418,560),(372,592),(348,628),(286,628),(282,588),(198,562),(182,450),(250,388),(330,318),(400,255)]
FRONT=[(512,196),(572,196),(592,276),(642,282),(724,318),(728,545),(598,545),(588,470),(560,445),(552,335),(516,300)]
SWORD=[(282,578),(332,578),(348,700),(300,692),(42,1012),(4,1024),(12,994),(286,640)]
BODY=[(445,215),(425,262),(408,350),(400,450),(372,530),(300,650),(230,760),(160,900),(150,1060),(650,1060),(640,900),(612,600),(595,470),(592,420),(575,320),(545,250),(520,232)]
def M(p):
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(p, fill=255); return m
def sub(a, b): return ImageChops.subtract(a, b)
def inter(a, b): return ImageChops.multiply(a, b)
bodym = M(BODY)
arms_out = sub(ImageChops.lighter(ImageChops.lighter(M(SLEEVE), M(FRONT)), M(SWORD)), bodym)   # 몸 밖의 팔·검
P = {
 "skirt_b": (body, sub(M([(0,425),(525,425),(440,1072),(0,1072)]), arms_out), (480,455)),
 "skirt_f": (body, sub(M([(450,425),(700,425),(700,1072),(360,1072)]), arms_out), (480,455)),
 "torso":   (body, sub(M([(395,200),(600,200),(600,490),(395,490)]), arms_out), (500,455)),
 "head":    (orig, sub(M([(355,150),(435,25),(505,25),(635,122),(605,180),(565,180),(548,214),(528,236),(470,242),(430,218)]), M(FRONT)), (490,234)),
 "hair":    (orig, sub(M([(95,410),(210,210),(330,180),(445,195),(440,240),(405,250),(395,300),(335,385),(222,335),(118,410)]), M(SLEEVE)), (490,234)),
 "arm_s":   (orig, M(SLEEVE), (425,275)),
 "arm_f":   (orig, M(FRONT), (560,275)),
 "sword":   (orig, M(SWORD), (312,605)),
 "boot_b":  (orig, M([(312,1038),(412,1038),(412,1175),(312,1175)]), (365,1050)),
 "boot_f":  (orig, M([(502,1022),(652,1022),(652,1122),(502,1122)]), (545,1040)),
}
# 가운데 자락: 도포 아래 전체, 다리 사이 틈을 메운다 (앞뒤 자락 뒤에 깔림, 조금 어둡게)
P["skirt_m"] = (body, sub(sub(M([(150,440),(650,440),(650,1072),(150,1072)]), M(SWORD)), arms_out), (480,455))
# 몸통 조각은 머리에 걸친 부분(얼굴·삿갓)을 뺀다
P["torso"] = (body, sub(P["torso"][1], M([(355,150),(435,25),(505,25),(635,122),(605,180),(565,180),(548,214),(528,236),(470,242),(430,218)])), (500,455))
meta = {}
for name, (img, m, pv) in P.items():
    m = m.filter(ImageFilter.GaussianBlur(1.0))
    piece = img.copy()
    if name == "skirt_m":
        piece = Image.eval(piece.convert("RGB"), lambda v: int(v * 0.86)).convert("RGBA")
    piece.putalpha(inter(img.split()[3], m))
    bb = piece.split()[3].getbbox()
    piece = piece.crop(bb); piece.save(OUT + name + ".png")
    meta[name] = {"pivot": [pv[0]-bb[0], pv[1]-bb[1]], "size": [bb[2]-bb[0], bb[3]-bb[1]], "origin": [bb[0], bb[1]], "pivot_img": list(pv)}
json.dump(meta, open(OUT + "parts.json", "w"), indent=1)
order = ["hair","arm_f_back","boot_b","boot_f","skirt_b","skirt_f","torso","head","arm_f","sword","arm_s"]
re = Image.new("RGBA", (W, H), (255,255,255,255))
for n in order:
    if n in meta: re.alpha_composite(Image.open(OUT+n+".png"), tuple(meta[n]["origin"]))
re.convert("RGB").resize((416,608)).save("cut_wx2_re.jpg")
# 팔 없이
re2 = Image.new("RGBA", (W, H), (255,255,255,255))
for n in ["hair","boot_b","boot_f","skirt_b","skirt_f","torso","head"]:
    re2.alpha_composite(Image.open(OUT+n+".png"), tuple(meta[n]["origin"]))
c = Image.new("RGB",(832,608),"white"); c.paste(re.convert("RGB").resize((416,608)),(0,0)); c.paste(re2.convert("RGB").resize((416,608)),(416,0)); c.save("cut_wx2_check.jpg")

import random
from PIL import ImageFilter
pw, ph = 50, 230
pant = Image.new("RGBA", (pw, ph), (0,0,0,0))
d = ImageDraw.Draw(pant)
random.seed(4)
for y in range(ph):
    l = 7 + random.randint(-2, 2); r = pw - 7 + random.randint(-2, 2)
    for x in range(l, r):
        v = 46 + random.randint(-8, 8) + (14 if x < l + 6 or x > r - 6 else 0)
        pant.putpixel((x, y), (v, v, v + 4, 255))
pant = pant.filter(ImageFilter.GaussianBlur(0.8))
pant.save(OUT + "shin.png")
for n in ("shin_b", "shin_f"):
    meta[n] = {"pivot": [pw // 2, ph], "size": [pw, ph], "origin": [0, 0], "pivot_img": [pw // 2, ph], "tex": "shin"}
json.dump(meta, open(OUT + "parts.json", "w"), indent=1)

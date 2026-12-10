"""Quita los textos de arriba y rellena con bosque los bordes blancos (fuera de la cara de la caja)."""
import sys, math, random
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFilter

src_path, out_path = sys.argv[1], sys.argv[2]
im = Image.open(src_path).convert('RGB')
W, H = im.size
a = np.array(im)
bgr = cv2.cvtColor(a, cv2.COLOR_RGB2BGR)

# ---------- 1) quitar textos de arriba (dentro de la cara de la caja) ----------
b, g, r = [bgr[:, :, i].astype(int) for i in range(3)]
ys, xs = np.mgrid[0:H, 0:W]
claro = (r + g + b) > 330
menta = (g > 120) & (g > r + 25)
zona_texto = ((xs >= 112) & (xs <= 312) & (ys <= 36)) | ((xs >= 372) & (ys >= 30) & (ys <= 80))
mask = np.zeros((H, W), np.uint8)
mask[(claro | menta) & zona_texto] = 255
mask = cv2.dilate(mask, np.ones((3, 3), np.uint8), iterations=3)
mask[~zona_texto] = 0
base = cv2.inpaint(bgr, mask, 4, cv2.INPAINT_TELEA).astype(np.float32)
srcf = bgr.astype(np.float32)
detalle = srcf - cv2.GaussianBlur(srcf, (0, 0), 2.5)
# textura de mapa tomada de una zona limpia del borde derecho (x 330-420, y 90-200)
dx = 330 + (xs % 90)
dy = 90 + (ys % 110)
tex = detalle[dy, dx]
suave = cv2.GaussianBlur(mask.astype(np.float32) / 255, (0, 0), 1.2)[..., None]
limpio = srcf * (1 - suave) + (base + tex) * suave
limpio = cv2.cvtColor(np.clip(limpio, 0, 255).astype(np.uint8), cv2.COLOR_BGR2RGB)

# ---------- 2) máscara de la cara de la caja ----------
S = 3  # se pinta a 3x y se reduce, para bordes suaves
cara = Image.new('L', (W * S, H * S), 0)
poly = [(7, 0), (225, 0), (431, 28), (431, 496), (393, 496), (102, 410), (31, 389), (29, 386), (18, 200)]
ImageDraw.Draw(cara).polygon([(x * S, y * S) for x, y in poly], fill=255)

# ---------- 3) pintar el bosque ----------
rnd = random.Random(11)
bos = Image.new('RGB', (W * S, H * S))
d = ImageDraw.Draw(bos)
# fondo en degradado, del verde azulado oscuro del borde de la caja
for y in range(H * S):
    k = y / (H * S)
    c = (int(14 - 6 * k), int(32 - 10 * k), int(31 - 9 * k))
    d.line([(0, y), (W * S, y)], fill=c)
capa = Image.new('RGBA', bos.size, (0, 0, 0, 0))
dc = ImageDraw.Draw(capa)

def tronco(x, y0, y1, ancho, color, inclina=0):
    pts = []
    for i in range(12):
        t = i / 11
        pts.append((x + inclina * t + math.sin(t * 5 + x) * ancho * 0.15 - ancho / 2 * (1 + 0.4 * t), y0 + (y1 - y0) * t))
    for i in range(11, -1, -1):
        t = i / 11
        pts.append((x + inclina * t + math.sin(t * 5 + x) * ancho * 0.15 + ancho / 2 * (1 + 0.4 * t), y0 + (y1 - y0) * t))
    dc.polygon([(px * S, py * S) for px, py in pts], fill=color)

def follaje(cx, cy, rx, ry, color, n=18, luz=None):
    for _ in range(n):
        x = cx + rnd.uniform(-rx, rx); y = cy + rnd.uniform(-ry, ry)
        rr = rnd.uniform(3, 7)
        dc.ellipse([(x - rr) * S, (y - rr * 0.8) * S, (x + rr) * S, (y + rr * 0.8) * S], fill=color)
        if luz and rnd.random() < 0.35:
            dc.arc([(x - rr) * S, (y - rr * 0.8) * S, (x + rr) * S, (y + rr * 0.8) * S], 200, 300, fill=luz, width=S)

def helecho(x, y, largo, ang, color):
    # tallo curvo con hojitas
    pts = []
    for i in range(14):
        t = i / 13
        a_ = ang + t * 0.9
        pts.append((x + math.cos(a_) * largo * t, y - math.sin(a_) * largo * t + t * t * largo * 0.35))
    for i in range(1, len(pts)):
        dc.line([(pts[i - 1][0] * S, pts[i - 1][1] * S), (pts[i][0] * S, pts[i][1] * S)], fill=color, width=S)
        if i % 1 == 0:
            px, py = pts[i]
            h = (1 - i / 14) * 6 + 1.5
            dc.line([(px * S, py * S), ((px - h * 0.6) * S, (py - h) * S)], fill=color, width=S)
            dc.line([(px * S, py * S), ((px + h) * S, (py - h * 0.3) * S)], fill=color, width=S)

lejano = (22, 46, 44, 255)
medio = (12, 28, 27, 255)
cerca = (5, 13, 13, 255)
luz = (63, 124, 110, 110)
# masa de arbustos lejanos, en tonos verdeazulados y difuminada (efecto pintado)
lej = Image.new('RGBA', capa.size, (0, 0, 0, 0))
dl = ImageDraw.Draw(lej)
for i in range(70):
    x = rnd.uniform(-10, 400)
    y = 404 + (x - 102) * 0.29 + rnd.uniform(-10, 40)
    rr = rnd.uniform(10, 22)
    tono = rnd.choice([lejano, (18, 40, 38, 255), (27, 56, 52, 255)])
    dl.ellipse([(x - rr) * S, (y - rr * 0.7) * S, (x + rr) * S, (y + rr * 0.7) * S], fill=tono)
capa = Image.alpha_composite(capa, lej.filter(ImageFilter.GaussianBlur(2.5 * S)))
dc = ImageDraw.Draw(capa)
# arbustos medios
for i in range(45):
    x = rnd.uniform(-5, 395)
    y = 418 + (x - 102) * 0.29 + rnd.uniform(-4, 40)
    follaje(x, y, 12, 6, medio, 7, luz)
# tronco grande a la izquierda (cubre la franja blanca)
tronco(9, -10, 500, 26, cerca, 8)
corteza = (15, 31, 30, 255)
for y in range(14, 470, 22):
    dc.line([((6 + y * 0.016) * S, y * S), ((7 + y * 0.016) * S, (y + 14) * S)], fill=corteza, width=S)
for yb in (60, 150, 260):  # ramas que entran a la imagen
    dc.line([(16 * S, yb * S), (34 * S, (yb - 12) * S)], fill=cerca, width=3 * S)
    follaje(36, yb - 14, 8, 5, cerca, 6, luz)
# primer plano: helechos y pasto oscuros, con poco brillo
for i in range(50):
    x = rnd.uniform(0, 390)
    y = 428 + (x - 102) * 0.29 + rnd.uniform(0, 40)
    helecho(x, min(y, 498), rnd.uniform(14, 26), rnd.uniform(0.3, 2.6), cerca)
for i in range(120):
    x = rnd.uniform(0, 390)
    y = min(498, 430 + (x - 102) * 0.29 + rnd.uniform(0, 60))
    h = rnd.uniform(5, 14)
    dc.line([(x * S, y * S), ((x + rnd.uniform(-4, 4)) * S, (y - h) * S)], fill=cerca if rnd.random() < 0.85 else luz, width=S)
# esquina de arriba a la derecha (tapa de la caja)
for i in range(12):
    x = rnd.uniform(220, 440)
    follaje(x, rnd.uniform(-6, (x - 225) * 0.13 + 4), 16, 8, cerca, 10, luz)
for i in range(4):
    x = rnd.uniform(240, 430)
    dc.line([(x * S, 0), ((x + rnd.uniform(-20, 20)) * S, ((x - 225) * 0.14 + 10) * S)], fill=cerca, width=2 * S)
capa = capa.filter(ImageFilter.GaussianBlur(0.6 * S))
# grano para que no se vea plano
ruido = (np.random.default_rng(3).normal(0, 6, (H * S, W * S, 1))).astype(np.float32)
bos = Image.alpha_composite(bos.convert('RGBA'), capa).convert('RGB')
bos = Image.fromarray(np.clip(np.array(bos).astype(np.float32) + ruido, 0, 255).astype(np.uint8))

# ---------- 4) componer: bosque fuera de la cara, con borde mezclado ----------
cara_s = cara.filter(ImageFilter.GaussianBlur(1.5 * S))
# el follaje que cruza el borde tapa un poco la línea recta de la caja
borde = Image.fromarray(255 - np.array(cara_s)).filter(ImageFilter.MaxFilter(7 * S // 2 * 2 + 1))
alfa_capa = Image.fromarray(np.array(capa)[:, :, 3])
cruce = Image.fromarray(np.minimum(np.array(borde), np.array(alfa_capa)))
fuera = Image.fromarray(np.maximum(255 - np.array(cara_s), np.array(cruce) * (np.array(alfa_capa) > 200)))
fuera = fuera.resize((W, H), Image.LANCZOS)
bos = bos.resize((W, H), Image.LANCZOS)
f = np.array(fuera).astype(np.float32)[..., None] / 255
res = np.array(limpio).astype(np.float32) * (1 - f) + np.array(bos).astype(np.float32) * f
Image.fromarray(np.clip(res, 0, 255).astype(np.uint8)).save(out_path)

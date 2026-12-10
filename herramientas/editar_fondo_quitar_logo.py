import cv2, numpy as np, sys
im = cv2.imread(sys.argv[1], cv2.IMREAD_UNCHANGED)
alpha = im[:, :, 3] if im.shape[2] == 4 else None
bgr = im[:, :, :3].copy()
h, w = bgr.shape[:2]
b, g, r = [bgr[:, :, i].astype(int) for i in range(3)]
verde = g > r + 15
crema = (r > 95) & (g > 90) & (b > 80) & ~verde
rojo = (r > 110) & (r - g > 40) & (r - b > 20)
ys, xs = np.mgrid[0:h, 0:w]
borde = 413 + (xs - 100) * 70 / 230 - 4      # canto inferior de la caja
zona = (xs >= 108) & (xs <= 312) & (ys >= 345) & (ys < borde)
mask = np.zeros((h, w), np.uint8)
mask[(crema | rojo) & zona] = 255
mask = cv2.dilate(mask, np.ones((3, 3), np.uint8), iterations=3)
mask[~zona] = 0
base = cv2.inpaint(bgr, mask, 4, cv2.INPAINT_TELEA).astype(np.float32)
# textura del mapa: detalle fino tomado de la parte derecha de la caja, sin logo
src = bgr.astype(np.float32)
detalle = src - cv2.GaussianBlur(src, (0, 0), 2.5)
dx = np.clip(312 + (xs - 108) % 108, 0, w - 1)
dy = ys
tex = detalle[dy, dx]
suave = cv2.GaussianBlur(mask.astype(np.float32) / 255, (0, 0), 1.2)[..., None]
out = base * 1.0 + tex * suave
out = np.where(suave > 0, out * suave + src * (1 - suave) * 0 + base * 0, src)  # placeholder
out = base + tex * suave
out = src * (1 - suave) + out * suave
out = np.clip(out, 0, 255).astype(np.uint8)
if alpha is not None:
    out = np.dstack([out, alpha])
cv2.imwrite(sys.argv[2], out)

extends Node2D
## Dibuja los paisajes de la intro a 320x200, todo con código (sin imágenes).
## Escena 1: noche en calma en el Caribe; la cámara baja del cielo al mar.
## Escena 2: cala en la tormenta; con cada relámpago, una roca revela su forma de calavera.
## intro.gd controla el tiempo (t), la tormenta y en qué escena estamos.

signal relampago(fuerza: float)

const W := 320.0
const H := 200.0
const HORIZONTE := 330.0
const LUNA := Vector2(236, 252)

var t := 0.0
## Imagen de fondo de la intro. Si existe, la cámara baja por ella; si no, se dibuja la noche.
var fondo: Texture2D
var tormenta := 0.0       # 0 = noche despejada, 1 = cielo cubierto
var escena := 1
var flash_previo := 0.0   # destellos lejanos al final de la escena 1

var _rng := RandomNumberGenerator.new()
var _estrellas := []
var _gotas := []
var _grietas := []
var _contorno := PackedVector2Array()
var _dientes := []
var _ojo_izq := PackedVector2Array()
var _ojo_der := PackedVector2Array()
var _musgo := []
var _f := 0.0             # brillo del relámpago en este cuadro

var _rayo := {"inicio": -99.0, "proximo": 0.0, "camino": PackedVector2Array(), "rama": PackedVector2Array()}

const CIELO_NOCHE := ["#04030c", "#070616", "#0a0a20", "#0e102b", "#121736", "#181f42", "#1f284e", "#28335a", "#334063"]
const MAR_NOCHE := ["#0a1430", "#0c1838", "#0f1d42", "#12234c"]

# Colores en penumbra -> colores bajo el relámpago
var C := {
	"cielo": [["#0a1316", "#9fb3bd"], ["#0e1a1e", "#b4c6cf"], ["#132226", "#c6d5dc"], ["#182a2e", "#d3e0e4"]],
	"niebla": ["#22363a", "#e1ecee"],
	"mar": ["#0c171a", "#56707a"],
	"ola": ["#1a2a2e", "#a7bec6"],
	"espuma": ["#2a3c40", "#f2f8fa"],
	"roca": ["#1b2528", "#b9c7c9"],
	"roca_sombra": ["#151d20", "#7d8d90"],
	"musgo": ["#162022", "#93a39f"],
	"hueco": ["#161e21", "#050708"],  # casi igual a la roca en penumbra: la calavera queda disimulada
	"acantilado": ["#0d1416", "#43555a"],
	"cabana": ["#0b1012", "#3b4548"],
	"pino": ["#070c0d", "#1f2c2e"],
	"nube": ["#0b1518", "#8fa4ad"],
	"lluvia": ["#3c5258", "#e8f2f5"],
}
const MARCO := Color("#020304")  # el bosque del primer plano siempre es silueta


func _ready() -> void:
	_rng.seed = 7
	for i in 170:
		_estrellas.append({"p": Vector2(_rng.randf() * W, _rng.randf() * (HORIZONTE - 20)), "fase": _rng.randf() * TAU, "br": _rng.randf()})
	_rng.seed = 99
	for i in 140:
		_gotas.append({"x": _rng.randf() * (W + 60), "y": _rng.randf() * H, "v": 260 + _rng.randf() * 160, "l": 4 + _rng.randf() * 5})
	for i in 14:
		var x := 120 + _rng.randf() * 90
		var y := 60 + _rng.randf() * 80
		_grietas.append(PackedVector2Array([Vector2(x, y), Vector2(x + (_rng.randf() - 0.5) * 10, y + 4 + _rng.randf() * 8), Vector2(x + (_rng.randf() - 0.5) * 14, y + 10 + _rng.randf() * 10)]))
	_rng.seed = 4242
	for i in 48:
		var a := float(i) / 48.0 * TAU
		var abajo := sin(a) > 0.3  # parte inferior: mandíbula más estrecha
		var rx := 40.0 if abajo else 50.0
		var ry := 56.0 if abajo else 44.0
		var n := 1.0 + (_rng.randf() - 0.5) * 0.16
		_contorno.append(Vector2(cos(a) * rx * n, sin(a) * ry * n))
	for i in 7:
		_dientes.append({"x": -21 + i * 6 + (_rng.randf() - 0.5) * 2, "w": 3 + _rng.randf() * 2, "h": 6 + _rng.randf() * 5})
	_ojo_izq = _cueva(Vector2(-18, 4), 12, 9)
	_ojo_der = _cueva(Vector2(19, 5), 11, 10)
	for i in 10:
		_musgo.append(Vector3((_rng.randf() - 0.5) * 80, -30 + _rng.randf() * 70, 3 + _rng.randf() * 6))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if fondo:
		_escena_imagen()
	elif escena == 1:
		_escena1()
	else:
		_escena2()


# ---------- utilidades de dibujo ----------

func _col(par, f: float) -> Color:
	return Color(par[0]).lerp(Color(par[1]), f)

func _rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), roundf(w), roundf(h)), c)

func _pts_elipse(centro: Vector2, rx: float, ry: float, lados := 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in lados:
		var a := float(i) / lados * TAU
		p.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	return p

func _elipse(centro: Vector2, rx: float, ry: float, c: Color) -> void:
	draw_colored_polygon(_pts_elipse(centro, rx, ry), c)

func _poligono(pts: Array, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), c)

func _curva(a: Vector2, control: Vector2, b: Vector2, c: Color, ancho: float) -> void:
	var p := PackedVector2Array()
	for i in 11:
		var k := i / 10.0
		p.append(a.lerp(control, k).lerp(control.lerp(b, k), k))
	draw_polyline(p, c, ancho)

func _cueva(centro: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 12:
		var a := i / 12.0 * TAU
		var n := 1.0 + (_rng.randf() - 0.5) * 0.35
		p.append(centro + Vector2(cos(a) * rx * n, sin(a) * ry * n))
	return p

func _suave(x: float) -> float:
	x = clampf(x, 0, 1)
	return x * x * (3 - 2 * x)


# ---------- FONDO CON IMAGEN: la cámara baja y relampaguea ----------

const BAJADA := 14.0  # segundos que tarda la cámara en llegar abajo

func _escena_imagen() -> void:
	var escala := W / fondo.get_width()
	var alto := fondo.get_height() * escala
	var cam_y := lerpf(0, maxf(0, alto - H), _suave(t / BAJADA))
	draw_texture_rect(fondo, Rect2(0, -roundf(cam_y), W, alto), false)
	# relámpagos sobre el cielo de la imagen
	if t > 4 and t >= _rayo.proximo:
		_nuevo_rayo()
		_rayo.proximo = t + 3 + randf() * 4
		for i in _rayo.camino.size():
			_rayo.camino[i] = Vector2(80 + fposmod(_rayo.camino[i].x, 180), _rayo.camino[i].y * 0.8)
		for i in _rayo.rama.size():
			_rayo.rama[i] = Vector2(80 + fposmod(_rayo.rama[i].x, 180), _rayo.rama[i].y * 0.8)
	var f := _brillo_rayo()
	if f > 0:
		draw_set_transform(Vector2(0, -roundf(cam_y)))
		if f > 0.2:
			draw_polyline(_rayo.camino, Color(1, 1, 1, f), 2)
			draw_polyline(_rayo.rama, Color(1, 1, 1, f), 1)
		draw_set_transform(Vector2.ZERO)
		_rect(0, 0, W, H, Color(0.85, 0.92, 1, f * 0.45))


# ---------- ESCENA 1: noche en calma ----------

func _escena1() -> void:
	var cam_y := lerpf(0, 200, _suave(t / 11.0))
	draw_set_transform(Vector2(0, -roundf(cam_y)))

	# cielo en bandas, como las paletas de 256 colores
	var banda := HORIZONTE / CIELO_NOCHE.size()
	for i in CIELO_NOCHE.size():
		_rect(0, i * banda, W, banda + 1, Color(CIELO_NOCHE[i]))

	# estrellas titilando
	for e in _estrellas:
		var b := 0.5 + 0.5 * sin(t * (1 + e.br * 2) + e.fase)
		if b * (1 - tormenta) < 0.25:
			continue
		_rect(e.p.x, e.p.y, 1, 1, Color(1, 0.97, 0.86, (0.35 + 0.65 * b * e.br) * (1 - tormenta)))

	# luna con halo
	var r := 34
	while r > 14:
		_elipse(LUNA, r, r, Color(0.82, 0.86, 1, 0.025 * (1 - tormenta)))
		r -= 5
	_elipse(LUNA, 13, 13, Color("#f3eccc").lerp(Color("#5a6070"), tormenta))
	_elipse(LUNA + Vector2(-4, -3), 3, 2, Color("#d9d0ac").lerp(Color("#4c5262"), tormenta))
	_elipse(LUNA + Vector2(4, 4), 2, 2, Color("#ddd4b2").lerp(Color("#4c5262"), tormenta))

	# nubes lentas
	for i in 5:
		var nx := fmod(i * 97 + t * (3 + i), W + 120) - 60
		var ny := 200.0 + i * 22
		var c := Color(0.12, 0.14, 0.25, 0.55 + 0.4 * tormenta)
		_elipse(Vector2(nx, ny), 34, 5, c)
		_elipse(Vector2(nx + 18, ny - 3), 20, 5, c)

	# mar
	for i in MAR_NOCHE.size():
		_rect(0, HORIZONTE + i * 18, W, 18, Color(MAR_NOCHE[i]).lerp(Color("#05080e"), tormenta * 0.6))
	var y := HORIZONTE + 3
	while y < 400:
		var off := sin(t * 0.8 + y * 0.3) * 20
		var x := -20.0
		while x < W:
			_rect(x + off + fmod(y, 8) * 3, y, 12, 1, Color(0.27, 0.35, 0.59, 0.35))
			x += 34
		y += 4
	# reflejo de la luna
	y = HORIZONTE + 2
	while y < 400:
		var ancho := 3 + (y - HORIZONTE) * 0.18 + sin(t * 3 + y) * 3
		var dx := sin(t * 2 + y * 0.5) * 4
		if sin(t * 5 + y * 1.7) > -0.3:
			_rect(LUNA.x - ancho / 2 + dx, y, ancho, 1, Color(0.96, 0.93, 0.78, (0.55 - (y - HORIZONTE) * 0.004) * (1 - tormenta)))
		y += 2

	_isla(HORIZONTE + 1, Color("#03040a"))
	var fuego := 0.6 + 0.4 * sin(t * 13) * sin(t * 7.3)
	_rect(96, HORIZONTE - 3, 2, 2, Color(1, (150 + 60 * fuego) / 255.0, 0.24, fuego))
	_barco(lerpf(360, -60, t / 70.0), HORIZONTE + 4, Color("#02030a"))

	draw_set_transform(Vector2.ZERO)
	if tormenta > 0:
		_rect(0, 0, W, H, Color(0.02, 0.03, 0.055, tormenta * 0.75))
	if flash_previo > 0:
		_rect(0, 0, W, H, Color(0.86, 0.9, 1, flash_previo))


func _isla(base: float, c: Color) -> void:
	_poligono([Vector2(18, base), Vector2(40, base - 10), Vector2(62, base - 26), Vector2(78, base - 34), Vector2(92, base - 30),
		Vector2(108, base - 18), Vector2(130, base - 12), Vector2(152, base - 4), Vector2(166, base)], c)
	for p in [[118, 18, 3], [132, 14, -2], [146, 11, 4]]:
		var x: float = p[0]
		var alto: float = p[1]
		var inclina: float = p[2]
		var copa := Vector2(x + inclina * 1.6, base - 8 - alto)
		_curva(Vector2(x, base - 8), Vector2(x + inclina, base - 8 - alto / 2), copa, c, 2)
		for h in [Vector2(-11, 4), Vector2(-8, -3), Vector2(9, -3), Vector2(12, 4), Vector2(0, -6)]:
			_curva(copa, copa + Vector2(h.x / 2, h.y - 4), copa + Vector2(h.x, h.y + 2), c, 1.5)


func _barco(x: float, y: float, c: Color) -> void:
	# galeón en silueta, original y sencillo
	_poligono([Vector2(x - 22, y - 4), Vector2(x + 22, y - 4), Vector2(x + 16, y + 2), Vector2(x - 18, y + 2)], c)
	_rect(x - 24, y - 7, 8, 4, c)
	_rect(x - 1, y - 32, 1, 28, c)
	_rect(x - 11, y - 26, 1, 22, c)
	_rect(x + 10, y - 24, 1, 20, c)
	_poligono([Vector2(x - 7, y - 30), Vector2(x + 6, y - 30), Vector2(x + 7, y - 18), Vector2(x - 8, y - 18)], c)
	_poligono([Vector2(x - 6, y - 16), Vector2(x + 6, y - 16), Vector2(x + 7, y - 7), Vector2(x - 7, y - 7)], c)
	_rect(x - 16, y - 24, 10, 14, c)
	_rect(x + 5, y - 22, 10, 13, c)
	_poligono([Vector2(x + 22, y - 6), Vector2(x + 34, y - 14), Vector2(x + 22, y - 14)], c)
	_rect(x - 1, y - 36, 5, 2, c)


# ---------- ESCENA 2: la cala de la calavera ----------

func _nuevo_rayo() -> void:
	_rayo.inicio = t
	_rayo.proximo = t + 3.5 + randf() * 5
	var x := 40 + randf() * 240
	var y := 0.0
	var camino := PackedVector2Array([Vector2(x, y)])
	while y < 120:
		y += 6 + randf() * 10
		x += (randf() - 0.5) * 22
		camino.append(Vector2(x, y))
	var rama := PackedVector2Array([camino[2]])
	for i in 3:
		var p := camino[2 + i]
		rama.append(p + Vector2((i + 1) * 9 * (1 if randf() > 0.5 else -1), i * 8))
	_rayo.camino = camino
	_rayo.rama = rama
	relampago.emit(0.7 + randf() * 0.3)


func empezar_tormenta() -> void:
	escena = 2
	_rayo.proximo = t + 1.2


func _brillo_rayo() -> float:
	# destello doble: fuerte, cae, vuelve a parpadear y se apaga
	var d: float = t - _rayo.inicio
	if d < 0 or d > 0.9: return 0.0
	if d < 0.08: return 1.0
	if d < 0.16: return 0.25
	if d < 0.26: return 0.85
	return 0.85 * (1 - (d - 0.26) / 0.64)


func _escena2() -> void:
	if t >= _rayo.proximo:
		_nuevo_rayo()
	_f = _brillo_rayo()
	var f := _f

	# cielo tormentoso
	for i in C.cielo.size():
		_rect(0, i * 30, W, 31, _col(C.cielo[i], f))
	for i in 8:
		var x := fmod(i * 61 + t * (5 + i % 3), W + 100) - 50
		var y := 22.0 + (i % 4) * 12
		var c := Color(C.nube[0]).lerp(Color(C.nube[1]), f * 0.8)
		_elipse(Vector2(x, y), 40, 9, c)
		_elipse(Vector2(x + 20, y - 5), 24, 8, c)
	# el rayo
	if f > 0.2 and _rayo.camino.size() > 0:
		draw_polyline(_rayo.camino, Color(1, 1, 1, f), 2)
		draw_polyline(_rayo.rama, Color(1, 1, 1, f), 1)

	# mar y olas
	_rect(0, 120, W, 80, _col(C.mar, f))
	var y := 124.0
	while y < 175:
		var off := sin(t * 1.2 + y) * 10
		var x := -20.0
		while x < W:
			_rect(x + off, y, 10, 1, _col(C.ola, f))
			x += 28
		y += 5
	# niebla baja
	for i in 5:
		var x := fmod(i * 83 + t * 6, W + 160) - 80
		var c := _col(C.niebla, f)
		c.a = 0.18 + 0.1 * f
		_elipse(Vector2(x, 132 + (i % 2) * 6), 70, 7, c)

	_acantilado(f)
	_calavera(f)

	# lluvia
	var lineas := PackedVector2Array()
	for d in _gotas:
		var gy := fmod(d.y + t * d.v, H)
		var gx := fposmod(d.x - t * d.v * 0.3, W + 60) - 30
		lineas.append(Vector2(gx, gy))
		lineas.append(Vector2(gx - d.l * 0.3, gy + d.l))
	draw_multiline(lineas, _col(C.lluvia, f), 1)

	_marco_bosque()


func _pino(x: float, y: float, h: float, f: float) -> void:
	var c := _col(C.pino, f)
	for k in 4:
		_poligono([Vector2(x, y - h + k * h / 5), Vector2(x - 3 - k * h / 14, y - h / 2 + k * h / 6), Vector2(x + 3 + k * h / 14, y - h / 2 + k * h / 6)], c)
	_rect(x - 1, y - h / 3, 2, h / 3, c)


func _acantilado(f: float) -> void:
	# acantilado izquierdo con una cabaña torcida y pinos
	_poligono([Vector2(0, 96), Vector2(22, 92), Vector2(48, 94), Vector2(70, 99), Vector2(88, 112), Vector2(96, 150), Vector2(0, 150)], _col(C.acantilado, f))
	var cab := _col(C.cabana, f)
	_poligono([Vector2(34, 94), Vector2(74, 96), Vector2(73, 78), Vector2(35, 77)], cab)
	_poligono([Vector2(28, 79), Vector2(54, 62), Vector2(82, 80)], cab)
	_rect(60, 64, 4, 8, cab)
	for i in 6:
		_rect(36 + i * 7, 94, 1, 8, cab)
	var vela := 0.55 + 0.45 * sin(t * 9) * sin(t * 4.1)
	_rect(44, 82, 5, 5, Color(1, (170 + 50 * vela) / 255.0, 0.27, 0.5 + 0.5 * vela))
	_pino(14, 96, 34, f)
	_pino(84, 106, 28, f)
	_pino(26, 95, 22, f)
	# orilla derecha con pinos
	_poligono([Vector2(232, 140), Vector2(250, 116), Vector2(270, 112), Vector2(300, 118), Vector2(320, 112), Vector2(320, 150), Vector2(232, 150)], _col(C.acantilado, f))
	_pino(262, 116, 24, f)
	_pino(282, 118, 30, f)
	_pino(304, 114, 20, f)


func _mover(pts: PackedVector2Array, centro: Vector2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in pts:
		p.append(v + centro)
	return p


func _calavera(f: float) -> void:
	var centro := Vector2(168, 98)
	var roca := _col(C.roca, f)
	var sombra := _col(C.roca_sombra, f)
	var hueco := _col(C.hueco, f)
	var forma := _mover(_contorno, centro)
	draw_colored_polygon(forma, roca)
	# sombra del lado derecho, recortada a la forma de la roca
	var s := sombra
	s.a = 0.55
	for parte in Geometry2D.intersect_polygons(forma, _pts_elipse(centro + Vector2(30, 6), 28, 60)):
		draw_colored_polygon(parte, s)
	# manchas de musgo que rompen la forma
	for m in _musgo:
		_elipse(centro + Vector2(m.x, m.y), m.z, m.z * 0.6, _col(C.musgo, f))
	for g in _grietas:
		draw_polyline(g, sombra, 1)
	# cuencas (cuevas), nariz y dientes de piedra
	draw_colored_polygon(_mover(_ojo_izq, centro), hueco)
	draw_colored_polygon(_mover(_ojo_der, centro), hueco)
	_poligono([centro + Vector2(1, 15), centro + Vector2(-5, 27), centro + Vector2(1, 25), centro + Vector2(6, 28)], hueco)
	_rect(centro.x - 22, centro.y + 35, 44, 9, hueco)
	for i in _dientes.size():
		var d = _dientes[i]
		if i % 2:
			_rect(centro.x + d.x, centro.y + 44 - d.h * 0.5, d.w, d.h * 0.5, roca)
		else:
			_rect(centro.x + d.x, centro.y + 35, d.w, d.h * 0.6, roca)
	# un brillo rojizo en las cuencas, solo con el relámpago
	if f > 0.5:
		var a := (f - 0.5) * 1.6
		_rect(centro.x - 19, centro.y + 5, 2, 2, Color(1, 0.27, 0.16, a))
		_rect(centro.x + 18, centro.y + 6, 2, 2, Color(1, 0.27, 0.16, a))
	# pinos sobre el cráneo: lo disimulan como un islote más
	_pino(centro.x - 22, centro.y - 34, 18, f)
	_pino(centro.x - 8, centro.y - 40, 24, f)
	_pino(centro.x + 14, centro.y - 39, 16, f)
	_pino(centro.x + 30, centro.y - 30, 12, f)
	# rocas en la base y espuma
	for b in [[-50, 150, 14, 7], [46, 151, 16, 8], [-28, 155, 12, 5], [24, 156, 14, 5]]:
		_elipse(Vector2(centro.x + b[0], b[1]), b[2], b[3], roca)
	for i in 9:
		_rect(centro.x - 62 + i * 15 + sin(t * 2 + i) * 3, 152 + sin(t * 3 + i * 2) * 1.5, 8, 1, _col(C.espuma, f))


func _marco_bosque() -> void:
	# primer plano: troncos y ramas enmarcan la vista, como si espiaras desde el bosque
	var c := MARCO
	_poligono([Vector2(0, 0), Vector2(40, 0), Vector2(20, 30), Vector2(28, 70), Vector2(24, 110), Vector2(30, 150), Vector2(34, H), Vector2(0, H)], c)
	_poligono([Vector2(W, 0), Vector2(W, H), Vector2(282, H), Vector2(288, 150), Vector2(296, 100), Vector2(290, 60), Vector2(302, 20), Vector2(280, 0)], c)
	# copa en arco
	var copa := PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, 30)])
	for i in range(1, 12):
		var k := i / 12.0
		copa.append(Vector2(W, 30).lerp(Vector2(W / 2, -18), k).lerp(Vector2(W / 2, -18).lerp(Vector2(0, 36), k), k))
	copa.append(Vector2(0, 36))
	draw_colored_polygon(copa, c)
	# ramas que se mecen con el viento
	var viento := sin(t * 1.3) * 3
	for r in [[24, 50, 70, 26 + viento, 3], [28, 80, 58, 70 + viento, 2], [292, 40, 240, 22 - viento, 3], [294, 70, 262, 60 - viento, 2], [60, 18, 96, 30 + viento, 2], [250, 14, 214, 28 - viento, 2]]:
		var a := Vector2(r[0], r[1])
		var b := Vector2(r[2], r[3])
		_curva(a, Vector2((a.x + b.x) / 2, minf(a.y, b.y) - 6), b, c, r[4])
		for k in 4:
			var h := a.lerp(b, 0.45 + k * 0.17)
			_poligono([h + Vector2(-6, 0), h + Vector2(-3, -4), h + Vector2(0, -1), h + Vector2(2, -5), h + Vector2(6, 0), h + Vector2(3, 5), h + Vector2(0, 2), h + Vector2(-3, 6)], c)
	# suelo y matorrales
	_poligono([Vector2(0, 172), Vector2(60, 166), Vector2(120, 176), Vector2(200, 170), Vector2(260, 166), Vector2(W, 174), Vector2(W, H), Vector2(0, H)], c)
	for i in 12:
		_elipse(Vector2(i * 29 + 6, 172 + (i % 3) * 3), 14, 7, c)

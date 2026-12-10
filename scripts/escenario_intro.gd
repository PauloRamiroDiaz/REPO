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
	"ojo": ["#070c0e", "#1c2a2e"],       # roca y casa: siguen oscuras con el relámpago (cuencas)
	"bruma": ["#2a4244", "#e6f0f0"],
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
	if escena == 1:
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

	_costa(HORIZONTE + 1, Color("#03040a"))
	# el barco viene de mar adentro y se acerca a la costa (se mueve y crece)
	var k := clampf(t / 26.0, 0, 1)
	var esc := lerpf(0.75, 1.15, k)
	draw_set_transform(Vector2(lerpf(350, 225, k), HORIZONTE + 4 - roundf(cam_y)), 0, Vector2(esc, esc))
	_barco(0, 0, Color("#02030a"))
	draw_set_transform(Vector2(0, -roundf(cam_y)))

	draw_set_transform(Vector2.ZERO)
	if tormenta > 0:
		_rect(0, 0, W, H, Color(0.02, 0.03, 0.055, tormenta * 0.75))
	if flash_previo > 0:
		_rect(0, 0, W, H, Color(0.86, 0.9, 1, flash_previo))


func _costa(base: float, c: Color) -> void:
	# costa que entra desde la izquierda y sube en una elevación (morro) con pinos y una casa
	_poligono([Vector2(0, base - 20), Vector2(14, base - 30), Vector2(30, base - 46), Vector2(44, base - 58), Vector2(56, base - 62),
		Vector2(70, base - 58), Vector2(82, base - 46), Vector2(92, base - 40), Vector2(104, base - 26), Vector2(118, base - 16),
		Vector2(136, base - 8), Vector2(156, base - 3), Vector2(172, base), Vector2(0, base)], c)
	for p in [[18, base - 30, 14], [28, base - 44, 18], [38, base - 54, 16], [84, base - 44, 15], [96, base - 36, 12], [138, base - 8, 9]]:
		_pino_silueta(p[0], p[1], p[2], c)
	# casa en la ladera, más abajo y cerca de la costa, con una ventana encendida
	_poligono([Vector2(112, base - 14), Vector2(130, base - 14), Vector2(130, base - 24), Vector2(112, base - 24)], c)
	_poligono([Vector2(109, base - 23), Vector2(121, base - 32), Vector2(133, base - 23)], c)
	var vela := 0.6 + 0.4 * sin(t * 9) * sin(t * 4.1)
	_rect(116, base - 21, 2, 2, Color(1, (170 + 50 * vela) / 255.0, 0.3, vela))
	# roca alta frente a la costa
	_poligono([Vector2(176, base), Vector2(178, base - 14), Vector2(182, base - 24), Vector2(188, base - 29), Vector2(194, base - 27),
		Vector2(198, base - 18), Vector2(201, base - 6), Vector2(204, base)], c)


func _pino_silueta(x: float, y: float, h: float, c: Color) -> void:
	for k in 3:
		_poligono([Vector2(x, y - h + k * h / 4), Vector2(x - 2 - k * h / 9, y - h / 3 + k * h / 6), Vector2(x + 2 + k * h / 9, y - h / 3 + k * h / 6)], c)
	_rect(x - 0.5, y - h / 3, 1, h / 3, c)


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
	_t_inicio2 = t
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
	var k := clampf((t - _t_inicio2) / 28.0, 0, 1)  # avance del barco hacia la costa

	# --- lo que se ve por el hueco del bosque (la "cara" de la calavera) ---
	# cielo tormentoso
	for i in C.cielo.size():
		_rect(0, i * 24, W, 25, _col(C.cielo[i], f))
	for i in 8:
		var x := fmod(i * 61 + t * (5 + i % 3), W + 100) - 50
		var y := 20.0 + (i % 4) * 10
		var c := Color(C.nube[0]).lerp(Color(C.nube[1]), f * 0.8)
		_elipse(Vector2(x, y), 40, 8, c)
		_elipse(Vector2(x + 20, y - 4), 24, 7, c)
	if f > 0.2 and _rayo.camino.size() > 0:
		draw_set_transform(Vector2(0, -20), 0, Vector2(1, 0.8))
		draw_polyline(_rayo.camino, Color(1, 1, 1, f), 2)
		draw_polyline(_rayo.rama, Color(1, 1, 1, f), 1)
		draw_set_transform(Vector2.ZERO)
	# mar
	_rect(0, HORIZONTE2, W, 70, _col(C.mar, f))
	var y := HORIZONTE2 + 3
	while y < 132:
		var off := sin(t * 1.2 + y) * 10
		var x := -20.0
		while x < W:
			_rect(x + off, y, 10, 1, _col(C.ola, f))
			x += 28
		y += 5
	# el barco se acerca a la costa: sale de detrás del cerro y crece
	var esc := lerpf(0.3, 0.62, k)
	draw_set_transform(Vector2(lerpf(184, 150, k), HORIZONTE2 + 2 + k * 4), 0, Vector2(esc, esc))
	_barco(0, 0, Color("#05090b").lerp(Color("#33424a"), f))
	draw_set_transform(Vector2.ZERO)

	# ojo izquierdo: la roca alta en el mar
	var ojo := _col(C.ojo, f)
	_poligono([Vector2(96, 99), Vector2(99, 84), Vector2(103, 72), Vector2(110, 63), Vector2(118, 59), Vector2(127, 62),
		Vector2(134, 71), Vector2(138, 84), Vector2(140, 99)], ojo)
	for i in 5:
		_rect(98 + i * 9 + sin(t * 2 + i) * 2, 99 + sin(t * 3 + i) * 1.0, 6, 1, _col(C.espuma, f))
	# ojo derecho con parche: el cerro y la casa oscura
	_poligono([Vector2(172, 100), Vector2(184, 94), Vector2(200, 92), Vector2(232, 84), Vector2(262, 64), Vector2(262, 100)], ojo)
	_poligono([Vector2(186, 95), Vector2(226, 93), Vector2(226, 74), Vector2(186, 75)], ojo)  # casa
	_poligono([Vector2(181, 77), Vector2(205, 57), Vector2(231, 76)], ojo)                     # techo
	_rect(213, 60, 4, 9, ojo)                                                                    # chimenea
	# ventana con luz de vela, como en la primera escena
	var vela := 0.6 + 0.4 * sin(t * 9) * sin(t * 4.1)
	_elipse(Vector2(197, 83), 6, 5, Color(1, 0.7, 0.3, 0.12 * vela))
	_rect(195, 81, 4, 4, Color(1, (170 + 50 * vela) / 255.0, 0.3, 0.55 + 0.45 * vela))
	# la nariz: un pino solo en medio
	_pino(160, 118, 34, f)

	# niebla baja y brillante detrás de los personajes (entre las piernas se ve claro: los dientes)
	for i in 4:
		var c := _col(C.bruma, f)
		c.a = 0.75
		_elipse(Vector2(160 + sin(t * 0.3 + i) * 10 + (i - 1.5) * 30, 140 + (i % 2) * 6), 60, 13, c)
	_rect(96, 128, 128, 30, _col(C.bruma, f))

	# los dientes: cuatro personajes de espaldas mirando el barco
	_personajes(f)

	# lluvia
	var lineas := PackedVector2Array()
	for d in _gotas:
		var gy := fmod(d.y + t * d.v, H)
		var gx := fposmod(d.x - t * d.v * 0.3, W + 60) - 30
		lineas.append(Vector2(gx, gy))
		lineas.append(Vector2(gx - d.l * 0.3, gy + d.l))
	draw_multiline(lineas, _col(C.lluvia, f), 1)

	# --- el bosque que rodea el hueco: es el contorno de la calavera ---
	_marco_calavera()


const HORIZONTE2 := 98.0
var _t_inicio2 := 0.0
var _hueco := PackedVector2Array()
var _hojas_borde := []


func _preparar_hueco() -> void:
	# forma del hueco: cráneo redondo arriba, pómulos y mandíbula abajo
	for i in 25:
		var a := PI + float(i) / 24.0 * PI
		_hueco.append(Vector2(160 + cos(a) * 100, 72 + sin(a) * 62))
	for p in [[257, 86], [248, 98], [234, 106], [227, 113], [225, 128], [221, 146], [212, 157],
			[108, 157], [99, 146], [95, 128], [93, 113], [86, 106], [72, 98], [63, 86]]:
		_hueco.append(Vector2(p[0], p[1]))
	var r := RandomNumberGenerator.new()
	r.seed = 321
	for i in _hueco.size():
		var a := _hueco[i]
		var b := _hueco[(i + 1) % _hueco.size()]
		for j in 3:
			var p := a.lerp(b, r.randf())
			_hojas_borde.append({"p": p + Vector2(r.randf() - 0.5, r.randf() - 0.5) * 4, "s": 3 + r.randf() * 4, "rot": r.randf() * TAU})


func _marco_calavera() -> void:
	if _hueco.is_empty():
		_preparar_hueco()
	var c := MARCO
	var izq := PackedVector2Array([Vector2(-2, -2), Vector2(160, -2), Vector2(160, H + 2), Vector2(-2, H + 2)])
	var der := PackedVector2Array([Vector2(160, -2), Vector2(W + 2, -2), Vector2(W + 2, H + 2), Vector2(160, H + 2)])
	for lado in [izq, der]:
		for parte in Geometry2D.clip_polygons(lado, _hueco):
			draw_colored_polygon(parte, c)
	# hojas sueltas en el borde para que no se vea liso
	for h in _hojas_borde:
		var p: Vector2 = h.p
		var s: float = h.s
		var pts := PackedVector2Array()
		for i in 6:
			var a: float = h.rot + i * TAU / 6
			pts.append(p + Vector2(cos(a), sin(a)) * s * (1.0 if i % 2 == 0 else 0.5))
		draw_colored_polygon(pts, c)
	# troncos de los costados que dibujan las sienes
	_poligono([Vector2(52, 200), Vector2(62, 120), Vector2(70, 100), Vector2(78, 104), Vector2(74, 130), Vector2(70, 200)], c)
	_poligono([Vector2(268, 200), Vector2(258, 120), Vector2(250, 100), Vector2(242, 104), Vector2(246, 130), Vector2(250, 200)], c)
	# la correa del parche: una rama que cruza en diagonal desde la casa hacia la frente
	var viento := sin(t * 1.3) * 1.5
	_curva(Vector2(70, 34), Vector2(130, 40 + viento), Vector2(196, 62), c, 3)
	_curva(Vector2(222, 64), Vector2(242, 58 - viento), Vector2(256, 50), c, 2)
	# ramitas que cuelgan del cráneo
	for r in [[96, 22, 112, 40 + viento], [210, 16, 224, 34 - viento], [140, 10, 150, 22 + viento]]:
		_curva(Vector2(r[0], r[1]), Vector2((r[0] + r[2]) / 2.0, r[1] + 2), Vector2(r[2], r[3]), c, 1)
	# suelo oscuro donde pisan los personajes (la mandíbula)
	_poligono([Vector2(90, 156), Vector2(230, 156), Vector2(230, 200), Vector2(90, 200)], c)


func _personajes(f: float) -> void:
	var piel := Color("#3a2a22")
	var sombra := Color("#05080a")
	# [centro x, color de ropa, alto, accesorio]
	var gente := [[122, Color("#5a3d28"), 1.08, "sombrero"], [146, Color("#2e4566"), 0.92, "mochila"],
		[173, Color("#355236"), 1.0, "farol"], [198, Color("#7a3a22"), 1.02, "pañuelo"]]
	for g in gente:
		var x: float = g[0]
		var ropa: Color = (g[1] as Color).lerp(sombra, 0.65 - 0.45 * f)
		var alto: float = g[2]
		var pie := 157.0
		var cad := pie - 18 * alto       # cadera
		var hombro := cad - 17 * alto
		var oscuro := Color("#06090a").lerp(Color("#2b3236"), f * 0.6)
		# piernas: dejan un hueco claro entre ellas
		_rect(x - 6, cad, 4, pie - cad, oscuro)
		_rect(x + 2, cad, 4, pie - cad, oscuro)
		# torso
		_poligono([Vector2(x - 8, cad + 1), Vector2(x - 7, hombro + 2), Vector2(x - 4, hombro), Vector2(x + 4, hombro),
			Vector2(x + 7, hombro + 2), Vector2(x + 8, cad + 1)], ropa)
		# cabeza (de espaldas: pelo)
		_elipse(Vector2(x, hombro - 4), 4, 4.5, Color("#120c08").lerp(piel, f * 0.4))
		match g[3]:
			"sombrero":
				_poligono([Vector2(x - 8, hombro - 7), Vector2(x - 3, hombro - 12), Vector2(x, hombro - 9), Vector2(x + 3, hombro - 12), Vector2(x + 8, hombro - 7)], oscuro)
			"mochila":
				_rect(x - 5, hombro + 3, 10, 10, Color("#4a3a1c").lerp(sombra, 0.6 - 0.4 * f))
				_rect(x - 4, hombro - 9, 8, 3, oscuro)  # gorra
			"farol":
				# brazo en alto con un farol encendido, apuntando al barco
				_curva(Vector2(x - 6, hombro + 2), Vector2(x - 10, hombro - 6), Vector2(x - 9, hombro - 14), ropa, 2)
				var luz := 0.7 + 0.3 * sin(t * 11) * sin(t * 5.3)
				_elipse(Vector2(x - 9, hombro - 16), 6, 6, Color(1, 0.7, 0.3, 0.15 * luz))
				_rect(x - 10, hombro - 17, 3, 3, Color(1, 0.78, 0.4, luz))
			"pañuelo":
				_rect(x - 4, hombro - 8, 8, 2, Color("#9a2a1e").lerp(sombra, 0.5 - 0.4 * f))
				# brazo señalando el barco
				_curva(Vector2(x - 6, hombro + 3), Vector2(x - 12, hombro - 2), Vector2(x - 17, hombro - 5), ropa, 2)


func _pino(x: float, y: float, h: float, f: float) -> void:
	var c := _col(C.pino, f)
	for k in 4:
		_poligono([Vector2(x, y - h + k * h / 5), Vector2(x - 3 - k * h / 14, y - h / 2 + k * h / 6), Vector2(x + 3 + k * h / 14, y - h / 2 + k * h / 6)], c)
	_rect(x - 1, y - h / 3, 2, h / 3, c)



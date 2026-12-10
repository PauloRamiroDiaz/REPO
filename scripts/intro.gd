extends Control
## Intro de "El tesoro de Cortez": controla la línea de tiempo, los textos, la música
## y el paso a la primera escena jugable. Los paisajes los dibuja escenario_intro.gd.

## Escena que se carga al terminar la intro.
const SIGUIENTE_ESCENA := "res://escenas/primera_escena.tscn"
## Imagen de fondo de la intro (si no existe, se usa la noche dibujada por código).
const FONDO := "res://imagenes/fondo_intro.png"

# Línea de tiempo, en segundos desde el inicio
const TEXTO1 := Vector2(3, 8)
const TEXTO2 := Vector2(9, 14.5)
const TITULO := Vector2(15.5, 23.5)
const TORMENTA := Vector2(21, 26)   # la noche se oscurece
const CAMBIO := 26.0                # corte a la cala de la calavera
const CONTINUAR := 32.0

var t := 0.0
var _con_imagen := false
var _banda_logo: TextureRect
var _terminando := false
var _fundido_fin := 0.0

var _escenario: Node2D
var _texto1: Label
var _texto2: Label
var _titulo: Control
var _titulo2: Control
var _continuar: Label
var _negro: ColorRect
var _musica: AudioStreamPlayer
var _olas: AudioStreamPlayer
var _trueno: AudioStreamPlayer

# Para capturas de prueba desde la línea de comandos: -- t=26 captura=ruta.png
var _captura := ""
var _cuadros := 0


func _ready() -> void:
	_armar_escena()
	_armar_audio()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("t="):
			t = float(arg.substr(2))
		elif arg.begins_with("captura="):
			_captura = arg.substr(8)
	if t >= CAMBIO and not _con_imagen:
		_escenario.empezar_tormenta()
	if _con_imagen:
		_titulo.position.y = 112.0


func _armar_escena() -> void:
	# El paisaje se pinta en un lienzo de 320x200 con píxeles nítidos
	var contenedor := SubViewportContainer.new()
	contenedor.stretch = true
	contenedor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	contenedor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(contenedor)
	var vista := SubViewport.new()
	vista.size = Vector2i(320, 200)
	vista.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	contenedor.add_child(vista)
	_escenario = preload("res://scripts/escenario_intro.gd").new()
	_escenario.relampago.connect(_al_relampago)
	if ResourceLoader.exists(FONDO):
		_escenario.fondo = load(FONDO)
		_con_imagen = true
	vista.add_child(_escenario)

	# franja oscura sobre el logo original de la imagen, para poner encima el nuestro
	_banda_logo = TextureRect.new()
	var degradado := Gradient.new()
	degradado.set_color(0, Color(0.01, 0.03, 0.03, 0.0))
	degradado.set_color(1, Color(0.01, 0.03, 0.03, 1.0))
	degradado.add_point(0.22, Color(0.01, 0.03, 0.03, 1.0))
	var textura := GradientTexture2D.new()
	textura.gradient = degradado
	textura.fill_from = Vector2(0, 0)
	textura.fill_to = Vector2(0, 1)
	_banda_logo.texture = textura
	_banda_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_banda_logo.stretch_mode = TextureRect.STRETCH_SCALE
	_banda_logo.position = Vector2(0, 60)
	_banda_logo.size = Vector2(320, 140)
	_banda_logo.modulate.a = 0.0
	_banda_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banda_logo)

	# Los textos van encima, en alta resolución
	_texto1 = _narracion("Bajo la luna del mar Caribe...", 28)
	_texto2 = _narracion("...duerme una isla que ningún mapa se atreve a nombrar.", 44)
	_titulo = _logo(24, 1.0)
	_titulo2 = _logo(140, 0.75)
	_continuar = _etiqueta("Pulsa una tecla o haz clic para continuar", _fuente(false, false), 6, Color("#f3e6bd"))
	_continuar.position = Vector2(0, 186)
	for nodo in [_texto1, _texto2, _titulo, _titulo2, _continuar]:
		nodo.modulate.a = 0.0
	_negro = ColorRect.new()
	_negro.color = Color.BLACK
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_negro)


func _fuente(cursiva: bool, negrita: bool) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "Serif"])
	f.font_italic = cursiva
	f.font_weight = 700 if negrita else 400
	f.oversampling = 4.0
	return f


func _etiqueta(texto: String, fuente: Font, tam: int, color: Color, borde := Color(0, 0, 0, 0.9)) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(320, tam * 1.6)
	var ajustes := LabelSettings.new()
	ajustes.font = fuente
	ajustes.font_size = tam
	ajustes.font_color = color
	ajustes.outline_size = 2
	ajustes.outline_color = borde
	ajustes.shadow_color = Color(0, 0, 0, 0.8)
	ajustes.shadow_offset = Vector2(1, 1)
	l.label_settings = ajustes
	add_child(l)
	return l


func _narracion(texto: String, y: float) -> Label:
	var l := _etiqueta(texto, _fuente(true, false), 9, Color("#f3e6bd"))
	l.position = Vector2(16, y)
	l.size = Vector2(288, 30)
	return l


func _logo(y: float, escala: float) -> Control:
	# Logo: "El tesoro de" en versalitas y "Cortez" grande y dorado
	var caja := Control.new()
	caja.size = Vector2(320, 60)
	caja.pivot_offset = Vector2(160, 30 * escala)
	caja.position = Vector2(0, y)
	add_child(caja)
	var arriba := _etiqueta("E L   T E S O R O   D E", _fuente(false, false), int(9 * escala), Color("#d8c48a"))
	arriba.reparent(caja, false)
	var abajo := _etiqueta("Cortez", _fuente(false, true), int(34 * escala), Color("#f2c14e"), Color("#3a1d04"))
	abajo.label_settings.outline_size = 4
	abajo.label_settings.shadow_color = Color(1, 0.75, 0.3, 0.35)
	abajo.label_settings.shadow_size = 6
	abajo.label_settings.shadow_offset = Vector2.ZERO
	abajo.position = Vector2(0, 9 * escala)
	abajo.reparent(caja, false)
	return caja


func _armar_audio() -> void:
	_musica = _reproductor("res://audio/musica_intro.wav", -6.0)
	_olas = _reproductor("res://audio/olas.wav", -14.0)
	_trueno = _reproductor("res://audio/trueno.wav", -2.0)
	_trueno.max_polyphony = 3
	for p in [_musica, _olas]:
		var s := p.stream as AudioStreamWAV
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
		p.volume_db = -60.0
		p.play()
		create_tween().tween_property(p, "volume_db", -6.0 if p == _musica else -14.0, 3.0)


func _reproductor(ruta: String, volumen: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(ruta)
	p.volume_db = volumen
	add_child(p)
	return p


func _al_relampago(fuerza: float) -> void:
	# el trueno llega un poco después del destello
	await get_tree().create_timer(0.25 + randf() * 0.6).timeout
	_trueno.pitch_scale = 0.85 + randf() * 0.3
	_trueno.volume_db = linear_to_db(fuerza) - 2.0
	_trueno.play()


func _aparecer(nodo: CanvasItem, visible_: bool, delta: float, velocidad := 0.6) -> void:
	nodo.modulate.a = move_toward(nodo.modulate.a, 1.0 if visible_ else 0.0, delta * velocidad)


func _entre(r: Vector2) -> bool:
	return t >= r.x and t < r.y


func _process(delta: float) -> void:
	t += delta
	_escenario.t = t
	if _con_imagen:
		_process_imagen(delta)
		return

	_aparecer(_texto1, _entre(TEXTO1), delta)
	_aparecer(_texto2, _entre(TEXTO2), delta)
	_aparecer(_titulo, _entre(TITULO), delta, 0.4)
	_titulo.scale = Vector2.ONE * lerpf(0.92, 1.0, clampf((t - TITULO.x) / 6.0, 0, 1))
	_aparecer(_titulo2, t >= CAMBIO + 3 and not _terminando, delta, 0.35)
	if t >= CONTINUAR and not _terminando:
		_continuar.modulate.a = 0.6 + 0.4 * sin(t * 3.5)
	else:
		_aparecer(_continuar, false, delta, 2.0)

	if t < CAMBIO:
		_escenario.tormenta = smoothstep(TORMENTA.x, TORMENTA.y, t)
		# relámpagos lejanos mientras el cielo se cierra
		_escenario.flash_previo = 0.5 if (t > 23.4 and t < 23.6) else (0.7 if (t > 24.6 and t < 24.7) else 0.0)
	elif _escenario.escena == 1:
		_escenario.empezar_tormenta()
		_al_relampago(0.5)

	# fundido desde negro al inicio, en el corte de escena y al terminar
	var negro := maxf(1.0 - t / 3.0, 1.0 - (t - CAMBIO) / 1.2 if t >= CAMBIO else 0.0)
	_negro.color.a = clampf(maxf(negro, _fundido_fin), 0, 1)

	if _terminando:
		_fundido_fin = minf(1.0, _fundido_fin + delta / 2.0)
		if _fundido_fin >= 1.0:
			get_tree().change_scene_to_file(SIGUIENTE_ESCENA)

	if _captura != "":
		_cuadros += 1
		if _cuadros == 20:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_captura)
			get_tree().quit()


# Versión con imagen: la cámara baja por el fondo, textos, y el título queda sobre la franja de abajo
const IMG_TITULO := 15.5
const IMG_CONTINUAR := 20.0

func _process_imagen(delta: float) -> void:
	_aparecer(_texto1, _entre(TEXTO1), delta)
	_aparecer(_texto2, _entre(TEXTO2), delta)
	_aparecer(_titulo, t >= IMG_TITULO and not _terminando, delta, 0.4)
	_titulo.scale = Vector2.ONE * lerpf(0.92, 1.0, clampf((t - IMG_TITULO) / 6.0, 0, 1))
	_banda_logo.modulate.a = 0.0  # ya no hace falta: la imagen viene sin el logo original
	if t >= IMG_CONTINUAR and not _terminando:
		_continuar.modulate.a = 0.6 + 0.4 * sin(t * 3.5)
	else:
		_aparecer(_continuar, false, delta, 2.0)
	_negro.color.a = clampf(maxf(1.0 - t / 3.0, _fundido_fin), 0, 1)
	if _terminando:
		_fundido_fin = minf(1.0, _fundido_fin + delta / 2.0)
		if _fundido_fin >= 1.0:
			get_tree().change_scene_to_file(SIGUIENTE_ESCENA)
	_capturar()


func _capturar() -> void:
	if _captura != "":
		_cuadros += 1
		if _cuadros == 20:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_captura)
			get_tree().quit()


func _unhandled_input(evento: InputEvent) -> void:
	var pulsado := (evento is InputEventKey or evento is InputEventMouseButton) and evento.is_pressed() and not evento.is_echo()
	if not pulsado:
		return
	var salto := IMG_TITULO if _con_imagen else CAMBIO
	var fin := IMG_CONTINUAR if _con_imagen else CONTINUAR
	if t < salto:
		t = salto  # salta al final de la bajada (o a la tormenta)
	elif t >= fin - 2 and not _terminando:
		_terminando = true
		for p in [_musica, _olas]:
			create_tween().tween_property(p, "volume_db", -60.0, 2.0)

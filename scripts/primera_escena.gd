extends Control
## Provisional: aquí empezará la primera escena jugable.

func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var texto := Label.new()
	texto.text = "Continuará..."
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	texto.set_anchors_preset(Control.PRESET_FULL_RECT)
	var ajustes := LabelSettings.new()
	var fuente := SystemFont.new()
	fuente.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman", "Serif"])
	ajustes.font = fuente
	ajustes.font_size = 12
	ajustes.font_color = Color("#d8c48a")
	texto.label_settings = ajustes
	add_child(texto)

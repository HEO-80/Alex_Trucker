class_name Dialogo
extends Control
## Bocadillo con la cara y el nombre de quien habla. Avanza al tocar o con Espacio:
## la primera pulsación completa el texto y la segunda pasa al siguiente.

signal linea_cambiada(indice: int)
signal terminado

const LETRAS_POR_SEGUNDO := 45.0

const ESCALA := 0.6  ## Los bocadillos se guardan más grandes
const ANCHO := 1240.0  ## Lo que ocupan la cara y el bocadillo juntos
const CARA := Vector2(170, 170)
const TINTA := Color("23283c")
## Imagen y márgenes del texto dentro del bocadillo: izq, arriba, der, abajo
const TIPOS := {
	"habla": ["bocadillo", Vector4(62, 26, 58, 48)],
	"grito": ["bocadillo_grito", Vector4(104, 62, 96, 76)],
	"piensa": ["bocadillo_piensa", Vector4(84, 40, 74, 78)],
}

## Cada línea: {"nombre", "cara", "texto"} y, si no es normal, "tipo": "grito" o "piensa".
## Alex sale a la derecha y los demás a la izquierda.
var lineas: Array = []
var saltar := false  ## Con un botón SALTAR, que lo quita entero. Se pone antes de enseñarlo
var indice := -1

var _fila := Control.new()
var _bocadillo: TextureRect
var _retrato: TextureRect
var _placa: PanelContainer
var _nombre: Label
var _texto: Label
var _sigue: Label
var _visibles := 0.0


func _init(p_lineas: Array) -> void:
	lineas = p_lineas


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fila)
	_fila.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_fila.offset_left = -ANCHO / 2
	_fila.offset_right = ANCHO / 2
	_fila.offset_top = -300
	_fila.offset_bottom = 0
	_bocadillo = Ui.imagen("bocadillo", Vector2.ZERO)
	_bocadillo.stretch_mode = TextureRect.STRETCH_SCALE
	_fila.add_child(_bocadillo)
	_retrato = Ui.imagen("jefe_cara_serio", CARA)
	_fila.add_child(_retrato)
	_placa = PanelContainer.new()
	_placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_placa.add_theme_stylebox_override("panel", Ui.estilo_imagen("placa_nombre", Vector4(24, 24, 24, 24), Vector4(26, 2, 26, 4)))
	_nombre = Ui.texto("", 28, Ui.AMARILLO, 8)
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placa.add_child(_nombre)
	_placa.custom_minimum_size = Vector2(150, 53)
	_fila.add_child(_placa)
	_texto = Ui.texto("", 27, TINTA, 0)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_bocadillo.add_child(_texto)
	_sigue = Ui.texto("...", 30, TINTA, 0)
	_bocadillo.add_child(_sigue)
	if saltar:
		_poner_saltar()
	siguiente()


## Coloca cara, placa y bocadillo. El pico está abajo a la izquierda en la imagen:
## si habla Alex se refleja, para que le apunte a él.
func _colocar(tipo: String, derecha: bool) -> void:
	var datos: Array = TIPOS[tipo]
	_bocadillo.texture = load("res://assets/sprites/%s.png" % datos[0])
	var alto := _bocadillo.texture.get_height() * ESCALA
	var ancho := ANCHO - CARA.x + 10
	_bocadillo.flip_h = derecha
	_bocadillo.size = Vector2(ancho, alto)
	_bocadillo.position = Vector2(0.0 if derecha else ANCHO - ancho, 300 - 24 - alto)
	_retrato.position = Vector2(ANCHO - CARA.x if derecha else 0.0, 300 - CARA.y - 50)
	_retrato.flip_h = derecha
	_placa.position = Vector2(_retrato.position.x + (CARA.x - 150) / 2, 300 - 58)
	var m: Vector4 = datos[1]
	if derecha:
		m = Vector4(m.z, m.y, m.x, m.w)
	_texto.position = Vector2(m.x, m.y)
	_texto.size = Vector2(ancho - m.x - m.z, alto - m.y - m.w)
	_sigue.position = Vector2(ancho - m.z - 30, alto - m.w - 42)


## Una carita al lado del retrato: cómo se lo ha tomado.
func poner_gesto(imagen: String) -> void:
	var g := Ui.imagen(imagen, Vector2(76, 76))
	g.position = Vector2(CARA.x - 54, -14)
	_retrato.add_child(g)


func _enter_tree() -> void:
	Sonido.en_dialogo(true)


func _exit_tree() -> void:
	Sonido.en_dialogo(false)


func _process(delta: float) -> void:
	if _texto.visible_ratio < 1.0:
		_visibles += delta * LETRAS_POR_SEGUNDO
		_texto.visible_characters = int(_visibles)
		if _visibles >= _texto.text.length():
			_texto.visible_ratio = 1.0
	_sigue.modulate.a = 0.0 if _texto.visible_ratio < 1.0 else 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)


func _poner_saltar() -> void:
	var b := Ui.boton("SALTAR", 220)
	b.focus_mode = Control.FOCUS_NONE  # la horquilla es para avanzar
	b.pressed.connect(acabar)
	add_child(b)
	b.set_anchors_preset(Control.PRESET_CENTER_TOP)
	b.offset_left = -110
	b.offset_right = 110
	b.offset_top = 14
	b.offset_bottom = 110
	var t := Ui.texto("", 24, Ui.AMARILLO, 10)
	Mando.rotular(t, "saltar")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	t.offset_top = -4
	t.offset_bottom = 28


## Quita lo que queda por decir.
func acabar() -> void:
	if indice < lineas.size():
		indice = lineas.size() - 1
		siguiente()


## Lo mismo con otras palabras, por donde iba: al cambiar de teclado a mando o a dedo.
func reescribir(nuevas: Array) -> void:
	lineas = nuevas
	if indice < lineas.size() and _texto.text != lineas[indice].texto:
		var entero := _texto.visible_ratio >= 1.0
		_texto.text = lineas[indice].texto
		if entero:
			_texto.visible_ratio = 1.0


# Sin tratar: así los botones (Saltar) se quedan con su propia pulsación.
func _unhandled_input(evento: InputEvent) -> void:
	if saltar and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		acabar()
		return
	var toca: bool = evento is InputEventScreenTouch and evento.pressed
	if toca or evento.is_action_pressed("horquilla") or evento.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		avanzar()


func avanzar() -> void:
	if _texto.visible_ratio < 1.0:
		_texto.visible_ratio = 1.0
	else:
		siguiente()


func siguiente() -> void:
	indice += 1
	if indice >= lineas.size():
		set_process(false)
		set_process_unhandled_input(false)
		terminado.emit()
		return
	var l: Dictionary = lineas[indice]
	_nombre.text = l.nombre
	_retrato.texture = load("res://assets/sprites/%s.png" % l.cara)
	_colocar(l.get("tipo", "habla"), l.nombre == "ALEX")
	_texto.text = l.texto
	_texto.visible_characters = 0
	_visibles = 0.0
	linea_cambiada.emit(indice)

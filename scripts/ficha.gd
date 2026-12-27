class_name Ficha
extends Button
## Una tarjeta con foto, nombre, una frase y un renglón al pie. La usan la tienda y la
## pantalla de elegir cajas.

const TAM := Vector2(302, 254)

var _foto := TextureRect.new()
var _candado: TextureRect
var _nombre: Label
var _precio: Label
var _frase: Label
var _pie: Label


func _init() -> void:
	custom_minimum_size = TAM
	size = TAM
	var normal := Ui.estilo_imagen("ficha_producto", Vector4(60, 60, 60, 140), Vector4.ZERO)
	var foco: StyleBoxTexture = normal.duplicate()
	foco.modulate_color = Color(1.35, 1.35, 1.35)
	for estado in ["normal", "pressed"]:
		add_theme_stylebox_override(estado, normal)
	for estado in ["hover", "focus"]:
		add_theme_stylebox_override(estado, foco)
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foto)
	_foto.position = Vector2(38, 30)
	_foto.size = Vector2(104, 98)
	_candado = Ui.imagen("icono_candado", Vector2(72, 72))
	add_child(_candado)
	_candado.position = Vector2(54, 42)
	_nombre = _renglon(19, Color.WHITE, Rect2(138, 26, 132, 70))
	_precio = _renglon(25, Ui.AMARILLO, Rect2(142, 94, 126, 38))
	_frase = _renglon(18, Color.WHITE, Rect2(20, 138, 262, 68))
	_pie = _renglon(20, Ui.VERDE, Rect2(22, 206, 258, 32))


func _renglon(tam: int, color: Color, r: Rect2) -> Label:
	var t := Ui.texto("", tam, color, 6)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_constant_override("line_spacing", -5)
	add_child(t)
	t.position = r.position
	t.size = r.size
	return t


func poner(foto: Texture2D, nombre: String, precio: String, frase: String, pie: String, color: Color, cerrado := false) -> void:
	_foto.texture = foto
	_foto.modulate = Color(0.42, 0.42, 0.5) if cerrado else Color.WHITE
	_candado.visible = cerrado
	_nombre.text = nombre
	_precio.text = precio
	_frase.text = frase
	_pie.text = pie
	_pie.add_theme_color_override("font_color", color)


## Un borde amarillo: ayuda en el pedido que viene.
func resaltar() -> void:
	var borde := Panel.new()
	var e := StyleBoxFlat.new()
	e.draw_center = false
	e.border_color = Ui.AMARILLO
	e.set_border_width_all(6)
	e.set_corner_radius_all(12)
	borde.add_theme_stylebox_override("panel", e)
	borde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(borde)
	borde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Coloca las fichas centradas, de cuatro en cuatro.
static func repartir(fichas: Array, y: float) -> void:
	for i in fichas.size():
		@warning_ignore("integer_division")
		var fila: int = i / 4
		var en_fila := mini(4, fichas.size() - fila * 4)
		var f: Ficha = fichas[i]
		f.set_anchors_preset(Control.PRESET_CENTER_TOP)
		f.offset_left = (i % 4 - en_fila / 2.0) * (TAM.x + 8) + 4
		f.offset_right = f.offset_left + TAM.x
		f.offset_top = y + fila * (TAM.y + 4)
		f.offset_bottom = f.offset_top + TAM.y

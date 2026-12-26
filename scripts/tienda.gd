extends PantallaMenu
## Los productos de datos/productos/. Lo que aún no hace nada sale con candado.

const CARPETA := "res://datos/productos/"
const FICHA := Vector2(172, 270)
const COLUMNAS := 7
const HUECO := 7.0

var productos: Array[Producto] = []
var fichas: Array[Button] = []

var _dinero: Contador


func _ready() -> void:
	montar("TIENDA")
	_dinero = Contador.new("icono_moneda", 250)
	interfaz.add_child(_dinero)
	_dinero.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dinero.offset_left = -270
	_dinero.offset_right = -20
	_dinero.offset_top = 28
	_dinero.offset_bottom = 86
	_dinero.poner(Ui.euros(Guardado.leer("dinero")))

	for archivo in ResourceLoader.list_directory(CARPETA):
		productos.append(load(CARPETA + archivo))
	var ancho := COLUMNAS * FICHA.x + (COLUMNAS - 1) * HUECO
	for i in productos.size():
		var b := _ficha(productos[i])
		interfaz.add_child(b)
		b.set_anchors_preset(Control.PRESET_CENTER_TOP)
		@warning_ignore("integer_division")
		var pos := Vector2(i % COLUMNAS, i / COLUMNAS) * (FICHA + Vector2(HUECO, HUECO))
		b.offset_left = pos.x - ancho / 2
		b.offset_right = b.offset_left + FICHA.x
		b.offset_top = 124 + pos.y
		b.offset_bottom = b.offset_top + FICHA.y
		fichas.append(b)
	fichas[0].grab_focus()


func _ficha(p: Producto) -> Button:
	var b := Button.new()
	b.custom_minimum_size = FICHA
	var normal := Ui.estilo_imagen("ficha_producto", Vector4.ZERO, Vector4.ZERO)
	var foco: StyleBoxTexture = normal.duplicate()
	foco.modulate_color = Color(1.35, 1.35, 1.35)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("focus", foco)
	b.add_theme_stylebox_override("pressed", normal)
	b.pressed.connect(_elegir.bind(p, b))
	_rellenar(b, p)
	return b


func _rellenar(b: Button, p: Producto) -> void:
	for c in b.get_children():
		c.queue_free()
	var foto := TextureRect.new()
	foto.texture = p.foto
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(foto)
	foto.position = Vector2(30, 32)
	foto.size = Vector2(112, 120)
	var nombre := _renglon(b, p.nombre, 21, Color.WHITE, 164, 56)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.add_theme_constant_override("line_spacing", -6)
	if p.comprado():
		_renglon(b, "COMPRADO", 22, Ui.VERDE, 220, 34)
	else:
		_renglon(b, Ui.euros(p.precio), 26, Ui.AMARILLO, 220, 34)
	if not p.disponible:
		foto.modulate = Color(0.42, 0.42, 0.5)
		var candado := Ui.imagen("icono_candado", Vector2(70, 70))
		b.add_child(candado)
		candado.position = Vector2(51, 40)
		_renglon(b, "Próximamente", 20, Color.WHITE, 114, 38)


func _renglon(b: Button, contenido: String, tam: int, color: Color, y: float, alto: float) -> Label:
	var t := Ui.texto(contenido, tam, color, 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(t)
	t.position = Vector2(10, y)
	t.size = Vector2(FICHA.x - 20, alto)
	return t


func _elegir(p: Producto, b: Button) -> void:
	if p.comprado():
		return
	if not p.disponible:
		abrir(Ui.avisar(interfaz, p.nombre.to_upper(), "Próximamente."))
	elif Guardado.leer("dinero") < p.precio:
		abrir(Ui.avisar(interfaz, p.nombre.to_upper(), p.descripcion + "\nNo tienes dinero suficiente."))
	else:
		abrir(Ui.confirmar(interfaz, p.nombre.to_upper(), p.descripcion + "\n¿Comprar por %s?" % Ui.euros(p.precio), _comprar.bind(p, b)))


func _comprar(p: Producto, b: Button) -> void:
	var antes: float = Guardado.leer("dinero")
	if p.comprar():
		Sonido.sonar("puntos")
		_dinero.contar(antes, Guardado.leer("dinero"), Ui.euros)
		_rellenar(b, p)

class_name Meta
extends Control
## La barra con lo siguiente que conseguir y cuánto falta. Sale en el cobro y en la tienda.

const ALTO := 44.0

var _foto := TextureRect.new()
var _texto: Label
var _falta: Label
var _marco := TextureRect.new()
var _relleno := ColorRect.new()


## {foto, texto, falta, parte (de 0 a 1)}. Vacío si no queda nada.
## Primero, lo más barato que todavía no se puede pagar; después, la deuda; y, sin
## deuda, el almacén.
static func siguiente() -> Dictionary:
	var dinero: float = Guardado.leer("dinero")
	var deuda: float = Guardado.leer("deuda")
	var mejor: Producto = null
	for p in Producto.en_venta():
		if p.consumible or p.comprado() or not p.disponible or p.cuesta() <= dinero or p.pide_sin_deuda:
			continue
		if mejor == null or p.cuesta() < mejor.cuesta():
			mejor = p
	if not Partida.propio() and deuda <= 0:
		for p in Producto.en_venta():
			if p.pide_sin_deuda:
				mejor = p
	if mejor:
		var falta := mejor.cuesta() - dinero
		return {"foto": mejor.foto, "texto": mejor.nombre, "parte": dinero / mejor.cuesta(),
			"falta": "FALTAN " + Ui.euros(falta) if falta > 0 else "¡YA PUEDES!"}
	if deuda > 0:
		return {"foto": load("res://assets/sprites/icono_factura.png"), "texto": "Pagar la deuda",
			"parte": 1.0 - deuda / Ajustes.DEUDA_INICIAL, "falta": "FALTAN " + Ui.euros(deuda)}
	var faltan := Partida.faltan_meritos()
	if faltan == 0:
		return {}
	var hacen: float = Ajustes.MERITOS_NIVEL[Partida.nivel() + 1]
	return {"foto": load("res://assets/sprites/icono_trofeo.png"), "texto": "Pedidos de nivel %d" % (Partida.nivel() + 2),
		"parte": Guardado.leer("meritos") / hacen, "falta": "FALTAN %d MÉRITOS" % faltan}


func _init(ancho: float) -> void:
	custom_minimum_size = Vector2(ancho, ALTO)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_foto.size = Vector2(ALTO, ALTO)
	add_child(_foto)
	_texto = _renglon(HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE)
	_texto.position.x = ALTO + 8
	_texto.size.x = 250
	_falta = _renglon(HORIZONTAL_ALIGNMENT_RIGHT, Ui.AMARILLO)
	_falta.size.x = 200
	_marco.texture = load("res://assets/sprites/barra_vacia.png")
	_marco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_marco.stretch_mode = TextureRect.STRETCH_SCALE
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marco)
	_relleno.color = Ui.VERDE
	_relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_relleno)
	resized.connect(pintar)
	pintar()


func _renglon(lado: HorizontalAlignment, color: Color) -> Label:
	var t := Ui.texto("", 21, color, 7)
	t.horizontal_alignment = lado
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(t)
	t.size.y = ALTO
	return t


func pintar() -> void:
	var m := siguiente()
	visible = not m.is_empty()
	if not visible:
		return
	_foto.texture = m.foto
	_texto.text = m.texto
	_falta.text = m.falta
	# La barra ocupa lo que dejan los dos textos
	var x := ALTO + 262
	_falta.position.x = size.x - 200
	_marco.position = Vector2(x, 8)
	_marco.size = Vector2(size.x - x - 206, ALTO - 16)
	_relleno.position = _marco.position + _marco.size * Vector2(0.05, 0.3)
	_relleno.size = _marco.size * Vector2(0.9 * clampf(m.parte, 0, 1), 0.4)

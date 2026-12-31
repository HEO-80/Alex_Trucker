class_name Teclado
extends VBoxContainer
## El teclado en pantalla para escribir un nombre con el mando o con el dedo. Con un teclado de verdad
## no hace falta y no sale.

const FILAS: Array[String] = ["QWERTYUIOP", "ASDFGHJKLÑ", "ZXCVBNM"]
const LADO := 96.0
const SEPARA := 6

var _campo: LineEdit
var _teclas: Array[Array] = []


func _init(campo: LineEdit) -> void:
	_campo = campo


func _ready() -> void:
	add_theme_constant_override("separation", SEPARA)
	for f in FILAS:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", SEPARA)
		add_child(fila)
		var suyas: Array[Button] = []
		for letra in f:
			suyas.append(_tecla(fila, letra, LADO, escribir.bind(letra)))
		if f == FILAS[-1]:
			suyas.append(_tecla(fila, "ESP.", LADO, escribir.bind(" ")))
			suyas.append(_tecla(fila, "BORRAR", LADO * 2 + SEPARA, borrar))
		_teclas.append(suyas)


func _tecla(fila: Control, texto: String, ancho: float, que: Callable) -> Button:
	var b := Ui.boton(texto, ancho)
	b.add_theme_font_size_override("font_size", 34 if texto.length() == 1 else 24)
	b.pressed.connect(que)
	fila.add_child(b)
	return b


func escribir(letra: String) -> void:
	if _campo.text.length() < _campo.max_length and not (letra == " " and _campo.text == ""):
		_campo.text += letra


func borrar() -> void:
	_campo.text = _campo.text.left(-1)


## Con el mando, de tecla en tecla sin salirse. Por abajo se va a `abajo` y por arriba también, dando la vuelta.
func enlazar(abajo: Control) -> void:
	for y in _teclas.size():
		var fila: Array = _teclas[y]
		for x in fila.size():
			var b: Button = fila[x]
			b.focus_neighbor_left = fila[x - 1].get_path()
			b.focus_neighbor_right = fila[(x + 1) % fila.size()].get_path()
			b.focus_neighbor_top = (_teclas[y - 1][mini(x, _teclas[y - 1].size() - 1)] if y else abajo).get_path()
			b.focus_neighbor_bottom = (_teclas[y + 1][mini(x, _teclas[y + 1].size() - 1)] if y + 1 < _teclas.size() else abajo).get_path()
	var medio: Array = _teclas[-1]
	abajo.focus_neighbor_top = medio[4].get_path()
	abajo.focus_neighbor_bottom = _teclas[0][4].get_path()
	abajo.focus_neighbor_left = medio[-1].get_path()
	abajo.focus_neighbor_right = _teclas[0][0].get_path()


func primera() -> Button:
	return _teclas[0][0]

class_name Letrero
extends Node2D
## La tecla y lo que hace, encima de lo que se puede usar. Con el dedo, solo lo que hace: el botón
## ya lo dice.

var _fila := HBoxContainer.new()
var _tecla: Control
var _nombre: Label
var _que := Ui.texto("", 24, Ui.AMARILLO, 10)


func _init() -> void:
	z_index = 30
	visible = false
	_fila.add_theme_constant_override("separation", 6)
	_tecla = Ayuda._tecla("E")
	_tecla.custom_minimum_size = Vector2(44, 42)
	_nombre = _tecla.get_child(0)
	_fila.add_child(_tecla)
	_que.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fila.add_child(_que)
	add_child(_fila)


## `donde`: el punto de abajo, en el centro. Sin texto, se esconde.
func poner(accion: String, texto: String, donde := Vector2.ZERO) -> void:
	visible = texto != ""
	if not visible:
		return
	_tecla.visible = not Ui.tactil
	_nombre.text = Mando.tecla(accion)
	_que.text = texto
	_fila.reset_size()
	_fila.position = Vector2(-_fila.size.x / 2.0, -_fila.size.y)
	position = donde + Vector2(0, 3 * sin(Time.get_ticks_msec() / 200.0))

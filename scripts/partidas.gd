extends PantallaMenu
## Al pulsar JUGAR: seguir una partida o empezar otra con tu nombre.

const FASES := {"intro": "EMPIEZA", "carga": "CARGA", "viaje": "VIAJE", "descarga": "DESCARGA", "vuelta": "DE VUELTA", "oficina": "OFICINA"}
const LARGO_NOMBRE := 12

var _nombre: LineEdit


func _ready() -> void:
	montar("JUGAR")
	if Guardado.lista().is_empty():
		_pedir_nombre()
	else:
		_ensenar_lista()


func _ensenar_lista() -> void:
	var columna := ventana("ELIGE TU PARTIDA", 900)
	var lista := Guardado.lista()
	var todos: Array[Control] = [volver]
	for i in lista.size():
		var p: Dictionary = lista[i]
		var b := Ui.boton("%s   PEDIDO %d: %s   %s PUNTOS" % [p.nombre, p.pedido, FASES.get(p.fase, ""), Ui.miles(p.puntos)], 840)
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(func() -> void:
			Guardado.elegir(i)
			Partida.continuar(get_tree()))
		columna.add_child(b)
		todos.append(b)
		if i == Guardado.actual:
			b.grab_focus.call_deferred()
	if lista.size() < Guardado.MAX_PARTIDAS:
		var nueva := Ui.boton("NUEVA PARTIDA", 840)
		nueva.pressed.connect(func() -> void:
			columna.get_parent().get_parent().queue_free()
			_pedir_nombre())
		columna.add_child(nueva)
		todos.append(nueva)
	Ui.encerrar_foco(todos)


func _pedir_nombre() -> void:
	var columna := ventana("NUEVA PARTIDA", 700)
	# Arriba, para que el teclado del móvil no lo tape
	columna.get_parent().get_parent().offset_bottom = -240
	var t := Ui.texto("¿Cómo te llamas?", 32)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(t)
	_nombre = LineEdit.new()
	_nombre.max_length = LARGO_NOMBRE
	_nombre.placeholder_text = "TU NOMBRE"
	_nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre.custom_minimum_size.y = 80
	_nombre.add_theme_font_override("font", Ui.fuente())
	_nombre.add_theme_font_size_override("font_size", 44)
	for estilo in ["normal", "focus"]:
		_nombre.add_theme_stylebox_override(estilo, Ui.estilo_imagen("placa_contador", Vector4(26, 26, 26, 26), Vector4(26, 6, 26, 6)))
	_nombre.text_submitted.connect(func(_t: String) -> void: _empezar())
	# El cuadro de texto no escucha el mando: la A empieza
	_nombre.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A:
			_nombre.accept_event()
			_empezar())
	columna.add_child(_nombre)
	var pie := CenterContainer.new()
	var b := Ui.boton("EMPEZAR", 300)
	b.pressed.connect(_empezar)
	pie.add_child(b)
	columna.add_child(pie)
	_nombre.keep_editing_on_text_submit = true
	_nombre.edit.call_deferred()


func _empezar() -> void:
	if _nombre.text.strip_edges() == "" and Mando.activo:
		_nombre.text = "ALEX"  # con el mando no se puede escribir
	if _nombre.text.strip_edges() == "":
		_nombre.edit()
		return
	Guardado.nueva_partida(_nombre.text)
	Partida.continuar(get_tree())

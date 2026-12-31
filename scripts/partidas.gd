extends PantallaMenu
## Al pulsar JUGAR: seguir una partida o empezar otra con tu nombre.

const FASES := {"intro": "EMPIEZA", "carga": "CARGA", "viaje": "VIAJE", "descarga": "DESCARGA", "vuelta": "DE VUELTA", "oficina": "OFICINA"}
const LARGO_NOMBRE := 12

var _nombre: LineEdit
var _teclado: Teclado
var _btn_empezar: Button


func _ready() -> void:
	montar("JUGAR")
	if Guardado.lista().is_empty():
		_pedir_nombre()
	else:
		_ensenar_lista()


func _ensenar_lista() -> void:
	var columna := ventana("ELIGE TU PARTIDA", 940)
	columna.add_theme_constant_override("separation", 8)
	var lista := Guardado.lista()
	var todos: Array[Control] = [volver]
	for i in lista.size():
		var p: Dictionary = lista[i]
		var b := Ui.boton("%s   PEDIDO %d: %s   %s PUNTOS" % [p.nombre, p.pedido, FASES.get(p.fase, ""), Ui.miles(p.puntos)], 700)
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(func() -> void:
			Guardado.elegir(i)
			Partida.continuar(get_tree()))
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 10)
		columna.add_child(fila)
		fila.add_child(b)
		todos.append(b)
		var quita := Ui.boton("BORRAR", 170)
		quita.add_theme_font_size_override("font_size", 28)
		quita.pressed.connect(func() -> void: abrir(Ui.confirmar(interfaz, "BORRAR PARTIDA", "¿Borrar la partida de %s, pedido %d?\nNo se puede recuperar." % [p.nombre, p.pedido], _borrar.bind(i))))
		fila.add_child(quita)
		todos.append(quita)
		if i == Guardado.actual:
			b.grab_focus.call_deferred()
	if lista.size() < Guardado.MAX_PARTIDAS:
		var nueva := Ui.boton("NUEVA PARTIDA", 880)
		nueva.pressed.connect(func() -> void:
			columna.get_parent().get_parent().queue_free()
			_pedir_nombre())
		columna.add_child(nueva)
		todos.append(nueva)
	else:
		var lleno := Ui.texto("Para empezar otra, borra una.", 26)
		lleno.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		columna.add_child(lleno)
	Ui.encerrar_foco(todos)
	# Arriba y abajo, por filas: la partida a la izquierda y BORRAR a la derecha
	for i in lista.size():
		for col in 2:
			var b: Control = todos[i * 2 + col]
			b.focus_neighbor_top = (todos[i * 2 + col - 2] if i else todos[-1]).get_path()
			b.focus_neighbor_bottom = todos[mini(i * 2 + col + 2, todos.size() - 1)].get_path() if i < lista.size() - 1 or todos.size() % 2 else todos[col].get_path()


func _borrar(i: int) -> void:
	Guardado.borrar(i)
	get_tree().reload_current_scene()


func _pedir_nombre() -> void:
	var columna := ventana("NUEVA PARTIDA", 700)
	columna.add_theme_constant_override("separation", 8)
	_nombre = LineEdit.new()
	_nombre.max_length = LARGO_NOMBRE
	_nombre.placeholder_text = "TU NOMBRE"
	_nombre.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nombre.custom_minimum_size.y = 72
	_nombre.virtual_keyboard_enabled = false  # el del juego: el del móvil tapaba media pantalla
	_nombre.add_theme_font_override("font", Ui.fuente())
	_nombre.add_theme_font_size_override("font_size", 44)
	for estilo in ["normal", "focus"]:
		_nombre.add_theme_stylebox_override(estilo, Ui.estilo_imagen("placa_contador", Vector4(26, 26, 26, 26), Vector4(26, 6, 26, 6)))
	_nombre.text_submitted.connect(func(_t: String) -> void: _empezar())
	columna.add_child(_nombre)
	_teclado = Teclado.new(_nombre)
	columna.add_child(_teclado)
	var pie := CenterContainer.new()
	var b := Ui.boton("EMPEZAR", 300)
	b.pressed.connect(_empezar)
	_btn_empezar = b
	pie.add_child(b)
	columna.add_child(pie)
	_nombre.keep_editing_on_text_submit = true
	_teclado.enlazar(b)
	Mando.al_cambiar(_teclado, _ver_teclado)
	_ver_teclado()


## Con mando o con el dedo, el de la pantalla. Con teclado se escribe sin más.
func _ver_teclado() -> void:
	_teclado.visible = Mando.activo or Ui.tactil
	_nombre.focus_mode = Control.FOCUS_NONE if _teclado.visible else Control.FOCUS_ALL
	if not _teclado.visible:
		_nombre.edit.call_deferred()
	elif Mando.activo and not _teclado.is_ancestor_of(get_viewport().gui_get_focus_owner()):
		_teclado.primera().grab_focus.call_deferred()


func _empezar() -> void:
	if _nombre.text.strip_edges() == "":
		if not _teclado.visible:
			_nombre.edit()
		_nombre.placeholder_text = "ESCRIBE TU NOMBRE"
		return
	Guardado.nueva_partida(_nombre.text)
	Partida.continuar(get_tree())

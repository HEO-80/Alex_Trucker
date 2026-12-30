extends PantallaMenu
## El menú de pruebas: las opciones arriba y un botón por minijuego. Ver probar.gd.

const COLORES := {Probar.HECHO: Ui.VERDE, Probar.A_MEDIAS: Ui.AMARILLO, Probar.SIN_HACER: Color(0.7, 0.7, 0.7)}
const ANCHO := 600.0

var _opciones: Array[Button] = []


func _ready() -> void:
	Probar.entrar()
	montar("PRUEBAS")
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 10)
	interfaz.add_child(fila)
	fila.set_anchors_preset(Control.PRESET_TOP_WIDE)
	fila.offset_left = 0
	fila.offset_right = 0
	fila.offset_top = 116
	for cambiar: Callable in [_cambiar_dificultad, _cambiar_dinero, _cambiar_compras, _cambiar_tiempo, _cambiar_modelo]:
		var b := Ui.boton("", 236)
		b.add_theme_font_size_override("font_size", 30)
		b.add_theme_constant_override("line_spacing", -8)
		b.pressed.connect(func() -> void:
			cambiar.call()
			_escribir_opciones())
		fila.add_child(b)
		_opciones.append(b)
	_escribir_opciones()
	_montar_lista()


func _montar_lista() -> void:
	var zona := ScrollContainer.new()
	zona.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	zona.follow_focus = true
	interfaz.add_child(zona)
	zona.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zona.offset_top = 226
	var centro := CenterContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.mouse_filter = Control.MOUSE_FILTER_PASS
	zona.add_child(centro)
	var lista := GridContainer.new()
	lista.columns = 2
	lista.add_theme_constant_override("h_separation", 12)
	lista.add_theme_constant_override("v_separation", 8)
	lista.mouse_filter = Control.MOUSE_FILTER_PASS
	centro.add_child(lista)
	for i in Probar.LISTA.size():
		var p := Probar.LISTA[i]
		var b := Ui.boton("%d. %s" % [i + 1, p.nombre], ANCHO)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 30)
		b.mouse_filter = Control.MOUSE_FILTER_PASS  # para arrastrar la lista con el dedo encima
		b.disabled = p.estado == Probar.SIN_HACER
		if b.disabled:
			b.modulate = Color(0.55, 0.55, 0.55)
		b.pressed.connect(_entrar_en.bind(p))
		var estado := Ui.texto(p.estado, 22, COLORES[p.estado])
		b.add_child(estado)
		estado.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		estado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		estado.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		estado.offset_right = -24
		estado.offset_left = -24
		lista.add_child(b)
		# Al volver de una, sigue señalada
		if p.id == Probar.actual.get("id", Probar.LISTA[0].id):
			b.grab_focus.call_deferred()


func _entrar_en(p: Dictionary) -> void:
	if not p.has("elige"):
		Probar.lanzar(p)
		return
	_preguntar(p.elige, func(cual: Variant) -> void:
		if p.has("elige2"):
			cuadro.queue_free()
			await get_tree().process_frame
			_preguntar(p.elige2, func(nivel: Variant) -> void: Probar.lanzar(p, cual, nivel))
		else:
			Probar.lanzar(p, cual))


## `pregunta`: [título, [[texto, valor], ...]].
func _preguntar(pregunta: Array, hecho: Callable) -> void:
	var botones := []
	for e: Array in pregunta[1]:
		botones.append([e[0], hecho.bind(e[1])])
	botones.append(["VOLVER", func() -> void: cuadro.queue_free()])
	abrir(Ui.cuadro(interfaz, pregunta[0], [], botones, -1, false))


static func _siguiente(lista: Array, ahora: Variant) -> Variant:
	return lista[(lista.find(ahora) + 1) % lista.size()]


func _cambiar_dificultad() -> void:
	Probar.dificultad = _siguiente(Probar.DIFICULTADES, Probar.dificultad)


func _cambiar_dinero() -> void:
	Probar.dinero = _siguiente(Probar.DINEROS, Probar.dinero)


func _cambiar_compras() -> void:
	Probar.todo_comprado = not Probar.todo_comprado


func _cambiar_tiempo() -> void:
	Probar.sin_limite = not Probar.sin_limite


func _cambiar_modelo() -> void:
	Probar.modelo = not Probar.modelo


func _escribir_opciones() -> void:
	var textos := ["DIFICULTAD\nPEDIDO %d" % Probar.dificultad, "DINERO\n" + Ui.euros(Probar.dinero),
		"COMPRAS\n" + ("TODO" if Probar.todo_comprado else "NADA"), "TIEMPO\n" + ("SIN LÍMITE" if Probar.sin_limite else "NORMAL"),
		"TRASPALETAS\n" + ("NUEVAS" if Probar.modelo else "ACTUALES")]
	for i in textos.size():
		_opciones[i].text = textos[i]

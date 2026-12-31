extends PantallaMenu
## CÓMO SE JUEGA: páginas con una captura del juego y dos frases. Se pasan con el dedo, con
## las flechas o con los botones. Las capturas están en assets/ayuda/.

const PAGINAS := [
	["CARGA", "carga", "Coge los palets con la horquilla\ny mételos en el camión."],
	["PRECINTA", "precinta", "Con flejes o film casi no se rompe nada por el camino.\nHay para unos pocos: empieza por los altos."],
	["CONDUCE", "conduce", "Ve hacia donde apuntas. En el móvil, con ACELERAR.\nLlega a tiempo, sin golpes y sin frenazos."],
	["EL MÓVIL", "movil", "El jefe puede cambiar la entrega.\nSi te ve la policía con él en la mano, te persigue."],
	["COBRA", "cobra", "Te pagan según lo que llegue bien.\nUna parte va a pagar la deuda."],
	["MEJORA", "mejora", "Gasta en la tienda, desde la pausa,\na partir del pedido %d."],
	["TU META", "meta", "Paga la deuda y ahorra\npara tener tu propio almacén."],
	["CONTROLES", "controles", ""],
]
const FOTO := Vector2(704, 396)
const ARRASTRE := 80.0  ## Píxeles que hay que mover el dedo para pasar

var pagina := 0

var _titulo: Label
var _foto: TextureRect
var _texto: Label
var _teclas := VBoxContainer.new()
var _cuenta: Label
var _antes: Button
var _despues: Button
var _jugar: Button
var _dedo := Vector2.INF


func _ready() -> void:
	montar("CÓMO SE JUEGA")
	_titulo = Ui.texto("", 40, Color.WHITE, 12)
	_renglon(_titulo, 104)
	_foto = Ui.imagen("icono_pausa", FOTO)
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_foto.custom_minimum_size = Vector2.ZERO
	interfaz.add_child(_foto)
	_foto.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_foto.offset_left = -FOTO.x / 2
	_foto.offset_right = FOTO.x / 2
	_foto.offset_top = 160
	_foto.offset_bottom = 160 + FOTO.y
	_texto = Ui.texto("", 30, Color.WHITE, 10)
	_renglon(_texto, 562)
	_cuenta = Ui.texto("", 26, Ui.AMARILLO, 8)
	_renglon(_cuenta, 668)
	interfaz.add_child(_teclas)
	_teclas.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_teclas.offset_left = 50
	_teclas.offset_right = 620
	_teclas.offset_top = 150
	_teclas.add_theme_constant_override("separation", 2)
	_teclas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_antes = _boton_lado("izquierda", -1)
	_despues = _boton_lado("derecha", 1)
	_jugar = Ui.boton("JUGAR", 260)
	_jugar.pressed.connect(_a_jugar)
	interfaz.add_child(_jugar)
	_jugar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_jugar.offset_left = -280
	_jugar.offset_right = -20
	_jugar.offset_top = -112
	_jugar.offset_bottom = -14
	Mando.al_cambiar(_teclas, _poner_teclas)
	_ver(0)


func _renglon(t: Label, y: float) -> void:
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interfaz.add_child(t)
	t.set_anchors_preset(Control.PRESET_TOP_WIDE)
	t.offset_left = 0
	t.offset_right = 0
	t.offset_top = y


func _boton_lado(lado: String, paso: int) -> Button:
	var b := Ui.boton("", 100)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: _ver(pagina + paso))
	interfaz.add_child(b)
	b.set_anchors_preset(Control.PRESET_CENTER_LEFT if paso < 0 else Control.PRESET_CENTER_RIGHT)
	b.offset_left = 20 if paso < 0 else -120
	b.offset_right = b.offset_left + 100
	b.offset_top = -52
	b.offset_bottom = 48
	var f := Ayuda.flecha(lado, 44)
	b.add_child(f)
	f.position = Vector2(28, 24)
	return b


func _ver(n: int) -> void:
	if n < 0 or n >= PAGINAS.size():
		return
	pagina = n
	var p: Array = PAGINAS[n]
	var ultima := n == PAGINAS.size() - 1
	_titulo.text = p[0]
	_foto.texture = load("res://assets/ayuda/%s.webp" % p[1])
	_texto.text = p[2] % Ajustes.PEDIDO_TIENDA if "%d" in p[2] else p[2]
	_cuenta.text = "%d / %d" % [n + 1, PAGINAS.size()]
	_antes.visible = n > 0
	_despues.visible = not ultima
	_jugar.visible = ultima
	# En los controles, el móvil a la izquierda y las teclas a la derecha
	var ancho := 600.0 if ultima else FOTO.x
	_foto.offset_left = -620.0 if ultima else -ancho / 2
	_foto.offset_right = _foto.offset_left + ancho
	_foto.offset_top = 212.0 if ultima else 160.0
	_foto.offset_bottom = _foto.offset_top + ancho * FOTO.y / FOTO.x
	_teclas.visible = ultima
	if ultima and _teclas.get_child_count() == 0:
		_poner_teclas()
	(_jugar if ultima else volver).grab_focus()


func _poner_teclas() -> void:
	if not _teclas.visible:
		return
	for c in _teclas.get_children():
		_teclas.remove_child(c)
		c.queue_free()
	for c in _foto.get_children():
		c.queue_free()
	var movil := Ui.texto("EN EL MÓVIL", 28, Ui.AMARILLO, 8)
	_foto.add_child(movil)
	movil.position = Vector2(200, -46)
	var t := Ui.texto("CON EL MANDO" if Mando.activo else "EN TECLADO", 28, Ui.AMARILLO, 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_teclas.add_child(t)
	for f: Array in [[["arriba", "abajo", "izquierda", "derecha"], "Moverse y conducir"], [["RATÓN"], "Conducir hacia el cursor"], [[Mando.tecla("horquilla"), Mando.tecla("bajar")], "Subir y bajar las palas"],
			[[Mando.tecla("montar")], "Subirse y bajarse de la máquina"], [[Mando.tecla("inclinar_izquierda"), Mando.tecla("inclinar_derecha")], "Enderezar la carga"], [[Mando.tecla("despacio")], "A medias: ir despacio" if Mando.activo else "Mantenida: ir despacio"], [[Mando.tecla("inclinar_derecha"), Mando.tecla("inclinar_izquierda")], "Coger y colgar el móvil"], [[Mando.tecla("girar")], "Girar un palet cruzado"], [[Mando.tecla("pausa")], "Pausa y tienda"]]:
		var linea := HBoxContainer.new()
		var teclas := HBoxContainer.new()
		teclas.custom_minimum_size.x = 240
		teclas.alignment = BoxContainer.ALIGNMENT_END
		for k: String in f[0]:
			var tecla := Ayuda._tecla(k)
			tecla.custom_minimum_size.y = 42  # caben todas por encima de JUGAR
			teclas.add_child(tecla)
		linea.add_child(teclas)
		linea.add_child(Ui.texto(" " + f[1], 22, Color.WHITE, 8))
		_teclas.add_child(linea)


func _a_jugar() -> void:
	if encima:
		cerrada.emit(true)
	else:
		get_tree().change_scene_to_file("res://escenas/partidas.tscn")


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_left") or evento.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_ver(pagina + (1 if evento.is_action_pressed("ui_right") else -1))
	elif evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		_arrastrar(evento.position, evento.pressed)
	elif evento is InputEventScreenTouch and evento.index == 0:
		_arrastrar(evento.position, evento.pressed)


## El dedo hacia la izquierda pasa a la siguiente.
func _arrastrar(donde: Vector2, baja: bool) -> void:
	if baja:
		_dedo = donde
	elif _dedo != Vector2.INF:
		var x := donde.x - _dedo.x
		_dedo = Vector2.INF
		if absf(x) > ARRASTRE:
			_ver(pagina - int(signf(x)))

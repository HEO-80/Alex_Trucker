class_name Ui
## Estilo común de la interfaz: paneles, textos y botones como en la referencia.

## Si se juega con el dedo: decide si los avisos hablan de teclas o de botones
static var tactil := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


const AUMENTO := 1.2  ## Jersey 20 es una letra pequeña para su tamaño nominal
const MARINO := Color("1d2d44")
const BORDE := Color("9db4c8")
const SOMBRA := Color("0f1826")
const AMARILLO := Color("f6be34")
const VERDE := Color("62d84e")
const ROJO := Color("ff5a48")

static func fuente() -> Font:
	return load("res://assets/fuentes/Jersey20.ttf")


static func estilo_panel(alfa := 1.0) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = Color(MARINO, alfa)
	e.border_color = BORDE
	e.set_border_width_all(4)
	e.set_corner_radius_all(10)
	e.corner_detail = 1  # esquinas cortadas
	e.shadow_color = SOMBRA
	e.shadow_size = 3
	e.content_margin_left = 18
	e.content_margin_right = 18
	e.content_margin_top = 8
	e.content_margin_bottom = 8
	return e


static func panel(alfa := 1.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo_panel(alfa))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func texto(contenido: String, tam := 28, color := Color.WHITE, borde := 6) -> Label:
	var l := Label.new()
	l.text = contenido
	l.add_theme_font_override("font", fuente())
	l.add_theme_font_size_override("font_size", roundi(tam * AUMENTO))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", SOMBRA)
	l.add_theme_constant_override("outline_size", borde)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Botón vacío de Héctor con un texto encima.
static func boton(contenido: String, ancho := 260.0) -> Button:
	var b := Button.new()
	b.text = contenido
	b.custom_minimum_size = Vector2(ancho, 96)
	b.add_theme_font_override("font", fuente())
	b.add_theme_font_size_override("font_size", roundi(34 * AUMENTO))
	b.add_theme_color_override("font_outline_color", SOMBRA)
	b.add_theme_constant_override("outline_size", 6)
	for color in ["font_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(color, Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(0.72, 0.72, 0.72))
	var normal := _estilo_boton("boton_vacio", 0)
	var pulsado := _estilo_boton("boton_vacio_pulsado", 4)
	var foco := _estilo_boton("boton_vacio", 0)
	foco.modulate_color = Color(1.25, 1.25, 1.25)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", foco)
	b.add_theme_stylebox_override("pressed", pulsado)
	b.add_theme_stylebox_override("hover_pressed", pulsado)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


static func _estilo_boton(nombre: String, baja: float) -> StyleBoxTexture:
	var e := StyleBoxTexture.new()
	e.texture = load("res://assets/sprites/%s.png" % nombre)
	e.set_texture_margin_all(26)
	e.set_content_margin_all(22)
	e.content_margin_top = 4 + baja
	e.content_margin_bottom = 12
	return e


## Márgenes de la muesca del móvil, en unidades de la interfaz: izq, arriba, der, abajo.
static func zona_segura(vista: Viewport) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var ventana := Vector2(DisplayServer.window_get_size())
	var segura := Rect2(DisplayServer.get_display_safe_area())
	if ventana.x <= 0 or segura.size.x <= 0:
		return Vector4.ZERO
	var e := vista.get_visible_rect().size.x / ventana.x
	return Vector4(
		maxf(segura.position.x, 0), maxf(segura.position.y, 0),
		maxf(ventana.x - segura.end.x, 0), maxf(ventana.y - segura.end.y, 0)) * e


## Ocupa toda la pantalla menos la zona de la muesca.
static func ajustar_a_zona_segura(c: Control) -> void:
	var m := zona_segura(c.get_viewport())
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = m.x
	c.offset_top = m.y
	c.offset_right = -m.z
	c.offset_bottom = -m.w


## Panel de Héctor que se estira sin deformar los bordes. `m`: izq, arriba, der, abajo.
static func estilo_imagen(nombre: String, m: Vector4, dentro: Vector4) -> StyleBoxTexture:
	var e := StyleBoxTexture.new()
	e.texture = load("res://assets/sprites/%s.png" % nombre)
	e.texture_margin_left = m.x
	e.texture_margin_top = m.y
	e.texture_margin_right = m.z
	e.texture_margin_bottom = m.w
	e.content_margin_left = dentro.x
	e.content_margin_top = dentro.y
	e.content_margin_right = dentro.z
	e.content_margin_bottom = dentro.w
	return e


## Ventana con cabecera: el título va lo primero.
static func ventana() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", estilo_imagen("ventana", Vector4(24, 58, 24, 22), Vector4(26, 4, 26, 20)))
	return p


static func titulo_ventana(contenido: String) -> Label:
	var t := texto(contenido, 32, AMARILLO)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.custom_minimum_size.y = 48
	return t


static func euros(n: float) -> String:
	return miles(n) + " €"


static func miles(n: float) -> String:
	var t := str(int(roundf(n)))
	var i := t.length() - 3
	while i > 0:
		t = t.insert(i, ".")
		i -= 3
	return t


## Fila de icono, texto y valor. El icono puede ir vacío.
static func fila(icono: String, a: String, b: String, tam := 26) -> HBoxContainer:
	var linea := HBoxContainer.new()
	linea.add_theme_constant_override("separation", 14)
	if icono != "":
		linea.add_child(imagen(icono, Vector2(tam, tam) * 1.6))
	var t := texto(a, tam)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linea.add_child(t)
	linea.add_child(texto(b, tam, AMARILLO))
	return linea


## Cuadro central con título, filas de [texto, valor, icono], estrellas y botones
## [texto, función]. En get_meta("columna") está el contenedor, para añadir cosas.
static func cuadro(padre: Node, titulo: String, filas: Array, botones: Array, estrellas := -1, con_sonido := true) -> Control:
	var todo := Control.new()
	padre.add_child(todo)
	todo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.5)
	todo.add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -200)
	var centro := CenterContainer.new()
	todo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caja := ventana()
	centro.add_child(caja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	caja.add_child(columna)
	todo.set_meta("columna", columna)
	columna.add_child(titulo_ventana(titulo))
	if estrellas >= 0:
		var cielo := HBoxContainer.new()
		cielo.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in 3:
			cielo.add_child(imagen("estrella" if i < estrellas else "estrella_vacia", Vector2(72, 72)))
		columna.add_child(cielo)
	for f in filas:
		columna.add_child(fila(f[2] if f.size() > 2 else "", f[0], f[1]))
	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 20)
	columna.add_child(pie)
	todo.set_meta("pie", pie)
	var todos: Array[Control] = []
	for par in botones:
		var b := boton(par[0], 270 if par[0].length() < 13 else 360)
		b.pressed.connect(par[1])
		pie.add_child(b)
		todos.append(b)
	if con_sonido:
		var abajo := CenterContainer.new()
		abajo.add_child(boton_sonido())
		columna.add_child(abajo)
		todos.append(abajo.get_child(0))
	encerrar_foco(todos)
	if not todos.is_empty():
		todos[0].grab_focus.call_deferred()
	return todo


## Lo cobrado: cuánto se queda y cuánto va a la deuda. La moneda salta.
static func cobro(padre: Node, titulo: String, c: Dictionary, botones: Array) -> Control:
	var panel_cobro := cuadro(padre, titulo, [
		["Puntos", str(c.puntos), "estrella"],
		["Ganado", "+" + euros(c.ganado), "icono_monedas"],
		["Para pagar la deuda", ("-" if c.a_deuda > 0 else "") + euros(c.a_deuda), "icono_billetes"],
		["Deuda", euros(c.deuda), "icono_factura"],
	], botones)
	var columna: Control = panel_cobro.get_meta("columna")
	var total := Contador.new("icono_moneda", 340)
	columna.add_child(total)
	columna.move_child(total, columna.get_child_count() - 3)
	total.contar(c.dinero_antes, c.dinero, euros)
	if c.ganado > 0:
		Sonido.sonar("puntos")
	return panel_cobro


## Fin del pedido: el jefe, furioso.
static func game_over(padre: Node, titulo: String, mensaje: String, botones: Array) -> Control:
	var c := cuadro(padre, titulo, [], botones, -1, false)
	_mensaje(c, mensaje)
	var columna: Control = c.get_meta("columna")
	columna.get_child(0).add_theme_color_override("font_color", ROJO)
	var cara := imagen("jefe_cara_furioso", Vector2(170, 170))
	cara.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(cara)
	columna.move_child(cara, 1)
	return c


## Con el teclado se pasa de uno a otro en círculo, sin salir a lo que hay detrás.
static func encerrar_foco(lista: Array[Control]) -> void:
	for i in lista.size():
		var antes := lista[i - 1].get_path()
		var luego := lista[(i + 1) % lista.size()].get_path()
		lista[i].focus_neighbor_left = antes
		lista[i].focus_neighbor_top = antes
		lista[i].focus_previous = antes
		lista[i].focus_neighbor_right = luego
		lista[i].focus_neighbor_bottom = luego
		lista[i].focus_next = luego


## Pregunta de sí o no. Empieza en NO.
static func confirmar(padre: Node, titulo: String, pregunta: String, si: Callable) -> Control:
	var cierra := func(c: Control) -> void: c.queue_free()
	var caja := {}
	var c := cuadro(padre, titulo, [], [["NO", func() -> void: cierra.call(caja.c)],
		["SÍ", func() -> void:
			cierra.call(caja.c)
			si.call()]], -1, false)
	caja.c = c
	_mensaje(c, pregunta)
	return c


static func avisar(padre: Node, titulo: String, mensaje: String) -> Control:
	var caja := {}
	var c := cuadro(padre, titulo, [], [["VOLVER", func() -> void: caja.c.queue_free()]], -1, false)
	caja.c = c
	_mensaje(c, mensaje)
	return c


static func _mensaje(c: Control, contenido: String) -> void:
	var t := texto(contenido, 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var columna: Control = c.get_meta("columna")
	columna.add_child(t)
	columna.move_child(t, 1)


static func boton_icono(nombre: String) -> Button:
	var b := boton("", 96)
	b.add_child(imagen(nombre, Vector2(50, 50)))
	b.get_child(0).position = Vector2(23, 21)
	return b


static func imagen(nombre: String, tam: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/sprites/%s.png" % nombre)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE  # antes que el tamaño, o no lo respeta
	t.custom_minimum_size = tam
	t.size = tam
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Botón que abre el volumen de música y de efectos.
static func boton_sonido() -> Button:
	var b := boton_icono("icono_altavoz")
	b.pressed.connect(func() -> void:
		var p := PanelSonido.new()
		p.cerrado.connect(b.grab_focus)
		b.get_tree().current_scene.add_child(p))
	return b

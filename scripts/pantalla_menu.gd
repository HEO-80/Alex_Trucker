class_name PantallaMenu
extends Control
## Base de las pantallas que se abren desde el menú: fondo, título y VOLVER.

signal cerrada(a_jugar: bool)  ## Solo encima del juego
signal comprado(id: String)

var encima := false  ## Abierta desde la pausa, con el juego parado debajo
var interfaz: Control
var volver: Button
var cuadro: Control  ## Aviso o pregunta abierta, si hay


func montar(titulo: String) -> void:
	if not encima:
		Sonido.tocar("menu")
	var fondo := TextureRect.new()
	fondo.texture = load("res://assets/fondos/menu.png")
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fondo.modulate = Color(0.5, 0.5, 0.58)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	interfaz = Control.new()
	interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(interfaz)
	Ui.ajustar_a_zona_segura(interfaz)
	volver = Ui.boton("SEGUIR" if Partida.a_la_tienda else "VOLVER", 240)
	volver.icon = load("res://assets/sprites/icono_volver.png")
	volver.add_theme_constant_override("icon_max_width", 42)
	volver.pressed.connect(salir)
	interfaz.add_child(volver)
	volver.position = Vector2(20, 10)
	var t := Ui.texto(titulo, 46, Ui.AMARILLO, 14)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interfaz.add_child(t)
	t.set_anchors_preset(Control.PRESET_TOP_WIDE)
	t.offset_left = 0
	t.offset_right = 0
	t.offset_top = 26
	volver.grab_focus()


func salir() -> void:
	if encima:
		cerrada.emit(false)
		return
	if Partida.a_la_tienda:
		Partida.continuar(get_tree())
		return
	get_tree().change_scene_to_file("res://escenas/menu.tscn")


## Ventana centrada con un título y una columna dentro.
func ventana(titulo: String, ancho: float) -> VBoxContainer:
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interfaz.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.offset_top = 110
	var v := Ui.ventana()
	v.custom_minimum_size.x = ancho
	centro.add_child(v)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	v.add_child(columna)
	columna.add_child(Ui.titulo_ventana(titulo))
	return columna


## Abre un cuadro y, al cerrarlo, devuelve el foco a donde estaba.
func abrir(c: Control) -> void:
	var antes := get_viewport().gui_get_focus_owner()
	cuadro = c
	c.tree_exited.connect(func() -> void:
		cuadro = null
		if is_inside_tree() and is_instance_valid(antes) and antes.is_inside_tree():
			antes.grab_focus())


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") or evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if cuadro:
			cuadro.queue_free()
		else:
			salir()

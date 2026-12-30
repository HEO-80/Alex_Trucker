class_name BotonTactil
extends Panel
## Botón que se mantiene pulsado y admite varios dedos a la vez.

signal tocado  ## Al poner el dedo encima, no al deslizarlo

var pulsado := false

var _dedos := {}


static func crear(icono: String, tam := Vector2(118, 118)) -> BotonTactil:
	var b := BotonTactil.new()
	b.add_theme_stylebox_override("panel", Ui.estilo_panel(0.82))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.custom_minimum_size = tam
	b.size = tam
	var i: Control = Ayuda.flecha(icono, 56) if icono in Ayuda.GIROS else Ui.imagen(icono, Vector2(72, 72))
	b.add_child(i)
	i.position = (tam - i.custom_minimum_size) / 2
	return b


## Lo pega a una esquina de abajo: `x` 0 izquierda, 1 derecha.
func poner_en(padre: Control, x: float, pos: Vector2) -> void:
	padre.add_child(self)
	anchor_left = x
	anchor_right = x
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = pos.x
	offset_right = pos.x + custom_minimum_size.x
	offset_top = pos.y
	offset_bottom = pos.y + custom_minimum_size.y
	pintar(false)


## Cruz de flechas abajo a la izquierda: {lado: botón}.
static func cruz(padre: Control) -> Dictionary:
	var sitios := {"izquierda": Vector2(12, -164), "derecha": Vector2(220, -164), "arriba": Vector2(116, -220), "abajo": Vector2(116, -112)}
	var botones := {}
	for lado: String in sitios:
		botones[lado] = crear(lado, Vector2(100, 100))
		botones[lado].poner_en(padre, 0.0, sitios[lado])
	return botones


## El color de un botón táctil. En el móvil son algo transparentes.
static func tono(apretado: bool) -> Color:
	var c := Color(0.72, 0.72, 0.72) if apretado else Color.WHITE
	if Ui.tactil:
		c.a = minf(1.0, Ajustes.OPACIDAD_BOTONES + (0.3 if apretado else 0.0))
	return c


## `accion`: con teclado o mando, en vez del texto, el botón que la hace.
func letrero(contenido: String, accion := "") -> void:
	var t := Ui.texto(contenido, 24)
	if accion != "":
		Mando.rotular(t, accion, "", contenido)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	t.offset_top = -36
	t.offset_bottom = -4
	get_child(0).position.y -= 14


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenTouch:
		if evento.pressed and is_visible_in_tree() and get_global_rect().has_point(evento.position):
			_dedos[evento.index] = true
			tocado.emit()
		elif not evento.pressed:
			_dedos.erase(evento.index)
	elif evento is InputEventScreenDrag:
		# Se puede deslizar el dedo de un botón a otro
		if is_visible_in_tree() and get_global_rect().has_point(evento.position):
			_dedos[evento.index] = true
		else:
			_dedos.erase(evento.index)
	else:
		return
	pulsado = not _dedos.is_empty()


func soltar() -> void:
	_dedos.clear()
	pulsado = false


## Se ilumina para llamar la atención, o se oscurece si está pulsado.
func pintar(llamar: bool) -> void:
	if pulsado:
		modulate = tono(true)
	elif llamar:
		var f := 1.25 + 0.35 * sin(Time.get_ticks_msec() / 130.0)
		modulate = Color(f, f, f)
	else:
		modulate = tono(false)

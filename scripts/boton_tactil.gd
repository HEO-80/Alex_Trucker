class_name BotonTactil
extends Panel
## Botón que se mantiene pulsado y admite varios dedos a la vez.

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


func letrero(contenido: String) -> void:
	var t := Ui.texto(contenido, 24)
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
		modulate = Color(0.72, 0.72, 0.72)
	elif llamar:
		var f := 1.25 + 0.35 * sin(Time.get_ticks_msec() / 130.0)
		modulate = Color(f, f, f)
	else:
		modulate = Color.WHITE

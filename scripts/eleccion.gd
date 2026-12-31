class_name Eleccion
extends Control
## Con el juego parado, alguien pregunta en su bocadillo y Alex elige qué contesta.

signal elegida(i: int)

var _botones: Array[Control] = []


## Devuelve la respuesta elegida, desde 0. `linea`: como las de Dialogo.
static func pedir(padre: Control, linea: Dictionary, opciones: Array) -> int:
	var e := Eleccion.new()
	padre.add_child(e)
	e.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var i := await e._preguntar(linea, opciones)
	e.queue_free()
	return i


## La bronca completa: pregunta, excusa y cómo se la toma. Devuelve Llamadas.juzgar().
## `pregunta`: otra distinta de la suya. `remata`: según cómo se la toma, lo que añade al final.
static func excusa(padre: Control, id: String, pregunta := "", remata := Callable()) -> Dictionary:
	var x: Dictionary = Llamadas.datos().excusas[id]
	var p := Llamadas.persona(x.quien)
	var lista := Llamadas.excusas(id)
	var enfadado: Dictionary = p.reacciones.mala
	var i := await pedir(padre, {"nombre": p.nombre, "cara": enfadado.get("cara", p.cara), "tipo": "grito", "texto": pregunta if pregunta != "" else x.pregunta},
		lista.map(func(r: Dictionary) -> String: return r.texto))
	var j := Llamadas.juzgar(id, lista[i])
	var dice := [{"nombre": p.nombre, "cara": j.cara, "tipo": "grito" if j.como == "mala" else "habla", "texto": j.texto}]
	if remata.is_valid():
		dice.append({"nombre": p.nombre, "cara": p.cara, "texto": remata.call(j)})
	var d := Dialogo.new(dice)
	padre.add_child(d)
	if j.gesto != "":
		d.poner_gesto(j.gesto)
	await d.terminado
	d.queue_free()
	return j


func _preguntar(linea: Dictionary, opciones: Array) -> int:
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.45)
	add_child(velo)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -200)
	var d := Dialogo.new([linea])
	add_child(d)
	d.set_process_unhandled_input(false)
	# Hasta que no ha preguntado no salen, para no elegir una sin querer
	await get_tree().create_timer(linea.texto.length() / Dialogo.LETRAS_POR_SEGUNDO + 0.4).timeout
	var pila := VBoxContainer.new()
	pila.add_theme_constant_override("separation", 6)
	add_child(pila)
	pila.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pila.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pila.offset_left = -430
	pila.offset_right = 430
	pila.offset_top = -286
	pila.offset_bottom = -286
	for i in opciones.size():
		var b := Ui.boton(opciones[i], 860)
		Mando.rotular(b, str(i), ". " + opciones[i], opciones[i])
		b.add_theme_font_size_override("font_size", 32)
		b.pressed.connect(elegida.emit.bind(i))
		pila.add_child(b)
		_botones.append(b)
	Ui.encerrar_foco(_botones)
	_botones[0].grab_focus()
	return await elegida


func _unhandled_input(evento: InputEvent) -> void:
	var n := Mando.respuesta(evento)
	if n >= 0 and n < _botones.size():
		get_viewport().set_input_as_handled()
		elegida.emit(n)

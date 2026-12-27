class_name Recibo
extends Node
## El cobro de un pedido, línea a línea. La primera vez, el jefe explica cada una.

const RITMO := 0.55  ## Segundos entre líneas
const HUECO_JEFE := 262.0  ## Lo que ocupa el bocadillo por abajo

var _prisa := false


## `c`: lo que devuelve Partida.cobrar(). `botones` salen al final.
static func mostrar(padre: Control, titulo: String, c: Dictionary, explica: bool, botones: Array) -> Control:
	var cuadro := Ui.cuadro(padre, titulo, [], [], -1, false)
	var r := Recibo.new()
	cuadro.add_child(r)
	r._escribir(padre, cuadro, c, explica, botones)
	return cuadro


func _escribir(padre: Control, cuadro: Control, c: Dictionary, explica: bool, botones: Array) -> void:
	var columna: VBoxContainer = cuadro.get_meta("columna")
	var pie: Control = cuadro.get_meta("pie")
	var centro: Control = cuadro.get_child(1)
	var filtros := _dejar_pasar(cuadro)
	columna.add_theme_constant_override("separation", 5)
	columna.custom_minimum_size.x = 640
	var meta := Meta.new(640)
	columna.add_child(meta)
	columna.move_child(meta, pie.get_index())
	if explica:
		centro.offset_bottom = -HUECO_JEFE
	for i in c.lineas.size():
		var l: Array = c.lineas[i]
		var importante: bool = not l[3]
		var fila := Ui.fila("", l[0], _cifra(l[1], l[3]), 26 if c.lineas.size() < 10 else 21)
		var cifra: Label = fila.get_child(-1)
		cifra.add_theme_color_override("font_color", Ui.ROJO if l[1] < 0 else (Ui.AMARILLO if importante else Ui.VERDE))
		columna.add_child(fila)
		columna.move_child(fila, meta.get_index())
		Sonido.sonar("palet_suelto" if l[1] < 0 else "puntos", -6)
		if explica and l[2] != "":
			var d := Dialogo.new([{"nombre": "JEFE", "cara": "jefe_cara_serio" if l[1] < 0 else "jefe_cara_sonriente", "texto": l[2]}])
			padre.add_child(d)
			await d.terminado
			d.queue_free()
		elif not _prisa:
			await get_tree().create_timer(RITMO).timeout
	centro.offset_bottom = 0
	columna.add_theme_constant_override("separation", 8)
	var todos: Array[Control] = []
	for par in botones:
		var b := Ui.boton(par[0], 270 if par[0].length() < 13 else 360)
		b.pressed.connect(par[1])
		pie.add_child(b)
		todos.append(b)
	Ui.encerrar_foco(todos)
	todos[0].grab_focus()
	set_process_unhandled_input(false)
	for f: Control in filtros:
		f.mouse_filter = filtros[f]


## Mientras salen las líneas, los toques atraviesan el cuadro: son para el bocadillo del
## jefe y para darse prisa. Devuelve cómo estaba cada uno.
static func _dejar_pasar(cuadro: Control) -> Dictionary:
	var antes := {}
	var todos := cuadro.find_children("*", "Control", true, false)
	todos.append(cuadro)
	for c: Control in todos:
		antes[c] = c.mouse_filter
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return antes


static func _cifra(n: float, con_signo: bool) -> String:
	if roundi(n) == 0 or not con_signo:
		return Ui.euros(absf(n))
	return ("+" if n > 0 else "-") + Ui.euros(absf(n))


## Al tocar, las líneas que faltan salen de golpe.
func _unhandled_input(evento: InputEvent) -> void:
	if (evento is InputEventScreenTouch and evento.pressed) or evento.is_action_pressed("horquilla") or evento.is_action_pressed("ui_accept"):
		_prisa = true

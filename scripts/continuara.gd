extends Control
## Final del juego por ahora: el almacén de Alex, vacío, "Continuará" y los créditos.
## Después se siguen haciendo pedidos sueltos y el reto de la torre.

const Creditos := preload("res://scripts/creditos.gd")
const SEGUNDOS_VACIO := 2.6  ## Lo que se ve el almacén antes de los créditos

var _interfaz := Control.new()


func _ready() -> void:
	Guardado.escribir("fase", "carga")  # ya está visto: si se cierra aquí, se sigue jugando
	Sonido.tocar("menu")
	_interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)
	var titulo := Ui.texto("CONTINUARÁ...", 84, Ui.AMARILLO, 22)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interfaz.add_child(titulo)
	titulo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	titulo.offset_left = 0
	titulo.offset_right = 0
	titulo.offset_top = 26
	titulo.modulate.a = 0.0
	create_tween().tween_property(titulo, "modulate:a", 1.0, 1.2).set_delay(0.4)
	await get_tree().create_timer(SEGUNDOS_VACIO).timeout

	var caja := Ui.panel(0.88)
	_interfaz.add_child(caja)
	caja.set_anchors_preset(Control.PRESET_CENTER)
	caja.offset_left = -370
	caja.offset_right = 370
	caja.offset_top = -222
	caja.offset_bottom = 220
	var columna := VBoxContainer.new()
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", 0)
	caja.add_child(columna)
	Creditos.escribir(columna, 0.9)
	caja.modulate.a = 0.0
	create_tween().tween_property(caja, "modulate:a", 1.0, 0.6)

	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 24)
	_interfaz.add_child(pie)
	pie.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pie.offset_left = 0
	pie.offset_right = 0
	pie.offset_top = -118
	pie.offset_bottom = -20
	var todos: Array[Control] = []
	for b: Array in Probar.al_acabar([["SEGUIR JUGANDO", _seguir], ["RETO DE LA TORRE", _torre], ["MENÚ", _menu]]):
		var boton := Ui.boton(b[0], 370 if b[0] != "MENÚ" else 240)
		boton.pressed.connect(b[1])
		pie.add_child(boton)
		todos.append(boton)
	Ui.encerrar_foco(todos)
	todos[0].grab_focus()


func _seguir() -> void:
	Partida.continuar(get_tree())


func _torre() -> void:
	Torre.desde_menu = true
	Torre.maquina = ""
	get_tree().change_scene_to_file("res://escenas/torre.tscn")


func _menu() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")

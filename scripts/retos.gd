extends PantallaMenu
## Los retos sueltos que ya se han jugado en la partida, con su récord. No dan ni quitan nada.

var _lista := GridContainer.new()


## Si ya hay alguno para enseñar el botón en el menú.
static func hay() -> bool:
	return Guardado.actual >= 0 and ["torre_jugada", "averia_jugada", "moto_jugada", "aparcar_jugada"].any(func(c: String) -> bool: return Guardado.leer(c))


func _ready() -> void:
	montar("RETOS")
	var centro := CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	interfaz.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.offset_top = 110
	_lista.columns = 2
	_lista.add_theme_constant_override("h_separation", 20)
	_lista.add_theme_constant_override("v_separation", 20)
	centro.add_child(_lista)
	_poner()


func _poner() -> void:
	for b in _lista.get_children():
		b.free()
	if Guardado.leer("torre_jugada"):
		var r: Dictionary = Guardado.leer("record_torre")
		_reto("LA TORRE", "Traspaleta: %d   Toro: %d" % [r.traspaleta, r.toro], "tienda_carton", _torre)
	if Guardado.leer("averia_jugada"):
		_reto("LA AVERÍA", "   ".join(Ajustes.AVERIAS.map(func(a: Dictionary) -> String:
			var s: float = Guardado.leer("record_averia")[a.id]
			return "%s: %s" % [a.nombre.capitalize(), "%.1f s" % s if s > 0 else "-"])), "tubo_cruce", _averia)
	if Guardado.leer("moto_jugada"):
		var s: float = Guardado.leer("record_moto")
		_reto("EL PAQUETE URGENTE", "Récord: %s" % ("%.1f s" % s if s > 0 else "-"), "paquete", _moto)
	if Guardado.leer("aparcar_jugada"):
		var r: Dictionary = Guardado.leer("record_aparcar")
		_reto("MARCHA ATRÁS", "\n".join([[2, 5], [8, 11]].map(func(par: Array) -> String:
			return "   ".join(par.map(func(n: int) -> String:
				var m: Array = r.get(str(n), [])
				return "%s: %s" % [Ajustes.APARCAR[n].nombre.capitalize(), "%d est. %d man." % [m[0], m[1]] if m else "-"])))), "patio_blanco", _aparcar)
	if _lista.get_child_count():
		_lista.get_child(0).grab_focus()


func _reto(titulo: String, record: String, icono: String, al_pulsar: Callable) -> void:
	var b := Ui.boton("%s\n%s" % [titulo, record], 600)
	b.custom_minimum_size.y = 170
	b.add_theme_font_size_override("font_size", 32)
	b.icon = load("res://assets/sprites/%s.png" % icono)
	b.add_theme_constant_override("icon_max_width", 96)
	b.add_theme_constant_override("h_separation", 18)
	b.pressed.connect(al_pulsar)
	_lista.add_child(b)


## Pregunta el nivel y sigue con el que se diga, desde 0.
func _elegir_nivel(titulo: String, nombres: Array, hecho: Callable) -> void:
	var botones := []
	for i in nombres.size():
		botones.append([nombres[i], hecho.bind(i)])
	botones.append(["VOLVER", func() -> void: cuadro.queue_free()])
	abrir(Ui.cuadro(interfaz, titulo, [], botones, -1, false))


func _torre() -> void:
	Torre.desde_menu = true
	Torre.maquina = ""
	get_tree().change_scene_to_file("res://escenas/torre.tscn")


func _moto() -> void:
	load("res://scripts/moto.gd").desde_menu = true
	get_tree().change_scene_to_file("res://escenas/moto.tscn")


func _aparcar() -> void:
	_elegir_nivel("MARCHA ATRÁS", Ajustes.APARCAR.values().map(func(n: Dictionary) -> String: return n.nombre), func(i: int) -> void:
		load("res://scripts/aparcar.gd").reto_de = Ajustes.APARCAR.keys()[i]
		get_tree().change_scene_to_file("res://escenas/aparcar.tscn"))


func _averia() -> void:
	_elegir_nivel("LA AVERÍA", Ajustes.AVERIAS.map(func(a: Dictionary) -> String: return a.nombre), _jugar_averia)


func _jugar_averia(nivel: int) -> void:
	cuadro.queue_free()
	await get_tree().process_frame  # al cerrarse, el cuadro devuelve el foco a la lista
	interfaz.visible = false
	var a := Averia.new()
	a.reto = true
	a.nivel = nivel
	a.tipo = Averia.TIPOS.keys().pick_random()
	a.process_mode = Node.PROCESS_MODE_ALWAYS
	process_mode = Node.PROCESS_MODE_DISABLED
	add_child(a)
	await a.acabada
	a.queue_free()
	process_mode = Node.PROCESS_MODE_INHERIT
	interfaz.visible = true
	_poner()

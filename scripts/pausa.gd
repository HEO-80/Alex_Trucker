class_name Pausa
extends CanvasLayer
## La pausa de toda la partida: SEGUIR, TIENDA, CÓMO SE JUEGA, OPCIONES y SALIR AL MENÚ.
## La tienda y las otras pantallas se abren encima, con todo parado de verdad: al cerrarlas
## el juego sigue donde estaba.

const SEGUNDOS := 3  ## La cuenta atrás al salir de la tienda conduciendo o en un minijuego

static var abierta := false  ## Hay una pantalla encima. Pantalla no quita la pausa mientras


## El cuadro de la pausa. `seguir`: lo que la quita. `otros`: botones propios del sitio.
## `reto`: suelto, sin tienda. `cuenta`: si al salir de la tienda hay cuenta atrás.
static func cuadro(nivel: Node, interfaz: Node, seguir: Callable, otros := [], cuenta := true, reto := false) -> Control:
	var botones := [["SEGUIR", seguir]]
	if not reto and Partida.tienda_abierta():
		botones.append(["TIENDA", encima.bind(nivel, "tienda", seguir, cuenta)])
	botones.append_array(otros)
	botones.append(["CÓMO SE JUEGA", encima.bind(nivel, "como_se_juega", seguir, cuenta)])
	botones.append(["OPCIONES", encima.bind(nivel, "opciones", seguir, cuenta)])
	botones.append(["SALIR AL MENÚ", func() -> void: nivel.get_tree().change_scene_to_file("res://escenas/menu.tscn")])
	var c := Ui.cuadro(interfaz, "PAUSA", [], Probar.al_pausar(botones), -1, false)
	var pie: GridContainer = c.get_meta("pie")
	if botones.size() > 6 or Probar.activa:
		pie.columns = 3
	for b: Button in pie.get_children():
		if b.text == "TIENDA":
			b.icon = load("res://assets/sprites/icono_carrito.png")
			b.add_theme_constant_override("icon_max_width", 48)
			b.add_theme_constant_override("h_separation", 12)
	return c


## Abre una pantalla del menú encima del juego. De la tienda se vuelve a jugar; de las
## otras, a la pausa.
static func encima(nivel: Node, escena: String, seguir: Callable, cuenta: bool) -> void:
	if abierta:
		return
	var capa := Pausa.new()
	capa.layer = 60
	capa.process_mode = Node.PROCESS_MODE_ALWAYS
	nivel.add_child(capa)
	var antes := nivel.get_viewport().gui_get_focus_owner()
	var p: PantallaMenu = load("res://escenas/%s.tscn" % escena).instantiate()
	p.encima = true
	p.comprado.connect(func(id: String) -> void:
		if nivel.has_method("al_comprar"):
			nivel.al_comprar(id))
	capa.add_child(p)
	var a_jugar: bool = await p.cerrada
	p.queue_free()
	if escena == "tienda" or a_jugar:
		if cuenta:
			for c in ["_panel", "_cuadro"]:
				if nivel.get(c) is Control:
					nivel.get(c).visible = false
			await capa._contar()
		capa.queue_free()
		seguir.call()
		return
	capa.queue_free()
	if is_instance_valid(antes) and antes.is_inside_tree():
		antes.grab_focus()


func _enter_tree() -> void:
	abierta = true
	get_tree().paused = true


func _exit_tree() -> void:
	abierta = false
	get_tree().paused = false


## 3, 2, 1, con el juego a la vista y todavía parado.
func _contar() -> void:
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(raiz)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var n := Ui.texto("", 200, Ui.AMARILLO, 40)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	raiz.add_child(n)
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in SEGUNDOS:
		n.text = str(SEGUNDOS - i)
		Sonido.sonar("puntos", -8)
		await get_tree().create_timer(1.0).timeout

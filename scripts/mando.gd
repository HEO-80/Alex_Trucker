class_name Mando
## El mando: qué botón hace cada cosa y qué se escribe en los carteles. Lo prepara
## pantalla.gd al arrancar. Los nombres son los de un mando de Xbox.

const BOTONES := {
	"horquilla": JOY_BUTTON_A, "bajar": JOY_BUTTON_B, "girar": JOY_BUTTON_X, "pausa": JOY_BUTTON_START, "info": JOY_BUTTON_BACK,
	"inclinar_izquierda": JOY_BUTTON_LEFT_SHOULDER, "inclinar_derecha": JOY_BUTTON_RIGHT_SHOULDER,
	"izquierda": JOY_BUTTON_DPAD_LEFT, "derecha": JOY_BUTTON_DPAD_RIGHT, "arriba": JOY_BUTTON_DPAD_UP, "abajo": JOY_BUTTON_DPAD_DOWN,
	"montar": JOY_BUTTON_Y, "usar": JOY_BUTTON_X,
	"ui_accept": JOY_BUTTON_A, "ui_cancel": JOY_BUTTON_B,
}
const PALANCA := {
	"izquierda": [JOY_AXIS_LEFT_X, -1.0], "derecha": [JOY_AXIS_LEFT_X, 1.0],
	"arriba": [JOY_AXIS_LEFT_Y, -1.0], "abajo": [JOY_AXIS_LEFT_Y, 1.0],
}
const RESPUESTAS := [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B]
const PLANTARSE := JOY_BUTTON_Y
const NOMBRES := {  ## Con teclado y con mando
	"acelerar": ["FLECHA ARRIBA", "RT"], "atras": ["FLECHA ABAJO", "LT"], "volante": ["FLECHAS", "PALANCA"], "freno": ["ESPACIO", "LT"],
	"despacio": ["C", "PALANCA"], "horquilla": ["ESPACIO", "A"], "bajar": ["X", "B"], "palas": ["ESPACIO / X", "A / B"], "girar": ["R", "X"], "pausa": ["ESC", "START"], "info": ["I", "SELECT"],
	"inclinar_izquierda": ["Q", "LB"], "inclinar_derecha": ["E", "RB"], "inclinar": ["Q / E", "LB / RB"],
	"moverse": ["WASD", "PALANCA"], "plantarse": ["INTRO", "Y"], "montar": ["F", "Y"], "usar": ["C", "X"], "saltar": ["ESC", "B"],
	"0": ["1", "X"], "1": ["2", "Y"], "2": ["3", "B"],
}
const PEDALES := {"acelerar": JOY_AXIS_TRIGGER_RIGHT, "atras": JOY_AXIS_TRIGGER_LEFT}  ## Los gatillos, solo en la carretera

static var activo := false  ## Lo último que se ha tocado es el mando


static func preparar() -> void:
	for a: Array in [["info", KEY_I], ["despacio", KEY_C], ["montar", KEY_F], ["usar", KEY_C], ["bajar", KEY_X]]:
		if not InputMap.has_action(a[0]):
			var i := InputEventKey.new()
			i.physical_keycode = a[1]
			InputMap.add_action(a[0])
			InputMap.action_add_event(a[0], i)
	for accion: String in BOTONES:
		var b := InputEventJoypadButton.new()
		b.device = -1
		b.button_index = BOTONES[accion]
		InputMap.action_add_event(accion, b)
	for accion: String in PALANCA:
		var m := InputEventJoypadMotion.new()
		m.device = -1
		m.axis = PALANCA[accion][0]
		m.axis_value = PALANCA[accion][1]
		InputMap.action_add_event(accion, m)
	for accion: String in PEDALES:
		var g := InputEventJoypadMotion.new()
		g.device = -1
		g.axis = PEDALES[accion]
		g.axis_value = 1.0
		InputMap.add_action(accion, 0.2)
		InputMap.action_add_event(accion, g)


## Si con esto se pasa del teclado al mando o al dedo, o al revés. Los toques que inventa Godot con el
## ratón, y al revés, no cuentan; tampoco las teclas del móvil al escribir ni su botón de volver.
static func cambia(evento: InputEvent) -> bool:
	var antes := [activo, Ui.tactil]
	if evento is InputEventJoypadButton or (evento is InputEventJoypadMotion and absf(evento.axis_value) > 0.5):
		activo = true
		Ui.tactil = false
	elif evento.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	elif evento is InputEventScreenTouch:
		activo = false
		Ui.tactil = true
	elif evento is InputEventMouseButton or (evento is InputEventKey and not _del_movil(evento)):
		activo = false
		Ui.tactil = false
	return [activo, Ui.tactil] != antes


static func _del_movil(evento: InputEventKey) -> bool:
	return Ui.tactil and (DisplayServer.virtual_keyboard_get_height() > 0 or evento.keycode in [KEY_BACK, KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_VOLUMEMUTE] or (evento.keycode == KEY_NONE and evento.physical_keycode == KEY_NONE))


## Lo que haga falta rehacer al pasar de uno a otro. Dura lo que dure el nodo.
static func al_cambiar(nodo: Node, que: Callable) -> void:
	nodo.set_meta("al_cambiar", que)
	nodo.add_to_group("mandos")


## Avisa a todo lo que hay a la vista. Lo llama pantalla.gd.
static func avisar(arbol: SceneTree) -> void:
	for t: Control in arbol.get_nodes_in_group("teclas"):
		repasar(t)
	for n: Node in arbol.get_nodes_in_group("mandos"):
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.get_meta("al_cambiar").call()


static func tecla(accion: String) -> String:
	return NOMBRES[accion][int(activo)]


## Un cartel fijo con el nombre del botón: cambia solo al coger o dejar el mando. `dedo`: lo que pone
## jugando con el dedo, que no hay tecla.
static func rotular(t: Control, accion: String, resto := "", dedo := "") -> void:
	t.set_meta("dedo", dedo)
	t.set_meta("accion", accion)
	t.set_meta("resto", resto)
	t.add_to_group("teclas")
	repasar(t)


static func repasar(t: Control) -> void:
	t.set("text", t.get_meta("dedo") if Ui.tactil else tecla(t.get_meta("accion")) + t.get_meta("resto"))


## La respuesta que se elige con 1, 2, 3 o con X, Y, B, desde 0, o -1.
static func respuesta(evento: InputEvent) -> int:
	if evento is InputEventJoypadButton and evento.pressed:
		return RESPUESTAS.find(evento.button_index)
	if evento is InputEventKey and evento.pressed and not evento.echo:
		return Telefono.numero(evento)
	return -1

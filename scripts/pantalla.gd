extends Node
## Autoload Pantalla. En el móvil en vertical para el juego: la página web enseña
## "Gira el móvil" (herramientas/web/plantilla.html). Y, solo en la versión de pruebas,
## F9 quita los marcadores y los botones para grabar vídeos.

const SE_QUEDAN := ["Dialogo", "Eleccion", "Telefono"]  ## Lo que se ve aunque se oculte lo demás

var _girado := false
var _limpio := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100  # después de que cada uno se pinte


func _process(_delta: float) -> void:
	if OS.has_feature("web") and Ui.tactil:
		var v := DisplayServer.window_get_size()
		if (v.y > v.x) != _girado:
			_girado = not _girado
			get_tree().paused = _girado
			AudioServer.set_bus_mute(0, _girado)
	if _limpio:
		_poner(0.0)


func _unhandled_key_input(evento: InputEvent) -> void:
	if OS.is_debug_build() and evento is InputEventKey and evento.pressed and not evento.echo and evento.physical_keycode == KEY_F9:
		_limpio = not _limpio
		_poner(0.0 if _limpio else 1.0)


func _poner(alfa: float) -> void:
	var escena := get_tree().current_scene
	var interfaz: Variant = escena.get("_interfaz") if escena else null
	if not interfaz is Control or not escena.has_method("_pausar"):
		return  # en los menús no
	var cuadros := [escena.get("_cuadro"), escena.get("_panel")]
	for c in interfaz.get_children():
		var clase: String = c.get_script().get_global_name() if c.get_script() else ""
		if c is Control and clase not in SE_QUEDAN and c not in cuadros:
			c.modulate.a = alfa

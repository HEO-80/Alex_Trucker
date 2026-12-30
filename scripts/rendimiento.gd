class_name Rendimiento
extends CanvasLayer
## Los fotogramas por segundo y la memoria, arriba. Se enciende en PRUEBAS y sigue a la vista
## en cualquier pantalla hasta que se apaga.

const CADA := 0.5  ## Segundos entre una cuenta y la siguiente

static var _puesto: Rendimiento

var _texto: Label
var _tiempo := 0.0
var _cuantos := 0


static func encendido() -> bool:
	return is_instance_valid(_puesto)


static func cambiar() -> void:
	if encendido():
		_puesto.queue_free()
		_puesto = null
		return
	_puesto = Rendimiento.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(_puesto)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	Ui.ajustar_a_zona_segura(raiz)
	var fondo := PanelContainer.new()
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(0, 0, 0, 0.65)
	caja.content_margin_left = 10
	caja.content_margin_right = 10
	fondo.add_theme_stylebox_override("panel", caja)
	raiz.add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	fondo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_texto = Ui.texto("", 20, Color.WHITE, 0)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_child(_texto)
	_contar(1.0 / 60.0)


func _process(_delta: float) -> void:
	# Con el reloj de verdad: lo que tarda, aunque el juego vaya a cámara lenta
	var ahora := Time.get_ticks_usec() / 1e6
	if _tiempo == 0.0:
		_tiempo = ahora
	_cuantos += 1
	if ahora - _tiempo >= CADA:
		_contar((ahora - _tiempo) / _cuantos)
		_tiempo = ahora
		_cuantos = 0


func _contar(cada_uno: float) -> void:
	var megas := func(b: float) -> String: return "%.0f MB" % (b / 1048576.0)
	var hojas: int = HojaModelo.ocupan().values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	_texto.text = "   ".join(["%d FPS" % roundi(1.0 / cada_uno), "JUEGO " + megas.call(Performance.get_monitor(Performance.MEMORY_STATIC)),
		"IMÁGENES " + megas.call(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)), "ALEX Y MÁQUINAS " + megas.call(hojas)])

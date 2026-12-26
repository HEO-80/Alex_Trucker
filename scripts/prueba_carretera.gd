extends Node2D
## Escena de prueba: todas las piezas de carretera, en todos sus giros, unidas.
## Se abre desde el editor con F6. No forma parte del juego.

const RECORRIDO := preload("res://datos/recorridos/prueba.tres")

var _camara := Camera2D.new()


func _ready() -> void:
	var carretera := Carretera.new()
	add_child(carretera)
	carretera.montar(RECORRIDO)
	var tam := Vector2(RECORRIDO.mapa[0].length(), RECORRIDO.mapa.size()) * Carretera.CASILLA
	_camara.position = tam / 2
	add_child(_camara)
	var vista := get_viewport_rect().size
	_camara.zoom = Vector2.ONE * minf(vista.x / tam.x, vista.y / tam.y)
	var capa := CanvasLayer.new()
	add_child(capa)
	var t := Ui.texto("Arrastra o usa las flechas para moverte. Rueda del ratón, W y S: zoom", 22)
	t.position = Vector2(16, 8)
	capa.add_child(t)


func _process(delta: float) -> void:
	var d := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	_camara.position += d * delta * 900 / _camara.zoom.x
	var z := float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S))
	_zoom(1.0 + z * delta * 1.5)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventScreenDrag:
		_camara.position -= evento.relative / _camara.zoom.x
	elif evento is InputEventMouseButton and evento.pressed:
		if evento.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(1.15)
		elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1 / 1.15)


func _zoom(f: float) -> void:
	_camara.zoom = (_camara.zoom * f).clampf(0.08, 2.0)

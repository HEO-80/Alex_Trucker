class_name Minimapa
extends Control
## Un producto de la tienda: la carretera que hay alrededor del camión. Enseña la ruta, los
## atajos, las carreteras cortadas, la policía y el destino.

const ViajeEscena := preload("res://scripts/viaje.gd")
const TAM := Vector2(178, 156)
const PASO := 24.0  ## Px por casilla de carretera
const ARRIBA := 124.0  ## Debajo de la pausa
const CON_MOVIL := Vector2(-172, 190)  ## Con el móvil sonando, a su izquierda

var _viaje: ViajeEscena
var _dentro := Control.new()


func _init(viaje: Node2D) -> void:
	_viaje = viaje
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var marco := Ui.panel(0.9)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marco)
	marco.size = TAM
	marco.custom_minimum_size = TAM
	_dentro.position = Vector2(9, 9)
	_dentro.size = TAM - Vector2(18, 18)
	_dentro.clip_contents = true
	_dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dentro.draw.connect(_pintar)
	add_child(_dentro)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -TAM.x - 12
	offset_right = -12
	_colocar()


func _process(_delta: float) -> void:
	_colocar()
	_dentro.queue_redraw()


func _colocar() -> void:
	var suena: bool = _viaje.telefono.ocupado()
	visible = _viaje.telefono.fondo() <= 90  # hablando, sitio para el texto
	offset_right = CON_MOVIL.x if suena else -12.0
	offset_left = offset_right - TAM.x
	offset_top = CON_MOVIL.y if suena else ARRIBA
	offset_bottom = offset_top + TAM.y


func _donde(p: Vector2) -> Vector2:
	return (p - _viaje.camion.position) / Carretera.CASILLA * PASO + _dentro.size / 2


func _pintar() -> void:
	_dentro.draw_rect(Rect2(Vector2.ZERO, _dentro.size), Color("3f6b35") if not _viaje.nevada else Color("a9bccb"))
	var r := _viaje.carretera.recorrido
	var aqui := Carretera.casilla_en(_viaje.camion.position)
	for y in range(aqui.y - 4, aqui.y + 5):
		for x in range(aqui.x - 5, aqui.x + 6):
			var c := Vector2i(x, y)
			if r.letra(c) in [".", " "]:
				continue
			var centro := _donde(Carretera.centro(c))
			for lado: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if Carretera.carriles(r, c, lado) > 0 or r.letra(c) in ["o", "O"]:
					_dentro.draw_line(centro, centro + Vector2(lado) * PASO / 2, Color("2b2f38"), 9.0)
	var ruta := PackedVector2Array()
	for i in 24:
		var s := _viaje.recorrido + i * 110.0
		if s > _viaje._s_accidente:
			break
		ruta.append(_donde(_viaje._ida.sample_baked(s)))
	if ruta.size() > 1:
		_dentro.draw_polyline(ruta, Ui.AMARILLO, 3.0)
	for v: Dictionary in _viaje._desvios:
		if v.has("atajo"):
			_dentro.draw_dashed_line(_donde(Carretera.centro(v.desde)), _donde(Carretera.centro(v.hasta)), Ui.VERDE, 3.0, 5.0)
		else:
			_icono("obras_valla", _donde(Carretera.centro(v.piquete)), 22)
	for c: Coche in _viaje.coches:
		if c.es_policia():
			_policia(_donde(c.position))
	if _viaje.persecucion.activa():
		_policia(_donde(_viaje.persecucion.patrulla.position))
	_icono("tienda_almacen", _donde(_viaje.sitio_edificio(_viaje.llegada)), 26)
	# El camión, en el centro
	var f := Vector2.from_angle(_viaje.camion.rumbo)
	var m := _dentro.size / 2
	var flecha := PackedVector2Array([m + f * 10, m - f * 7 + f.orthogonal() * 7, m - f * 7 - f.orthogonal() * 7])
	_dentro.draw_colored_polygon(flecha, Color.WHITE)
	flecha.append(flecha[0])
	_dentro.draw_polyline(flecha, Color.BLACK, 2.0)


func _policia(p: Vector2) -> void:
	_dentro.draw_circle(p, 6, Color.BLACK)
	_dentro.draw_circle(p, 4.5, Color("3aa0ff") if fmod(Time.get_ticks_msec() / 1000.0, 0.6) < 0.3 else Ui.ROJO)


func _icono(nombre: String, p: Vector2, ancho: float) -> void:
	var t: Texture2D = load("res://assets/sprites/%s.png" % nombre)
	var tam := Vector2(ancho, ancho * t.get_height() / t.get_width())
	_dentro.draw_texture_rect(t, Rect2(p - tam / 2, tam), false)

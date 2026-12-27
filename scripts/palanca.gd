class_name Palanca
extends Control
## La palanca redonda para el dedo: apunta hacia donde se quiere ir, en cualquier dirección.
## El dedo se puede salir del círculo sin soltarla.

const LADO := 232.0
const BOTON := 96.0
const HOLGURA := 0.22  ## Parte del centro en la que no hace nada

var valor := Vector2.ZERO  ## Hacia dónde está el botón. Largo 1 con el dedo en el borde

var _dedo := -1
var _boton := Panel.new()


func _init() -> void:
	size = Vector2(LADO, LADO)
	custom_minimum_size = size
	mouse_filter = MOUSE_FILTER_IGNORE
	var base := _circulo(LADO, 0.62)
	add_child(base)
	for lado: String in Ayuda.GIROS:
		var f := Ayuda.flecha(lado, 40)
		base.add_child(f)
		f.position = Vector2(LADO - 40, LADO - 40) / 2 + Vector2.from_angle(Ayuda.GIROS[lado]) * (LADO / 2 - 30)
	_boton = _circulo(BOTON, 1.0)
	_boton.get_theme_stylebox("panel").bg_color = Ui.AMARILLO
	add_child(_boton)
	_colocar()


## Redondo, con el borde y los colores de los demás botones.
static func _circulo(lado: float, alfa: float) -> Panel:
	var p := Panel.new()
	var e: StyleBoxFlat = Ui.estilo_panel(alfa)
	e.set_corner_radius_all(int(lado / 2))
	e.corner_detail = 12
	p.add_theme_stylebox_override("panel", e)
	p.size = Vector2(lado, lado)
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p


## Abajo a la izquierda.
func poner_en(padre: Control) -> void:
	padre.add_child(self)
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	offset_left = 14
	offset_right = 14 + LADO
	offset_top = -LADO - 12
	offset_bottom = -12


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _dedo < 0 and is_visible_in_tree() and get_global_rect().grow(24).has_point(e.position):
			_dedo = e.index
			_apuntar(e.position)
		elif not e.pressed and e.index == _dedo:
			soltar()
	elif e is InputEventScreenDrag and e.index == _dedo:
		_apuntar(e.position)


func _apuntar(p: Vector2) -> void:
	valor = ((p - get_global_rect().get_center()) / (LADO / 2 - 30)).limit_length(1.0)
	_colocar()


func soltar() -> void:
	_dedo = -1
	valor = Vector2.ZERO
	_colocar()


func _colocar() -> void:
	_boton.position = Vector2(LADO - BOTON, LADO - BOTON) / 2 + valor * (LADO / 2 - 30)


func hacia() -> Vector2:
	return sin_holgura(valor)


## Hacia dónde se empuja, en su ángulo exacto y con la fuerza de 0,3 a 1. Nada si está casi
## en el centro. Vale también para la del mando.
static func sin_holgura(v: Vector2) -> Vector2:
	var l := v.length()
	return v / l * remap(minf(l, 0.95), HOLGURA, 0.95, 0.3, 1.0) if l > HOLGURA else Vector2.ZERO


func pintar(llamar: bool) -> void:
	if llamar and _dedo < 0:
		var f := 1.25 + 0.35 * sin(Time.get_ticks_msec() / 130.0)
		modulate = Color(f, f, f)
	else:
		modulate = BotonTactil.tono(false) if _dedo < 0 else Color.WHITE

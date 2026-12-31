class_name Palanca
extends Control
## La palanca redonda para el dedo: apunta hacia donde se quiere ir, en cualquier dirección.
## El dedo se puede salir del círculo sin soltarla.

const LADO := 232.0
const BOTON := 96.0
const HOLGURA := 0.22  ## Parte del centro en la que no hace nada

var valor := Vector2.ZERO  ## Hacia dónde está el botón. Largo 1 con el dedo en el borde

var _dedo := -1
var _boton: TextureRect


func _init() -> void:
	size = Vector2(LADO, LADO)
	custom_minimum_size = size
	mouse_filter = MOUSE_FILTER_IGNORE
	var base := Ui.imagen("palanca_base", size)
	base.self_modulate.a = 0.8  # que se vea algo la carretera
	_boton = Ui.imagen("palanca_boton", Vector2(BOTON, BOTON))
	add_child(base)
	add_child(_boton)
	_colocar()


## Abajo a la izquierda.
func poner_en(padre: Control) -> void:
	padre.add_child(self)
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	offset_left = 14
	offset_right = 14 + LADO
	offset_top = -LADO - 12
	offset_bottom = -12


## Si un dedo puesto ahí es para la palanca.
func es_suyo(p: Vector2) -> bool:
	return is_visible_in_tree() and get_global_rect().grow(24).has_point(p)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _dedo < 0 and es_suyo(e.position):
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

class_name Contador
extends Control
## Marcador con icono y número grande, como los del almacén y el cobro.

const ALTO := 58.0

var _icono: TextureRect
var _numero: Label
var _cuenta: Tween


func _init(icono: String, ancho: float, alto := ALTO) -> void:
	custom_minimum_size = Vector2(ancho, alto)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var placa := Panel.new()
	placa.add_theme_stylebox_override("panel", Ui.estilo_imagen("placa_contador", Vector4(26, 26, 26, 26), Vector4.ZERO))
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(placa)
	placa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lado := alto - 8
	_icono = Ui.imagen(icono, Vector2(lado, lado))
	add_child(_icono)
	_icono.position = Vector2(8, 3)
	_icono.pivot_offset = Vector2(lado, lado) / 2
	_numero = Ui.texto("", 32 if alto >= ALTO else 25, Color.WHITE, 12)
	add_child(_numero)
	_numero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_numero.offset_left = lado + 8
	_numero.offset_right = -14 if alto >= ALTO else -6
	_numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func poner(contenido: String) -> void:
	_numero.text = contenido


func color(c: Color) -> void:
	_numero.add_theme_color_override("font_color", c)


## El número pasa de uno a otro contando y el icono da saltos mientras tanto.
func contar(desde: float, hasta: float, formato: Callable, dur := 1.2) -> void:
	poner(formato.call(desde))
	if _cuenta:
		_cuenta.kill()
	_cuenta = create_tween().set_parallel()
	_cuenta.tween_method(func(v: float) -> void: poner(formato.call(v)), desde, hasta, dur) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.3)
	if desde != hasta:
		_cuenta.tween_method(func(f: float) -> void:
			var salto := absf(sin(f * PI * 4))
			_icono.position.y = 3 - 24 * salto * (1 - f * 0.6)
			_icono.scale = Vector2.ONE * (1 + 0.18 * salto), 0.0, 1.0, dur + 0.3)

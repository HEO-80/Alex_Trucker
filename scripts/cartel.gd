class_name Cartel
extends Control
## Explicación en el almacén, sobre el cartel de Héctor. No para el juego: se cierra al
## hacer lo que pide.

const TAM := Vector2(318, 188)

var _placa := NinePatchRect.new()
var _texto: Label


func _init(contenido: String) -> void:
	size = TAM
	custom_minimum_size = TAM
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Las patas van debajo, aparte, para que el tablero se estire sin deformarse
	_placa.texture = load("res://assets/sprites/cartel.png")
	_placa.region_rect = Rect2(0, 0, 418, 320)
	_placa.patch_margin_left = 110
	_placa.patch_margin_right = 110
	_placa.patch_margin_top = 80
	_placa.patch_margin_bottom = 90
	_placa.scale = Vector2.ONE * 0.75
	_placa.size = TAM / 0.75
	_placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_placa)
	_texto = Ui.texto(contenido, 21)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto.add_theme_constant_override("line_spacing", -4)
	add_child(_texto)
	_texto.position = Vector2(20, 28)
	_texto.size = Vector2(TAM.x - 40, TAM.y - 62)


func _ready() -> void:
	pivot_offset = Vector2(TAM.x / 2, 0)
	scale = Vector2(1, 0)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func cerrar() -> void:
	Sonido.sonar("puntos", -6)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1, 0), 0.2)
	t.tween_callback(queue_free)

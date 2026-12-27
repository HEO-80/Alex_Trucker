extends Control
## Créditos y aviso de licencia. Los nombres no se cambian sin preguntar a Héctor.

const TEXTO := [
	["ALEX TRUCKER", 54, true],
	["", 12, false],
	["Idea original y autor", 26, false],
	["Nacho Comeras", 38, true],
	["", 12, false],
	["Creador del juego, coautor del diseño y desarrollo", 26, false],
	["Héctor Eduardo Oviedo", 38, true],
	["", 12, false],
	["Hecho con Godot Engine", 26, false],
	["Imágenes creadas con IA", 26, false],
	["Música y sonidos: Pixabay", 26, false],
]
const FUENTE := "Fuente Jersey 20: Copyright 2023 The Soft Type Project Authors (https://github.com/scfried/soft-type-jersey). SIL Open Font License 1.1 (https://openfontlicense.org)."

var _creditos: Control
var _licencia: Control
var _btn_licencia: Button


func _ready() -> void:
	Sonido.tocar("menu")
	var interfaz := Control.new()
	add_child(interfaz)
	Ui.ajustar_a_zona_segura(interfaz)

	var caja := Ui.panel(0.94)
	interfaz.add_child(caja)
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.offset_left = 140
	caja.offset_right = -140
	caja.offset_top = 24
	caja.offset_bottom = -136
	var columna := VBoxContainer.new()
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", 2)
	caja.add_child(columna)
	escribir(columna)
	_creditos = columna

	var rollo := ScrollContainer.new()
	rollo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var licencia := Ui.texto("Este juego usa Godot Engine, con esta licencia:\n\n%s\n\n%s" % [Engine.get_license_text(), FUENTE], 18)
	licencia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	licencia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollo.add_child(licencia)
	rollo.visible = false
	caja.add_child(rollo)
	_licencia = rollo

	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 24)
	interfaz.add_child(pie)
	pie.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pie.offset_left = 0
	pie.offset_right = 0
	pie.offset_top = -118
	pie.offset_bottom = -20
	var volver := Ui.boton("VOLVER")
	volver.pressed.connect(_volver)
	pie.add_child(volver)
	_btn_licencia = Ui.boton("LICENCIA")
	_btn_licencia.pressed.connect(_cambiar)
	pie.add_child(_btn_licencia)
	volver.grab_focus()


## El texto de los créditos, también para el final del juego.
static func escribir(columna: Container, tam := 1.0) -> void:
	for t in TEXTO:
		var l := Ui.texto(t[0], roundi(t[1] * tam), Ui.AMARILLO if t[2] else Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		columna.add_child(l)


func _cambiar() -> void:
	_licencia.visible = not _licencia.visible
	_creditos.visible = not _licencia.visible
	_btn_licencia.text = "CRÉDITOS" if _licencia.visible else "LICENCIA"


func _volver() -> void:
	get_tree().change_scene_to_file("res://escenas/menu.tscn")


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") or evento.is_action_pressed("ui_cancel"):
		_volver()

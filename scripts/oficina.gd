extends Control
## Final de la parte 1: el jefe se despide y le da a Alex el camión nuevo. Textos exactos
## del final de docs/diseno.md.

const LINEAS := [
	{"nombre": "JEFE", "cara": "jefe_cara_sonriente",
		"texto": "Alex, tengo que admitirlo... al principio pensé que no durarías ni medio día. Pero cargaste el camión como un veterano, te comiste la carretera con ese tráiler viejo y has descargado en el 'Reino de Hielo' como si hubieras nacido allí. Eso tiene mérito."},
	{"nombre": "ALEX", "cara": "alex_cara_seguro",
		"texto": "Gracias, jefe. Solo era mi primer día..."},
	{"nombre": "JEFE", "cara": "jefe_cara_sonriente", "camion": true,
		"texto": "Exacto. Y por eso, ese primer día se merece una recompensa. Ese tráiler antiguo ya tiene dueño. A partir de mañana, te llevarás esta bestia."},
]

var _interfaz := Control.new()
var _saltar: Button

@onready var _jefe: TextureRect = $Figuras/Jefe
@onready var _alex: TextureRect = $Figuras/Alex
@onready var _camion: TextureRect = $Camion


func _ready() -> void:
	Sonido.tocar("menu")
	_interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_interfaz)
	Ui.ajustar_a_zona_segura(_interfaz)
	_camion.modulate = Color(0.6, 0.6, 0.68)
	var dialogo := Dialogo.new(LINEAS)
	dialogo.linea_cambiada.connect(_cambiar)
	dialogo.terminado.connect(_logro.bind(dialogo))
	_interfaz.add_child(dialogo)
	_saltar = Ui.boton("SALTAR", 220)
	_saltar.focus_mode = Control.FOCUS_NONE  # Espacio es para avanzar
	_interfaz.add_child(_saltar)
	_saltar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_saltar.offset_left = -240
	_saltar.offset_right = -20
	_saltar.offset_top = 20
	_saltar.offset_bottom = 116
	_saltar.pressed.connect(_logro.bind(dialogo))
	_cambiar(0)


func _cambiar(i: int) -> void:
	var habla_jefe: bool = LINEAS[i].nombre == "JEFE"
	_jefe.modulate = Color.WHITE if habla_jefe else Color(0.6, 0.6, 0.68)
	_alex.modulate = Color(0.6, 0.6, 0.68) if habla_jefe else Color.WHITE
	if LINEAS[i].has("camion"):
		create_tween().tween_property(_camion, "modulate", Color.WHITE, 0.5)
		Sonido.sonar("claxon")


func _logro(dialogo: Dialogo) -> void:
	if not is_instance_valid(dialogo) or dialogo.is_queued_for_deletion():
		return
	dialogo.queue_free()
	_saltar.queue_free()
	Sonido.sonar("puntos")
	var c := Ui.cuadro(_interfaz, "¡CAMIONERO DE VERDAD DESBLOQUEADO!", [], [["A TU ALMACÉN", _empezar]], 3, false)
	var foto := Ui.imagen("camion_nuevo_lado", Vector2(460, 260))
	foto.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var columna: Control = c.get_meta("columna")
	columna.add_child(foto)
	columna.move_child(foto, 2)


func _empezar() -> void:
	Guardado.escribir("fase", "carga")
	Partida.continuar(get_tree())

extends Control
## Introducción: el jefe llama a Alex. Textos exactos de docs/progresion.md.

const LINEAS := [
	{"nombre": "JEFE", "cara": "jefe_cara_serio", "jefe": "jefe_accion", "alex": "alex_lado",
		"texto": "¡Ah, así que tú eres el nuevo recluta! ¡Pues ya era hora! Uno se me ha puesto malo y hay que llevar un pedido superurgente. El camión ya está cargado: solo tienes que llevarlo."},
	{"nombre": "ALEX", "cara": "alex_cara_asustado", "tipo": "piensa", "jefe": "jefe_frente", "alex": "alex_frente",
		"texto": "Vale, Alex, tranquilidad. Es solo conducir un camión... ¿Qué podría salir mal?"},
]

@onready var _jefe: TextureRect = $Figuras/Jefe
@onready var _alex: TextureRect = $Figuras/Alex


func _ready() -> void:
	Sonido.tocar("menu")
	var interfaz := Control.new()
	interfaz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(interfaz)
	Ui.ajustar_a_zona_segura(interfaz)

	var dialogo := Dialogo.new(LINEAS)
	dialogo.linea_cambiada.connect(_cambiar_figuras)
	dialogo.terminado.connect(_empezar)
	interfaz.add_child(dialogo)

	var saltar := Ui.boton("SALTAR", 220)
	saltar.focus_mode = Control.FOCUS_NONE  # Espacio es para avanzar
	interfaz.add_child(saltar)
	saltar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	saltar.offset_left = -240
	saltar.offset_right = -20
	saltar.offset_top = 20
	saltar.offset_bottom = 116
	saltar.pressed.connect(_empezar)


func _cambiar_figuras(i: int) -> void:
	var l: Dictionary = LINEAS[i]
	_jefe.texture = load("res://assets/sprites/%s.png" % l.jefe)
	_alex.texture = load("res://assets/sprites/%s.png" % l.alex)
	# De perfil mira a la derecha: se refleja para que mire al jefe
	_alex.flip_h = l.alex == "alex_lado"
	var habla_jefe: bool = l.nombre == "JEFE"
	_jefe.modulate = Color.WHITE if habla_jefe else Color(0.6, 0.6, 0.68)
	_alex.modulate = Color(0.6, 0.6, 0.68) if habla_jefe else Color.WHITE


func _empezar() -> void:
	if Probar.activa:
		Probar.acabar()
		return
	get_tree().change_scene_to_file.call_deferred("res://escenas/trayecto.tscn")

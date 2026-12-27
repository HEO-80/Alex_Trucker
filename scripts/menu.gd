extends Control
## Menú principal.

# Márgenes del camión en menu.tscn, desde el borde de abajo
const CAMION_ARRIBA := -333.0
const CAMION_ABAJO := -50.0
const PASO_BOTON := 110.0
const PASO_JUNTOS := 101.0  ## Cuando hay siete

@onready var _interfaz: Control = $Interfaz
@onready var _jugar: TextureButton = $Interfaz/Jugar
@onready var _salir: TextureButton = $Interfaz/Salir
@onready var _camion: TextureRect = $Interfaz/Camion

var _humo := CPUParticles2D.new()
var _motor: AudioStreamPlayer
var _tiempo := 0.0


func _ready() -> void:
	Probar.salir()
	Ui.ajustar_a_zona_segura(_interfaz)
	Sonido.tocar("menu")
	_salir.visible = not OS.has_feature("web")
	var jugar: BaseButton = _jugar
	if not Guardado.lista().is_empty():
		_jugar.visible = false
		jugar = Ui.boton("CONTINUAR", 330)
		_interfaz.add_child(jugar)
	jugar.pressed.connect(_ir.bind("partidas"))
	_salir.pressed.connect(func() -> void: get_tree().quit())
	var botones: Array[BaseButton] = [jugar]
	var lista := [["CÓMO SE JUEGA", "como_se_juega", ""], ["ESTADÍSTICAS", "estadisticas", "icono_grafico"],
			["OPCIONES", "opciones", "icono_engranaje"], ["CRÉDITOS", "creditos", ""]]
	if load("res://scripts/retos.gd").hay():
		lista.insert(1, ["RETOS", "retos", "icono_trofeo"])
	for b in lista:
		var boton := Ui.boton(b[0], 330)
		if b[2] != "":
			boton.icon = load("res://assets/sprites/%s.png" % b[2])
			boton.add_theme_constant_override("icon_max_width", 44)
			boton.add_theme_constant_override("h_separation", 12)
		boton.pressed.connect(_ir.bind(b[1]))
		_interfaz.add_child(boton)
		botones.append(boton)
	if _salir.visible:
		botones.append(_salir)
	# En columna, a la derecha y centrados en vertical
	var paso := PASO_BOTON if botones.size() < 7 else PASO_JUNTOS
	for i in botones.size():
		var b := botones[i]
		b.set_anchors_preset(Control.PRESET_CENTER)
		b.offset_left = 290
		b.offset_right = 620
		b.offset_top = -botones.size() * paso / 2 + i * paso
		b.offset_bottom = b.offset_top + 98
		b.focus_entered.connect(func() -> void: b.self_modulate = Color(1.2, 1.2, 1.2))
		b.focus_exited.connect(func() -> void: b.self_modulate = Color.WHITE)
		b.mouse_entered.connect(b.grab_focus)
	if Probar.se_puede():
		var pruebas := Ui.boton("PRUEBAS", 200)
		pruebas.add_theme_font_size_override("font_size", 32)
		pruebas.pressed.connect(Probar.volver)
		_interfaz.add_child(pruebas)
		pruebas.position = Vector2(16, 12)
	_arrancar_camion()
	jugar.grab_focus()


func _ir(escena: String) -> void:
	get_tree().change_scene_to_file("res://escenas/%s.tscn" % escena)


## Rótulo con la cara de Alex y el título en la caja, y humo en el escape.
func _arrancar_camion() -> void:
	var cara := Ui.imagen("alex_cara_seguro", Vector2(142, 156))
	cara.position = Vector2(28, 22)
	_camion.add_child(cara)
	var rotulo := Ui.imagen("titulo", Vector2(290, 134))
	rotulo.position = Vector2(174, 34)
	_camion.add_child(rotulo)

	_humo.texture = load("res://assets/sprites/humo.png")
	_humo.position = Vector2(4, 246)
	_humo.amount = 14
	_humo.lifetime = 1.8
	_humo.preprocess = 1.8
	_humo.direction = Vector2(-1, -0.35)
	_humo.spread = 14
	_humo.gravity = Vector2(10, -45)
	_humo.initial_velocity_min = 45
	_humo.initial_velocity_max = 75
	_humo.scale_amount_min = 0.7
	_humo.scale_amount_max = 1.0
	var crece := Curve.new()
	crece.add_point(Vector2(0, 0.25))
	crece.add_point(Vector2(1, 1))
	_humo.scale_amount_curve = crece
	var color := Gradient.new()
	color.set_color(0, Color(1, 1, 1, 0.9))
	color.set_color(1, Color(1, 1, 1, 0))
	_humo.color_ramp = color
	_camion.add_child(_humo)

	_motor = Sonido.bucle(self, "motor_camion")
	_motor.pitch_scale = 0.75
	create_tween().tween_property(_motor, "volume_linear", 0.16, 1.5)


## El motor al ralentí hace temblar el camión.
func _process(delta: float) -> void:
	_tiempo += delta
	var y := 1.6 * sin(_tiempo * 34) + 0.6 * sin(_tiempo * 21)
	_camion.offset_top = CAMION_ARRIBA + y
	_camion.offset_bottom = CAMION_ABAJO + y

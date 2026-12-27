class_name CamionReparto
extends Node2D
## El camión de los trayectos. Gira de verdad, pero se dibuja con la vista más
## parecida a su dirección. La posición es el centro del camión en el suelo.

const RADIO := 32.0
const GIRO_PARADO := 0.4  # algo gira aunque esté parado, para salir de un borde
const LARGO := 58.0  # de su centro a los círculos de choque de delante y detrás
## Por octavos de vuelta desde la derecha: imagen, reflejada y altura del suelo en ella
const VISTAS := [
	["reparto_lado", false, 0.80], ["reparto_diagonal_abajo", false, 0.68],
	["reparto_abajo", false, 0.60], ["reparto_diagonal_abajo", true, 0.68],
	["reparto_lado", true, 0.80], ["reparto_diagonal_arriba", true, 0.66],
	["reparto_arriba", false, 0.59], ["reparto_diagonal_arriba", false, 0.66],
]

var carretera: Carretera
var rumbo := 0.0
var vel := 0.0
var manejo := 1.0  ## Cuánto obedece al volante. Menos de 1 con el móvil en la mano

var hielo := false  ## Derrapa: tarda en ir hacia donde mira
var agarre := Ajustes.HIELO_AGARRE:
	set(v):
		agarre = v * (Ajustes.DIRECCION_AGARRE if Partida.tiene("direccion") else 1.0)

var _marcha := INF  # hacia dónde se mueve de verdad, con hielo
var _nuevo := Partida.propio()  # el que le regala el jefe
var _direccion := Ajustes.DIRECCION_GIRO if Partida.tiene("direccion") else 1.0
var _frenos := Ajustes.FRENOS_FRENADA if Partida.tiene("frenos") else 1.0
var _dibujo := Sprite2D.new()
var _vista := -1


func _ready() -> void:
	_dibujo.scale = Palet.MEDIA_ESCALA
	_dibujo.centered = false
	add_child(_dibujo)
	dibujar()


## `gas`: va hacia `objetivo` (ángulo en pantalla). `atras`: frena y, parado, recula.
func conducir(gas: bool, freno: bool, atras: bool, objetivo: float, delta: float) -> void:
	var suelo := carretera.suelo_en(position)
	var maxima: float = {Carretera.Suelo.CALZADA: Ajustes.CAMION_VELOCIDAD, Carretera.Suelo.ARCEN: Ajustes.CAMION_VELOCIDAD_ARCEN,
		Carretera.Suelo.FUERA: Ajustes.CAMION_VELOCIDAD_HIERBA}[suelo]
	var frenada := Ajustes.CAMION_FRENADA * (Ajustes.HIELO_FRENADA if hielo else 1.0) * _frenos
	if freno:
		vel = move_toward(vel, 0, frenada * delta)
	elif atras:
		if vel > 0:
			vel = move_toward(vel, 0, frenada * delta)
		else:
			vel = move_toward(vel, -Ajustes.CAMION_MARCHA_ATRAS, Ajustes.CAMION_ACELERACION * delta)
	elif gas:
		vel = move_toward(vel, maxima, (Ajustes.CAMION_ACELERACION if vel < maxima else Ajustes.CAMION_FRENADA) * delta)
	else:
		vel = move_toward(vel, 0, Ajustes.CAMION_ROCE * delta)
	if vel > maxima:
		vel = move_toward(vel, maxima, Ajustes.CAMION_FRENADA * delta)

	if gas:
		var giro := clampf(angle_difference(rumbo, objetivo) * 5.0, -1, 1)
		rumbo = wrapf(rumbo + giro * giro_maximo() * delta, -PI, PI)

	# Se puede salir de la carretera, pero no del mapa
	var zona := carretera.limites()
	var hacia := rumbo
	if hielo:
		_marcha = rumbo if _marcha == INF or absf(vel) < 40 else lerp_angle(_marcha, rumbo, 1.0 - exp(-agarre * delta))
		hacia = _marcha
	position = (position + Vector2.from_angle(hacia) * vel * delta).clamp(zona.position, zona.end)
	dibujar()


## Radianes por segundo, girando a tope a esta velocidad.
func giro_maximo() -> float:
	return lerpf(Ajustes.CAMION_GIRO, Ajustes.CAMION_GIRO_RAPIDO, absf(vel) / Ajustes.CAMION_VELOCIDAD) * clampf(absf(vel) / 80.0, GIRO_PARADO, 1) * manejo * _direccion


func dibujar() -> void:
	var octavo := posmod(roundi(rumbo / (PI / 4)), 8)
	# Con un poco de margen, para que no parpadee entre dos vistas
	if _vista < 0 or absf(angle_difference(rumbo, _vista * PI / 4)) > PI / 8 + 0.07:
		_vista = octavo
	var v: Array = VISTAS[_vista]
	_dibujo.texture = load("res://assets/sprites/%s.png" % (v[0].replace("reparto", "nuevo") if _nuevo else v[0]))
	_dibujo.flip_h = v[1]
	var t := _dibujo.texture.get_size()
	_dibujo.offset = Vector2(-t.x / 2, -t.y * v[2])


## Se abren las puertas. La imagen es más ancha por detrás: casa por el morro.
func romper_carga() -> void:
	rumbo = 0
	_vista = 0
	dibujar()
	var antes := _dibujo.texture.get_size()
	_dibujo.texture = load("res://assets/sprites/reparto_accidente.png")
	_dibujo.offset.x = antes.x / 2 - _dibujo.texture.get_width()


func circulos() -> PackedVector2Array:
	var d := Vector2.from_angle(rumbo) * LARGO
	return PackedVector2Array([position - d, position, position + d])

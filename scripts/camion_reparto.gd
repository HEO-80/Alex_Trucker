class_name CamionReparto
extends Node2D
## El camión de los trayectos. Va siempre hacia donde apunta el morro y el morro solo lo
## mueve el jugador: nada lo lleva por el carril. La posición es su centro en el suelo.

const RADIO := 32.0
const LARGO := 58.0  # de su centro a los círculos de choque de delante y detrás
## Imagen, si va reflejada, altura del suelo en ella y el ángulo que se ve, en grados
const VISTAS := [
	["lado", false, 0.80, 0.0], ["diagonal_abajo", false, 0.68, 34.0],
	["abajo", false, 0.60, 90.0], ["diagonal_abajo", true, 0.68, 146.0],
	["lado", true, 0.80, 180.0], ["diagonal_arriba", true, 0.66, -146.0],
	["arriba", false, 0.59, -90.0], ["diagonal_arriba", false, 0.66, -34.0],
]

var carretera: Carretera
var rumbo := 0.0  ## Radianes. Libre: cualquier ángulo
var vel := 0.0
var volante := 0.0  ## -1 izquierda, 1 derecha
var manejo := 1.0  ## Cuánto obedece al volante. Menos de 1 con el móvil en la mano

var hielo := false  ## Derrapa: tarda en ir hacia donde mira
var agarre := Ajustes.HIELO_AGARRE:
	set(v):
		agarre = v * Ajustes.DIRECCION_AGARRE[Partida.pieza("direccion")]

var _marcha := INF  # hacia dónde se mueve de verdad, con hielo
var _nuevo := Partida.propio()  # el que le regala el jefe
var _radio: float = Ajustes.DIRECCION_RADIO[Partida.pieza("direccion")]
var _se_va: float = 0.0 if Partida.propio() else Ajustes.DIRECCION_SE_VA[Partida.pieza("direccion")]
var _frenos: float = Ajustes.FRENOS_FRENADA[Partida.pieza("frenos")]
var _motor: float = Ajustes.MOTOR_VELOCIDAD[Partida.pieza("motor")]
var _turbo: float = Ajustes.TURBO_ACELERA[Partida.pieza("turbo")]
var frenando := false  ## Con el freno pisado
# Lo que le deja la carga: lleno, y con cajas que pesan, le cuesta más todo
var _corre := Partida.lastre("corre")
var _acelera := Partida.lastre("acelera")
var _frena := Partida.lastre("frena")
var _gira := Partida.lastre("gira")
var _fino := Partida.camion_fino()  # ni da tirones ni tarda tanto en coger velocidad
var _tiron := 0.0  # segundos que le quedan al tirón de arrancar
var _parado := 0.0  # segundos parado con el freno puesto, antes de ir marcha atrás
var _dibujo: Vista
var _lado := 0.0  # hacia dónde está girando al dar la vuelta


func _ready() -> void:
	var lista: Array[Array] = []
	for v: Array in VISTAS:
		lista.append([load("res://assets/sprites/%s_%s.png" % ["nuevo" if _nuevo else "reparto", v[0]]), v[1], v[2], v[3]])
	_dibujo = Vista.new(lista)
	add_child(_dibujo)
	dibujar()


## Va hacia donde se apunta en la pantalla: lleva el morro hasta ese lado por el camino más
## corto, haciendo la curva. En cualquier ángulo. Lo largo que es `hacia`, de 0 a 1, es lo
## que se empuja la palanca: cuánto acelera. Cero: nadie pulsa, sigue como está y pierde velocidad.
## `gas`: con el dedo, la palanca solo dirige y acelera su botón. Sin palanca, va recto.
func apuntar(hacia: Vector2, freno: bool, delta: float, gas := hacia != Vector2.ZERO) -> void:
	var giro := 0.0
	var tope := INF
	if hacia != Vector2.ZERO:
		var falta := angle_difference(rumbo, hacia.angle())
		# Justo al contrario, los dos lados valen: sigue por el que empezó
		if absf(falta) > 2.8 and _lado != 0.0 and signf(falta) != _lado:
			falta = _lado * PI
		_lado = signf(falta)
		giro = clampf(falta * Ajustes.APUNTA_GIRO, -1, 1)
		# Si le falta mucho por girar, afloja: a tope la curva sería enorme
		tope = lerpf(velocidad_maxima(), Ajustes.APUNTA_VELOCIDAD, clampf((absf(falta) - 0.3) / 0.6, 0, 1))
		tope = minf(tope, velocidad_maxima() * minf(1.0, hacia.length()))
		if vel < 0.0:
			giro = -giro  # marcha atrás, el morro va al revés que el volante
	else:
		_lado = 0.0
	conducir(gas and not freno, false, freno, giro, delta, tope, hacia == Vector2.ZERO and not gas)


## `giro`: -1 izquierda, 1 derecha, siempre las del camión. `atras`: frena y, ya parado,
## va marcha atrás. `tope`: la velocidad que no pasa al girar. `suelto`: se puede ir solo.
func conducir(gas: bool, freno: bool, atras: bool, giro: float, delta: float, tope := INF, suelto := true) -> void:
	var maxima := velocidad_maxima()
	var corre := minf(maxima, tope)
	var frenada := Ajustes.CAMION_FRENADA * (Ajustes.HIELO_FRENADA if hielo else 1.0) * _frenos * _frena
	var acelera := Ajustes.CAMION_ACELERACION * (Ajustes.CAMION_FINO if _fino else 1.0) * _turbo * _acelera
	frenando = (freno or atras) and vel > 0
	if freno or (atras and vel > 0):
		vel = move_toward(vel, 0, frenada * delta)
		_parado = 0.0
	elif atras:
		_parado += delta
		if _parado > Ajustes.CAMION_ESPERA_ATRAS:
			vel = move_toward(vel, -Ajustes.CAMION_MARCHA_ATRAS, acelera * delta)
	elif gas:
		_parado = 0.0
		if absf(vel) < 2.0 and _tiron <= 0 and not _fino:
			_tiron = Ajustes.CAMION_TIRON
		if vel < corre:
			vel = move_toward(vel, corre, (frenada if vel < 0 else acelera * _fuerza_tiron()) * delta)
		elif vel <= maxima:
			vel = move_toward(vel, corre, Ajustes.APUNTA_AFLOJA * delta)
	else:
		_parado = 0.0
		vel = move_toward(vel, 0, Ajustes.CAMION_ROCE * delta)
	if vel > maxima:
		vel = move_toward(vel, maxima, Ajustes.CAMION_FRENA_HIERBA * delta)
	_tiron = maxf(0.0, _tiron - delta)

	giro = clampf(giro, -1, 1)
	volante = move_toward(volante, giro, Ajustes.CAMION_VOLANTE * (1.5 if absf(giro) < absf(volante) else 1.0) * delta)
	var gira := volante * giro_maximo() * signf(vel)
	if suelto and giro == 0.0 and volante == 0.0 and vel > 0:
		gira = Ajustes.CAMION_SE_VA * _se_va * vel / Ajustes.CAMION_VELOCIDAD
	rumbo = wrapf(rumbo + gira * delta, -PI, PI)

	# Se puede salir de la carretera, pero no del mapa
	var zona := carretera.limites()
	var hacia := rumbo
	if hielo:
		_marcha = rumbo if _marcha == INF or absf(vel) < 40 else lerp_angle(_marcha, rumbo, 1.0 - exp(-agarre * delta))
		hacia = _marcha
	position = (position + Vector2.from_angle(hacia) * vel * delta).clamp(zona.position, zona.end)
	dibujar()


## Al arrancar da un empujón, se queda y sigue.
func _fuerza_tiron() -> float:
	var va := 1.0 - _tiron / Ajustes.CAMION_TIRON
	return 1.0 if _tiron <= 0 else (2.4 if va < 0.35 else 0.1 if va < 0.75 else 1.2)


func velocidad_maxima() -> float:
	return Ajustes.CAMION_VELOCIDAD * _motor * _corre * _suelo()


## Lo que deja correr el suelo.
func _suelo() -> float:
	if not en_calzada():
		return Ajustes.CAMION_CAMPO
	return Ajustes.CAMION_TIERRA if carretera.en_tierra(position) else 1.0


func en_calzada() -> bool:
	return carretera.suelo_en(position) == Carretera.Suelo.CALZADA


## Radianes por segundo con el volante a tope, a esta velocidad. Parado no gira; despacio
## gira cerrado y rápido, más abierto.
func giro_maximo() -> float:
	var v := absf(vel)
	var radio := lerpf(Ajustes.CAMION_RADIO[0], Ajustes.CAMION_RADIO[1], pow(v / Ajustes.CAMION_VELOCIDAD, 1.5)) * _radio / _gira
	return v / radio * manejo


func dibujar() -> void:
	_dibujo.mirar(rumbo)
	var va := 1.0 - _tiron / Ajustes.CAMION_TIRON
	_dibujo.position = Vector2.from_angle(rumbo) * -sin(va * TAU) * 5.0 if _tiron > 0 else Vector2.ZERO


## Se abren las puertas.
func romper_carga() -> void:
	rumbo = 0
	dibujar()
	_dibujo.cambiar(load("res://assets/sprites/reparto_accidente.png"))


func circulos() -> PackedVector2Array:
	var d := Vector2.from_angle(rumbo) * LARGO
	return PackedVector2Array([position - d, position, position + d])

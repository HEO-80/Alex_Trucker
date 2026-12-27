class_name Patrulla
extends Node2D
## El coche de policía que persigue a Alex. Va suelto, no por un carril: sigue el rastro
## del camión y, cuando lo alcanza, lo adelanta y se le pone delante. En recta corre más
## que él, pero gira más abierto y por la hierba va despacio.

const RADIO := 24.0
const ACELERA := 170.0
const FRENA := 360.0

var rumbo := 0.0
var vel := 0.0
var parada := 0.0  ## Segundos que le quedan sin poder moverse

var _dibujo := Vista.de_trafico("policia")
var _rastro := PackedVector2Array()  # por dónde ha pasado el camión
var _delante := false  # ya había adelantado al camión
var _lado := -1.0
var _bloqueo := 0.0  # a qué velocidad va para frenarlo


func _ready() -> void:
	add_child(_dibujo)


func circulos() -> PackedVector2Array:
	var d := Vector2.from_angle(rumbo) * 34
	return PackedVector2Array([position - d, position + d])


func aturdir(segundos: float) -> void:
	parada = maxf(parada, segundos)


## `obstaculos`: coches y animales. A nadie se le atropella.
## `cierra`: ya le corta el paso. Antes solo va detrás, con la sirena.
func perseguir(camion: CamionReparto, obstaculos: PackedVector2Array, cierra: bool, delta: float) -> void:
	if _rastro.is_empty() or _rastro[-1].distance_to(camion.position) > 36:
		_rastro.append(camion.position)
	parada -= delta
	var d := position.distance_to(camion.position)
	var frente := Vector2.from_angle(camion.rumbo)
	var lado := frente.orthogonal()
	var va := (position - camion.position).dot(frente)
	var objetivo := camion.position
	var tope := Ajustes.POLICIA_VELOCIDAD
	if d > 280:
		# Lejos: por donde ha pasado el camión, así no se sale de la carretera
		tope = Ajustes.POLICIA_VELOCIDAD_LEJOS if d > Ajustes.POLICIA_PIERDE else tope
		var cerca := 0
		for i in _rastro.size():
			if _rastro[i].distance_to(position) <= _rastro[cerca].distance_to(position):
				cerca = i
		if _rastro[cerca].distance_to(position) < 260:
			objetivo = _rastro[mini(cerca + 3, _rastro.size() - 1)]
		_delante = false
	elif not cierra:
		objetivo = camion.position - frente * 60
		if d < 210 or va > 0:
			tope = maxf(0.0, camion.vel * (0.6 if va > 0 else 1.0) - 10.0)
	elif va < 130:
		if _delante and va < 0:
			aturdir(Ajustes.POLICIA_DESPISTE)  # la ha esquivado
			_delante = false
		if absf((position - camion.position).dot(lado)) > 30:
			_lado = signf((position - camion.position).dot(lado))
		objetivo = camion.position + frente * (va + 150) + lado * _lado * 92
	else:
		# Delante: se mete en su sitio y frena
		if not _delante:
			_bloqueo = camion.vel * 0.75
		_delante = true
		_bloqueo = maxf(30.0, _bloqueo - 45.0 * delta)
		objetivo = camion.position + frente * (va + 130)
		tope = _bloqueo if va < 330 else camion.vel
	for o in obstaculos:
		if (o - position).dot(Vector2.from_angle(rumbo)) > 0 and o.distance_to(position) < 120:
			objetivo += (position - o).normalized() * 160
			tope = minf(tope, 130)
	if parada > 0:
		tope = 0
	if camion.carretera.suelo_en(position) != Carretera.Suelo.CALZADA:
		tope = minf(tope, Ajustes.POLICIA_CAMPO)
	var giro := angle_difference(rumbo, (objetivo - position).angle())
	if absf(giro) > 1.0:
		tope = minf(tope, 130)
	rumbo = wrapf(rumbo + clampf(giro * 5, -1, 1) * giro_maximo() * delta, -PI, PI)
	vel = move_toward(vel, tope, (ACELERA if tope > vel else FRENA) * delta)
	position += Vector2.from_angle(rumbo) * vel * delta
	dibujar()


## Radianes por segundo a esta velocidad.
func giro_maximo() -> float:
	return vel / lerpf(Ajustes.POLICIA_RADIO[0], Ajustes.POLICIA_RADIO[1], vel / Ajustes.POLICIA_VELOCIDAD)


## Con las luces encendidas: el coche se tiñe de azul y de rojo.
func dibujar() -> void:
	_dibujo.mirar(rumbo)
	_dibujo.modulate = Color(0.8, 0.9, 1.5) if Time.get_ticks_msec() % 400 < 200 else Color(1.3, 0.92, 0.92)

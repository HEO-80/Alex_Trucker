class_name Coche
extends Node2D
## Un vehículo de tráfico que sigue la línea de su carril y frena si tiene algo delante.

const RADIO := 24.0
const FRENADA := 300.0
const ACELERACION := 90.0

var numero := 0  ## Su puesto en el tráfico del viaje
var linea: Curve2D
var recorrido := 0.0
var velocidad := 150.0
var vel := 0.0
var espera := 0.0  ## Segundos parado después de un golpe

var atasco := 0.0  ## Segundos que puede recular después de un golpe, para dejar sitio
var ida := true  ## Va en el sentido del camión

var lateral := 0.0  ## Px a la izquierda de su carril. Solo los rivales
var cierra := -1.0  ## Segundos que lleva cerrando el paso un rival. -1: espera a que llegue el camión

var _tipo := ""
var _dibujo := Sprite2D.new()


static func crear(tipo: String, p_linea: Curve2D, donde: float, p_velocidad: float) -> Coche:
	var c := Coche.new()
	c._tipo = tipo
	c.linea = p_linea
	c.recorrido = donde
	c.velocidad = p_velocidad
	c.vel = p_velocidad
	c.position = p_linea.sample_baked(donde)
	return c


func _ready() -> void:
	_dibujo.scale = Palet.MEDIA_ESCALA
	_dibujo.centered = false
	add_child(_dibujo)
	_dibujar()


func es_policia() -> bool:
	return _tipo == "policia"


func es_rival() -> bool:
	return _tipo == "rival"


func rumbo() -> Vector2:
	return (linea.sample_baked(recorrido + 14) - linea.sample_baked(recorrido - 14)).normalized()


func circulos() -> PackedVector2Array:
	var d := rumbo() * 34
	return PackedVector2Array([position - d, position + d])


## Devuelve false cuando se acaba su camino.
func avanzar(paso_libre: bool, delta: float) -> bool:
	espera = maxf(espera - delta, 0)
	var objetivo := velocidad if paso_libre and espera <= 0 else 0.0
	vel = move_toward(vel, objetivo, (ACELERACION if objetivo > vel else FRENADA) * delta)
	recorrido += vel * delta
	if atasco > 0 and espera <= 0:
		atasco -= delta
		if not paso_libre:
			recorrido = maxf(recorrido - 70 * delta, 0)
	position = linea.sample_baked(recorrido) - rumbo().orthogonal() * lateral
	_dibujar()
	return recorrido < linea.get_baked_length() - 20


## Lo deja en otro punto de su carril.
func poner_en(donde: float, p_vel: float) -> void:
	recorrido = donde
	vel = p_vel
	position = linea.sample_baked(donde)
	_dibujar()


func _dibujar() -> void:
	var d := rumbo()
	var vista := "lado"
	var suelo := 0.78
	if absf(d.y) > absf(d.x):
		vista = "arriba" if d.y < 0 else "abajo"
		suelo = 0.6
	_dibujo.texture = load("res://assets/sprites/trafico_%s_%s.png" % [_tipo, vista])
	_dibujo.flip_h = vista == "lado" and d.x < 0
	var t := _dibujo.texture.get_size()
	_dibujo.offset = Vector2(-t.x / 2, -t.y * suelo)

class_name Cuadricula
extends RefCounted
## El suelo de un camión visto por detrás: una cuadrícula en perspectiva, más estrecha
## al fondo. Pasa de casillas a píxeles.

var x: float  ## Centro del camión
var juntas: Array  ## Altura de las juntas de las chapas, del fondo a la puerta
var mitad_fondo: float  ## Medio ancho del suelo
var mitad_puerta: float


func _init(p_x: float, p_juntas: Array, p_fondo: float, p_puerta: float) -> void:
	x = p_x
	juntas = p_juntas
	mitad_fondo = p_fondo
	mitad_puerta = p_puerta


func fondo() -> float:
	return juntas[0]


func puerta() -> float:
	return juntas[-1]


func mitad(y: float) -> float:
	return lerpf(mitad_fondo, mitad_puerta, clampf(inverse_lerp(fondo(), puerta(), y), 0, 1))


## Altura en pantalla de una línea de la cuadrícula (0: fondo).
func y_de_fila(fila: float) -> float:
	var tramos := juntas.size() - 1
	var t := clampf(fila / Ajustes.CAMION_FILAS * tramos, 0, tramos)
	var i := mini(int(t), tramos - 1)
	return lerpf(juntas[i], juntas[i + 1], t - i)


func x_de_columna(columna: float, y: float) -> float:
	return x + (columna / Ajustes.CAMION_COLUMNAS * 2.0 - 1.0) * mitad(y)


func centro(c: Vector2i, tam: Vector2i) -> Vector2:
	var y := y_de_fila(c.y + tam.y / 2.0)
	return Vector2(x_de_columna(c.x + tam.x / 2.0, y), y)


## Las cosas se ven más pequeñas cuanto más al fondo.
func escala(y: float) -> float:
	return minf(1.0, mitad(y) / 84.0)

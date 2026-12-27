class_name MedidorCamion
extends Node2D
## Lo que aguanta la carga en la carretera, como el medidor de los palets. Va detrás del
## camión, para no tapar lo que viene.
## GIRO: la aguja es lo que tira la carga hacia un lado. Lo encendido es hasta donde
## llegaría girando a tope a esta velocidad: si ya se enciende el rojo, hay que ir más despacio.
## FRENO: se llena al frenar. En rojo, la carga se mueve.

const ANCHO := 132.0
const ALTO := 14.0
const TRAMOS := 22
const ROJO := 0.7  ## Desde qué parte de la barra se rompen cosas
const DETRAS := Vector2(165, 105)  ## Del centro del camión, según vaya de lado o de arriba abajo

var giro := 0.0  ## De -1 a 1
var alcance := 0.0  ## De 0 a 1
var freno := 0.0  ## De 0 a 1

var _sitio := Vector2.INF


func _ready() -> void:
	z_index = 40
	for t: Array in [["GIRO", -30.0], ["FRENO", 12.0]]:
		var l := Ui.texto(t[0], 17)
		l.position = Vector2(-60, t[1] - 4)
		l.size.x = 120
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)


## `tira`: px/s² hacia un lado. `frenada`: px/s perdidos en este frenazo.
func mover(camion: CamionReparto, tira: float, frenada: float, delta: float) -> void:
	giro = lerpf(giro, clampf(tira * ROJO / Partida.giro_suave(), -1, 1), 1.0 - exp(-10.0 * delta))
	alcance = clampf(camion.giro_maximo() * absf(camion.vel) * ROJO / Partida.giro_suave(), 0, 1)
	freno = lerpf(freno, clampf(frenada * ROJO / Partida.frenada_suave(), 0, 1), 1.0 - exp(-14.0 * delta))
	var va := -Vector2.from_angle(camion.rumbo) * DETRAS
	_sitio = va if _sitio == Vector2.INF else _sitio.lerp(va, 1.0 - exp(-5.0 * delta))
	position = (camion.position + _sitio).round()
	queue_redraw()


func _draw() -> void:
	var w := ANCHO / TRAMOS
	var arriba := Rect2(-ANCHO / 2, -8, ANCHO, ALTO)
	var abajo := Rect2(-ANCHO / 2, 34, ANCHO, ALTO)
	for r: Rect2 in [arriba, abajo]:
		draw_rect(r.grow(5), Ui.SOMBRA)
		draw_rect(r.grow(3), Color.WHITE)
	for i in TRAMOS:
		var lejos := absf((i + 0.5) / TRAMOS * 2.0 - 1.0)
		_tramo(arriba, i, w, lejos, lejos <= maxf(alcance, 0.05))
		var parte := (i + 0.5) / TRAMOS
		_tramo(abajo, i, w, parte, parte <= freno)
	var x := giro * ANCHO / 2
	for s: float in [-1.0, 1.0]:
		var punta := PackedVector2Array([Vector2(x, -1 + 2 * s), Vector2(x - 8, -1 + 13 * s), Vector2(x + 8, -1 + 13 * s)])
		draw_colored_polygon(punta, Color.WHITE)
		punta.append(punta[0])
		draw_polyline(punta, Ui.SOMBRA, 2.0)


func _tramo(r: Rect2, i: int, w: float, parte: float, encendido: bool) -> void:
	var color := Ui.VERDE.lerp(Ui.AMARILLO, clampf((parte - 0.3) / 0.3, 0, 1))
	if parte >= ROJO:
		color = Color("e0392b")
	draw_rect(Rect2(r.position.x + i * w, r.position.y, w + 0.5, ALTO), color if encendido else color.darkened(0.72))

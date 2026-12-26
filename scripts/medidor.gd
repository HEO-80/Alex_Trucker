class_name Medidor
extends Node2D
## Medidor de equilibrio que flota sobre la carga, como en docs/referencia_nivel1.jpg.

const ANCHO := 104.0
const ALTO := 16.0
const TRAMOS := 26

var valor := 0.0


func _ready() -> void:
	z_index = 60
	var t := Ui.texto("EQUILIBRIO", 17)
	t.position = Vector2(-60, -32)
	t.size.x = 120
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)


func mostrar(p_valor: float, donde: Vector2) -> void:
	visible = true
	valor = p_valor
	position = donde.round()
	queue_redraw()


func _draw() -> void:
	var r := Rect2(-ANCHO / 2, -ALTO / 2, ANCHO, ALTO)
	draw_rect(r.grow(5), Ui.SOMBRA)
	draw_rect(r.grow(3), Color.WHITE)
	var w := ANCHO / TRAMOS
	for i in TRAMOS:
		var lejos := absf((i + 0.5) / TRAMOS * 2.0 - 1.0)
		var color := Ui.VERDE.lerp(Ui.AMARILLO, clampf(lejos / 0.5, 0, 1)).lerp(Color("e0392b"), clampf((lejos - 0.5) / 0.35, 0, 1))
		draw_rect(Rect2(r.position.x + i * w, r.position.y, w + 0.5, ALTO), color)
	var x := clampf(valor / 100.0, -1, 1) * ANCHO / 2
	for s: float in [-1.0, 1.0]:
		var punta := PackedVector2Array([Vector2(x, 2 * s), Vector2(x - 8, 14 * s), Vector2(x + 8, 14 * s)])
		draw_colored_polygon(punta, Color.WHITE)
		punta.append(punta[0])
		draw_polyline(punta, Ui.SOMBRA, 2.0)

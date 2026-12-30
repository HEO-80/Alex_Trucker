class_name Medidor
extends Node2D
## Medidor de equilibrio que flota sobre la carga, como en docs/referencia_nivel1.jpg.

const ANCHO := 104.0
const ALTO := 16.0
const TRAMOS := 26
const AVISA := 25.0  ## Desde aquí se enciende la tecla del lado que endereza

var valor := 0.0

var _teclas: Array[Control] = []  # con qué se endereza, a cada lado


func _ready() -> void:
	z_index = 60
	var t := Ui.texto("EQUILIBRIO", 17)
	t.position = Vector2(-60, -32)
	t.size.x = 120
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)
	for accion: String in ["inclinar_izquierda", "inclinar_derecha"]:
		var k := Ayuda._tecla("Q")
		k.custom_minimum_size = Vector2(44, 40)
		add_child(k)
		k.set_meta("accion", accion)
		_teclas.append(k)


func mostrar(p_valor: float, donde: Vector2) -> void:
	visible = true
	valor = p_valor
	position = donde.round()
	for i in 2:
		var k := _teclas[i]
		k.visible = not Ui.tactil
		k.get_child(0).text = Mando.tecla(k.get_meta("accion"))
		k.reset_size()
		k.position = Vector2(-ANCHO / 2 - 10 - k.size.x if i == 0 else ANCHO / 2 + 10, -k.size.y / 2)
		var toca := valor > AVISA if i == 0 else valor < -AVISA
		k.modulate = Color(1.3, 1.3, 1.3) if toca else Color(1, 1, 1, 0.55)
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

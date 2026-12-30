class_name PlanoNave
extends Control
## El plano de la nave, en la pausa: las cuatro salas, los palets que hay en cada una y un
## punto donde está Alex.

const Nivel := preload("res://scripts/pantalla_1.gd")
const TAM := Vector2(430, 190)
const SITIOS := {Nave.MUELLE: Rect2(120, 4, 190, 96), Nave.ANTESALA: Rect2(4, 20, 110, 64), Nave.MAQUINAS: Rect2(316, 20, 110, 64), Nave.MEDIANO: Rect2(90, 108, 250, 78)}
## El suelo de cada sala, en px de la sala
const SUELOS := {Nave.MUELLE: Rect2(62, 0, 1156, 800), Nave.ANTESALA: Rect2(652, 762, 1384, 442), Nave.MAQUINAS: Rect2(81, 314, 1143, 406), Nave.MEDIANO: Rect2(11, 368, 1859, 668)}

var _nivel: Nivel


func _init(nivel: Nivel) -> void:
	_nivel = nivel
	custom_minimum_size = TAM
	size_flags_horizontal = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _en_plano(p: Vector2) -> Vector2:
	var s := Nave.sala_de(p)
	var suelo: Rect2 = SUELOS[s]
	var donde: Rect2 = SITIOS[s].grow(-5)
	return donde.position + ((p - Nave.origen(s) - suelo.position) / suelo.size).clampf(0, 1) * donde.size


func _draw() -> void:
	for s: int in SITIOS:
		var r: Rect2 = SITIOS[s]
		draw_rect(r, Color("2b3d55"))
		draw_rect(r, Color("a0c4dc"), false, 3)
	# Los pasos: un hueco en las paredes
	for h: Rect2 in [Rect2(111, 46, 12, 18), Rect2(307, 46, 12, 18), Rect2(150, 97, 24, 14), Rect2(256, 97, 24, 14)]:
		draw_rect(h, Color("2b3d55"))
	var letra := Ui.fuente()
	for s: int in SITIOS:
		var r: Rect2 = SITIOS[s]
		var nombre: String = ["MUELLE", "PEQUEÑO", "MÁQUINAS", "MEDIANO"][s]
		draw_string(letra, Vector2(r.position.x, r.get_center().y + 6), nombre, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(1, 1, 1, 0.55))
	for p in _nivel.palets + _nivel.quietos:
		if not _nivel.traspaleta.lleva(p):
			draw_rect(Rect2(_en_plano(p.position) - Vector2(4, 3), Vector2(8, 6)), Color("d9a05a"))
	for m: Traspaleta in _nivel._aparcadas.values():
		draw_rect(Rect2(_en_plano(m.position) - Vector2(5, 4), Vector2(10, 8)), Ui.AMARILLO)
	var alex := _en_plano(_nivel.traspaleta.position)
	draw_circle(alex, 8, Color.BLACK)
	draw_circle(alex, 6, Ui.ROJO)

class_name PanelSonido
extends CanvasLayer
## Volumen de música y de efectos, encima de la pausa o del recuento.

signal cerrado


func _ready() -> void:
	layer = 50
	var raiz := Control.new()
	add_child(raiz)
	Ui.ajustar_a_zona_segura(raiz)
	var c := Ui.cuadro(raiz, "SONIDO", [], [["VOLVER", _cerrar]], -1, false)
	var columna: Control = c.get_meta("columna")
	var musica := FilaVolumen.new("MÚSICA", "musica")
	var efectos := FilaVolumen.new("EFECTOS", "efectos")
	columna.add_child(musica)
	columna.move_child(musica, 1)
	columna.add_child(efectos)
	columna.move_child(efectos, 2)
	var volver: Control = c.get_meta("pie").get_child(0)
	FilaVolumen.enlazar([musica, efectos], volver, volver)


func _input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa") or evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cerrar()


func _cerrar() -> void:
	Guardado.guardar()
	cerrado.emit()
	queue_free()

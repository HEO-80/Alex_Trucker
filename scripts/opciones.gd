extends PantallaMenu
## Volumen de música y de efectos, y borrar partida.


var _btn_borrar: Button


func _ready() -> void:
	montar("OPCIONES")
	var columna := ventana("SONIDO Y PARTIDA", 860)
	var musica := FilaVolumen.new("MÚSICA", "musica")
	var efectos := FilaVolumen.new("EFECTOS", "efectos")
	columna.add_child(musica)
	columna.add_child(efectos)
	var pie := CenterContainer.new()
	var borrar := Ui.boton("BORRAR PARTIDA", 420)
	borrar.pressed.connect(func() -> void:
		abrir(Ui.confirmar(interfaz, "BORRAR PARTIDA", "¿Borrar la partida de %s?\nSe pierden el dinero, las compras y los puntos." % Guardado.leer("nombre"), _borrar)))
	borrar.disabled = Guardado.lista().is_empty()
	borrar.modulate.a = 0.4 if borrar.disabled else 1.0
	pie.add_child(borrar)
	_btn_borrar = borrar
	columna.add_child(pie)
	FilaVolumen.enlazar([musica, efectos], volver, borrar)
	musica.barra.grab_focus()


func _borrar() -> void:
	Guardado.borrar_partida()
	_btn_borrar.disabled = Guardado.lista().is_empty()
	_btn_borrar.modulate.a = 0.4 if _btn_borrar.disabled else 1.0
	abrir.call_deferred(Ui.avisar(interfaz, "BORRAR PARTIDA", "Partida borrada."))

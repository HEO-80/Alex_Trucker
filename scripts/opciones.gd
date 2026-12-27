extends PantallaMenu
## Volumen de música y de efectos, y borrar partida.


var _btn_borrar: Button
var _btn_ver: Button


func _ready() -> void:
	montar("OPCIONES")
	var columna := ventana("SONIDO Y PARTIDA", 860)
	var musica := FilaVolumen.new("MÚSICA", "musica")
	var efectos := FilaVolumen.new("EFECTOS", "efectos")
	columna.add_child(musica)
	columna.add_child(efectos)
	var pie := HBoxContainer.new()
	pie.alignment = BoxContainer.ALIGNMENT_CENTER
	pie.add_theme_constant_override("separation", 20)
	var ver := Ui.boton("VER EXPLICACIONES", 420)
	ver.pressed.connect(_ver_explicaciones)
	ver.disabled = Guardado.lista().is_empty()
	ver.modulate.a = 0.4 if ver.disabled else 1.0
	pie.add_child(ver)
	_btn_ver = ver
	var borrar := Ui.boton("BORRAR PARTIDA", 420)
	borrar.pressed.connect(func() -> void:
		abrir(Ui.confirmar(interfaz, "BORRAR PARTIDA", "¿Borrar la partida de %s?\nSe pierden el dinero, las compras y los puntos." % Guardado.leer("nombre"), _borrar)))
	borrar.disabled = Guardado.lista().is_empty()
	borrar.modulate.a = 0.4 if borrar.disabled else 1.0
	pie.add_child(borrar)
	_btn_borrar = borrar
	columna.add_child(pie)
	FilaVolumen.enlazar([musica, efectos], volver, ver if not ver.disabled else borrar)
	borrar.focus_neighbor_top = efectos.barra.get_path()
	musica.barra.grab_focus()


## Los carteles del almacén y la explicación del cobro, otra vez.
func _ver_explicaciones() -> void:
	Guardado.escribir("explicacion", 0.0, false)
	Guardado.escribir("cobro_explicado", false)
	abrir(Ui.avisar(interfaz, "EXPLICACIONES", "Saldrán otra vez la próxima vez que cargues el camión."))


func _borrar() -> void:
	Guardado.borrar_partida()
	_btn_borrar.disabled = Guardado.lista().is_empty()
	_btn_borrar.modulate.a = 0.4 if _btn_borrar.disabled else 1.0
	_btn_ver.disabled = _btn_borrar.disabled
	_btn_ver.modulate.a = _btn_borrar.modulate.a
	abrir.call_deferred(Ui.avisar(interfaz, "BORRAR PARTIDA", "Partida borrada."))

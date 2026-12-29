extends PantallaMenu
## Volumen de música y de efectos, y borrar partida.


var _btn_borrar: Button
var _btn_ver: Button
var _btn_maquina: Button
var _btn_conducir: Button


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
	if encima:
		pie.remove_child(borrar)  # con la partida abierta, no
	columna.add_child(pie)
	if Partida.tiene("contestador"):
		columna.add_theme_constant_override("separation", 4)  # para que quepa todo
		_btn_maquina = Ui.boton("", 420)
		_btn_maquina.icon = load("res://assets/sprites/contestador.png")
		_btn_maquina.add_theme_constant_override("icon_max_width", 56)
		_btn_maquina.pressed.connect(_cambiar_contestador)
		_btn_maquina.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		columna.add_child(_btn_maquina)
		_pintar_contestador()
	_btn_conducir = Ui.boton("", 700)
	_btn_conducir.pressed.connect(_cambiar_conducir)
	_btn_conducir.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(_btn_conducir)
	_pintar_conducir()
	FilaVolumen.enlazar([musica, efectos], volver, ver if not ver.disabled or encima else borrar)
	if not encima:
		borrar.focus_neighbor_top = efectos.barra.get_path()
	musica.barra.grab_focus()


## Los carteles del almacén y la explicación del cobro, otra vez.
func _ver_explicaciones() -> void:
	Guardado.escribir("explicacion", 0.0, false)
	Guardado.escribir("explicado", [], false)
	Guardado.escribir("jefe_explicado", false, false)
	Guardado.escribir("conducir_explicado", false, false)
	Guardado.escribir("policia_explicada", false, false)
	Guardado.escribir("cobro_explicado", false)
	abrir(Ui.avisar(interfaz, "EXPLICACIONES", "Saldrán otra vez en el próximo pedido."))


func _cambiar_conducir() -> void:
	Guardado.escribir("conducir", "volante" if Ayuda.apunta() else "apuntar")
	_pintar_conducir()


func _pintar_conducir() -> void:
	_btn_conducir.text = "CONDUCIR: " + ("HACIA DONDE APUNTO" if Ayuda.apunta() else "VOLANTE")


func _cambiar_contestador() -> void:
	Guardado.escribir("contestador_activo", not Guardado.leer("contestador_activo"))
	_pintar_contestador()


func _pintar_contestador() -> void:
	_btn_maquina.text = "CONTESTADOR: " + ("SÍ" if Guardado.leer("contestador_activo") else "NO")


func _borrar() -> void:
	if _btn_maquina:
		_btn_maquina.queue_free()
		_btn_maquina = null
	Guardado.borrar_partida()
	_btn_borrar.disabled = Guardado.lista().is_empty()
	_btn_borrar.modulate.a = 0.4 if _btn_borrar.disabled else 1.0
	_btn_ver.disabled = _btn_borrar.disabled
	_btn_ver.modulate.a = _btn_borrar.modulate.a
	abrir.call_deferred(Ui.avisar(interfaz, "BORRAR PARTIDA", "Partida borrada."))

extends PantallaMenu
## Lo acumulado en la partida.


var _btn_tiempos: Button
var _lo_demas: Control
var _tiempos: Control


func _ready() -> void:
	montar("ESTADÍSTICAS")
	_btn_tiempos = Ui.boton("TIEMPOS", 240)
	_btn_tiempos.pressed.connect(_cambiar)
	interfaz.add_child(_btn_tiempos)
	_btn_tiempos.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_btn_tiempos.offset_left = -260
	_btn_tiempos.offset_right = -20
	_btn_tiempos.offset_top = 10
	_btn_tiempos.offset_bottom = 106
	Ui.encerrar_foco([volver, _btn_tiempos] as Array[Control])
	var columna := GridContainer.new()
	columna.columns = 2
	columna.add_theme_constant_override("h_separation", 44)
	columna.add_theme_constant_override("v_separation", 14)
	var v := ventana(Guardado.leer("nombre"), 1180)
	v.add_child(columna)
	_lo_demas = v.get_parent().get_parent()
	var mejor: float = Guardado.leer("mejor_ritmo")
	for f in [
		["tienda_camion", "Pedidos entregados", str(int(Guardado.leer("pedido")) - 1)],
		["icono_monedas", "Dinero ganado", Ui.euros(Guardado.leer("dinero_ganado"))],
		["icono_factura", "Deuda", Ui.euros(Guardado.leer("deuda"))],
		["estrella", "Puntos", str(int(Guardado.leer("puntos")))],
		["icono_trofeo", "Méritos", "%d  (nivel %d, +%d %%)" % [Guardado.leer("meritos"), Partida.nivel() + 1, Partida.tanto_por_ciento()]],
		["cajas_enflejadas", "Equilibrio", "%d  (%s)" % [Guardado.leer("equilibrio"), "de uno en uno" if Partida.juntos() == 1 else "%d con el toro" % Partida.juntos()]],
		["icono_tiempo", "Mejor tiempo por palet", "%.1f s" % mejor if mejor > 0 else "-"],
		["tienda_carton", "Palets cargados", str(int(Guardado.leer("palets_cargados")))],
		["icono_caja_rota", "Cajas rotas", str(int(Guardado.leer("cajas_rotas")))],
		["caja", "Récord de la torre", " / ".join(Guardado.leer("record_torre").values().map(func(n: float) -> String: return str(int(n))))],
		["icono_coger", "Llamadas cogidas", str(int(Guardado.leer("llamadas_cogidas")))],
		["multa", "Multas", str(int(Guardado.leer("multas")))],
		["icono_factura", "Dinero en multas", Ui.euros(Guardado.leer("dinero_multas"))],
		["cara_policia", "Fugas de la policía", str(int(Guardado.leer("fugas")))],
		["cara_novia", "Novia", ""],
		["cara_amigo", "Amigos", "No llaman" if Guardado.leer("amigo_ignorado") >= Ajustes.AMIGO_AGUANTA else "Bien"],
	]:
		var fila := Ui.fila(f[0], f[1], f[2], 25)
		fila.custom_minimum_size.x = 545
		columna.add_child(fila)
		if f[0] == "cara_novia":
			var corazones := HBoxContainer.new()
			Telefono.pintar_corazones(corazones, 36)
			fila.add_child(corazones)


## Entre lo acumulado y lo que se tarda en cada cosa.
func _cambiar() -> void:
	if _tiempos == null:
		_montar_tiempos()
		_tiempos.visible = false
	_tiempos.visible = not _tiempos.visible
	_lo_demas.visible = not _tiempos.visible
	_btn_tiempos.text = "PARTIDA" if _tiempos.visible else "TIEMPOS"


## De todas las partidas, para ajustar el tiempo que da el juego.
func _montar_tiempos() -> void:
	var v := ventana("LO QUE TARDAS", 1180)
	_tiempos = v.get_parent().get_parent()
	var tabla := GridContainer.new()
	tabla.columns = 6
	tabla.add_theme_constant_override("h_separation", 34)
	tabla.add_theme_constant_override("v_separation", 1)
	v.add_child(tabla)
	var filas := Tiempos.resumen()
	if filas.is_empty():
		tabla.columns = 1
		tabla.add_child(Ui.texto("Todavía no hay ninguno. Juega y vuelve.", 26))
		return
	var s := func(x: float) -> String: return "-" if x <= 0 else "%d s" % roundi(x)
	_fila_tiempos(tabla, ["", "Veces", "Mejor", "Media", "Última", "Te dan"], Ui.AMARILLO)
	for f: Array in filas.slice(0, 17):
		_fila_tiempos(tabla, [f[0], str(f[1]), s.call(f[2]), s.call(f[3]), s.call(f[4]), s.call(f[5])], Color.WHITE)


func _fila_tiempos(tabla: Control, textos: Array, color: Color) -> void:
	for i in textos.size():
		var t := Ui.texto(textos[i], 20, color)
		if i:
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			t.custom_minimum_size.x = 95
		else:
			t.custom_minimum_size.x = 420
		tabla.add_child(t)

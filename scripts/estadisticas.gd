extends PantallaMenu
## Lo acumulado en la partida.


func _ready() -> void:
	montar("ESTADÍSTICAS")
	var columna := GridContainer.new()
	columna.columns = 2
	columna.add_theme_constant_override("h_separation", 44)
	columna.add_theme_constant_override("v_separation", 14)
	ventana(Guardado.leer("nombre"), 1180).add_child(columna)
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

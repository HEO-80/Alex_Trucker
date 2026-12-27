extends PantallaMenu
## Lo acumulado en la partida.


func _ready() -> void:
	montar("ESTADÍSTICAS")
	var columna := ventana(Guardado.leer("nombre"), 760)
	var mejor: float = Guardado.leer("mejor_ritmo")
	for f in [
		["tienda_camion", "Pedidos entregados", str(int(Guardado.leer("pedido")) - 1)],
		["icono_monedas", "Dinero ganado", Ui.euros(Guardado.leer("dinero_ganado"))],
		["icono_factura", "Deuda", Ui.euros(Guardado.leer("deuda"))],
		["estrella", "Puntos", str(int(Guardado.leer("puntos")))],
		["icono_trofeo", "Méritos", "%d  (nivel %d, +%d %%)" % [Guardado.leer("meritos"), Partida.nivel() + 1, Partida.tanto_por_ciento()]],
		["icono_tiempo", "Mejor tiempo por palet", "%.1f s" % mejor if mejor > 0 else "-"],
		["tienda_carton", "Palets cargados", str(int(Guardado.leer("palets_cargados")))],
		["icono_caja_rota", "Cajas rotas", str(int(Guardado.leer("cajas_rotas")))],
	]:
		columna.add_child(Ui.fila(f[0], f[1], f[2], 28))

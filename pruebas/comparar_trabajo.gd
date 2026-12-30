extends Node
## Los trabajos del almacén, con el bot torpe: cuánto tarda y cuánto tiempo hay.
## godot --headless --fixed-fps 60 --path . res://pruebas/comparar_trabajo.tscn -- cual=guardar semilla=1 toro=0 pedido=6

func _ready() -> void:
	var a := {"cual": "descargar", "semilla": "1", "toro": "0", "pedido": "6", "palets": "4", "diario": "0", "propio": "0"}
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	await get_tree().process_frame
	Guardado.ruta = "user://trabajo_%s_%s_%s.json" % [a.cual, a.semilla, a.toro]
	Ayuda.automatica = false
	Guardado.nueva_partida("BOT")
	Guardado._bloqueado = true
	var sala := Nave.MEDIANO if a.cual == "preparar" else Nave.ANTESALA
	var hay := []
	for i in int(a.palets) if a.cual in ["guardar", "preparar"] else 0:
		hay.append(Existencias.nueva("estandar", sala, i))
	for d: Array in [["pedido", float(a.pedido)], ["fase", "carga"], ["semilla", float(a.semilla)], ["explicacion", 4.0], ["film_explicado", true], ["tienda_presentada", true],
			["explicado", ["almacen", "camiones", "antesala", "maquinas", "electrica", "no_cabe"]], ["compras", [[], ["toro_agil"], ["electrica"]][int(a.toro)]], ["existencias", hay],
			["corto", {"pedido": float(a.pedido), "cual": a.cual, "hecho": false, "previo": "", "paso": "descargar"}]]:
		Guardado.escribir(d[0], d[1])
	if a.propio == "1":
		Guardado.escribir("almacen", "pequeno")
	print("propio: ", Partida.propio())
	var e: Node2D = load("res://escenas/trabajo.tscn").instantiate()
	add_child(e)
	await get_tree().physics_frame
	var bot := BotMuelle.new(e, false, int(a.semilla))
	add_child(bot)
	bot.diario = a.diario == "1"
	await bot.jugar()
	print("RESULTADO %s, pedido %s, semilla %s%s: %d s de %d, %d de %d, perdidos %d, %d atascos. Quedan %s" % [a.cual, a.pedido, a.semilla, ["", " con toro", " con eléctrica"][int(a.toro)], roundi(e.tiempo_total - e.tiempo), roundi(e.tiempo_total),
		e.palets_cargados(), e.por_cargar(), e.perdidos, bot.atascos, Existencias.todas().map(func(x: Dictionary) -> Array: return [int(x.s), int(x.i)])])
	get_tree().quit()

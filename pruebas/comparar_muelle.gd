extends Node
## El mismo muelle lleno, con el bot torpe, dejándolo todo en el muelle o apartando palets.
## Con pedido=N, juega la carga de ese pedido normal; con vaciar=1, con un camión que vaciar antes; con descarga=1, donde el cliente.
## godot --headless --fixed-fps 60 --path . res://pruebas/comparar_muelle.tscn -- vuelta=1 aparta=1 semilla=3 toro=0

func _ready() -> void:
	var a := {"vuelta": 0, "aparta": 0, "semilla": 1, "toro": 0}
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = int(x.get_slice("=", 1))
	await get_tree().process_frame
	Guardado.ruta = "user://comparar_%d_%d_%d_%d.json" % [a.vuelta, a.aparta, a.semilla, a.toro]
	Ayuda.automatica = false
	Guardado.nueva_partida("BOT")
	Guardado._bloqueado = true
	Guardado.escribir("juegos_semilla", 5.0)
	if a.toro:
		Guardado.escribir("compras", ["toro_agil"] if a.toro == 1 else ["electrica"])
	var n := 2
	while Vueltas.juego(n) != "muelle" or Vueltas.vuelta(n) != a.vuelta:
		n += 1
	n = a.get("pedido", n)
	if a.has("pedido"):  # sin minijuego corto delante
		Guardado.ruta = "user://comparar_p%d_%d_%d.json" % [n, a.semilla, a.toro]
		Guardado.escribir("corto", {"pedido": float(n), "cual": "camion" if a.get("vaciar", 0) else "", "hecho": true, "previo": ""})
	for d: Array in [["pedido", float(n)], ["fase", "carga"], ["semilla", float(a.semilla)], ["suelo_pedido", float(n - 1)], ["suelo_semilla", float(a.semilla)],
			["explicacion", 4.0], ["film_explicado", true], ["explicado", ["almacen", "camiones", "antesala", "maquinas", "no_cabe", "usa_traspaleta", "usa_electrica", "carga_alta_teclado", "carga_alta_palanca"]], ["antesala_explicada", true], ["tienda_presentada", true]]:
		Guardado.escribir(d[0], d[1])
	if a.get("descarga", 0):  # donde el cliente
		Guardado.escribir("fase", "descarga")
		var carga := []
		for t: TipoPalet in Pedido.palets(n, a.semilla, false):
			@warning_ignore("integer_division")
			carga.append([String(t.id), carga.size() % 2 * 2, carga.size() / 2, 0, true, 0, false, false])
		Guardado.escribir("carga", carga)
	var e: Node2D = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(e)
	await get_tree().physics_frame
	var limite: float = e.tiempo_total
	var bot := BotMuelle.new(e, a.aparta == 1, a.semilla)
	add_child(bot)
	bot.teclas = a.get("teclas", 0)
	bot.diario = a.get("diario", 0) == 1
	await bot.jugar()
	var c: Camiones = e.camiones
	if a.has("pedido"):
		var lleva: Palet = e.traspaleta.palet
		if lleva:  # se ha quedado con uno en la horquilla
			print("LLEVA %s, girado %s, puerta %d, casilla %s, maq %s %s, dentro %s" % [lleva.tipo.id, lleva.girado, e.puerta_que_conviene(), e.casilla_que_conviene(lleva, 1), e.traspaleta.position, e.traspaleta.dir,
				e.palets.filter(func(p: Palet) -> bool: return p != lleva).map(func(p: Palet) -> Array: return [p.casilla, p.casillas(), p.position.round()])])
		print("RESULTADO pedido %d (%s, fase %s, perdidos %d), semilla %d%s: %d s de %d, cargados %d de %d, %d atascos, %d caídas" % [n, Vueltas.juego(n), Guardado.leer("fase"), e.perdidos, a.semilla, (" con toro" if a.toro else "") + ["", " con teclado y C", " con teclado sin C"][a.get("teclas", 0)],
			roundi(limite - e.tiempo), roundi(limite), e.palets_cargados(), e.por_cargar(), bot.atascos, Guardado.leer("pedido_caidas")])
		if e.estado != e.Estado.JUGANDO and e.tiempo > 1.0 and Guardado.leer("fase") == "carga":
			print("  acabó antes: ", e.estado, " ", Guardado.leer("explicado"), " ", e._panel, " ", e.traspaleta.position, " ", e.find_children("*", "Dialogo", true, false).map(func(d: Node) -> Array: return d._lineas if "_lineas" in d else []))
		get_tree().quit()
		return
	print("fase %s, perdidos %d, cargados %d de %d, por venir %s, fase %s, muelle %s" % [e.estado, e.perdidos, e.palets_cargados(), e.por_cargar(), c.por_venir, c.fase, e.muelle])
	print("  casi lleno %d s. Al perder diría: %s" % [roundi(e._segundos_lleno), e._por_que().replace("\n", " ")])
	print("RESULTADO vuelta %d, %s, semilla %d%s: %d s de %d, listo %s, camiones %d hechos y %d idos, %d apartados, %d s parado, %d atascos, %d caídas" % [a.vuelta + 1, "APARTANDO" if a.aparta else "en el muelle", a.semilla, " con toro" if a.toro else "",
		roundi(limite - e.tiempo), roundi(limite), c.listo(), c.hechos, c.idos, bot.viajes, bot.esperas / 60.0, bot.atascos, Guardado.leer("pedido_caidas")])
	get_tree().quit()

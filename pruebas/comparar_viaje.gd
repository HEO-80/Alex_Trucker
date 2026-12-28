extends Node
## Un viaje entero, sin tráfico, con un bot que va a tope o que afloja antes de las curvas. Dice
## cuántas cajas se rompen y si llega a tiempo.
## godot --headless --fixed-fps 60 --path . res://pruebas/comparar_viaje.tscn -- caja=metalica cuidado=1 pedido=2 semilla=1 flejes=0

func _ready() -> void:
	var a := {"caja": "carton", "cuidado": 0, "pedido": 2, "semilla": 1, "flejes": 0}
	for x in OS.get_cmdline_user_args():
		a[x.get_slice("=", 0)] = x.get_slice("=", 1) if x.begins_with("caja") else int(x.get_slice("=", 1))
	await get_tree().process_frame
	Guardado.ruta = "user://viaje_%s_%d_%d_%d_%d.json" % [a.caja, a.cuidado, a.pedido, a.semilla, a.flejes]
	Ayuda.automatica = false
	Guardado.nueva_partida("BOT")
	Guardado._bloqueado = true
	var carga := range(6).map(func(i: int) -> Array: return ["estandar", i % 2 * 2, i / 2, 0, i < a.flejes, 0, false, false, false])
	for d: Array in [["pedido", float(a.pedido)], ["fase", "viaje"], ["semilla", float(a.semilla)], ["explicacion", 4.0], ["caja", a.caja], ["carga", carga], ["conducir", "apuntar"]]:
		Guardado.escribir(d[0], d[1])
	seed(a.semilla)
	var e: Node = load("res://escenas/viaje.tscn").instantiate()
	add_child(e)
	await get_tree().physics_frame
	for accion in InputMap.get_actions():
		for x in InputMap.action_get_events(accion):
			if x is InputEventJoypadMotion or x is InputEventJoypadButton:
				InputMap.action_erase_event(accion, x)
	var da: float = e.tiempo
	var motivos := {}
	var antes := 0
	var fuera := 0
	var tics := 0
	while tics < 60 * 400 and is_instance_valid(e) and (e.estado == e.Estado.CONDUCIENDO or tics < 600):
		tics += 1
		for c in e.coches.duplicate():
			e.coches.erase(c)
			c.queue_free()
		e._cruces.clear()
		var s: float = e.recorrido
		var va: Vector2 = (e._ida.sample_baked(s + 110) - e.camion.position).normalized()
		var fuerza := 1.0
		if a.cuidado:
			for lejos: float in [60.0, 130.0, 210.0, 290.0]:
				if absf(angle_difference(e._direccion(s), e._direccion(s + lejos))) > 0.25:
					fuerza = 0.5
		for d: Array in [["derecha", va.x], ["izquierda", -va.x], ["abajo", va.y], ["arriba", -va.y]]:
			Input.action_press(d[0], maxf(0.0, d[1]) * fuerza)
		await get_tree().physics_frame
		fuera += int(not e.camion.en_calzada())
		if e.carga and e.carga.rotas > antes:
			if a.has("diario"):
				print("   ", e._que_duele, " en ", e.camion.position.round(), " vel ", roundi(e.camion.vel), " faltan ", roundi(e._s_accidente - s), " estado ", e.estado, " coches ", e.coches.map(func(c: Node2D) -> Vector2: return c.position.round()))
			var m: String = e._que_duele.get_slice("  ", 0)
			motivos[m] = motivos.get(m, 0) + e.carga.rotas - antes
			antes = e.carga.rotas
	print("RESULTADO %s, %s, pedido %d, semilla %d, %d con flejes: %d rotas %s, %d s de %d, faltan %d px, estado %d, %d s fuera" % [a.caja, "con cuidado" if a.cuidado else "a tope", a.pedido, a.semilla, a.flejes, antes, motivos, roundi(da - e.tiempo), roundi(da), e._s_accidente - e.recorrido, e.estado, fuera / 60.0])
	get_tree().quit()

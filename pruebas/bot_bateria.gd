class_name BotBateria
extends BotMuelle
## Cambia la batería del toro con los mismos mandos que el jugador: anda, usa y maniobra con la
## máquina que se le diga.


## Alex anda hasta ahí, rodeando lo que haya.
func andar(meta: Vector2, cerca := 8.0) -> bool:
	for vez in 5:
		if not e.a_pie():
			return false
		var c := _ruta(meta, cerca)
		for p: Vector2 in c:
			for i in 400:
				var d := p - _t().position
				if d.length() < 5.0:
					break
				await _tic(d.limit_length(30.0) / 30.0)
		await _frenar()
		if _t().position.distance_to(meta) <= cerca + 14.0:
			return true
		await _soltarse()
	return false


## Por casillas de 12 px, en 4 direcciones.
func _ruta(meta: Vector2, cerca: float) -> Array[Vector2]:
	const C := 12.0
	var t := _t()
	var desde := t.position
	var viene := {Vector2i.ZERO: Vector2i.ZERO}
	var cola: Array[Vector2i] = [Vector2i.ZERO]
	var fin := Vector2i.MAX
	var k := 0
	while k < cola.size() and k < 14000:
		var c := cola[k]
		k += 1
		if (desde + Vector2(c) * C).distance_to(meta) <= maxf(cerca, C * 0.75):
			fin = c
			break
		for d in DIRS:
			var s := c + d
			if not viene.has(s) and t._cabe_en(desde + Vector2(s) * C, d):
				viene[s] = c
				cola.append(s)
	var r: Array[Vector2] = []
	if fin == Vector2i.MAX:
		return r
	var va := Vector2i.ZERO
	while fin != Vector2i.ZERO:
		if fin - viene[fin] != va:  # en tramos rectos
			r.push_front(desde + Vector2(fin) * C)
			va = fin - viene[fin]
		fin = viene[fin]
	return r


## A pie, a otra sala por los pasos.
func ir_a_sala(cual: int) -> bool:
	for vez in 4:
		if e.sala == cual:
			return true
		var i := Nave.paso_hacia(e.sala, cual, _t().position)
		var va := Vector2(Nave.PASOS[i].lado)
		await andar(Nave.centro_paso(i) - va * 40.0, 30.0)
		var antes: int = e.sala
		for k in 120:
			if e.sala != antes:
				break
			await _tic(va)
		await _frenar()
	return e.sala == cual


## Anda hasta la máquina y se sube. `limite`: los segundos no se miran aquí.
func coger_maquina(id: String) -> bool:
	if e.maquina == id:
		return true
	if not e.a_pie():
		await _frenar()
		e._bajarse()
	var m: Traspaleta = e._aparcadas[id]
	if not await ir_a_sala(Nave.sala_de(m.position)):
		return false
	for d: Vector2 in [Vector2(-70, 0), Vector2(70, 0), Vector2(0, 50), Vector2(0, -50), Vector2(0, 80), Vector2(0, -80)]:
		if _t()._cabe_en(m.position + d, Vector2i.DOWN) and await andar(m.position + d, 14.0):
			if e._para_montar() == id:
				e._montarse()
				return e.maquina == id
	return false


func bajar() -> bool:
	await _frenar()
	e._bajarse()
	return e.a_pie()


func usar_en(sitio: Vector2, esperado: String) -> bool:
	if not await andar(sitio, 10.0) or esperado not in e._para_usar().get("texto", ""):
		_anota("no puede %s: %s" % [esperado, e._para_usar().get("texto", "")], [])
		return false
	e._usar()
	await _tic(Vector2.ZERO)
	return true


## Acerca la horquilla, en un eje, hasta dejarla a `px` de `sitio`.
func _arrimar(sitio: Vector2, eje: int) -> void:
	for i in 900:
		var falta := sitio[eje] - _t().punto_horquilla()[eje]
		if absf(falta) < 4.0 and _t().vel.length() < 6.0:
			return
		var m := Vector2.ZERO
		m[eje] = clampf(falta / 90.0, -0.7, 0.7)
		if absf(m[eje]) < 0.12:
			m[eje] = 0.0 if absf(falta) < 4.0 else 0.12 * signf(falta)
		await _tic(m)


## El cambio entero. `mal`: "" bien, "enchufada" sin desenchufar, "corta" sin llegar al fondo.
func cambiar(con: String, mal := "") -> bool:
	var b: Bateria = e.bateria
	var toro := Bateria.sitio_toro()
	var lado := toro + Vector2(62, -40)
	var ok := await usar_en(toro + Vector2(-58, 0), "APAGAR") and await usar_en(lado, "ABRIR")
	if mal != "enchufada":
		ok = ok and await usar_en(lado, "DESENCHUFAR")
	ok = ok and await coger_maquina(con)
	if not ok or not await _sacar(b.la_de_dentro()):
		if mal != "enchufada":
			return false
		await bajar()
		ok = await usar_en(lado, "DESENCHUFAR") and await coger_maquina(con) and await _sacar(b.la_de_dentro())
	var vieja := b.lleva()
	if not ok or vieja == null or not await _dejar(Bateria.sitio(1)):
		return false
	await bajar()
	ok = await usar_en(Bateria.sitio(1) + Vector2(0, 40), "ENCHUFARLA") and await usar_en(Bateria.sitio(0) + Vector2(0, 40), "DESENCHUFARLA")
	ok = ok and await coger_maquina(con)
	if not ok or not await _a_metas([[Bateria.sitio(0) + Vector2(0, _lejos()) - Vector2(0, _t()._punto(Vector2i.UP).y), Vector2i.UP]]):
		return false
	await _arrimar(Bateria.sitio(0), 1)
	await _pulsar()
	if b.lleva() == null or not await _meter(b, mal):
		return false
	await bajar()
	return await usar_en(lado, "ENCHUFAR") and await usar_en(lado, "CERRAR") and await usar_en(toro + Vector2(-58, 0), "ENCENDER")


## A cuánto de los cargadores se encara. El toro barato necesita más sitio para girar con la batería.
func _lejos() -> float:
	return 125.0 if _t() is ToroBarato else 90.0


func _delante_del_toro() -> bool:
	var p := Vector2i.LEFT
	return await _a_metas([[Bateria.dentro() + Vector2(110, 0) - _t()._punto(p), p]])


func _sacar(p: Palet) -> bool:
	if not await _delante_del_toro():
		return false
	await _arrimar(p.position, 0)
	await _pulsar()
	if e.bateria.lleva() != p:
		await _recular(70)
		return false
	await _recular(110)
	return true


func _dejar(sitio: Vector2) -> bool:
	if not await _a_metas([[sitio + Vector2(0, _lejos()) - _t()._punto(Vector2i.UP), Vector2i.UP]]):
		return false
	await _arrimar(sitio, 1)
	await _pulsar()
	await _recular(60)
	return e.bateria.lleva() == null


func _meter(b: Bateria, mal: String) -> bool:
	await _recular(90)
	if not await _delante_del_toro():
		return false
	await _arrimar(Bateria.dentro() + Vector2(36 if mal == "corta" else 0, 0), 0)
	await _pulsar()
	if mal == "corta":
		if b.cambio.encajada or b.cambio.fallos != 1:
			return false
		await _pulsar()
		await _arrimar(Bateria.dentro(), 0)
		await _pulsar()
	await _recular(60)
	return b.cambio.encajada

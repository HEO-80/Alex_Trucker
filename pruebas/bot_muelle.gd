class_name BotMuelle
extends Node
## Juega el muelle con los mismos mandos que el jugador, y es torpe: tarda medio segundo en
## reaccionar cada vez que cambia de dirección o de tarea, endereza la carga medio segundo tarde y
## de vez en cuando se va de lado y roza lo que haya. Busca el camino rodeando lo que estorba.

const PASO := 22.0
const REACCION := 0.5
const TORCERSE := 0.22  ## Probabilidad de irse de lado en cada tramo
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var e: Node2D
var aparta := false  ## Lleva lo que sobra a la antesala. Si no, lo deja en el muelle
var tics := 0
var atascos := 0
var viajes := 0  ## A la antesala
var esperas := 0  ## Tics sin nada que hacer o sin sitio
var teclas := 0  ## 1: solo teclado, con la C si lleva carga alta. 2: sin la C, parando antes de girar
var _azar := RandomNumberGenerator.new()
var _memoria: Array[float] = []


func _init(escena: Node2D, p_aparta: bool, semilla := 1) -> void:
	e = escena
	aparta = p_aparta
	_azar.seed = semilla


func _t() -> Traspaleta:
	return e.traspaleta


func sigue() -> bool:
	return is_instance_valid(e) and e.estado == Almacen.Estado.JUGANDO


func _tic(mando: Vector2) -> void:
	if teclas:
		_teclear(mando)
	else:
		e._arrastre = mando
	_memoria.append(_t().equilibrio if _t().palet else 0.0)
	var visto: float = _memoria.pop_front() if _memoria.size() > int(REACCION * 60) else 0.0
	if teclas:
		_tecla("inclinar_derecha", visto < -30)
		_tecla("inclinar_izquierda", visto > 30)
	else:
		e._inclinar_tactil = clampf(-visto / 70.0, -1, 1) if absf(visto) > 12.0 else 0.0
	tics += 1
	await e.get_tree().physics_frame
	if is_instance_valid(e):
		e._arrastre = Vector2.ZERO


func _alta() -> bool:
	return _t().palet != null and not _t().palet.tipo.placa and e._altura(_t().todos()) >= 2


func _tecla(accion: String, si: bool) -> void:
	if si:
		Input.action_press(accion)
	else:
		Input.action_release(accion)


## Las teclas de verdad: o se pulsan o no. Cerca del sitio se suelta y, ya despacio, a toques.
func _teclear(mando: Vector2) -> void:
	_tecla("despacio", teclas == 1 and _alta())
	for d: Array in [["derecha", mando.x], ["izquierda", -mando.x], ["abajo", mando.y], ["arriba", -mando.y]]:
		var cuanto: float = d[1]
		var va := _t().vel.dot({"derecha": Vector2.RIGHT, "izquierda": Vector2.LEFT, "abajo": Vector2.DOWN, "arriba": Vector2.UP}[d[0]])
		_tecla(d[0], cuanto >= 0.5 or (cuanto > 0.05 and va < 60.0 and tics % 12 < maxf(5, 12 * cuanto)))


func esperar(segundos := REACCION) -> void:
	for i in int(segundos * 60):
		if not sigue():
			return
		await _tic(Vector2.ZERO)


## Anda en un eje hasta ese punto. Falso si se atasca.
func _ir(eje: int, hasta: float) -> bool:
	if absf(hasta - _t().position[eje]) < 5.0:
		return true
	var sala: int = e.sala
	var torcido := 14 if _azar.randf() < TORCERSE else 0
	if teclas == 2 and _alta():
		torcido = 0  # sin la C, con carga alta no se gira en marcha
	if _t() is ToroBarato and e.sala == Nave.MAQUINAS:
		torcido = 0  # un toque de lado lo gira entero, y ahí se va con cuidado
	var lado := 1.0 if _azar.randf() < 0.5 else -1.0
	var parado := 0
	var prisa := 0.75 if _t().palet and not _t().palet.precintado else 1.0  # suelto, con cuidado
	if _t().palet and _t().palet.tipo.nada_encima:
		prisa = 0.8 if _t().palet.precintado else 0.6  # y con cajas altas, más
	for i in 1200:
		if not sigue() or e.sala != sala:
			return true
		var falta: float = hasta - _t().position[eje]
		if absf(falta) < 5.0:
			return true
		var m := Vector2.ZERO
		m[eje] = clampf(falta / (130.0 if teclas and e.con_toro else 60.0), -prisa, prisa)  # con teclas se suelta antes
		var flojo := 0.45 if _t() is ToroBarato and e.sala == Nave.MAQUINAS else 0.25  # marcha atrás, con menos ni se mueve
		if absf(m[eje]) < flojo:
			m[eje] = flojo * signf(falta)
		if torcido > 0 and i > 8:
			torcido -= 1
			m[1 - eje] = lado
		var antes: float = _t().position[eje]
		await _tic(m)
		parado = parado + 1 if absf(_t().position[eje] - antes) < 0.2 else 0
		if parado > 40:
			return false
	return false


func _frenar() -> void:
	for i in 60:
		if not sigue() or _t().vel.length() < 4.0:
			return
		await _tic(Vector2.ZERO)


## El camino hasta una de las metas [posición, dirección], por la sala en la que está.
func _camino(metas: Array) -> Array:
	var t := _t()
	var desde := t.position
	var cabe := {}
	var vale := func(c: Vector2i, d: int) -> bool:
		var k := Vector3i(c.x, c.y, d)
		if not cabe.has(k):
			cabe[k] = t._cabe_en(desde + Vector2(c) * PASO, DIRS[d])
		return cabe[k]
	var feos: Array = e.baches + e.huecos
	var malo := func(c: Vector2i) -> bool:
		var p := desde + Vector2(c) * PASO
		return e.sala == Nave.MUELLE and feos.any(func(h: Vector2) -> bool: return h.distance_to(p) < 70)
	var finales := {}
	for m: Array in metas:
		if t._cabe_en(m[0], m[1]):
			finales[Vector3i(roundi((m[0].x - desde.x) / PASO), roundi((m[0].y - desde.y) / PASO), DIRS.find(m[1]))] = m
	if finales.is_empty():
		return []
	var estrecho: bool = t is ToroBarato and e.sala == Nave.MAQUINAS
	var centro := Vector3i.ZERO
	centro = finales.keys()[0]
	var inicio := Vector3i(0, 0, DIRS.find(t.dir))
	var coste := {inicio: 0.0}
	var viene := {}
	var cubos := {0: [inicio]}  # por coste, en trozos: basta para esto
	var actual := 0
	var ultimo := 0
	while actual <= ultimo and coste.size() < 9000:
		if not cubos.has(actual) or cubos[actual].is_empty():
			actual += 1
			continue
		var n: Vector3i = cubos[actual].pop_back()
		if int(coste[n]) != actual:
			continue
		if finales.has(n):
			var pasos := [n]
			while viene.has(pasos[-1]):
				pasos.append(viene[pasos[-1]])
			pasos.reverse()
			# En tramos rectos
			var tramos := []
			for i in range(1, pasos.size()):
				if pasos[i].x == pasos[i - 1].x and pasos[i].y == pasos[i - 1].y:
					continue
				var p := desde + Vector2(pasos[i].x, pasos[i].y) * PASO
				var eje := 0 if pasos[i].x != pasos[i - 1].x else 1
				if tramos and tramos[-1][0] == eje and tramos[-1][2] == pasos[i].z:
					tramos[-1][1] = p[eje]
				else:
					tramos.append([eje, p[eje], pasos[i].z])
			return [tramos, finales[n]]
		for giro in (5 if estrecho else 4):
			var d: int = giro if giro < 4 else n.z
			var s := Vector3i(n.x, n.y, d) if d != n.z else Vector3i(n.x + DIRS[d].x, n.y + DIRS[d].y, d)
			if giro == 4:  # marcha atrás
				s = Vector3i(n.x - DIRS[d].x, n.y - DIRS[d].y, d)
			if not vale.call(Vector2i(s.x, s.y), d) or (estrecho and d != n.z and not _da_la_vuelta(desde + Vector2(n.x, n.y) * PASO, DIRS[n.z], DIRS[d])):
				continue
			var c: int = actual + (4 if d != n.z else 1 + int(giro == 4)) + (3 if malo.call(Vector2i(s.x, s.y)) else 0)
			if c < coste.get(s, 1 << 30):
				coste[s] = c
				viene[s] = n
				if not cubos.has(c):
					cubos[c] = []
				cubos[c].append(s)
				ultimo = maxi(ultimo, c)
	return []


## El toro barato, en la sala de máquinas, gira en el sitio antes de moverse.
func _encarar(d: Vector2i) -> void:
	if not (_t() is ToroBarato and e.sala == Nave.MAQUINAS):
		return
	if absf(angle_difference(_t().rumbo, Vector2(d).angle())) > 1.9:  # para dar la vuelta, primero a un lado
		await _encarar(Vector2i(-d.y, d.x) if _da_la_vuelta(_t().position, d, Vector2i(-d.y, d.x)) else Vector2i(d.y, -d.x))
	for k in 90:
		if absf(angle_difference(_t().rumbo, Vector2(d).angle())) < 0.02:
			return
		await _tic(Vector2(d) * 0.3)


## Si el toro barato cabe en todos los ángulos de ese cuarto de vuelta. Media vuelta de golpe no sabe.
func _da_la_vuelta(p: Vector2, de: Vector2i, a: Vector2i) -> bool:
	if de == -a:
		return false
	for k in range(1, 7):
		if not _t()._cabe_a(p, lerp_angle(Vector2(de).angle(), Vector2(a).angle(), k / 7.0)):
			return false
	return true


## Va a una de las metas, dentro de la sala, y se queda encarado.
func _a_metas(metas: Array) -> bool:
	var sala: int = e.sala
	for intento in 5:
		var c := _camino(metas)
		if c.is_empty():
			_anota("sin camino", metas)
			return false
		var bien := true
		for tramo: Array in c[0]:
			await esperar()
			await _encarar(DIRS[tramo[2]])
			bien = await _ir(tramo[0], tramo[1])
			if sigue() and e.sala != sala:  # ha cruzado un paso antes de tiempo: ese camino ya no vale
				await _frenar()
				return false
			if not bien or not sigue():
				break
		if not sigue():
			return false
		if bien:
			await _frenar()
			var meta: Array = c[1]
			var a_lo_largo := int(meta[1].x == 0)
			if _t() is ToroBarato and e.sala == Nave.MAQUINAS:  # primero de lado, y ya encarado no se tuerce
				await _ir(1 - a_lo_largo, meta[0][1 - a_lo_largo])
				await _frenar()
				await _encarar(meta[1])
				await _ir(a_lo_largo, meta[0][a_lo_largo])
			else:
				await _ir(0, meta[0].x)
				await _ir(1, meta[0].y)
			for k in 3:
				await _tic(Vector2(meta[1]) * (1.0 if teclas else 0.3))
			await _frenar()
			if e.sala != sala:
				return false
			if _t().dir == meta[1] and _t().position.distance_to(meta[0]) < 24:
				return true
		atascos += 1
		_anota("no encarado", [c[1]])
		await _soltarse()
	return false


## Atascado: prueba a apartarse un poco hacia cualquier lado.
func _soltarse() -> void:
	var d := Vector2.from_angle(_azar.randi() % 4 * PI / 2)
	for i in 25:
		if sigue():
			await _tic(d)
	await _frenar()


## Con `diario`, dice dónde se ha atascado.
var diario := false
func _anota(que: String, metas: Array) -> void:
	if diario:
		print("   %d s, %s en sala %d, %s mirando %s %s -> %s" % [tics / 60.0, que, e.sala, _t().position.round(), _t().dir, "con palet" if _t().palet else "vacío", metas.map(func(m: Array) -> String: return "%s %s" % [m[0].round(), m[1]])])


func _metas_de(sitio: Vector2) -> Array:
	return DIRS.map(func(d: Vector2i) -> Array: return [sitio - _t()._punto(d), d])


## Cambia de sala si hace falta, por el paso más cercano al que se llegue.
func a_sala(cual: int) -> bool:
	for vez in 6:
		if e.sala == cual:
			return true
		var i := Nave.paso_hacia(e.sala, cual, _t().position)
		var lado: Vector2i = Nave.PASOS[i].lado
		var delante := Nave.centro_paso(i) - Vector2(lado) * ((150.0 if _t().palet else 70.0) + (45.0 if e.con_toro else 0.0))
		var aqui: int = e.sala
		if not await _a_metas([[delante, lado]]):
			if e.sala == aqui:
				await _soltarse()
			continue
		await esperar()
		var antes: int = e.sala
		for k in 200:
			if e.sala != antes or not sigue():
				break
			await _tic(Vector2(lado))
		await _frenar()
	return e.sala == cual


func _pulsar() -> void:
	await esperar()
	if sigue():
		e._pulsar_accion()
		e._soltar_accion()
	await _tic(Vector2.ZERO)


func _recular(px: float) -> void:
	var desde := _t().position
	var atras := -Vector2(_t().dir)
	for i in 160:
		if not sigue() or _t().position.distance_to(desde) >= px:
			break
		await _tic(atras)
	await _frenar()


## En un camión, sale marcha atrás hasta la rampa.
func _salir_del_camion() -> void:
	for i in 500:
		if not sigue() or _t().punto_horquilla().y > 335:
			break
		await _tic(Vector2.DOWN)
	await _frenar()


func coger(p: Palet) -> bool:
	if p.casilla.x >= 0:
		if not await a_sala(Nave.MUELLE) or not is_instance_valid(p) or not await _a_metas([[Vector2(p.position.x, 400), Vector2i.UP]]):
			return false
		await esperar()
		for i in 500:
			if not sigue() or not is_instance_valid(p):
				return false
			var d := p.position - _t().punto_horquilla()
			if d.y > -6:
				break
			await _tic(Vector2(clampf(d.x / 20.0, -0.25, 0.25), clampf(d.y / (130.0 if teclas and e.con_toro else 50.0), -1, -0.3)))
		await _frenar()
		await _pulsar()
		var bien := _t().palet != null
		await _salir_del_camion()
		return bien
	if not await a_sala(Nave.sala_de(p.position)):
		return false
	if not is_instance_valid(p) or not await _a_metas(_metas_de(p.position)):
		return false
	await _pulsar()
	return _t().palet != null


func dejar_en(sitio: Vector2) -> bool:
	if not await a_sala(Nave.sala_de(sitio)):
		return false
	if not await _a_metas(_metas_de(sitio)):
		return false
	await _pulsar()
	if _t().palet == null:
		await _recular(46)
		return true
	return false


func meter(puerta: int) -> bool:
	if not await a_sala(Nave.MUELLE):
		return false
	var p := _t().palet
	var c: Vector2i = e.casilla_que_conviene(p, puerta)
	if c.x < 0:
		return false
	var centro: Vector2 = e._cajas_camion[puerta].centro(c, p.casillas())
	var x: float = e._cajas_camion[puerta].x_de_columna(c.x + 1, 175)
	if not await _a_metas([[Vector2(x, 420), Vector2i.UP]]):
		return false
	await esperar()
	for i in 600:
		if not sigue() or _t().palet == null:
			return false
		var d := centro - _t().punto_horquilla()
		if d.y > -5:
			break
		await _tic(Vector2(0, clampf(d.y / (130.0 if teclas and e.con_toro else 50.0), -1, -0.3)))
	await _frenar()
	await _pulsar()
	var bien := _t().palet == null
	await _salir_del_camion()
	return bien


## Un sitio donde soltar lo que sobra.
func _sitio_para_dejar() -> Vector2:
	if aparta:
		for s: Vector2 in e._antesala:
			if e._pila_sin(s, _t().palet).is_empty():
				return s
	return e.sitio_libre(_t().palet)


## Con poca batería, deja la eléctrica en su plaza y sigue con la normal.
func _dejar_electrica() -> void:
	if not await a_sala(Nave.MAQUINAS):
		return
	var plaza: Vector2 = e._plaza("electrica")
	if await _a_metas([[plaza, Vector2i.RIGHT], [plaza, Vector2i.LEFT]]):
		e._bajarse()
		e._subir("traspaleta")
	if diario:
		print("   %d s, cambia: lleva %s" % [tics / 60.0, e.maquina])


func jugar(limite := 60 * 60 * 25) -> void:
	var fallos := 0
	var con_flejes: Palet = null
	if e.maquina == "":
		e._subir("traspaleta")
	while sigue() and tics < limite:
		var t := _t()
		if t.palet == null and e.maquina == "electrica" and Electrica.avisa():
			await _dejar_electrica()
			continue
		if t.palet == null:
			var p: Palet = e.siguiente_palet()
			if e.cinta and p and p.has_meta("cinta"):  # la primera, cuando ya está parada en el tope
				var fila: Array[Palet] = e.cinta.cola()
				if fila:
					p = fila[0]
				if fila and p.position.x < Cinta.TOPE - 1:
					if t.position.y > 520:  # si se queda en medio, la cinta no la trae
						await _a_metas([[Vector2(900, 470), Vector2i.LEFT], [Vector2(900, 470), Vector2i.UP]])
					p = null
			if p == null or p == con_flejes and p.fleje < 1.0 and e._para_precintar(e.FLEJES) == p:
				esperas += 15
				await esperar(0.25)
				continue
			if not await coger(p):
				fallos += 1
				await _soltarse()
			continue
		if e.descarga:
			var z: int = e.zona_que_conviene(t.palet)
			viajes += 1
			if z < 0 or not await dejar_en(e._zonas[z]):
				fallos += 1
				await _soltarse()
			continue
		var puerta: int = e.puerta_que_conviene()
		if t.palet.girado:
			e._girar_palet()
		if puerta >= 0:
			if puerta == 1 and e.cinta == null and not t.palet.precintado and e.flejes > 0 and e.palet_en_puesto(e.FLEJES) == null:
				con_flejes = t.palet
				if await dejar_en(e.FLEJES):
					continue
			if not await meter(puerta):
				fallos += 1
				await _soltarse()
			continue
		var s := _sitio_para_dejar()
		if s == Vector2.INF:
			esperas += 30
			await esperar()
			continue
		if Nave.sala_de(s) == Nave.ANTESALA:
			viajes += 1
		if not await dejar_en(s):
			fallos += 1
			await _soltarse()
	atascos += fallos

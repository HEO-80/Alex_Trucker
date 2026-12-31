extends Node
## Pruebas automáticas de lo que más se rompe: guardado, dinero, apilar y cobro.
## godot --headless --path . res://pruebas/pruebas.tscn
## Sale con código 1 si algo falla. Usa su propio archivo: no toca la partida del jugador.

static var RUTA := "user://pruebas_auto.json"

var _grupo := ""
var _bien := 0
var _mal := 0


## Los grupos, repartidos para poder correrlos a la vez: `-- parte=1`. Sin parte, todos.
func _grupos() -> Array:
	return [
		[["GUARDADO", _guardado], ["DINERO", _dinero], ["COBRO", _cobro], ["MATERIAL", _material], ["CAJAS QUE SE GASTAN", _gastar],
			["PEDIDOS", _pedidos], ["PESO", _peso], ["VIAJE", _carga_viaje], ["MANDO", _mando], ["MENÚ DE PRUEBAS", _menu_pruebas],
			["VUELTAS", _vueltas], ["TIENDA", _tienda], ["ENCARGOS", _encargos], ["MEJORAS DEL CAMIÓN", _mejoras_camion], ["APILAR", _apilar], ["CARGA ALTA", _carga_alta],
			["MINIJUEGOS ENTRE PEDIDOS", _entre_pedidos], ["TRABAJOS DEL ALMACÉN", _trabajos], ["NEVERAS ENTRE PEDIDOS", _corto_neveras], ["DE VUELTA CON PALETS", _de_vuelta], ["ELEGIR TRABAJO SIN RATÓN", _elegir_trabajo], ["INFORMACIÓN DEL MUELLE", _info_muelle], ["LA PRIMERA VEZ", _primera_vez], ["TECLA C", _tecla_c], ["LA ELÉCTRICA", _electrica], ["MUELLE CASI LLENO", _casi_lleno], ["TUBERÍAS", _tuberias], ["GIRAR TUBOS", _girar_tubos], ["AVERÍAS", _averias]],
		[["LA MOTO", _moto], ["MARCHA ATRÁS", _aparcar], ["CONDUCIR HACIA DONDE SE PULSA", _apuntar], ["CONDUCIR CON VOLANTE", _conducir_volante],
			["CAMINOS DE TIERRA Y PLANTAS", _campo]],
		[["EL TORO", _toro], ["EL TORO DENTRO DEL CAMIÓN", _toro_en_camion], ["ESTANTERÍAS", _estanterias], ["MUELLE LLENO", _camiones],
			["CHOCAR CON LA POLICÍA", _choque_policia], ["BOTÓN COBRAR", _boton_cobrar], ["EL JEFE EXPLICA EL COBRO", _explica_cobro]],
		[["LAS SALAS", _salas], ["LA ANTESALA", _antesala], ["LO QUE ROMPE CAJAS", _romper_cajas], ["SEGUIR EN CADA SALA", _seguir_en_sala]],
		[["BATERÍA DEL TORO", _bateria], ["TANDA DEL 31", _tanda_31]],
		[["ALEX A PIE", _a_pie], ["TRASPALETAS", _timon]],
	]


func _ready() -> void:
	await get_tree().process_frame
	var parte := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("parte="):
			parte = int(a.get_slice("=", 1))
	var de_verdad := Guardado.ruta
	RUTA = RUTA.replace(".json", "%d.json" % parte)
	Guardado.ruta = RUTA
	var grupos := _grupos()
	for i in grupos.size():
		if parte in [0, i + 1]:
			for g: Array in grupos[i]:
				_grupo = g[0]
				_nueva()
				var antes := Time.get_ticks_msec()
				await g[1].call()
				if Time.get_ticks_msec() - antes > 3000:
					print("    %s: %.0f s" % [g[0], (Time.get_ticks_msec() - antes) / 1000.0])
	_limpiar()
	Guardado.ruta = de_verdad
	print("\n%d bien, %d mal" % [_bien, _mal])
	get_tree().quit(1 if _mal else 0)


func _conducir_volante() -> void:
	Guardado.escribir("conducir", "volante")
	await _conducir()
	Guardado.escribir("conducir", "apuntar")


## Cinco vueltas: antes de cada pedido hay siempre un minijuego y no se repiten seguidos.
## Lo que sale en `hasta` pedidos. En las rondas en las que se elige, uno al azar. Los del propio
## pedido, entre paréntesis; con "|", empieza otra ronda.
func _lista_cortos(hasta: int, semilla: int) -> Array[String]:
	var d := RandomNumberGenerator.new()
	d.seed = semilla
	var salen: Array[String] = []
	var ronda := 1
	for n in range(2, hasta + 1):
		Guardado.escribir("pedido", float(n), false)
		Cortos.preparar(n)
		if int(Guardado.leer("cortos_ronda")) != ronda:
			ronda = int(Guardado.leer("cortos_ronda"))
			salen.append("|")
		if Cortos.cual() == Cortos.ELEGIR:
			var hay := Cortos.para_elegir(n)
			Cortos.elegir(hay[d.randi() % hay.size()])
		if Cortos.cual() != "":
			salen.append(Cortos.cual())
			Cortos.anotar(Cortos.cual())
		elif Cortos._del_pedido(n) not in ["tuberia", "torre", "moto"] and Vueltas.juego(n - 1) != "moto":  # la moto va en lugar de una carga
			salen.append("NINGUNO")
		if Cortos._del_pedido(n) != "":
			salen.append("(%s)" % Cortos._del_pedido(n))
	return salen


func _entre_pedidos() -> void:
	Guardado._bloqueado = true  # que no escriba en el disco cada vez
	var repetidos := 0
	var trabajos := 0
	var del_pedido := 0
	var vacios := 0
	var seguidos := 0
	for toro in 2:
		for s in 40:
			Guardado._datos = Guardado.POR_DEFECTO.duplicate(true)
			Guardado.escribir("juegos_semilla", float(s), false)
			Guardado.escribir("compras", ["toro"] if toro else [], false)
			var salen := _lista_cortos(40, s)
			if s == 0:
				print("    %s: %s" % ["con toro" if toro else "sin toro", ", ".join(salen.slice(0, 26))])
			var ronda := []
			var antes := ""
			for c in salen:
				if c == "|":
					ronda = []
					continue
				var cual := c.trim_prefix("(").trim_suffix(")")
				vacios += int(c == "NINGUNO")
				trabajos += int(cual in Existencias.TRABAJOS + ["bateria", "camion"])
				if c == "NINGUNO":
					continue
				if cual in ronda:
					if c.begins_with("("):
						del_pedido += 1
					else:
						repetidos += 1
				if cual == antes:
					seguidos += 1
					print("    repetido %s, toro %d, semilla %d: %s" % [cual, toro, s, ", ".join(salen)])
				antes = cual
				ronda.append(cual)
	_es("antes de cada pedido hay uno", vacios, 0)
	_es("y nunca es mover más palets", trabajos, 0)
	_es("ninguno se repite hasta que han salido todos", repetidos, 0)
	_es("nunca dos iguales seguidos", seguidos, 0)
	print("    en 80 partidas de 40 pedidos, %d veces el pedido trae uno que ya había salido en la ronda" % del_pedido)
	Guardado._datos = Guardado.POR_DEFECTO.duplicate(true)
	Guardado.escribir("juegos", Ajustes.PRIMERA_VUELTA_10.duplicate(), false)  # el 6, sin nada especial
	Guardado.escribir("pedido", 6.0, false)
	Guardado.escribir("cortos_hechos", ["tuberia", "torre"], false)
	_es("las estanterías, todavía no", "estanterias" in Cortos.faltan(6), false)
	Ajustes.corto_estanterias = true
	_es("salvo que se activen", "estanterias" in Cortos.faltan(6), true)
	Ajustes.corto_estanterias = false
	Cortos.preparar(6)
	var toca := Cortos.cual()
	Cortos.preparar(6)
	_es("si se sale y se vuelve, es el mismo", [toca, Cortos.cual(), Cortos.toca()], ["neveras", "neveras", true])
	for viejo: String in ["descargar", "guardar", "preparar", "traer", "bateria"]:
		Guardado.escribir("corto", {"pedido": 6.0, "cual": viejo, "hecho": false, "previo": "tuberia"}, false)
		Cortos.preparar(6)
		_es("a medias de antes, %s se cambia" % viejo, [Cortos.cual(), Cortos.toca()], ["neveras", true])
	Guardado.escribir("corto", {"pedido": 6.0, "cual": "traer", "hecho": false, "previo": "", "paso": "aparcar"}, false)
	Cortos.preparar(6)
	_es("pero si ya se había empezado, se acaba", Cortos.cual(), "traer")
	_nueva()
	_en_disco('{"version": 8, "actual": 0, "partidas": [{"pedido": 5, "fase": "carga"}]}')
	_es("una partida a medias sigue con su orden", Vueltas.juego(5), "torre")
	_en_disco('{"version": 9, "actual": 0, "partidas": [{"pedido": 5, "cortos": ["tuberia", "camion", "aparcar"]}]}')
	_es("de antes: los que ya habían salido cuentan", [Guardado.leer("cortos_hechos"), Guardado.leer("cortos_ronda")], [["tuberia"], 1.0])
	_en_disco('{"version": 9, "actual": 0, "partidas": [{"pedido": 9, "cortos": ["tuberia", "camion", "aparcar", "torre", "moto"]}]}')
	_es("de antes: los trabajos nuevos aún le faltan", [Guardado.leer("cortos_hechos"), Guardado.leer("cortos_ronda")], [["tuberia", "torre", "moto"], 1.0])
	_nueva()


func _un_trabajo(cual: String, existencias: Array, compras := []) -> Node:
	_nueva()
	for d: Array in [["juegos", Ajustes.PRIMERA_VUELTA_10.duplicate()], ["fase", "carga"], ["pedido", 6.0], ["semilla", 4.0], ["explicacion", 4.0], ["compras", compras], ["caja", "plastico"], ["existencias", existencias],
			["corto", {"pedido": 6.0, "cual": cual, "hecho": false, "previo": ""}]]:
		Guardado.escribir(d[0], d[1], false)
	return await _abrir_trabajo()


func _abrir_trabajo() -> Node:
	var n: Node = load("res://escenas/trabajo.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	await get_tree().process_frame
	n.set_process(false)
	n.set_physics_process(false)
	return n


## Deja un palet en ese sitio, como si lo llevara la máquina.
func _llevar(n: Node, p: Palet, sitio: Vector2) -> void:
	var t: Traspaleta = n.traspaleta
	t.palet = p
	t.dir = Vector2i.UP
	t.position = sitio - t._punto(t.dir)
	n.sala = Nave.sala_de(sitio)
	t.palet = null
	t.palet = p
	n.palet_cogido(p)
	var d: Dictionary = n._destino(t.punto_horquilla(), p)
	t.palet = null
	if d:
		n.palet_soltado(p)


## Descargar, guardar, preparar y cargar: los palets siguen donde se dejaron.
func _trabajos() -> void:
	var n: Node = await _un_trabajo("descargar", [])
	_es("descargar: 4 en el camión, de cartón", [n.palets.size(), n.palets.all(func(p: Palet) -> bool: return p.casilla.x >= 0 and p.tipo.caja == Pedido.CAJAS.carton)], [4, true])
	var van: Array = [3, 7, 8, 14]
	for i in 3:
		_llevar(n, n.palets[i], Nave.sitios_antesala()[van[i]])
	NaveGuardada.guardar(n)
	n.free()
	n = await _abrir_trabajo()
	_es("si se sale a medias, sigue igual", [n.palets_cargados(), n.palets.size()], [3, 4])
	n.palets.filter(func(p: Palet) -> bool: return p.zona < 0).map(func(p: Palet) -> void: _llevar(n, p, Nave.sitios_antesala()[van[3]]))
	_es("se guarda dónde ha quedado cada uno", Existencias.en(Nave.ANTESALA).map(func(e: Dictionary) -> int: return int(e.i)).size(), 4)
	var donde := Existencias.todas().map(func(e: Dictionary) -> int: return int(e.i))
	donde.sort()
	_es("y son los sitios elegidos", donde, van)
	_es("ya está hecho y paga una vez", [Cortos.toca(), Guardado.leer("apuntes")], [false, [["Trabajos entre pedidos", Ajustes.CORTO_EUROS]]])
	Cortos.cerrar()
	_es("no paga dos", Guardado.leer("apuntes")[0][1], Ajustes.CORTO_EUROS)
	n.free()
	var antes: Array = Guardado.leer("existencias").duplicate(true)

	n = await _un_trabajo("guardar", antes)
	_es("guardar: están donde se dejaron", n.palets.map(func(p: Palet) -> bool: return van.any(func(i: int) -> bool: return Nave.sitios_antesala()[i].distance_to(p.position) < 2)), [true, true, true, true])
	var estantes := Existencias.sitios(Nave.MEDIANO)
	_es("en una estantería cabe un palet, pero no torcido", [n.cabe(Rect2(estantes[5] - Palet.HUELLA / 2, Palet.HUELLA), n.palets), n.cabe(Rect2(estantes[5] - Vector2(69, 16), Palet.HUELLA), n.palets)], [true, false])
	# Con todas las máquinas se llega a las doce. El toro barato, además, tiene que poder girar delante
	for id: String in ["traspaleta", "electrica", "toro", "toro_agil"]:
		var t: Traspaleta = n._crear_maquina(id)
		t.nivel = n
		n._mundo.add_child(t)
		var palet := Palet.crear(Pedido.tipo("estandar"), Vector2.ZERO)
		t.palet = palet
		var llega := estantes.filter(func(s: Vector2) -> bool:
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
				var dentro := s - t._punto(d)
				var fuera := dentro - Vector2(d) * 38
				if t._cabe_en(dentro, d) and t._cabe_en(fuera, d) and (id != "toro" or range(0, 91, 5).all(func(g: int) -> bool: return t._cabe_a(fuera, deg_to_rad(g * d.y)))):
					return true
			return false)
		_es("%s llega a todas" % id, llega.size(), 12)
		palet.free()
		t.free()
	for i in 4:
		_llevar(n, n.palets[i], estantes[i * 2])
	_es("pasan a las estanterías", [Existencias.en(Nave.ANTESALA).size(), Existencias.en(Nave.MEDIANO).map(func(e: Dictionary) -> int: return int(e.i))], [0, [0, 2, 4, 6]])
	n.free()
	antes = Guardado.leer("existencias").duplicate(true)
	antes[1].x = true
	antes[1].r = 2.0

	n = await _un_trabajo("preparar", antes)
	var cuantos: int = n.palets.size()
	_es("preparar: varios, y los demás ya en el muelle", [cuantos >= Ajustes.PREPARAR_MIN, cuantos + n.quietos.filter(func(p: Palet) -> bool: return Nave.sala_de(p.position) == Nave.MUELLE).size()], [true, 6])
	var numeros: Array = n._numeros.duplicate()
	var sitios: Array = n._zonas.duplicate()
	for i in cuantos:
		_llevar(n, n.palets[i], n._zonas[i])
	_es("salen de las estanterías", Existencias.en(Nave.MEDIANO).size(), 4 - cuantos)
	_es("y quedan apuntados para el pedido", Existencias.preparados(6).keys(), numeros)
	_es("solo para ese", Existencias.preparados(7), {})
	n.free()
	n = await _abrir_muelle()
	_es("al cargar están donde se dejaron, con las cajas de Alex", numeros.map(func(i: int) -> Array: return [n.palets[i].position.distance_to(sitios[numeros.find(i)]) < 2, n.palets[i].tipo.caja == Pedido.CAJAS.plastico, n.palets[i].girado]), numeros.map(func(_i: int) -> Array: return [true, true, false]))
	_es("con los flejes y lo roto que traían", [n.palets[numeros[1]].precintado, n.palets[numeros[1]].rotas, n.palets[numeros[0]].precintado], [true, 2, false])
	_es("lo que queda en la nave se ve y no se coge", [n.quietos.size(), n.palets.size()], [4 - cuantos, 6])
	_es("se carga en nuestro suelo", [n.baches, n.huecos], [n.BACHES_1, n.HUECOS_1])
	n.free()

	# Saltarlos: lo hace otro
	_nueva()
	Guardado.escribir("pedido", 6.0)
	Guardado.escribir("semilla", 4.0)
	Existencias.aplicar("descargar", 6)
	_es("saltar descargar", Existencias.en(Nave.ANTESALA).size(), 4)
	Existencias.aplicar("guardar", 6)
	_es("saltar guardar", [Existencias.en(Nave.ANTESALA).size(), Existencias.en(Nave.MEDIANO).size()], [0, 4])
	Existencias.aplicar("preparar", 6)
	_es("saltar preparar", Existencias.preparados(6).size() + Existencias.en(Nave.MEDIANO).size(), 4)
	# Un palet que se cae se pierde, sin despido
	n = await _un_trabajo("descargar", [])
	for i in 4:
		n._al_caer_carga(n.palets[0], 0)
		n._contar_caida()
	await get_tree().process_frame
	_es("si se caen todos, se acaba sin despido ni premio", [n.estado, Guardado.leer("pedido_caidas"), Existencias.todas(), Guardado.leer("apuntes"), Cortos.toca()], [Almacen.Estado.FIN, 0.0, [], [], false])
	n.free()
	# Muelle lleno: la antesala, vacía
	_nueva()
	Guardado.escribir("existencias", [Existencias.nueva("estandar", Nave.ANTESALA, 0), Existencias.nueva("estandar", Nave.MEDIANO, 0)])
	Existencias.despejar_antesala()
	_es("antes del muelle lleno se despeja", [Existencias.en(Nave.ANTESALA).size(), Existencias.en(Nave.MEDIANO).size()], [0, 2])
	_nueva()


## El minijuego de las neveras: descargarlas y luego lanzarlas. Entre medias se puede salir.
func _corto_neveras() -> void:
	var n: Node = await _un_trabajo("neveras", [])
	_es("cuatro neveras en el camión", [n.palets.size(), n.palets.all(func(p: Palet) -> bool: return p.casilla.x >= 0 and p.tipo.id == &"nevera"), n._zonas.size()], [4, true, 4])
	n.palets[2].romper(1)
	for i in 4:
		_llevar(n, n.palets[i], n._zonas[i])
	_es("descargadas, faltan por lanzar y no se paga aún", [Cortos.toca(), Guardado.leer("corto").paso, Guardado.leer("corto").neveras, Guardado.leer("apuntes")], [true, "curling", [0.0, 0.0, 1.0, 0.0], []])
	_es("no se quedan entre los palets guardados", Existencias.todas(), [])
	n.free()
	Cortos.preparar(6)
	Cortos.activo = true
	_es("al volver, se sigue por el curling", Cortos.lanzando(), true)
	var c: Node = load("res://escenas/curling.tscn").instantiate()
	add_child(c)
	await get_tree().process_frame
	_es("son las mismas", [c.corto, c._rotas], [true, [false, false, true, false]])
	c.neveras[0].pos = Vector2(c.DIANAS[0][0], c.DIANAS[0][1])
	c._acabar()
	_es("no cobra el pedido", [Guardado.leer("pedido"), Guardado.leer("fase"), Guardado.leer("apuntes"), Cortos.ganado], [6.0, "carga", [], true])
	Cortos.cerrar()
	_es("paga como los demás, una vez", [Cortos.toca(), Guardado.leer("apuntes")], [false, [["Trabajos entre pedidos", Ajustes.CORTO_EUROS]]])
	c.free()
	Cortos.activo = false
	_nueva()


## La vuelta con los palets del cliente: viaje, aparcar y descargar.
func _de_vuelta() -> void:
	_nueva()
	for d: Array in [["fase", "carga"], ["pedido", 9.0], ["semilla", 4.0], ["caja", "plastico"], ["corto", {"pedido": 9.0, "cual": "traer", "hecho": false, "previo": ""}]]:
		Guardado.escribir(d[0], d[1])
	_es("el pedido 9 es de competencia", Pedido.especial(9), "rivales")
	Partida.empezar_vuelta()
	_es("4 palets con flejes y de cartón", [Guardado.leer("carga").size(), Guardado.leer("carga")[0][4], Pedido.tipo("estandar").caja == Pedido.CAJAS.carton, Pedido.especial(9)], [4, true, true, ""])
	var v: Node = load("res://escenas/viaje.tscn").instantiate()
	add_child(v)
	await get_tree().process_frame
	_es("es un viaje al taller, corto y sin llamadas", [v._rotulo.text, v._timbres, v.mapa.ruta.size() < 40, v.limite > 20.0], ["TALLER", [], true, true])
	v.free()
	var carga: Array = Guardado.leer("carga").duplicate(true)
	carga[2][5] = 1
	Partida.acabar_vuelta(carga)
	_es("sigue el pedido 9, sin tocarlo", [Guardado.leer("fase"), Guardado.leer("pedido"), Guardado.leer("carga"), Guardado.leer("pedido_rotas"), Cortos.toca(), Guardado.leer("corto").paso], ["carga", 9.0, [], 0.0, true, "aparcar"])
	Guardado.leer("corto").paso = "descargar"
	var n: Node = await _abrir_trabajo()
	_es("se descargan los mismos, con lo que se ha roto", n.palets.map(func(p: Palet) -> Array: return [p.precintado, p.rotas]), [[true, 0], [true, 0], [true, 1], [true, 0]])
	n.free()
	_nueva()


## Con la C, media velocidad, sin tirón, y la carga alta aguanta el giro.
func _tecla_c() -> void:
	var medio := preload("res://pruebas/medir_equilibrio.gd")
	for maquina: Array in [[], ["electrica"], ["toro"], ["toro_agil"]]:
		var n: Node = await _almacen(maquina)
		n._explica.saltar()
		n._aviso_nuevo = ""
		n.set_process(false)
		n.set_physics_process(false)
		n.palets.map(func(p: Palet) -> void: p.position = Vector2(5000, 500))
		var t: Traspaleta = n.traspaleta
		var tope := t.tipo.velocidad
		var corre := func(con_c: bool, tics: int) -> float:
			if con_c:
				Input.action_press("despacio")
			else:
				Input.action_release("despacio")
			var salto := 0.0
			for i in tics:
				t.position = Vector2(640, 520)
				var antes := t.vel
				n._physics_process(1 / 60.0)
				salto = maxf(salto, (t.vel - antes).length())
			return salto
		Input.action_press("derecha")
		t.dir = Vector2i.RIGHT
		corre.call(false, 90)
		var nombre: String = maquina[0] if maquina else "traspaleta"
		_es(nombre + ": sin la C, a tope", roundi(t.vel.length()), roundi(tope))
		var frena: float = corre.call(true, 60)
		_es(nombre + ": con la C, a la mitad", roundi(t.vel.length()), roundi(tope * Ajustes.DESPACIO))
		_es(nombre + ": al pulsarla frena más suave que al soltar la flecha", frena < t.tipo.frenada / 60.0 * 0.8, true)
		corre.call(false, 60)
		_es(nombre + ": al soltarla, otra vez a tope", roundi(t.vel.length()), roundi(tope))
		Input.action_release("derecha")
		n.free()
		_es(nombre + ": girando así, la carga alta aguanta", medio.medir(self, nombre, ["alto"], false, true, Ajustes.DESPACIO) < 100.0, true)
	_nueva()


## La traspaleta eléctrica: apila hasta tres, gasta batería y se carga en su plaza.
func _electrica() -> void:
	_nueva()
	Guardado.escribir("dinero", 400.0)
	Guardado.escribir("pedido", 4.0)
	_es("cuesta 400 y se compra", [Producto.uno("electrica").precio, Producto.uno("electrica").comprar(), Guardado.leer("dinero")], [400, true, 0.0])
	var n: Node = await _almacen(["electrica"])
	n.set_process(false)
	n.set_physics_process(false)
	_es("se empieza con ella, cargada", [n.maquina, n.traspaleta is Electrica, Electrica.queda(), Guardado.leer("electrica_enchufada")], ["electrica", true, 1.0, false])
	_es("va a la velocidad de la normal", Ajustes.ELECTRICA.velocidad, Ajustes.TRASPALETA.velocidad)
	for p: Palet in n.palets:
		p.position = Vector2(5000, 500)
	var sitio := Vector2(640, 560)
	var bajos: Array[Palet] = []
	for i in 4:
		n._poner_palet(Pedido.tipo("estandar"), Vector2(5000, 900))
		bajos.append(n.palets[-1])
	var t: Traspaleta = n.traspaleta
	t.dir = Vector2i.RIGHT
	t.position = sitio - t.tipo.punto_palet(t.dir)
	for i in 3:
		t.palet = bajos[i]
		t.usar_horquilla()
		_es("deja el %d" % (i + 1), [t.palet, bajos[i].piso, n._pila(sitio).size()], [null, i, i + 1])
	t.palet = bajos[3]
	t.usar_horquilla()
	_es("el cuarto no llega", [t.palet == bajos[3], n._pila(sitio).size()], [true, 3])
	t.palet = null
	bajos[3].position = Vector2(5000, 900)
	t.usar_horquilla()
	_es("y coge el de arriba", t.palet, bajos[2])
	t.palet = null
	bajos[2].position = Vector2(5000, 1300)
	n._subir("traspaleta")
	_es("la normal no llega arriba", n.palet_en(sitio), null)
	_es("al dejarla se enchufa", [n.maquina, Guardado.leer("electrica_enchufada"), n._aparcadas.has("electrica")], ["traspaleta", true, true])
	Guardado.escribir("electrica", 0.0)
	n._trabajar(Ajustes.ELECTRICA_CARGA / 2)
	_es("y se carga", is_equal_approx(Electrica.queda(), 0.5), true)
	Guardado.escribir("electrica", 0.0)
	n._subir("electrica")
	_es("vacía, va lenta", n.factor_maquina(), Ajustes.BATERIA_LENTO)
	n.free()
	NaveGuardada.borrar()  # otro pedido, sin partida nueva
	n = await _abrir_muelle()
	_es("si no se dejó cargando, se empieza con la normal", [n.maquina, Electrica.queda() < 0.1], ["traspaleta", true])
	n.free()
	NaveGuardada.borrar()
	n = await _abrir_muelle()
	_es("y al siguiente, ya está cargada", [n.maquina, Electrica.queda()], ["electrica", 1.0])
	n.free()
	n = await _almacen(["electrica", "toro"])
	_es("con toro se empieza en el toro, y están las tres", [n.maquina, n._maquinas()], ["toro", ["traspaleta", "electrica", "toro"]])
	n.free()
	_nueva()


## El aviso del muelle que se llena y el motivo al perder.
func _casi_lleno() -> void:
	var n: Node = await _de_muelle_lleno([])
	while Vueltas.vuelta(n.pedido) < 1:
		n.pedido += 1
	_es("al empezar hay sitio", n.sitios_libres() > Ajustes.MUELLE_CASI_LLENO, true)
	n._mirar_si_se_llena(1.0)
	_es("y no avisa", [n.casi_lleno, n._flecha_lleno.visible, n._por_que()], [false, false, ""])
	while n.sitio_libre(null) != Vector2.INF:
		n._poner_palet(Pedido.tipo("estandar"), n.sitio_libre(null))
		n.palets[-1].numerar(Palet.AL_MUELLE)
	n._flecha.visible = false
	n._mirar_si_se_llena(1.0)
	_es("lleno, avisa y señala a la izquierda", [n.casi_lleno, n.camiones.aviso, n._flecha_lleno.visible, n._flecha_lleno.position.x < 200], [true, "MUELLE CASI LLENO", true, true])
	_es("al perder dice el motivo", n._por_que(), n.POR_LLENO)
	n.estado = Almacen.Estado.JUGANDO
	n._process(0.0)
	_es("el cartel de que no cabe, antes de empezar", [n.estado == Almacen.Estado.PAUSA, "no_cabe" in Guardado.leer("explicado")], [true, true])
	n._continuar()
	for p: Palet in n.palets.filter(func(x: Palet) -> bool: return x.destino == Palet.AL_MUELLE and x.casilla.x < 0):
		p.position = n.antesala_libre(p)
	n._mirar_si_se_llena(1.0)
	_es("apartados, ya no avisa ni es la culpa", [n.casi_lleno, n._por_que()], [false, ""])
	n.free()
	_nueva()


## Al entrar en una sala por primera vez, el jefe la explica y el juego se para. Después, no.
func _primera_vez() -> void:
	var n: Node = await _almacen([])
	for sala: Array in [[Nave.ANTESALA, "antesala"], [Nave.MAQUINAS, "maquinas"]]:
		n.sala = sala[0]
		n._primera_vez(sala[1])
		var hablan: Array = n._interfaz.get_children().filter(func(c: Node) -> bool: return c is Dialogo and not c.is_queued_for_deletion())
		_es(sala[1] + ": habla el jefe y se para", [hablan.size(), n.estado == Almacen.Estado.PAUSA], [1, true])
		n._pausar()
		_es(sala[1] + ": la pausa no lo corta", n.estado == Almacen.Estado.PAUSA, true)
		hablan[0].terminado.emit()
		await get_tree().process_frame
		_es(sala[1] + ": y se sigue", n.estado == Almacen.Estado.JUGANDO, true)
		n._primera_vez(sala[1])
		_es(sala[1] + ": no se repite", n.estado == Almacen.Estado.JUGANDO, true)
	n.free()
	_nueva()


## Con carga alta, girar a tope la tira; a medias, no. En recto se aguanta. Sin corregir nada.
func _carga_alta() -> void:
	var Medir := preload("res://pruebas/medir_equilibrio.gd")
	for m: String in ["traspaleta", "toro", "toro_agil"]:
		var bajo := Medir.medir(self, m, ["estandar"], false, true, 1.0)
		_es("%s: un palet bajo gira sin peligro" % m, bajo < 40.0, true)
		for carga: Array in [["alto"], ["estandar", "alto"], ["estandar", "estandar", "estandar"], ["estandar", "estandar", "estandar", "estandar"]]:
			if m == "traspaleta" and carga.size() > 1:
				continue
			var que := "%s, %s: " % [m, " y ".join(carga)]
			var recto := Medir.medir(self, m, carga, false, false, 1.0)
			var giro := Medir.medir(self, m, carga, false, true, 1.0)
			_es(que + "girar a tope es lo peor", giro > recto * 1.5 and giro > 85.0, true)
			_es(que + "en recto no se cae", recto < 100.0, true)
			_es(que + "a medio mando aguanta el giro", Medir.medir(self, m, carga, false, true, 0.5) < 80.0, true)
			_es(que + "con flejes se mueve menos", Medir.medir(self, m, carga, true, true, 1.0) < giro * 0.8, true)


## Las explicaciones salen una vez abajo y después están en el botón "!".
func _info_muelle() -> void:
	Guardado.escribir("tienda_presentada", true, false)
	Guardado.escribir("pedido", 2.0, false)
	Guardado.escribir("fase", "carga", false)
	var n: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(n)
	await get_tree().create_timer(1.0).timeout
	_es("la primera sale abajo", [n._pista.text, n._titulo.visible], [Explicaciones.TEXTOS[0], true])
	_es("ningún cartel encima de los camiones", n._interfaz.get_children().any(func(c: Node) -> bool: return c is Cartel), false)
	_es("está el botón", n._btn_info.visible, true)
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_BACK
	e.pressed = true
	n._input(e)
	_es("se abre con el mando y para el juego", [n.estado == Almacen.Estado.PAUSA, _boton(n, "SALTAR") != null], [true, true])
	_boton(n, "SALTAR").pressed.emit()
	await get_tree().create_timer(1.0).timeout
	_es("saltadas, se sigue jugando", n.estado == Almacen.Estado.JUGANDO, true)
	_es("ya no salen solas", [n._explica.texto, n._pista.text.contains("Prepara")], ["", false])
	_es("pero se pueden leer todas", n._informacion().size(), 4)
	n.free()
	Probar._explicado = {}
	Probar.activa = false
	Probar.entrar()
	Probar.actual = Probar.LISTA.filter(func(p: Dictionary) -> bool: return p.id == "traspaleta")[0]
	Probar.activa = true
	Probar._preparar()
	_es("en PRUEBAS no se repiten", Guardado.leer("explicacion"), 4.0)
	Probar.salir()
	Probar._explicado = {}
	DirAccess.remove_absolute(Probar.RUTA)
	_nueva()


## Pulsa y suelta en el mando, con la cruceta o con la palanca, o en el teclado.
func _pulsar_en_menu(como: String, hacia: Vector2i) -> void:
	for baja in [true, false]:
		var e: InputEvent
		if como == "palanca" and hacia != Vector2i.ZERO:
			e = InputEventJoypadMotion.new()
			e.axis = JOY_AXIS_LEFT_X if hacia.x else JOY_AXIS_LEFT_Y
			e.axis_value = float(hacia.x + hacia.y) if baja else 0.0
		elif como == "teclado":
			e = InputEventKey.new()
			e.keycode = {Vector2i.LEFT: KEY_LEFT, Vector2i.RIGHT: KEY_RIGHT, Vector2i.UP: KEY_UP, Vector2i.DOWN: KEY_DOWN, Vector2i.ZERO: KEY_ENTER}[hacia]
			e.physical_keycode = e.keycode
			e.pressed = baja
		else:
			e = InputEventJoypadButton.new()
			e.button_index = {Vector2i.LEFT: JOY_BUTTON_DPAD_LEFT, Vector2i.RIGHT: JOY_BUTTON_DPAD_RIGHT, Vector2i.UP: JOY_BUTTON_DPAD_UP,
				Vector2i.DOWN: JOY_BUTTON_DPAD_DOWN, Vector2i.ZERO: JOY_BUTTON_A}[hacia]
			e.pressed = baja
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await get_tree().process_frame


## Con mando y con teclado se llega a todos los trabajos, se vuelve desde SALTAR y se elige.
func _elegir_trabajo() -> void:
	for cuantos: int in [1, 2, 3, 4, 5]:
		for como: String in ["cruceta", "palanca", "teclado"]:
			_nueva()
			Guardado.escribir("compras", ["toro"], false)
			Guardado.escribir("juegos", Ajustes.PRIMERA_VUELTA_10.duplicate(), false)
			Guardado.escribir("pedido", 6.0, false)
			Guardado.escribir("corto", {"pedido": 6.0, "cual": Cortos.ELEGIR, "hecho": false, "previo": ""}, false)
			Guardado.escribir("cortos_hechos", [], false)
			var hay := Cortos.para_elegir(6)
			if hay.size() < cuantos:
				continue
			Guardado.escribir("cortos_hechos", hay.slice(cuantos), false)
			var n: Node = load("res://escenas/corto.tscn").instantiate()
			add_child(n)
			for i in 3:
				await get_tree().process_frame
			_es("%s, %d: antes dice por qué toca" % [como, cuantos], n._interfaz.get_children().filter(func(x: Node) -> bool: return x is Dialogo).map(func(x: Dialogo) -> bool:
				x.terminado.emit()
				return true), [true])
			for i in 3:
				await get_tree().process_frame
			var b: Array[Button] = []
			b.assign(n.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text != "SALTAR"))
			var saltar := _boton(n, "SALTAR")
			var que := "%s, %d trabajos: " % [como, cuantos]
			_es(que + "están todos", b.size(), cuantos)
			var foco := func() -> String:
				var f := get_viewport().gui_get_focus_owner()
				return f.text if f is Button else "nada"
			_es(que + "empieza en el primero", foco.call(), b[0].text)
			for i in range(1, cuantos + 1):
				await _pulsar_en_menu(como, Vector2i.RIGHT)
				_es(que + "derecha %d" % i, foco.call(), b[i % cuantos].text)
			await _pulsar_en_menu(como, Vector2i.LEFT)
			_es(que + "izquierda", foco.call(), b[-1].text)
			await _pulsar_en_menu(como, Vector2i.DOWN)
			_es(que + "abajo", foco.call(), saltar.text)
			await _pulsar_en_menu(como, Vector2i.UP)
			_es(que + "se sale de SALTAR", foco.call() != saltar.text, true)
			# El botón de verdad abre el minijuego: aquí solo se mira que se pulsa
			var pulsados: Array[String] = []
			var f := get_viewport().gui_get_focus_owner() as Button
			for c in f.pressed.get_connections():
				f.pressed.disconnect(c.callable)
			f.pressed.connect(func() -> void: pulsados.append(f.text))
			await _pulsar_en_menu(como, Vector2i.ZERO)
			_es(que + "se elige", pulsados, [f.text])
			n.free()
	_nueva()


## Pone la máquina en ese sitio, mirando hacia ahí y parada.
func _colocar(e: Node, sitio: Vector2, dir: Vector2i) -> void:
	var t: Traspaleta = e.traspaleta
	t.position = sitio
	t.vel = Vector2.ZERO
	t.equilibrio = 0.0
	t.dir = dir
	if "rumbo" in t:
		t.rumbo = Vector2(dir).angle()
	e.sala = Nave.sala_de(sitio)
	for p in t.todos():
		p.position = t.punto_horquilla()


## Cada paso, en los dos sentidos, con cada máquina, vacía, con un palet y marcha atrás.
func _salas() -> void:
	var e: Node = await _almacen(["toro", "toro_agil"])
	e.set_physics_process(false)
	e.set_process(false)
	Guardado.escribir("bateria", 1.0)
	_es("hay ocho pasos, de dos en dos", Nave.PASOS.size(), 8)
	for i in 8:
		var a: Dictionary = Nave.PASOS[i]
		var b: Dictionary = Nave.PASOS[i ^ 1]
		_es("el paso %d vuelve al suyo, por el lado contrario" % i, [Vector2i(b.lado), Nave.PASOS[i ^ 1 ^ 1].sala], [-Vector2i(a.lado), a.sala])
	var suelto: Palet = e.palets.filter(func(p: Palet) -> bool: return p.casilla.x < 0)[0]
	for p: Palet in e.palets:
		if p != suelto:
			p.position = Vector2(5000, 500)
	for id: String in ["traspaleta", "toro", "toro_agil"]:
		if e.maquina != id:
			e._subir(id)
			await get_tree().process_frame
		for modo: String in ["vacía", "con palet", "marcha atrás"]:
			var mal := []
			for i in 8:
				var paso: Dictionary = Nave.PASOS[i]
				var lado := Vector2(paso.lado)
				var t: Traspaleta = e.traspaleta
				t.palet = suelto if modo == "con palet" else null
				t._ignorados.assign([suelto])
				suelto.position = Vector2(5000, 700)
				_colocar(e, Nave.centro_paso(i) - lado * 210, -paso.lado if modo == "marcha atrás" else paso.lado)
				var de: int = e.sala
				for k in 400:
					if e.sala != de:
						break
					e._arrastre = lado
					e._physics_process(1 / 60.0)
				var otro: Dictionary = Nave.PASOS[i ^ 1]
				var lejos: float = ((t.position - Nave.centro_paso(i ^ 1)) * lado).dot(Vector2.ONE)
				var bien: bool = e.sala == otro.sala and lejos > 0 and lejos < 360 and t._cabe_en(t.position, t.dir)
				if modo == "con palet":
					bien = bien and t.palet == suelto and Nave.sala_de(suelto.position) == otro.sala
				if not bien:
					mal.append([i, e.sala, roundi(lejos)])
			_es("%s, %s: los ocho pasos" % [id, modo], mal, [])
	e.traspaleta.palet = null
	e.queue_free()
	await get_tree().process_frame


## Lo que hace la máquina al pulsar el botón delante de ese sitio. Vale para coger y para dejar.
func _pulsar_en(e: Node, sitio: Vector2) -> bool:
	var t: Traspaleta = e.traspaleta
	var llevaba: Palet = t.palet
	e.sala = Nave.sala_de(sitio)
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if t._cabe_en(sitio - t._punto(d), d):
			_colocar(e, sitio - t._punto(d), d)
			e._arrastre = Vector2.ZERO
			e._pulsar_accion()
			e._soltar_accion()
			for k in 40:
				e._physics_process(1 / 60.0)
			return t.palet != llevaba
	return false


func _de_muelle_lleno(compras: Array) -> Node:
	_nueva()
	var n := 2
	while Vueltas.juego(n) != "muelle":
		n += 1
	for d: Array in [["pedido", float(n)], ["fase", "carga"], ["semilla", 3.0], ["explicacion", 4.0], ["film_explicado", true], ["antesala_explicada", true], ["compras", compras]]:
		Guardado.escribir(d[0], d[1])
	return await _abrir_muelle()


func _abrir_muelle() -> Node:
	var e: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(e)
	await get_tree().process_frame
	await get_tree().process_frame
	e.set_physics_process(false)
	e.set_process(false)
	return e


func _foto_nave(e: Node) -> Array:
	var r: Array = e.palets.filter(func(p: Palet) -> bool: return not e.traspaleta.lleva(p)).map(func(p: Palet) -> String:
		return "%s %s %d %s" % [p.tipo.id, p.position.round(), p.piso, p.precintado])
	r.sort()
	return r


## 16 en el suelo, los de encima con el toro, sacarlos, cargarlos y salir y volver.
func _antesala() -> void:
	var e: Node = await _de_muelle_lleno(["toro_agil"])
	var sitios: Array = e._antesala
	_es("dieciséis sitios", sitios.size(), 16)
	var t: Traspaleta = e.traspaleta
	var dejados := 0
	var mios: Array[Palet] = []
	for i in 18:
		e._poner_palet(Pedido.tipo("estandar"), Vector2(5000, 500), i % 2 == 0, 0, false)
		var p: Palet = e.palets[-1]
		p.numerar(Camiones.NUESTRA)
		t.palet = p
		dejados += int(_pulsar_en(e, sitios[i % 16]))
		mios.append(p)
	_es("caben 16 y encima, con el toro, más; con fleje y sin él", [dejados, e.palets_en(Nave.ANTESALA)], [18, 18])
	_es("dos van encima", mios.slice(16).map(func(p: Palet) -> int: return p.piso), [1, 1])
	e._actualizar_marcadores()
	_es("el número del paso", e._txt_antesala.text.contains("18"), true)
	# Salir y volver
	NaveGuardada.guardar(e)
	var antes := _foto_nave(e)
	var tiempo: float = e.tiempo
	e.queue_free()
	await get_tree().process_frame
	Guardado._datos = JSON.parse_string(JSON.stringify(Guardado._datos))
	e = await _abrir_muelle()
	_es("al volver, están donde estaban", _foto_nave(e), antes)
	_es("y el tiempo sigue", absf(e.tiempo - tiempo) < 1.0, true)
	# Sacarlos y cargarlos
	t = e.traspaleta
	var fuera := 0
	var cargados := 0
	for vez in 18:
		var de_ahi: Array = e.palets.filter(func(q: Palet) -> bool: return Nave.sala_de(q.position) == Nave.ANTESALA)
		de_ahi.sort_custom(func(x: Palet, y: Palet) -> bool: return x.piso > y.piso)
		var p: Palet = null
		for q: Palet in de_ahi:  # el primero al que se llegue
			if _pulsar_en(e, q.position):
				p = q
				break
		if p == null:
			break
		fuera += 1
		var c: Vector2i = e.casilla_que_conviene(p, 1)
		if c.x >= 0 and e.falta_en(1) != 0 and cargados < 4:
			_colocar(e, e._cajas_camion[1].centro(c, p.casillas()) - t._punto(Vector2i.UP), Vector2i.UP)
			e._pulsar_accion()
			e._soltar_accion()
			for k in 40:
				e._physics_process(1 / 60.0)
			cargados += int(t.palet == null and p.casilla.x >= 0)
		if t.palet:
			t.palet = null
			p.position = Vector2(5000, 500)
			p.piso = 0
	_es("salen los 18", [fuera, e.palets_en(Nave.ANTESALA)], [18, 0])
	_es("y se cargan en el camión", cargados, 4)
	e.queue_free()
	await get_tree().process_frame


## Se guarda y se sigue en cada sala, con y sin palet. Una partida de antes empieza en el muelle.
func _seguir_en_sala() -> void:
	for sala in 4:
		for con_palet in 2:
			var e: Node = await _de_muelle_lleno(["toro"])
			var sitio: Vector2 = Nave.origen(sala) + Vector2(640, 500)
			var paso: Dictionary = Nave.PASOS[range(8).filter(func(i: int) -> bool: return Nave.PASOS[i].sala == sala)[0]]
			sitio = Nave.centro_paso(Nave.PASOS.find(paso)) - Vector2(paso.lado) * 210
			if con_palet:
				e.traspaleta.palet = e.palets.filter(func(p: Palet) -> bool: return p.casilla.x < 0)[0]
			_colocar(e, sitio, paso.lado)
			var cuantos: int = e.palets.size()
			NaveGuardada.guardar(e)
			e.queue_free()
			await get_tree().process_frame
			Guardado._datos = JSON.parse_string(JSON.stringify(Guardado._datos))
			e = await _abrir_muelle()
			_es("sala %d%s" % [sala, ", con palet" if con_palet else ""],
				[e.sala, e.traspaleta.position.distance_to(sitio) < 2, e.traspaleta.palet != null, e.palets.size()], [sala, true, con_palet == 1, cuantos])
			e.queue_free()
			await get_tree().process_frame
	_en_disco('{"version": 9, "actual": 0, "partidas": [{"pedido": 5, "fase": "carga", "compras": ["toro"]}]}')
	var v := await _abrir_muelle()
	_es("una partida de antes empieza en el muelle", [v.sala, v.maquina], [Nave.MUELLE, "toro"])
	v.queue_free()
	await get_tree().process_frame


func _campo() -> void:
	_nueva()
	Ayuda.automatica = false
	for caso: Array in [[2, 7], [7, 3], [10, 5]]:
		Guardado.escribir("fase", "viaje")
		Guardado.escribir("pedido", float(caso[0]))
		Guardado.escribir("semilla", float(caso[1]))
		Guardado.escribir("carga", [["estandar", 0, 0, 0, true, 0]])
		var v: Node = load("res://escenas/viaje.tscn").instantiate()
		add_child(v)
		await get_tree().process_frame
		v.set_physics_process(false)
		var que := "pedido %d" % caso[0]
		for a: Dictionary in v._desvios.filter(func(x: Dictionary) -> bool: return x.has("atajo")):
			var medio := Carretera.centro(a.caminos[0][1])
			_es(que + ": el atajo es de tierra y se rueda", [v.carretera.en_tierra(medio), v.carretera.suelo_en(medio)], [true, Carretera.Suelo.CALZADA])
			_es(que + ": y la salida, no", v.carretera.en_tierra(Carretera.centro(a.desde)), false)
			v.camion.position = Carretera.centro(a.desde)
			var normal: float = v.camion.velocidad_maxima()
			v.camion.position = medio
			var lento: float = v.camion.velocidad_maxima()
			_es(que + ": más lento", is_equal_approx(lento, normal * Ajustes.CAMION_TIERRA), true)
			# 3 casillas de tierra más una, contra las 8 de la carretera
			_es(que + ": aun así compensa", 1 + 3 / Ajustes.CAMION_TIERRA < 8, true)
		_es(que + ": cada uno que cruza, con su matorral", v._mundo.get_children().filter(func(n: Node) -> bool: return n.has_meta("mata")).size(), v._cruces.size())
		var troncos: Array = v._troncos.values().reduce(func(a: Array, b: Array) -> Array: return a + b, [])
		var pisan: int = troncos.filter(func(p: Vector2) -> bool: return v.carretera.suelo_en(p) != Carretera.Suelo.FUERA).size()
		_es(que + ": ningún árbol en la carretera", pisan, 0)
		_es(que + ": hay un bosque: %d árboles en %d trozos" % [troncos.size(), v._trozos.size()], troncos.size() > 100, true)
		v.free()
	Ayuda.automatica = true


func _bateria() -> void:
	_nueva()
	_es("partida nueva, llena", Bateria.queda(), 1.0)
	# El primer toro viene con poca; se gasta al moverse y a cero va lento, pero va
	Guardado.escribir("por_montar", ["toro"])
	Partida._montar_compras()
	_es("al estrenar el toro, avisa", Bateria.avisa(), true)
	var e: Node = await _almacen(["toro"])
	e.set_physics_process(false)
	Guardado.escribir("bateria", 0.5)
	var corre := func() -> float:
		e.traspaleta.position = Vector2(500, 540)
		e.traspaleta.vel = Vector2.ZERO
		for i in 60:
			e._arrastre = Vector2.RIGHT
			e._physics_process(1 / 60.0)
		return e.traspaleta.vel.length()
	var llena: float = corre.call()
	_es("moverse gasta", Bateria.queda() < 0.5, true)
	Guardado.escribir("bateria", 0.0)
	var vacia: float = corre.call()
	_es("a cero va lento", [vacia > 30, vacia < llena * 0.4], [true, true])
	e.free()
	_reglas_bateria()
	await _luz_bateria()
	for con: String in ["traspaleta", "electrica", "toro_agil", "toro"]:
		await _cambio_entero(con)
	await _cambio_entero("traspaleta", "enchufada")
	await _cambio_entero("traspaleta", "lejos")
	await _cambio_entero("traspaleta", "", true)


## Las reglas solas: cada fallo salta donde debe.
func _reglas_bateria() -> void:
	var c := CambioBateria.new()
	var dados := []
	c.fallo.connect(func(cual: String) -> void: dados.append(cual))
	c.tocar_lado()
	c.tocar_lado()
	_es("encendido, al desenchufar salta", [c.enchufada, dados], [true, ["chispazo"]])
	c.tocar_llave()
	_es("enchufada no se levanta", [c.levantar(), c.chispazos], [false, 2])
	c.tocar_lado()
	_es("desenchufada, sí", c.levantar(), true)
	_es("se levanta y ya no está", c.encajada, false)
	c.encajar(1.0)
	_es("dejada, encaja sin fallos", [c.encajada, c.carga, dados.size()], [true, 1.0, 2])
	c.tocar_llave()
	_es("con la puerta abierta no arranca", [c.llave, dados[-1]], [false, "puerta"])
	c.tocar_lado()
	c.tocar_lado()
	_es("enchufa y cierra", [c.enchufada, c.puerta], [true, false])
	c.carga = 0.0
	c.tocar_llave()
	_es("sin carga se apaga", [c.hecho, dados[-1]], [false, "roja"])
	c.carga = 1.0
	c.tocar_llave()
	_es("cargada, arranca", [c.hecho, c.listo()], [true, true])


## La luz sale en cuanto se está debajo, sin llegar al fondo.
func _luz_bateria() -> void:
	var n: Node = await _almacen(["toro", "electrica"])
	n.set_physics_process(false)
	Guardado.escribir("bateria", 0.0)
	n.dejar_en_su_plaza()
	n._subir("traspaleta")
	var toro: Traspaleta = n._aparcadas.toro
	toro.position = Bateria.sitio_toro()
	toro.dir = Vector2i.UP
	toro.set("rumbo", -PI / 2)
	n._ocupan.erase("toro")
	n.sala = Nave.MAQUINAS
	var b: Bateria = n.bateria
	var m: Traspaleta = n.traspaleta
	m.dir = Vector2i.LEFT
	var mira := func(lejos: float) -> Array:
		m.position = Bateria.dentro() + Vector2(lejos, 8) - m._punto(m.dir)
		b.alumbrar()
		return [b._luz.visible, b._luz.color.g > b._luz.color.r]
	b.cambio.tocar_llave()
	b.cambio.tocar_lado()
	_es("enchufada, luz roja", mira.call(40), [true, false])
	b.cambio.tocar_lado()
	_es("lejos no hay luz", mira.call(70)[0], false)
	_es("debajo, verde", mira.call(45), [true, true])
	n._usar_horquilla()
	_es("y se levanta desde ahí", b.lleva() != null, true)
	b.lleva().set_meta("carga", 1.0)
	_es("con ella fuera no hay luz", mira.call(70)[0], false)
	_es("medio dentro, verde", mira.call(42), [true, true])
	n._usar_horquilla()
	_es("y se coloca sola", [b.lleva() == null, b.la_de_dentro() != null and b.la_de_dentro().position == Bateria.dentro(), b.cambio.encajada, b.cambio.fallos], [true, true, true, 0])
	_es("puesta la cargada, se apaga", mira.call(40)[0], false)
	n.free()


## Jugado de verdad: a pie, con la máquina y maniobrando.
## Con `ensena`, el jefe va explicando cada paso.
func _cambio_entero(con: String, mal := "", ensena := false) -> void:
	var dichas := []
	var enfermo := "toro_agil" if con == "toro" else "toro"
	var n: Node = await _almacen(["toro", "electrica"] + (["toro_agil"] if con.begins_with("toro") else []))
	n.set_physics_process(false)
	Guardado.escribir("bateria", 0.0)
	Guardado.escribir("explicado", ["maquinas"])
	n.dejar_en_su_plaza()
	var t: Traspaleta = n._aparcadas[enfermo]
	t.position = Bateria.sitio_toro() + Vector2(9, 12)
	t.dir = Vector2i.UP
	t.set("rumbo", -PI / 2)
	n.traspaleta.queue_free()
	n.traspaleta = t
	n._aparcadas.erase(enfermo)
	n._ocupan.erase(enfermo)
	n.maquina = enfermo
	n.con_toro = true
	n.sala = Nave.MAQUINAS
	n._bajarse()
	_es("al bajarse, el toro queda en su recuadro", [n.a_pie(), n.bateria.toro() == t], [true, true])
	var cuenta: float = n.tiempo
	n.set_physics_process(true)
	var bot := BotBateria.new(n, false)
	bot.diario = true
	n.add_child(bot)
	var c: CambioBateria = n.bateria.cambio
	var dados := []
	c.fallo.connect(func(cual: String) -> void: dados.append(cual))
	var abierta := [false]
	if ensena:
		Ayuda.automatica = true
		n._interfaz.child_entered_tree.connect(func(d: Node) -> void:
			if d is Dialogo:
				dichas.append(d.lineas[0].texto)
				abierta[0] = abierta[0] or t._dibujo._capas.puerta.visible
				(func() -> void: d.terminado.emit()).call_deferred())
	var bien: bool = await bot.cambiar(con, mal)
	n.set_physics_process(false)
	if ensena:
		Ayuda.automatica = false
		_es("el jefe explica cada paso, una vez y en orden", Lecciones.DE_BATERIA.map(func(l: String) -> int: return dichas.find(Lecciones.frases(l, n)[0]) - dichas.find(Lecciones.frases("l_llave", n)[0])), [0, 1, 2, 3, 4, 5, 6, 7, 8])
		_es("y no vuelve a explicarlos", Lecciones.DE_BATERIA.all(func(l: String) -> bool: return l in Guardado.leer("explicado")), true)
		_es("con la puerta abierta a la vista", [abierta[0], t._dibujo._capas.puerta.visible], [true, false])
		_es("ningún botón sin poner", dichas.any(func(f: String) -> bool: return "{" in f), false)
	_es("batería con %s%s" % [con, ", " + mal if mal else ""], [bien, c.hecho, dados], [true, true, {"": [], "enchufada": ["chispazo"], "lejos": []}[mal]])
	print("    batería con %s %s: %.1f s, %d estrellas" % [con, mal, c.tiempo, c.estrellas()])
	_es("batería con %s: las estrellas, con su tiempo" % con, [c.maquina, c.estrellas()], [con, 2 if mal == "enchufada" else 3])
	_es("la nueva, llena; la gastada, cargando; y paga", [Bateria.queda(), Guardado.leer("bateria_cargando"), Guardado.leer("apuntes").size()], [1.0, true, 1])
	_es("el tiempo del pedido casi no corre", cuenta - n.tiempo < 6.0, true)
	_es("y se puede volver a subir", n.bateria.impide(t), "")
	bot.free()
	n.free()


# --- A pie --------------------------------------------------------------------

func _evento(accion: String, con_mando: bool, apretado := true) -> InputEvent:
	for ev: InputEvent in InputMap.action_get_events(accion):
		if (ev is InputEventJoypadButton) == con_mando and (ev is InputEventKey or ev is InputEventJoypadButton):
			var r: InputEvent = ev.duplicate()
			r.pressed = apretado
			return r
	return null


func _pasos(n: Node, cuantos: int, va := Vector2.ZERO) -> void:
	for i in cuantos:
		n._arrastre = va
		n._physics_process(1 / 60.0)
	n._arrastre = Vector2.ZERO


## Una máquina lleva un palet delante de los ojos.
func _con_carga(n: Node) -> Palet:
	n._poner_palet(Pedido.tipo("estandar"), n.traspaleta.punto_horquilla())
	var p: Palet = n.palets[-1]
	n.traspaleta.usar_horquilla()
	_pasos(n, 30)
	return p


func _a_pie() -> void:
	const LIBRES := {Nave.MUELLE: Vector2(640, 480), Nave.ANTESALA: Vector2(670, 480), Nave.MAQUINAS: Vector2(660, 560), Nave.MEDIANO: Vector2(660, 460)}
	var n: Node = await _almacen(["toro", "toro_agil", "electrica"])
	n.set_physics_process(false)
	n.set_process(false)
	Guardado.escribir("explicado", ["maquinas", "antesala", "usa_toro", "usa_toro_agil", "usa_electrica"])
	for p: Palet in n.palets:
		p.position = Vector2(-3000, -3000)
	_es("se empieza con la de siempre", n.maquina, "toro_agil")
	# Cada máquina, en cada sala, con carga y sin ella
	for id: String in n._maquinas():
		for sala: int in LIBRES:
			for carga: bool in [false, true]:
				n._subir(id)
				n.traspaleta.position = Nave.punto(sala, LIBRES[sala]) if sala != Nave.MUELLE else LIBRES[sala]
				n.traspaleta.dir = Vector2i.RIGHT
				if n.traspaleta is ToroBarato:
					n.traspaleta.rumbo = 0.0
				n.sala = sala
				var p: Palet = _con_carga(n) if carga else null
				var m: Traspaleta = n.traspaleta
				var antes := [m.position, m.dir, m._alzado]
				n._bajarse()
				var abajo: bool = n.a_pie() and m.vacia and n._aparcadas.get(id) == m and n.cabe_a_pie(n.traspaleta._huellas(n.traspaleta.position, Vector2i.DOWN)[0])
				_pasos(n, 20)
				var igual: bool = antes == [m.position, m.dir, m._alzado] and m.palet == p
				var alcance: String = n._para_montar()
				n._montarse()
				_es("%s en %s%s: bajar y subir" % [id, Nave.NOMBRES[sala], ", con carga" if carga else ""], [abajo, igual, alcance, n.maquina, n.traspaleta == m, m.palet == p], [true, true, id, id, true, true])
				if p:
					m.palet = null
					n.palets.erase(p)
					p.free()
	# En marcha y dentro del camión, no
	n.traspaleta.vel = Vector2(100, 0)
	n._bajarse()
	_es("en marcha no se baja", [n.a_pie(), n._aviso_pie], [false, "PARA LA MÁQUINA ANTES DE BAJARTE"])
	n.traspaleta.vel = Vector2.ZERO
	n._subir("traspaleta")
	n.sala = Nave.MUELLE
	n.traspaleta.position = Vector2(640, 200)
	n.traspaleta.dir = Vector2i.UP
	n._bajarse()
	_es("en el camión tampoco", n.a_pie(), false)
	# Dejar la traspaleta con un palet, coger el toro, volver y seguir
	n.traspaleta.position = Vector2(560, 470)
	n.traspaleta.dir = Vector2i.RIGHT
	var suyo := _con_carga(n)
	n._bajarse()
	_es("su palet no estorba en la cuenta", suyo in n.palets, false)
	_es("las demás no lo atraviesan", [n.cabe(suyo.huella(), [] as Array[Palet]), n.cabe_a_pie(Rect2(suyo.position, Vector2(10, 6)))], [false, false])
	var bot := BotBateria.new(n, false)
	n.add_child(bot)
	n.set_physics_process(true)
	bot.tics = 0
	_es("va a por el toro ágil andando", await bot.coger_maquina("toro_agil"), true)
	_es("vuelve al muelle con él", await bot.a_sala(Nave.MUELLE), true)
	print("    ir a por el toro y volver: %.1f s" % (bot.tics / 60.0))
	_es("en menos de 15 segundos", bot.tics < 15 * 60, true)
	_es("vuelve a la traspaleta", await bot.coger_maquina("traspaleta"), true)
	n.set_physics_process(false)
	_es("y sigue con su palet", [n.traspaleta.palet == suyo, suyo in n.palets], [true, true])
	n.traspaleta.usar_horquilla()
	_es("que se puede dejar", [n.traspaleta.palet, n.palets.count(suyo)], [null, 1])
	suyo.position = Vector2(-3000, -3000)
	# Una máquina en cada paso, a los dos lados: Alex siempre pasa y la puede quitar
	for i in Nave.PASOS.size():
		var paso: Dictionary = Nave.PASOS[i]
		var va := Vector2(paso.lado)
		for id: String in ["toro", "traspaleta"]:
			n._subir(id)
			var t: Traspaleta = n.traspaleta
			n.sala = paso.sala
			t.dir = Vector2i(paso.lado) if paso.lado.y != 0 else Vector2i.UP
			if t is ToroBarato:
				t.rumbo = Vector2(t.dir).angle()
			for lejos in range(10, 160, 5):
				t.position = Nave.centro_paso(i) - va * lejos
				if t._cabe_en(t.position, t.dir):
					break
			n._bajarse()
			var otra: int = Nave.PASOS[i ^ 1].sala
			var fuera: bool = n.a_pie()
			# Llega desde la otra sala
			n.traspaleta.position = Nave.centro_paso(i ^ 1) + va * 30
			n.sala = otra
			fuera = fuera and n._pasar(i ^ 1) and n.sala == paso.sala
			for d: Vector2 in [Vector2(70, 0), Vector2(-70, 0), Vector2(0, 80), Vector2(0, -80), Vector2(0, 50), Vector2(0, -50)]:
				if n.traspaleta._cabe_en(t.position + d, Vector2i.DOWN):
					bot.tics = 0
					n.set_physics_process(true)
					await bot.andar(t.position + d, 20.0)
					n.set_physics_process(false)
					if n._para_montar() == id:
						break
			n._montarse()
			_es("paso %d tapado con %s: se llega y se quita" % [i, id], [fuera, n.maquina], [true, id])
	bot.free()
	n.free()
	await _a_pie_rampa()
	await _a_pie_guardar()
	await _a_pie_botones()
	await _cambiar_de_mando()
	await _a_pie_usar()
	await _a_pie_primera()
	await _dibujo_modelo()


## Con una máquina en la rampa, el camión espera a que se quite.
func _a_pie_rampa() -> void:
	var n: Node = await _de_muelle_lleno([])
	n._subir("traspaleta")
	n.sala = Nave.MUELLE
	n.traspaleta.position = Vector2(Almacen.PUERTAS[0], 262)
	n.traspaleta.dir = Vector2i.UP
	_es("en la rampa se puede bajar", [n._bajarse(), n.a_pie()], [null, true])
	n.traspaleta.position = Vector2(640, 560)
	_es("el camión no sale", [n.parada_en(0), n._dentro(0), n._dentro(1)], [true, true, false])
	n.camiones._salir(0)
	_es("y dice por qué", "QUITA LA MÁQUINA" in n.camiones.aviso, true)
	n._subir("traspaleta")
	n.traspaleta.position = Vector2(640, 560)
	await get_tree().create_timer(0.5).timeout
	_es("al quitarla, sale", 0 in n._abiertas, false)
	n.free()


## Máquinas en salas distintas, con carga, y Alex andando. Y una partida de antes.
func _a_pie_guardar() -> void:
	var n: Node = await _almacen(["toro", "electrica"])
	n.set_physics_process(false)
	n.set_process(false)
	var cambia := func(id: String) -> void:  # de una a otra sin que las demás se muevan
		if not n.a_pie():
			n._bajarse()
		n._subir(id)
	for p: Palet in n.palets:
		p.position = Vector2(200 + 140 * n.palets.find(p), 606)
	cambia.call("electrica")
	n.sala = Nave.MUELLE
	n.traspaleta.position = Vector2(200, 480)
	n.traspaleta.dir = Vector2i.RIGHT
	var suyo := _con_carga(n)
	suyo.precintar()
	cambia.call("toro")
	n.sala = Nave.MEDIANO
	n.traspaleta.position = Nave.punto(Nave.MEDIANO, Vector2(660, 460))
	n._bajarse()
	n._subir("traspaleta")
	n.sala = Nave.ANTESALA
	n.traspaleta.position = Nave.punto(Nave.ANTESALA, Vector2(670, 480))
	n._bajarse()
	n.sala = Nave.MUELLE
	n.traspaleta.position = Vector2(640, 500)
	var foto := func(x: Node) -> Array:
		return [x.maquina, x.traspaleta.position.round(), x.sala, x.palets.size()] + ["traspaleta", "electrica", "toro"].map(func(id: String) -> Array:
			var m: Traspaleta = x._aparcadas[id]
			return [m.position.round(), m.dir, snappedf(m._alzado, 0.1), m.vacia, m.palet != null and m.palet.precintado])
	var antes: Array = foto.call(n)
	NaveGuardada.guardar(n)
	Guardado.guardar()
	n.free()
	Guardado.cargar()
	n = await _abrir_muelle()
	_es("a pie y las tres en salas distintas: igual al volver", foto.call(n), antes)
	_es("no se paga dos veces el palet", n.en_paradas().size(), 1)
	n._subir("electrica")
	_es("y se sigue con la eléctrica y su palet", [n.traspaleta.palet != null, n.palets.size()], [true, antes[3] + 1])
	# Con una placa en la horquilla
	n.traspaleta.usar_horquilla()
	n._bajarse()
	n._subir("traspaleta")
	n.sala = Nave.MUELLE
	n.traspaleta.position = Vector2(700, 480)
	var placa: Palet = n.placas[0]
	placa.zona = n.EN_SUELO
	placa.position = n.traspaleta.punto_horquilla()
	n.traspaleta.usar_horquilla()
	_es("lleva una placa", n.traspaleta.palet, placa)
	n._bajarse()
	NaveGuardada.guardar(n)
	Guardado.guardar()
	n.free()
	Guardado.cargar()
	n = await _abrir_muelle()
	_es("la placa sigue en la horquilla", [n._aparcadas.traspaleta.palet != null, n._aparcadas.traspaleta.palet in n.placas, n.placas.size()], [true, true, 3])
	# Las de antes no saben de máquinas paradas ni de la última usada
	n._subir("toro")
	n.traspaleta.position = Vector2(640, 500)
	n.sala = Nave.MUELLE
	NaveGuardada.guardar(n)
	var viejo: Dictionary = Guardado.leer("nave")
	viejo.erase("aparcadas")
	viejo.erase("bateria")
	viejo.placas = viejo.placas.map(func(a: Array) -> Array: return a.slice(0, 4))
	Guardado.escribir("maquina", "")
	Guardado.guardar()
	n.free()
	Guardado.cargar()
	n = await _abrir_muelle()
	_es("una partida de antes: en el toro y las demás en su plaza", [n.maquina, n._aparcadas.keys(), n._aparcadas.traspaleta.position == n._plaza("traspaleta")], ["toro", ["traspaleta", "electrica"], true])
	n.free()
	# A medias con la batería
	n = await _almacen(["toro"])
	n.set_physics_process(false)
	Guardado.escribir("bateria", 0.0)
	n._subir("toro")
	n.traspaleta.position = Bateria.sitio_toro()
	n.traspaleta.dir = Vector2i.UP
	n.traspaleta.rumbo = -PI / 2
	n.sala = Nave.MAQUINAS
	n._bajarse()
	n.bateria._cabina()
	n.bateria._lado()
	n.bateria._lado()
	n._subir("traspaleta")
	n.traspaleta.dir = Vector2i.LEFT
	n.traspaleta.position = Bateria.dentro() - n.traspaleta._punto(Vector2i.LEFT)
	n._usar_horquilla()
	_es("saca la batería", n.bateria.lleva() != null, true)
	NaveGuardada.guardar(n)
	Guardado.guardar()
	n.free()
	Guardado.cargar()
	n = await _abrir_muelle()
	_es("a medias: la puerta, el toro y la batería en la traspaleta", [n.bateria.cambio.puerta, n.bateria.cambio.enchufada, n.bateria.toro() != null, n.bateria.lleva() != null, n.maquina], [true, false, true, true, "traspaleta"])
	n.free()


## Con teclado, con mando y con el dedo.
func _a_pie_botones() -> void:
	for modo: String in ["teclado", "mando", "dedo"]:
		var tactil := Ui.tactil
		Ui.tactil = modo == "dedo"
		Mando.activo = modo == "mando"
		var n: Node = await _almacen(["herramientas"])
		n.set_physics_process(false)
		n.set_process(false)
		for p: Palet in n.palets:
			p.position = Vector2(200 + 140 * n.palets.find(p), 606)
		n._subir("traspaleta")
		n.sala = Nave.MUELLE
		n.traspaleta.position = Vector2(700, 540)
		_pasos(n, 30)
		var pulsa := func(accion: String, segundos := 0.05) -> void:
			if modo == "dedo":
				await get_tree().process_frame
				var b: Control = n._btn_usar if accion == "usar" else n._btn_montar
				_es("dedo: se ve el botón de " + accion, b.visible, true)
				n._poner_dedo(3, b.get_global_rect().get_center())
				n._quitar_dedo(3)
				return
			n._input(_evento(accion, modo == "mando"))
			_pasos(n, int(segundos * 60))
			n._input(_evento(accion, modo == "mando", false))
		await pulsa.call("montar")
		_es(modo + ": baja", n.a_pie(), true)
		_pasos(n, 5)
		_es(modo + ": se marca con un borde", n._borde.marca, n._aparcadas.traspaleta)
		if modo == "dedo":
			_es("dedo: a pie no hay horquilla", [n._btn_horquilla.visible, n._btn_inclinar.visible], [false, false])
		await pulsa.call("montar")
		_es(modo + ": sube", n.maquina, "traspaleta")
		var p := _con_carga(n)
		_pasos(n, 30)
		if modo != "dedo":
			var k: Control = n._medidor._teclas[1]
			_es(modo + ": el equilibrio dice su tecla", [k.visible, k.get_child(0).text], [true, "RB" if modo == "mando" else "E"])
			n._input(_evento("inclinar_derecha", modo == "mando"))
			_es(modo + ": enderezar no baja de la máquina", n.a_pie(), false)
		else:
			_es("dedo: el equilibrio, sin teclas", n._medidor._teclas[1].visible, false)
		await pulsa.call("montar")
		_es(modo + ": baja con carga", [n.a_pie(), n._aparcadas.traspaleta.palet], [true, p])
		# Y arreglar un hueco
		var h: Vector2 = n.huecos[0]
		n.traspaleta.position = h + Vector2(0, 30)
		_pasos(n, 5)
		_es(modo + ": el hueco se marca", n._borde.marca, n._agujeros[h])
		await pulsa.call("usar")
		_pasos(n, int(Ajustes.SEGUNDOS_CEMENTO * 60) + 5)
		_es(modo + ": arregla el hueco", h in n.huecos, false)
		n.free()
		Ui.tactil = tactil
		Mando.activo = false


## Se pasa del teclado al mando y al dedo jugando: lo que hay a la vista cambia en el momento.
func _cambiar_de_mando() -> void:
	var n: Node = await _almacen([])
	n.set_physics_process(false)
	n.set_process(false)
	var mando := InputEventJoypadButton.new()
	mando.button_index = JOY_BUTTON_B
	mando.pressed = true
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_W
	tecla.pressed = true
	var dedo := InputEventScreenTouch.new()
	dedo.pressed = true
	dedo.position = Vector2(-50, -50)
	var falso: InputEventScreenTouch = dedo.duplicate()
	falso.device = InputEvent.DEVICE_ID_EMULATION
	n._explicar("l_coger", Lecciones.frases.bind("l_coger", n))
	var d: Dialogo = n._interfaz.get_children().filter(func(c: Node) -> bool: return c is Dialogo)[0]
	var saltar := _boton(d, "SALTAR")
	_es("la explicación se puede saltar", saltar != null, true)
	n._letrero.poner("usar", "ABRIR")
	n._aviso_nuevo = "x"
	n._aviso_otra_vez = func() -> String: return n.TEXTO_DESPACIO[n._carga_alta()]
	var panel := Ui.cuadro(n._interfaz, "INFORMACIÓN", [], [], -1, false)
	var pasos := Ui.poner_mensaje(panel, "")
	Mando.al_cambiar(pasos, func() -> void: pasos.text = Lecciones.pasos())
	for c: Array in [[mando, "pulsa A", "X", "B", "pulsa X"], [tecla, "pulsa ESPACIO", "C", "ESC", "pulsa C"], [dedo, "toca SUBIR / BAJAR", "", "", "toca el botón"],
			[tecla, "pulsa ESPACIO", "C", "ESC", "pulsa C"], [falso, "pulsa ESPACIO", "C", "ESC", "pulsa C"]]:
		if Mando.cambia(c[0]):
			Mando.avisar(get_tree())
		var que: String = c[1]
		_es(que + ": lo dice el jefe", que in d._texto.text, true)
		n._letrero.poner("usar", "ABRIR")
		_es(que + ": el letrero", [n._letrero._tecla.visible, n._letrero._nombre.text if c[2] != "" else ""], [c[2] != "", c[2]])
		_es(que + ": el de saltar", saltar.get_child(0).text, c[3])
		_es(que + ": los pasos del botón !", c[4] in pasos.text, true)
		_es(que + ": la palanca y los botones de la pantalla", [n._palanca.visible, n._btn_horquilla.anchor_left, n._btn_usar.anchor_left], [Ui.tactil, float(Ui.tactil), float(Ui.tactil)])
		_es(que + ": el cartel de abajo", "C" in n._aviso_nuevo.substr(5), que == "pulsa ESPACIO")
	saltar.pressed.emit()
	await get_tree().process_frame
	_es("y al saltarla se sigue jugando", [n._hablando, n.estado], [false, n.Estado.JUGANDO])
	for cual: String in Lecciones.TEXTOS:
		var t: String = Lecciones.frases(cual, n)[0]
		_es("%s: una frase corta" % cual, [t.count(". "), t.length() < 105], [0, true])
	Ui.tactil = false
	Mando.activo = false
	n.free()


func _a_pie_usar() -> void:
	var n: Node = await _almacen(["herramientas"])
	n.set_physics_process(false)
	n.set_process(false)
	n._subir("traspaleta")
	n.sala = Nave.MUELLE
	n.traspaleta.position = Vector2(700, 470)
	n._bajarse()
	for sitio: Vector2 in [n.FLEJES, n.FILM]:
		var tardan := []
		for a_mano: bool in [false, true]:
			n._poner_palet(Pedido.tipo("estandar"), sitio)
			var p: Palet = n.palets[-1]
			n.traspaleta.position = sitio + Vector2(0, 40)
			n.traspaleta.vel = Vector2.ZERO
			_es("puede precintar en %s" % sitio, "PRECINTARLO" in n._para_usar().get("texto", ""), true)
			if a_mano:
				n._usar()
			var tics := 0
			while not p.precintado and tics < 900:
				_pasos(n, 1)
				tics += 1
			tardan.append(tics)
			n.palets.erase(p)
			p.free()
		_es("a mano tarda la mitad: %s" % [tardan], absf(tardan[0] / 2.0 - tardan[1]) < 4, true)
	var h: Vector2 = n.huecos[0]
	n.traspaleta.position = h
	_es("no se cae por un hueco", n.cabe_a_pie(n.traspaleta._huellas(h, Vector2i.DOWN)[0]), true)
	n._usar()
	_pasos(n, 30)
	_pasos(n, 20, Vector2.RIGHT)
	_es("si se mueve, lo deja", [n._arreglando, h in n.huecos], [Vector2.INF, true])
	# Anda más que la traspaleta cargada
	_es("anda más deprisa que con la traspaleta", Ajustes.ALEX.velocidad > Ajustes.TRASPALETA.velocidad, true)
	n.free()


## Las traspaletas y Alex, del modelo 3D: la carga va sobre las púas, y la memoria se suelta al salir.
func _dibujo_modelo() -> void:
	for id: String in ["traspaleta", "electrica"]:
		var n: Node = await _almacen(["electrica"])
		n.set_physics_process(false)
		n.set_process(false)
		if not n.a_pie():
			n._bajarse()
		n._subir(id)
		for p: Palet in n.palets:
			p.position = Vector2(200 + 140 * n.palets.find(p), 606)
		n.traspaleta.position = Vector2(640, 440)
		n.traspaleta.dir = Vector2i.RIGHT
		var t: Traspaleta = n.traspaleta
		var suyo := _con_carga(n)
		var peor := 0.0
		for i in 160:
			_pasos(n, 1, Vector2.from_angle(i * TAU / 80) * 0.8)
			if i > 10:
				var va: Vector2 = suyo.position - t.position - t._desvio
				peor = maxf(peor, absf(angle_difference(va.angle(), t.tipo.punto_en(t.rumbo_visto()).angle())))
		_es("%s: la carga, sobre las púas" % id, rad_to_deg(peor) < 6.0, true)
		print("    %s: la carga se aparta %.1f grados de las púas" % [id, rad_to_deg(peor)])
		_pasos(n, 60)
		n._bajarse()
		_es("%s vacía, sin Alex, y Alex a pie" % id, [t._modelo._capas.alex.visible, t._modelo._capas.timon.visible, n.a_pie()], [false, true, true])
		n.free()
		NaveGuardada.borrar()
	_es("al salir del almacén no queda ninguna hoja en memoria", HojaModelo.ocupan(), {})
	var todas := HojaModelo.las_de(["", "traspaleta", "electrica", "toro", "toro_agil"])
	var cuanto := 0
	for nombre: String in HojaModelo.ocupan():
		print("    %s: %.1f MB" % [nombre, HojaModelo.ocupan()[nombre] / 1048576.0])
		cuanto += HojaModelo.ocupan()[nombre]
	_es("todas juntas, menos de 50 MB", [todas.size(), cuanto < 50 * 1048576], [9, true])
	# Ninguna dirección se queda sin dibujo
	var faltan := []
	for h in todas:
		for capa: String in h.dibujos:
			if capa != "puerta" and (h.dibujos[capa].size() != (32 if capa.begins_with("anda") or capa.begins_with("tira") else 64) or null in h.dibujos[capa]):
				faltan.append(capa)
	_es("todas las direcciones tienen dibujo", faltan, [])


## Partida nueva: empieza andando, el tiempo espera y coge la traspaleta. Y al comprar el toro.
func _a_pie_primera() -> void:
	# La sala de máquinas, abierta en cualquier partida nueva: con todos los suelos y sin comprar nada
	for semilla in 4:
		_nueva()
		_es("una partida nueva empieza sin compras", [Guardado.leer("pedido"), Guardado.leer("compras"), Guardado.leer("maquina")], [1.0, [], ""])
		Guardado.escribir("fase", "carga")
		Guardado.escribir("explicado", ["almacen", "maquinas"])
		Guardado.escribir("explicacion", 4.0)
		Guardado.escribir("suelo_semilla", semilla)
		var m: Node = await _abrir_muelle()
		var b := BotBateria.new(m, false)
		m.add_child(b)
		m.set_physics_process(true)
		_es("sala de máquinas abierta en una partida nueva (suelo %d)" % semilla, [await b.ir_a_sala(Nave.MAQUINAS), m._aparcadas.keys(), Nave.sala_de(m._aparcadas.traspaleta.position)], [true, ["traspaleta"], Nave.MAQUINAS])
		m.free()
		NaveGuardada.borrar()
	_nueva()
	Guardado.escribir("fase", "carga")
	Guardado.escribir("explicado", ["almacen", "maquinas"])
	Guardado.escribir("explicacion", 4.0)
	var n: Node = await _abrir_muelle()
	_es("empieza a pie", [n.a_pie(), n.sala, n._aparcadas.keys()], [true, Nave.MUELLE, ["traspaleta"]])
	var t0: float = n.tiempo
	var bot := BotBateria.new(n, false)
	n.add_child(bot)
	n.set_physics_process(true)
	for i in 10:
		await get_tree().physics_frame
	_es("le dice a dónde ir", [n._pista.text, n._flecha.visible], ["VE A LA SALA DE MÁQUINAS, A LA DERECHA, A POR LA TRASPALETA", true])
	_es("y la coge", await bot.coger_maquina("traspaleta"), true)
	_es("hasta entonces no corre el tiempo", n.tiempo, t0)
	print("    ir a por la primera traspaleta: %.1f s" % (bot.tics / 60.0))
	for i in 30:
		await get_tree().physics_frame
	_es("y luego sí", n.tiempo < t0, true)
	n.free()
	NaveGuardada.borrar()
	Guardado.escribir("pedido", 4.0)
	Guardado.escribir("compras", ["toro"])
	Guardado.escribir("bateria", 1.0)
	Guardado.escribir("explicado", ["camiones"])
	n = await _abrir_muelle()
	for i in 700:
		n._physics_process(1 / 60.0)
	_es("comprado el toro, sigue con la última", n.maquina, "traspaleta")
	_es("y le manda a por él", n._pista.text, "PULSA F PARA BAJARTE Y VE A LA SALA DE MÁQUINAS A POR EL TORO")
	var con_ella: float = n.tiempo_total
	n._subir("toro")
	n.free()
	NaveGuardada.borrar()
	n = await _abrir_muelle()
	_es("al pedido siguiente, con el toro y sin tiempo de más", [n.maquina, con_ella - n.tiempo_total], ["toro", Ajustes.A_PIE_SEGUNDOS])
	n.free()


func _abrir_estanterias(nivel: int, guardar: bool, semilla: int) -> BotEstanterias:
	_nueva()
	Ayuda.automatica = false
	Estanterias.nivel = nivel
	Estanterias.guardar = guardar
	Estanterias.semilla = semilla
	Estanterias.con_premio = true
	var e: Estanterias = load("res://escenas/estanterias.tscn").instantiate()
	add_child(e)
	await get_tree().process_frame
	return BotEstanterias.new(e)


func _cerrar_estanterias(bot: BotEstanterias) -> void:
	Estanterias.semilla = -1
	bot.e.free()
	await get_tree().process_frame


func _oir_al_jefe(e: Estanterias) -> String:
	var dice := ""
	for i in 20:
		for d in e._interfaz.get_children():
			if d is Dialogo:
				dice = d.lineas[0].texto
				d.siguiente()
		await get_tree().process_frame
	return dice


func _coger_y_llevar(bot: BotEstanterias, u: String) -> bool:
	if bot.e.maquina == "traspaleta" and PedidoEstanterias.altura(u) > 0 and not bot.cambiar_maquina():
		return false
	return bot.a_estante(PedidoEstanterias.letra(u)) and bot.trabajar(PedidoEstanterias.altura(u))


func _estanterias() -> void:
	for nivel in [1, 2]:
		var p := PedidoEstanterias.crear(nivel, false, 5)
		_es("nivel %d: palets y sitios" % nivel, [p.lista.size(), p.ocupadas.size()], [[3, 4], [5, 8]][nivel - 1])
		_es("nivel %d: hasta qué altura" % nivel, p.lista.map(PedidoEstanterias.altura).max(), nivel - 1)
		_es("nivel %d, guardar: libres los de la hoja" % nivel, PedidoEstanterias.crear(nivel, true, 5).ocupadas.size(), nivel * 4 - p.lista.size())
	for agil in [false, true]:
		for nivel in [1, 2] if not agil else [2]:
			for guardar in [false, true]:
				var bot := await _abrir_estanterias(nivel, guardar, 11)
				if agil:
					Guardado.escribir("compras", ["toro_agil"])
				var bien := true
				var lista: Array = bot.e.hoja.lista.duplicate()
				if not guardar:
					lista.sort_custom(func(a: String, b: String) -> bool: return PedidoEstanterias.altura(a) < PedidoEstanterias.altura(b))
				for u: String in lista:
					if guardar:
						if bot.e.maquina == "traspaleta" and PedidoEstanterias.altura(u) > 0:
							bien = bien and bot.cambiar_maquina()
						bien = bien and bot.a_la_zona(Estanterias.ENTRADA)
						bot.e._pulsar_accion()
						bien = bien and _coger_y_llevar(bot, u)
					else:
						bien = bien and _coger_y_llevar(bot, u) and bot.a_la_zona(Estanterias.SALIDA)
						bot.e._pulsar_accion()
				var h := bot.e.hoja
				var que := "%s, nivel %d%s" % ["guardar" if guardar else "preparar", nivel, " con el ágil" if agil else ""]
				_es(que, [bien, h.pendientes(), h.errores, h.golpes, bot.e.estado], [true, [] as Array[String], 0, 0, Almacen.Estado.FIN])
				_es(que + ": tres estrellas", h.estrellas(), 3)
				_es(que + ": paga", Guardado.leer("dinero"), h.lista.size() * Ajustes.ESTANTERIA_EUROS)
				print("    %s: %.0f s" % [que, h.tiempo])
				await get_tree().create_timer(0.9).timeout
				_es(que + ": el jefe", await _oir_al_jefe(bot.e), Estanterias.FRASE_BIEN)
				await _cerrar_estanterias(bot)
	# Uno equivocado: se paga, se devuelve y se sigue
	var bot := await _abrir_estanterias(1, false, 11)
	var h := bot.e.hoja
	var malo: String = h.ocupadas.filter(func(u: String) -> bool: return u not in h.lista)[0]
	_es("coge el que no es y no avisa", [_coger_y_llevar(bot, malo), h.errores], [true, 0])
	bot.a_la_zona(Estanterias.SALIDA)
	bot.e._pulsar_accion()
	_es("se ve al entregarlo", h.errores, 1)
	_es("lo que dice el jefe", await _oir_al_jefe(bot.e), Estanterias.FRASE_MAL % [h.lista[0], malo])
	_es("hay que devolverlo", bot.e.fuera_de_sitio(), [malo] as Array[String])
	bot.e._pulsar_accion()
	_es("lo devuelve", [bot.a_estante(PedidoEstanterias.letra(malo)), bot.trabajar(0), bot.e.fuera_de_sitio()], [true, true, [] as Array[String]])
	for u in h.lista.duplicate():
		_coger_y_llevar(bot, u)
		bot.a_la_zona(Estanterias.SALIDA)
		bot.e._pulsar_accion()
	_es("y lo acaba", [bot.e.estado, h.estrellas(), h.paga(0)], [Almacen.Estado.FIN, 2, 3 * Ajustes.ESTANTERIA_EUROS - Ajustes.ESTANTERIA_ERROR])
	await _cerrar_estanterias(bot)
	# Golpes: torcido, y deprisa
	bot = await _abrir_estanterias(1, false, 11)
	h = bot.e.hoja
	bot.a_estante("A")
	_es("torcido, choca", [bot.trabajar(0, 90.0), h.golpes, h.limpio()], [false, 1, false])
	for i in 60:
		bot._tic(Vector2.ZERO)
	bot.e.vista.x = 0.0
	bot.e._entra = true
	for i in 200:
		if h.golpes == 2:
			break
		bot._tic(Vector2.ZERO)
	_es("deprisa, choca y rompe una caja", [h.golpes, bot.e.sitio["A-0"].rotas >= 1], [2, true])
	bot.e.vista.no_llega.connect(func() -> void: bot.e.set_meta("no_llega", true))
	bot.e._entra = false
	for i in 90:
		bot._tic(Vector2.UP)
	_es("la traspaleta no llega a la 1", [bot.e.has_meta("no_llega"), bot.e.vista.alto], [true, 0.0])
	_es("y se coge bien después", bot.trabajar(0) or bot.e.vista != null, true)
	await _cerrar_estanterias(bot)
	_es("la racha paga más", [0, 1, 9].map(func(r: int) -> float: return PedidoEstanterias.crear(1, false, 1).paga(r)), [75.0, 83.0, 113.0])
	Ayuda.automatica = true


## Los cuatro patios se pueden hacer en tres maniobras y el obrero no miente nunca.
func _aparcar() -> void:
	for cual: int in Ajustes.APARCAR:
		var p := Patio.new(Ajustes.APARCAR[cual])
		var piloto := PilotoAparcar.new(p, cual)
		var s := 0.0
		while not p.aparcado() and s < 90:
			var m := piloto.mandos()
			p.mover(m[0], m[1], 1 / 60.0)
			s += 1 / 60.0
		_es("aparca en el %d, sin golpes y en tres maniobras" % cual, [p.aparcado(), p.golpes, p.maniobras <= 3], [true, 0, true])
	# Las esquinas chocan aunque el centro pase de largo
	var q := Patio.new(Ajustes.APARCAR[5])
	_es("recto cabe", q.choca(Vector2(398, 240), Patio.SUR), {})
	_es("torcido da con la esquina", q.choca(Vector2(398, 240), Patio.SUR + 0.6).is_empty(), false)
	_es("sin moverse no gira", [q.ang, (func() -> float: q.mover(0, 1, 1); return q.ang).call()], [-PI / 2, -PI / 2])
	seed(5)
	var falsas := 0
	for i in 500:
		var p := Patio.new(Ajustes.APARCAR[[2, 5, 8, 11][i % 4]])
		p.pos = Vector2(p.plaza + randf_range(-200, 200), randf_range(216, 560))
		p.ang = Patio.SUR + randf_range(-1.6, 1.6)
		p.volante = randf_range(-1, 1)
		p.v = [-60.0, 0.0, 60.0][i % 3]
		if not p.choca(p.pos, p.ang).is_empty():
			continue
		var dice := p.indicacion()
		var pedal := -1 if p.v <= 0 else 1
		var antes := p.pos
		if dice in ["para", "dale"]:
			for j in 90:
				p.mover(pedal, p.volante, 1 / 60.0)
				if dice == "dale" and (antes.distance_to(p.pos) > 35 or p.pos.y < 218):
					break
			falsas += int((p.golpes > 0) != (dice == "para"))
	_es("indicaciones falsas del obrero", falsas, 0)
	randomize()
	# Los golpes y quien lo aparque van al recibo, y no se repite
	Guardado.escribir("pedido", 3.0)
	_es("toca en el 3", Partida.toca_aparcar(), true)
	Partida.acabar_aparcar(2, 1, true)
	_es("al recibo", Guardado.leer("apuntes"), [["Golpes al aparcar", -30.0], ["Te lo ha aparcado otro", -30.0]])
	_es("ya no toca", [Partida.toca_aparcar(), Guardado.leer("pedido_rotas")], [false, 1.0])
	Guardado.escribir("aparcado", false)
	Guardado.escribir("pedido", 5.0)
	_es("en el 5 no toca", Partida.toca_aparcar(), false)


## Desde el 2 el jefe siempre manda algo, y al acabar la lista vuelve a empezar.
func _encargos() -> void:
	var encargo: GDScript = load("res://scripts/encargo.gd")
	Guardado.escribir("moto_presentada", true)
	_es("sin nada que decir", range(2, 45).filter(func(n: int) -> bool: return encargo.lineas(n).is_empty()), [])
	_es("en el 1, nada", encargo.lineas(1), [])
	_es("en la segunda vuelta dice otra cosa", encargo.lineas(2) == encargo.lineas(_donde("aparcar", 13)), false)
	Guardado.escribir("pedido", 3.0)
	_es("toca", encargo.toca(), true)
	Guardado.escribir("encargo_visto", 3.0)
	_es("una vez por pedido", encargo.toca(), false)
	Guardado.escribir("almacen", "pequeno")
	_es("por su cuenta no hay jefe", range(2, 45).any(func(n: int) -> bool: return not encargo.lineas(n).is_empty()), false)


## El pedido en el que sale un juego, desde `desde`.
func _donde(juego: String, desde: int) -> int:
	while Vueltas.juego(desde) != juego:
		desde += 1
	return desde


## `juegos`, de doce en doce: todos, sin repetir, con las neveras seguidas de hielo y curling.
func _vuelta_bien(lista: Array) -> bool:
	var suyos := lista.duplicate()
	var todos: Array = Ajustes.PRIMERA_VUELTA.duplicate()
	suyos.sort()
	todos.sort()
	return suyos == todos and lista.slice(lista.find("neveras"), lista.find("neveras") + 3) == Vueltas.SEGUIDOS


func _vueltas() -> void:
	_es("la primera, en orden", range(1, 13).map(Vueltas.juego), Ajustes.PRIMERA_VUELTA)
	var mal := 0
	var distintas := {}
	for s in 300:
		Guardado.escribir("juegos_semilla", float(s), false)
		var antes := "curling"
		for v in range(1, 6):
			var lista: Array = range(v * 12 + 1, v * 12 + 13).map(Vueltas.juego)
			distintas[lista] = true
			mal += int(not _vuelta_bien(lista) or lista[0] == antes)
			antes = lista[-1]
	_es("300 partidas de seis vueltas: ninguno repetido", mal, 0)
	_es("y en otro orden", distintas.size() > 1000, true)
	_es("vueltas", [1, 12, 13, 24, 25, 60].map(Vueltas.vuelta), [0, 0, 1, 1, 2, 4])
	_es("el tope", Vueltas.grado(200), Ajustes.VUELTA_TOPE)
	Guardado.escribir("pedido", float(_donde("aparcar", 13)))
	_es("cada vuelta, otro patio", Partida.patio(), Ajustes.PATIOS[1])
	_es("y paga más", Partida.paga_vuelta(), 1.0 + Ajustes.PAGA_VUELTA[1])
	# Con el toro, lo que pagan los palets de media en cada pedido de la vuelta
	var media := func(v: int) -> float:
		var suma := 0.0
		for n: int in range(v * 12 + 1, v * 12 + 13).filter(func(k: int) -> bool: return Vueltas.juego(k) != "moto"):
			suma += (Ajustes.EUROS_VIAJE + Pedido.palets(n, 7, true).size() * Partida.euros_palet(n)) * Partida.paga_vuelta(n)
		return suma / 11
	var sube: float = media.call(1) / media.call(0)
	_es("la segunda vuelta paga alrededor de un 30 %% más: %.2f" % sube, sube > 1.25 and sube < 1.4, true)
	_es("la avería, solo en el 2", range(1, 13).filter(func(n: int) -> bool: return Averia.toca(n, 7) != ""), [2])
	_es("los piquetes, solo en el 8", range(1, 13).filter(func(n: int) -> bool: return Pedido.camino(n, 7).desvios.any(func(v: Dictionary) -> bool: return not v.has("atajo"))), [8])
	for n: int in range(1, 25):
		for s in 5:
			for v: Dictionary in Pedido.camino(n, s * 977 + 3).desvios:
				if v.has("atajo"):
					var r: Array = Pedido.camino(n, s * 977 + 3).recorrido.ruta_completa()
					var ahorra: int = r.find(v.hasta) - r.find(v.desde) - v.caminos[0].size() - 1
					if ahorra != 4 or v.caminos[0].any(func(c: Vector2i) -> bool: return c in r):
						_es("atajo del pedido %d, semilla %d" % [n, s], ahorra, 4)
	_es("los atajos, desde el 2", [1, 2, 9].map(func(n: int) -> bool: return Pedido.camino(n, 7).desvios.any(func(v: Dictionary) -> bool: return v.has("atajo"))), [false, true, true])

	# Partidas con los 14 pedidos de antes
	for caso: Array in [
			[{"pedido": 2, "fase": "carga"}, ["averia", "aparcar", "torre", "contrarreloj", "moto", "muelle", "cambio", "rivales", "neveras", "helada", "curling"]],
			[{"pedido": 4, "fase": "descarga", "deuda": 5161}, ["muelle", "averia", "aparcar", "torre", "contrarreloj", "moto", "cambio", "rivales", "neveras", "helada", "curling"]],
			[{"pedido": 13, "fase": "viaje", "aparcar_jugada": true, "averia_jugada": true, "torre_jugada": true, "moto_jugada": true}, ["helada", "curling"]],
			[{"pedido": 1, "fase": "viaje"}, Ajustes.PRIMERA_VUELTA]]:
		_en_disco(JSON.stringify({"version": 4, "actual": 0, "partidas": [caso[0]]}))
		var n: int = caso[0].pedido
		_es("de antes, por el %d: sigue con lo que le falta" % n, range(n, Vueltas.ultimo() + 1).map(Vueltas.juego), caso[1])
		var sigue := Vueltas.ultimo() + 1
		_es("de antes, por el %d: y después, otra vuelta entera" % n, _vuelta_bien(range(sigue, sigue + 12).map(Vueltas.juego)), true)
	_en_disco('{"version": 4, "actual": 0, "partidas": [{"pedido": 20, "fase": "carga", "aparcar_jugada": true, "averia_jugada": true, "torre_jugada": true, "moto_jugada": true}]}')
	_es("si los había jugado todos, la segunda", [Vueltas.vuelta(20), _vuelta_bien(range(20, 32).map(Vueltas.juego))], [1, true])
	_es("y puede comprar el almacén", Vueltas.ultimo() < 20, true)


func _tienda() -> void:
	await _filas_tienda()
	Guardado.escribir("pedido", 11.0)
	Partida.a_la_tienda = true
	_es("dice qué ayuda", Vueltas.consejo(), "Próximo pedido: carretera helada. Te ayudan: dirección, frenos y refrigeración")
	Partida.a_la_tienda = false
	_es("a medias de un pedido, el siguiente", Vueltas.proximo(), 12)
	Guardado.escribir("pedido", 1.0)
	_es("en el primero, cerrada", Partida.tienda_abierta(), false)
	Guardado.escribir("pedido", 2.0)
	_es("en cuanto se cobra, abierta", Partida.tienda_abierta(), true)
	Guardado.escribir("pedido", 6.0)
	_es("y después", Partida.tienda_abierta(), true)
	Guardado.escribir("dinero", 5000.0)
	Producto.uno("toro").comprar()
	_es("el toro espera al almacén", [Partida.tiene("toro"), Producto.uno("toro").comprado(), Producto.uno("toro").comprar()], [false, true, false])
	Producto.uno("herramientas").comprar()
	_es("las herramientas, al momento", Partida.tiene("herramientas"), true)
	Partida._montar_compras()
	_es("al volver, el toro está montado", [Partida.tiene("toro"), Guardado.leer("por_montar")], [true, []])
	Guardado.escribir("deuda", 0.0)
	Guardado.escribir("pedido", 13.0)
	_es("el almacén no se compra a medias de un pedido", Producto.uno("almacen").motivo(), "Termina antes el pedido")
	for j: String in Ajustes.JUEGOS:
		for id: String in Ajustes.JUEGOS[j].ayudan:
			_es("%s: %s se vende" % [j, id], Producto.uno(id) != null and Producto.uno(id).disponible, true)


func _mejoras_camion() -> void:
	var antes := [Partida.giro_suave(), Partida.frenada_suave(), Partida.paga_mejoras()]
	var precios := Producto.uno("frenos").precios
	var suma := 0
	for euros in precios:
		suma += euros
	Guardado.escribir("dinero", 5.0 * suma)
	for id: String in Ajustes.PIEZAS:
		if id in ["motor", "turbo"]:
			var suyos: Array[int] = Producto.uno(id).precios
			_es(id + ", tres niveles, cada uno más caro", suyos.size() == 3 and suyos[0] < suyos[1] and suyos[1] < suyos[2], true)
			continue
		for n in Ajustes.NIVELES_PIEZA:
			_es("%s, nivel %d" % [id, n + 1], [Producto.uno(id).cuesta(), Producto.uno(id).comprar()], [float(precios[n]), true])
		_es(id + ", no hay más niveles", Producto.uno(id).comprado(), true)
	_es("cuestan", Guardado.leer("dinero"), 0.0)
	_es("se montan al volver", Partida.pieza("frenos"), 0)
	Partida._montar_compras()
	_es("los tres niveles", [Partida.pieza("frenos"), Partida.camion_fino()], [3, true])
	_es("aguanta más y paga más", [Partida.giro_suave() > antes[0], Partida.frenada_suave() > antes[1], Partida.paga_mejoras() > antes[2]], [true, true, true])


const OCHO := {"derecha": 0, "derecha abajo": 45, "abajo": 90, "izquierda abajo": 135, "izquierda": 180, "izquierda arriba": -135, "arriba": -90, "derecha arriba": -45}


func _boton_raton(cual: MouseButton, baja: bool, donde: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = cual
	e.pressed = baja
	e.position = donde
	Input.parse_input_event(e)


func _pulsar(que: String) -> void:
	for a: String in ["arriba", "abajo", "izquierda", "derecha", "horquilla"]:
		if a in que:
			Input.action_press(a)
		else:
			Input.action_release(a)


## El camión va hacia el lado de la pantalla que se pulsa, mire hacia donde mire.
func _apuntar() -> void:
	var tic := 1 / 60.0
	var pista: Node = load("res://escenas/pista.tscn").instantiate()
	add_child(pista)
	pista.set_physics_process(false)
	pista.persecucion.process_mode = Node.PROCESS_MODE_DISABLED
	pista.estado = 0
	var c: CamionReparto = pista.camion
	var lleva := func(que: String, segundos: float) -> void:
		_pulsar(que)
		for i in roundi(segundos / tic):
			pista._physics_process(tic)
	var pon := func(donde: Vector2, rumbo: float, vel: float) -> void:
		_pulsar("")
		c.position = donde
		c.rumbo = rumbo
		c.vel = vel
		c.volante = 0.0
		c._lado = 0.0
	# Lo que se ha movido en la pantalla, no en el mapa: la cámara no lo tiene que cambiar
	var en_pantalla := func(antes: Vector2) -> Vector2:
		return pista._camara.get_canvas_transform().basis_xform(c.position - antes)
	var campo := Carretera.centro(Vector2i(8, 7))

	for vel: float in [0.0, 160.0, 280.0]:
		for mira: String in OCHO:
			for pulsa: String in OCHO:
				pon.call(campo, deg_to_rad(OCHO[mira]), vel)
				lleva.call(pulsa, 5.0)
				var antes := c.position
				lleva.call(pulsa, 0.5)
				var va: Vector2 = en_pantalla.call(antes)
				_es("mirando a %s a %d, pulsa %s" % [mira, vel, pulsa], va.length() > 40 and absf(angle_difference(va.angle(), deg_to_rad(OCHO[pulsa]))) < deg_to_rad(3), true)

	# Gira por el lado más corto, sin ponerse de lado de golpe y empezando enseguida
	pon.call(campo, 0.0, 160.0)
	var peor := 0.0
	var gira := 0.0
	_pulsar("arriba")
	for i in 60:
		var r := c.rumbo
		pista._physics_process(tic)
		gira += angle_difference(r, c.rumbo)
		peor = maxf(peor, absf(angle_difference(r, c.rumbo)))
		if i == 5:
			_es("responde antes de una décima", gira < -deg_to_rad(3), true)
	_es("por el lado más corto", gira < 0, true)
	_es("poco a poco", rad_to_deg(peor) < 3.0, true)
	pon.call(campo, 0.0, 160.0)
	lleva.call("arriba", 0.25)
	lleva.call("", 0.2)
	var se_queda := c.rumbo
	var iba := c.vel
	lleva.call("", 1.0)
	_es("toque corto: se queda en un ángulo intermedio", [rad_to_deg(-se_queda) > 5 and rad_to_deg(-se_queda) < 45, absf(angle_difference(se_queda, c.rumbo)) < deg_to_rad(2)], [true, true])
	_es("y pierde velocidad", c.vel < iba, true)
	pon.call(campo, 0.0, 0.0)
	lleva.call("arriba izquierda", 0.0)
	lleva.call("horquilla", 2.0)
	_es("parado, el freno es la marcha atrás", [c.vel, c.position.x < campo.x], [-Ajustes.CAMION_MARCHA_ATRAS, true])
	pon.call(campo, 0.0, 200.0)
	lleva.call("arriba horquilla", 0.6)
	_es("frena aunque se siga pulsando un lado", c.vel < 60, true)
	pon.call(campo, 0.0, 0.0)
	lleva.call("arriba horquilla", 4.0)
	_es("marcha atrás, el morro va hacia donde se pulsa", c.rumbo < -deg_to_rad(20) and c.vel < 0, true)
	pon.call(campo, 0.0, 160.0)
	lleva.call("derecha", 3.0)
	_es("pulsando no se va a la derecha", absf(rad_to_deg(c.rumbo)) < 0.5, true)

	# La vuelta a la carretera de la pista: izquierda, arriba, derecha y abajo, solo con la
	# flecha de cada tramo. Se cambia de flecha al llegar a la esquina
	pon.call(Carretera.centro(Vector2i(8, 5)) + Vector2(0, -44), PI, 100.0)
	var fuera := 0
	var pasos := 0
	for tramo: Array in [["izquierda", Vector2i(2, 5)], ["arriba", Vector2i(2, 2)], ["derecha", Vector2i(10, 2)], ["abajo", Vector2i(10, 5)]]:
		var hacia := Vector2.from_angle(deg_to_rad(OCHO[tramo[0]]))
		var esquina := Carretera.centro(tramo[1])
		var tope := 0
		while (esquina - c.position).dot(hacia) > 175 and tope < 1500:
			lleva.call(tramo[0], tic)
			fuera += int(carretera_de(pista) != Carretera.Suelo.CALZADA)
			pasos += 1
			tope += 1
		_es("llega al final del tramo hacia %s" % tramo[0], tope < 1500, true)
	_es("la vuelta entera sin salirse (%d de %d fuera)" % [fuera, pasos], fuera, 0)

	# Campo a través en diagonal, cruzando la carretera
	pon.call(Carretera.centro(Vector2i(4, 2)) + Vector2(-500, -500), 0.0, 0.0)
	var suelos := []
	for i in 90:
		lleva.call("derecha abajo", tic * 5)
		if suelos.is_empty() or suelos[-1] != carretera_de(pista):
			suelos.append(carretera_de(pista))
	_es("cruza la carretera en diagonal", Carretera.Suelo.CALZADA in suelos and suelos[-1] == Carretera.Suelo.FUERA, true)
	_es("sin que lo desvíe", absf(rad_to_deg(c.rumbo) - 45) < 1, true)

	# La palanca del móvil, la del mando y el ratón: en cualquier ángulo, sin redondear a 8
	_pulsar("")
	for grados: int in [20, 50, 110, 200, 287, 341]:
		var hacia := Vector2.from_angle(deg_to_rad(grados))
		for como: String in ["mando", "ratón"]:
			pon.call(campo, 0.0, 100.0)
			if como == "mando":
				for eje: Array in [["izquierda", -hacia.x], ["derecha", hacia.x], ["arriba", -hacia.y], ["abajo", hacia.y]]:
					if eje[1] > 0:
						Input.action_press(eje[0], eje[1])
			else:
				_boton_raton(MOUSE_BUTTON_LEFT, true, Vector2(5, 300))
				await get_tree().process_frame
			for i in 300:
				if como == "ratón":  # el cursor, siempre a ese lado del camión
					pista._cursor = c.get_global_transform_with_canvas().origin + hacia * 200
				pista._physics_process(tic)
			var antes := c.position
			for i in 30:
				if como == "ratón":
					pista._cursor = c.get_global_transform_with_canvas().origin + hacia * 200
				pista._physics_process(tic)
			var va: Vector2 = en_pantalla.call(antes)
			_es("%s a %d grados: va a %.1f" % [como, grados, rad_to_deg(va.angle())], va.length() > 40 and absf(angle_difference(va.angle(), hacia.angle())) < deg_to_rad(1), true)
			_pulsar("")
			if como == "ratón":
				_boton_raton(MOUSE_BUTTON_LEFT, false, Vector2(5, 300))
				await get_tree().process_frame
	pon.call(campo, 0.0, 0.0)
	_boton_raton(MOUSE_BUTTON_RIGHT, true, Vector2(5, 300))
	await get_tree().process_frame
	lleva.call("", 2.0)
	_es("el botón derecho, parado, da marcha atrás", c.vel, -Ajustes.CAMION_MARCHA_ATRAS)
	_boton_raton(MOUSE_BUTTON_RIGHT, false, Vector2(5, 300))
	await get_tree().process_frame
	# Cuanto más se empuja, más corre
	var corre := []
	for fuerza: float in [0.4, 0.7, 1.0]:
		pon.call(campo, 0.0, 0.0)
		Input.action_press("derecha", fuerza)
		for i in 240:
			pista._physics_process(tic)
		corre.append(c.vel)
	_pulsar("")
	_es("cuanto más se empuja la palanca, más corre: %s" % [corre], corre[0] < corre[1] and corre[1] < corre[2], true)
	for grados: int in [20, 50, 110, 200, -70]:
		pon.call(campo, 0.0, 100.0)
		pista._botones.acelerar.pulsado = true
		pista._palanca._apuntar(pista._palanca.get_global_rect().get_center() + Vector2.from_angle(deg_to_rad(grados)) * 80)
		lleva.call("", 5.0)
		_es("la palanca a %d grados" % grados, absf(angle_difference(c.rumbo, deg_to_rad(grados))) < deg_to_rad(1), true)
	# La palanca del dedo solo dirige: los pedales aceleran y frenan
	for c_d: Array in [[true, 0.3, 1.0], [true, 1.0, 1.0], [false, 1.0, 0.0]]:
		pon.call(campo, 0.0, 0.0)
		pista._botones.acelerar.pulsado = c_d[0]
		pista._palanca.valor = Vector2(c_d[1], 0)
		lleva.call("", 6.0)
		_es("palanca a %.1f, acelerador %s" % [c_d[1], c_d[0]], snappedf(c.vel / c.velocidad_maxima(), 0.01), c_d[2])
	pista._palanca.soltar()
	pon.call(campo, 1.0, 100.0)
	pista._botones.acelerar.pulsado = true
	lleva.call("", 2.0)
	_es("solo el acelerador: recto y sin irse a la derecha", [snappedf(c.rumbo, 0.001), c.vel > 100.0], [1.0, true])
	pista._botones.acelerar.pulsado = false
	pista._botones.frenar.pulsado = true
	lleva.call("", 5.0)
	_es("FRENAR para y luego da marcha atrás", c.vel, -Ajustes.CAMION_MARCHA_ATRAS)
	pista._botones.frenar.pulsado = false
	pon.call(campo, 0.0, 0.0)
	Ui.tactil = true
	pista._poner_mandos()
	_es("botones de cada modo", [pista._palanca.visible, pista._botones.frenar.visible, pista._botones.acelerar.visible, pista._botones.derecha.visible], [true, true, true, false])
	Guardado.escribir("conducir", "volante")
	pista._poner_mandos()
	_es("y con volante, los de antes", [pista._palanca.visible, pista._botones.frenar.visible, pista._botones.acelerar.visible, pista._botones.derecha.visible], [false, true, true, true])
	Ui.tactil = false
	pista._poner_mandos()
	_es("en el ordenador, ninguno", [pista._palanca.visible, pista._botones.acelerar.visible], [false, false])
	Guardado.escribir("conducir", "apuntar")
	pista.queue_free()
	await get_tree().process_frame


## El camión hace siempre lo que se pulsa. Se conduce la pista de PRUEBAS con los mandos de
## verdad, tick a tick: `pulsa` son acciones, y devuelve lo que ha girado en cada uno.
func _conducir() -> void:
	var tic := 1 / 60.0
	var pista: Node = load("res://escenas/pista.tscn").instantiate()
	add_child(pista)
	pista.set_physics_process(false)
	pista.persecucion.process_mode = Node.PROCESS_MODE_DISABLED
	pista.estado = 0
	var c: CamionReparto = pista.camion
	var lleva := func(pulsa: Array, segundos: float) -> PackedFloat32Array:
		for a: String in ["arriba", "abajo", "izquierda", "derecha"]:
			if a in pulsa:
				Input.action_press(a)
			else:
				Input.action_release(a)
		var giros := PackedFloat32Array()
		for i in roundi(segundos / tic):
			var antes := c.rumbo
			pista._physics_process(tic)
			giros.append(angle_difference(antes, c.rumbo))
		return giros
	var pon := func(donde: Vector2, rumbo: float, vel: float) -> void:
		lleva.call([], 0.4)
		c.position = donde
		c.rumbo = rumbo
		c.vel = vel
		c.volante = 0.0
	var gira_a := func(g: PackedFloat32Array, signo: int) -> bool:
		return Array(g).all(func(x: float) -> bool: return x * signo > 0)
	var suma := func(g: PackedFloat32Array) -> float: return Array(g).reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	var campo := Carretera.centro(Vector2i(8, 7))

	pon.call(campo, 0.0, 0.0)
	_es("parado no gira", suma.call(lleva.call(["derecha"], 1.0)), 0.0)
	pon.call(campo, 0.0, 160.0)
	var g: PackedFloat32Array = lleva.call(["arriba", "derecha"], 0.1)
	_es("responde antes de una décima", g[0] > 0 and suma.call(g) > deg_to_rad(3), true)
	pon.call(campo, 0.0, 160.0)
	g = lleva.call(["arriba", "izquierda"], 6.0)
	_es("una vuelta entera en el campo, sin pararse en ningún ángulo", [gira_a.call(g, -1), suma.call(g) < -TAU], [true, true])
	pon.call(campo, 0.0, 160.0)
	var corto: float = suma.call(lleva.call(["arriba", "derecha"], 0.08)) + suma.call(lleva.call(["arriba"], 0.5))
	pon.call(campo, 0.0, 160.0)
	var largo: float = suma.call(lleva.call(["arriba", "derecha"], 0.8))
	_es("toque corto, giro pequeño", corto > 0 and corto < 0.2 and largo > 5 * corto, true)
	var giraba := {}
	for v: float in [60.0, 160.0]:
		pon.call(campo, 0.0, v)
		var antes := c.position
		var dado: float = suma.call(lleva.call(["arriba", "derecha"], 1.0))
		giraba[v] = antes.distance_to(c.position) / dado
	_es("rápido gira más abierto", giraba[160.0] > giraba[60.0], true)

	# Cruza la carretera en diagonal, sin que ella lo desvíe
	var via := Carretera.centro(Vector2i(4, 2))
	for grados: int in [45, 20, -35, 160, 200]:
		var rumbo := deg_to_rad(grados)
		pon.call(via - Vector2.from_angle(rumbo) * 700, rumbo, 160.0)
		var suelos := []
		for i in 90:
			lleva.call(["arriba"], tic * 5)
			var s := carretera_de(pista)
			if suelos.is_empty() or suelos[-1] != s:
				suelos.append(s)
		_es("cruza a %d grados" % grados, Carretera.Suelo.CALZADA in suelos and suelos[-1] == Carretera.Suelo.FUERA, true)
		_es("y sale casi igual de recto que entró", absf(angle_difference(rumbo, c.rumbo)) < deg_to_rad(7), true)

	# Sale por la hierba y vuelve
	pon.call(via, 0.0, 200.0)
	g = lleva.call(["arriba", "derecha"], 0.8)
	_es("sale de la carretera girando", gira_a.call(g, 1), true)
	lleva.call(["arriba"], 2.0)
	_es("está en la hierba, al 60 %", [carretera_de(pista), roundf(c.vel)], [Carretera.Suelo.FUERA, 168.0])
	var volvio := false
	for i in 80:
		g = lleva.call(["arriba", "izquierda"] if c.rumbo > -0.8 else ["arriba"], 0.1)
		volvio = volvio or carretera_de(pista) == Carretera.Suelo.CALZADA
	_es("y vuelve a entrar", volvio, true)

	# En la carretera, girar contra ella: en recta, en curva y del revés
	for caso: Array in [[Vector2i(4, 2), 0.0, 1], [Vector2i(4, 2), 0.0, -1], [Vector2i(4, 2), PI, 1], [Vector2i(10, 2), 0.0, -1], [Vector2i(10, 3), PI / 2, -1], [Vector2i(2, 4), -PI / 2, -1]]:
		pon.call(Carretera.centro(caso[0]), caso[1], 200.0)
		g = lleva.call(["arriba", "derecha" if caso[2] > 0 else "izquierda"], 1.0)
		_es("obedece en %s" % [caso], [gira_a.call(g, caso[2]), absf(suma.call(g)) > 0.7], [true, true])

	pon.call(campo, 0.0, 100.0)
	lleva.call(["abajo"], 3.0)
	_es("frena y va marcha atrás", c.vel, -Ajustes.CAMION_MARCHA_ATRAS)
	pon.call(campo, 0.0, 200.0)
	var dibujo := 0.0
	for i in 200:
		lleva.call(["arriba", "derecha"], tic)
		dibujo = maxf(dibujo, absf(c._dibujo.inclinacion()))
	_es("el dibujo se inclina como mucho 22 grados", rad_to_deg(dibujo) <= 22.01, true)
	pon.call(campo, 0.0, 160.0)
	_es("solo, se va un poco a la derecha", gira_a.call(lleva.call(["arriba"], 1.0), 1), true)
	Guardado.escribir("compras", ["direccion", "direccion", "direccion"])
	c._se_va = Ajustes.DIRECCION_SE_VA[Partida.pieza("direccion")]
	pon.call(campo, 0.0, 160.0)
	_es("con la dirección al 3, va recto", suma.call(lleva.call(["arriba"], 1.0)), 0.0)
	lleva.call([], 0.1)
	pista.queue_free()
	await get_tree().process_frame


func carretera_de(pista: Node) -> int:
	return pista.carretera.suelo_en(pista.camion.position)


func _es(que: String, hay: Variant, tiene_que_ser: Variant) -> void:
	var igual: bool = is_equal_approx(hay, tiene_que_ser) if (hay is float or hay is int) and (tiene_que_ser is float or tiene_que_ser is int) else hay == tiene_que_ser
	if igual:
		_bien += 1
	else:
		_mal += 1
		print("MAL  %s: %s. Hay %s y tiene que ser %s" % [_grupo, que, hay, tiene_que_ser])


func _limpiar() -> void:
	for f in [RUTA, RUTA + ".tmp", RUTA + ".rota"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)


func _nueva() -> void:
	_limpiar()
	Guardado.cargar()
	Guardado.nueva_partida("PRUEBA")
	Ayuda.automatica = false


func _en_disco(contenido: String) -> void:
	_limpiar()
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	f.store_string(contenido)
	f.close()
	Guardado.cargar()


# --- Guardado ----------------------------------------------------------------

func _guardado() -> void:
	Guardado.escribir("dinero", 321.0)
	Guardado.escribir("compras", ["toro"])
	Guardado.escribir("volumen_musica", 0.3)
	Guardado.escribir("viaje", {"tiempo": 12.5, "coches": [[1, 200.0, 90.0]]})
	Guardado.cargar()
	_es("el dinero sigue al volver", Guardado.leer("dinero"), 321.0)
	_es("las compras siguen", Guardado.leer("compras"), ["toro"])
	_es("el volumen sigue", Guardado.leer("volumen_musica"), 0.3)
	_es("el viaje a medias sigue", Guardado.leer("viaje").tiempo, 12.5)
	Guardado.nueva_partida("OTRA")
	_es("otra partida empieza de cero", Guardado.leer("dinero"), 0.0)
	Guardado.elegir(0)
	_es("la primera no se ha tocado", Guardado.leer("dinero"), 321.0)
	_es("ni los datos por defecto", Guardado.POR_DEFECTO.compras, [])

	_en_disco('{"version": 2, "datos": {"deuda": 4000.0, "puntos": 10.0, "volumen_musica": 0.5}}')
	_es("versión 2: conserva la deuda", Guardado.leer("deuda"), 4000.0)
	_es("versión 2: empieza cargando", Guardado.leer("fase"), "carga")
	_es("versión 2: conserva los ajustes", Guardado.leer("volumen_musica"), 0.5)
	_en_disco('{"version": 3, "actual": 0, "partidas": [{"fase": "viaje", "carga": [["estandar", 0, 0, 0]]}]}')
	_es("versión 3: la carga cuenta como precintada", Guardado.leer("carga")[0].slice(4), [true, 0])
	_es("versión 3: lo nuevo, por defecto", Guardado.leer("corazones"), float(Ajustes.CORAZONES))
	_en_disco('{"version": 6, "actual": 0, "partidas": [{"dinero": 40.0, "fase": "carga", "compras": ["toro", "frenos"]}]}')
	_es("versión 6: 300 € y el segundo nivel de lo que tenía", [Guardado.leer("dinero"), Partida.pieza("frenos"), Partida.pieza("direccion")], [340.0, 2, 0])
	Guardado.guardar()
	Guardado.cargar()
	_es("una sola vez", Guardado.leer("dinero"), 340.0)
	_en_disco('{"version": 4, "actual": 0, "partidas": [{"dinero": "mucho", "deuda": 70.0}]}')
	_es("un dato de otro tipo se descarta", Guardado.leer("dinero"), 0.0)
	_es("y los demás se quedan", Guardado.leer("deuda"), 70.0)
	_en_disco('{"version": 4, "act')
	_es("un archivo roto no impide jugar", Guardado.leer("dinero"), 0.0)
	_es("y se aparta sin borrarlo", FileAccess.file_exists(RUTA + ".rota"), true)
	_en_disco('{"version": 99, "actual": 0, "partidas": [{"dinero": 5.0}]}')
	Guardado.escribir("dinero", 9.0)
	Guardado.cargar()
	_es("una partida de un juego más nuevo no se pisa", Guardado.leer("dinero"), 5.0)


# --- Dinero ------------------------------------------------------------------

func _dinero() -> void:
	Guardado.escribir("dinero", 100.0)
	Guardado.escribir("deuda", 500.0)
	Partida.multar(30.0)
	_es("una multa va a la deuda, no al bolsillo", [Guardado.leer("dinero"), Guardado.leer("deuda")], [100.0, 530.0])
	Guardado.escribir("dinero", 10.0)
	Partida.gastar(25.0, "Fiesta")
	_es("un gasto deja el dinero a cero, no en negativo", Guardado.leer("dinero"), 0.0)
	_es("y el resto sale en el cobro", Guardado.leer("apuntes"), [["Fiesta", -15.0]])
	Partida.apuntar("Fiesta", -5.0)
	_es("dos veces el mismo motivo, una línea", Guardado.leer("apuntes"), [["Fiesta", -20.0]])

	_nueva()
	Guardado.escribir("dinero", 60.0)
	Guardado.escribir("deuda", 500.0)
	Partida.multar(100.0)
	Partida.multa_policia(200.0)
	_es("golpe y multa en el viaje", [Guardado.leer("dinero"), Guardado.leer("deuda")], [60.0, 800.0])
	Partida.devolver_multas()
	Partida.devolver_multas()
	_es("al repetir el viaje se devuelven una sola vez", [Guardado.leer("dinero"), Guardado.leer("deuda")], [60.0, 500.0])
	Guardado.escribir("almacen", "pequeno")
	Partida.multa_policia(100.0)
	Partida.multar(25.0)
	_es("sin jefe, sale del cobro", [Guardado.leer("deuda"), Guardado.leer("apuntes")], [500.0, [["Multa de la policía", -100.0], ["Golpes con el camión", -25.0]]])
	Partida.devolver_multas()
	_es("y también se devuelve", Guardado.leer("apuntes").all(func(a: Array) -> bool: return a[1] == 0), true)
	Guardado.escribir("almacen", "")
	Guardado.escribir("apuntes", [])
	Partida.multar(10.0)
	Partida.acabar_viaje([], 0, 10.0, 100.0)
	Partida.devolver_multas()
	_es("las de un viaje acabado se quedan", Guardado.leer("deuda"), 510.0)

	Guardado.escribir("compras", ["toro", "plastico", "movil_bueno"])
	Guardado.escribir("dinero", 611.0)
	Guardado.escribir("meritos", 12.0)
	Partida.montar_almacen("pequeno")
	_es("al dejar al jefe solo se conserva lo suyo", Guardado.leer("compras"), ["movil_bueno"])
	_es("y el dinero y los méritos", [Guardado.leer("dinero"), Guardado.leer("meritos")], [611.0, 12.0])

	_nueva()
	Guardado.escribir("dinero", 9000.0)
	Guardado.escribir("pedido", float(Vueltas.ultimo()))
	_es("el almacén no se compra antes del último pedido", Partida.puede_irse(), false)
	Guardado.escribir("pedido", Vueltas.ultimo() + 1.0)
	_es("después, sí", Partida.puede_irse(), true)
	Guardado.escribir("deuda", 1.0)
	_es("con deuda, no", Partida.puede_irse(), false)


# --- Cobro -------------------------------------------------------------------

## Las líneas que suman, menos el pago de la deuda, tienen que dar lo que se cobra.
func _cuadra(c: Dictionary) -> void:
	var suma := 0.0
	for l: Array in c.lineas:
		if l[0] == "Total del viaje":
			_es("las líneas suman el total", maxf(0.0, suma), c.total)
			break
		suma += l[1]
	_es("el dinero del recibo es el guardado", Guardado.leer("dinero"), c.dinero)


## Lo que le queda a Alex por viaje, ya pagada la deuda: lo que pidió Héctor.
func _lo_que_queda() -> void:
	var todo := ["toro"]
	for id: String in Ajustes.MEJORAS:
		if id not in Pedido.CAJAS:
			for i in (Ajustes.NIVELES_PIEZA if id in Ajustes.PIEZAS else 1):
				todo.append(id)
	# [compras, palets que se pierden, segundos que sobran, cajas rotas, méritos por pedido, mínimo, máximo]
	for caso: Array in [[[], 1, 0.0, 6, 0, 300.0, 400.0], [[], 0, 25.0, 1, 1, 390.0, 500.0], [todo, 0, 25.0, 0, 2, 550.0, 1000.0]]:
		var quedan := []
		for n in range(1, 13):
			_nueva()
			for d: Array in [["pedido", float(n)], ["compras", caso[0].duplicate()], ["deuda", 50000.0], ["meritos", float((n - 1) * caso[4])]]:
				Guardado.escribir(d[0], d[1])
			var c := Partida.cobrar(Pedido.palets(n, n, not caso[0].is_empty()).size() - caso[1], caso[2], caso[3])
			quedan.append(c.total - c.a_deuda)
		_es("a Alex le quedan entre %d y %d por viaje: %s" % [caso[5], caso[6], quedan], quedan.min() >= caso[5] and quedan.max() <= caso[6], true)


## El almacén con esa máquina ya cogida y quieto: solo se mueve con _pasos().
func _almacen_con(id: String) -> Node:
	var n: Node = await _almacen(["electrica"])
	n.set_physics_process(false)
	n.set_process(false)
	n._subir(id)
	n.sala = Nave.MUELLE
	return n


## Las traspaletas, como una de verdad: detrás de Alex, y sin girar en el sitio.
func _timon() -> void:
	for id: String in ["traspaleta", "electrica"]:
		var n := await _almacen_con(id)
		var t: Traspaleta = n.traspaleta
		n.palets.map(func(p: Palet) -> void: p.position = Vector2(3000, 3000))
		n.huecos.clear()
		n.baches.clear()
		_colocar(n, Vector2(700, 520), Vector2i.RIGHT)
		_pasos(n, 40, Vector2.LEFT)
		_es("%s: hacia el otro lado, la lleva detrás" % id, [t.tirando, t.position.x < 640, absf(t.rumbo) < 0.1, t.pies().x < -60], [true, true, true, true])
		_colocar(n, Vector2(700, 520), Vector2i.RIGHT)
		_pasos(n, 40, Vector2.RIGHT)
		_es("%s: hacia las púas, la empuja" % id, [t.tirando, t.position.x > 760], [false, true])
		# De lado: gira, pero avanzando
		_colocar(n, Vector2(640, 560), Vector2i.RIGHT)
		_pasos(n, 60)
		var desde := t.position
		var andado := 0.0
		var pasos := 0
		while absf(angle_difference(t.rumbo, -PI / 2)) > 0.3 and pasos < 200:
			var antes: Vector2 = t.position + Vector2.from_angle(t.rumbo) * (Ajustes.TIMON_RODILLOS - Ajustes.TIMON_LARGO)
			_pasos(n, 1, Vector2.UP)
			andado += antes.distance_to(t.position + Vector2.from_angle(t.rumbo) * (Ajustes.TIMON_RODILLOS - Ajustes.TIMON_LARGO))
			pasos += 1
		_es("%s: para girar hace falta sitio (%d px, %.1f s)" % [id, andado, pasos / 60.0], andado > 90 and pasos < 120, true)
		_pasos(n, 60)
		var quieto: float = t.rumbo
		_pasos(n, 30)
		_es("%s: parada no gira" % id, t.rumbo, quieto)
		# Alex se da la vuelta entre palets: nunca se queda clavada
		var clavada := 0
		for s in 40:
			_colocar(n, Vector2(640, 520), Vector2i.RIGHT)
			t.rumbo = s * TAU / 40
			t.tirando = s % 2 == 0
			var lado := Vector2.from_angle(t.rumbo).orthogonal()
			n.palets[0].position = t.position + t.pies() + lado * 42
			n.palets[1].position = t.position + t.pies() - lado * 42
			desde = t.position
			_pasos(n, 40, Vector2.from_angle(t.rumbo))
			if t.position.distance_to(desde) < 20:
				_pasos(n, 40, -Vector2.from_angle(t.rumbo))
			clavada += int(t.position.distance_to(desde) < 20)
		_es("%s: entre dos palets siempre sale" % id, clavada, 0)
		n.free()
		NaveGuardada.borrar()
	# Un botón sube y otro baja
	var n := await _almacen_con("traspaleta")
	n.traspaleta.position = Vector2(700, 520)
	var p := _con_carga(n)
	n._pulsar_subir()
	_es("con carga, el de subir no la suelta", n.traspaleta.palet, p)
	n._pulsar_bajar()
	_es("el de bajar la suelta", n.traspaleta.palet, null)
	n._pulsar_bajar()
	_es("y vacía no coge nada", n.traspaleta.palet, null)
	n._pulsar_subir()
	_es("el de subir la coge", n.traspaleta.palet, p)
	n.free()
	NaveGuardada.borrar()


func _cobro() -> void:
	Guardado.escribir("deuda", 5000.0)
	var regalo := Partida.cobrar(5, 0.0, 13)
	_es("en el primer pedido las cajas rotas no se pagan", regalo.total, Ajustes.EUROS_VIAJE + roundf(5 * Partida.euros_palet(1)))
	_cuadra(regalo)

	_nueva()
	Guardado.escribir("pedido", 2.0)
	Guardado.escribir("deuda", 5000.0)
	var paga := roundf(5 * Partida.euros_palet(2))
	var c := Partida.cobrar(5, 40.9, 3)
	_es("palets, rapidez y cajas rotas", c.total, Ajustes.EUROS_VIAJE + paga + 40 * Ajustes.EUROS_SEGUNDO - 3 * Ajustes.EUROS_CAJA_ROTA)
	_es("la mitad va a la deuda", Guardado.leer("deuda"), 5000.0 - roundf(c.total / 2))
	_cuadra(c)

	_nueva()
	Guardado.escribir("deuda", 30.0)
	c = Partida.cobrar(6, 0.0, 0)
	_es("no se paga más de lo que se debe", [Guardado.leer("deuda"), c.a_deuda], [0.0, 30.0])
	_cuadra(c)

	_nueva()
	Guardado.escribir("pedido", 2.0)
	c = Partida.cobrar(6, 0.0, 200)
	_es("por muchas que se rompan, queda la mitad de los palets", [c.total, Guardado.leer("dinero")], [Ajustes.EUROS_VIAJE + roundf(6 * Partida.euros_palet(2)) - roundf(roundf(6 * Partida.euros_palet(2)) * 0.5), Ajustes.EUROS_VIAJE + roundf(6 * Partida.euros_palet(2)) - roundf(roundf(6 * Partida.euros_palet(2)) * 0.5)])
	_lo_que_queda()

	# Por mal que vaya, el 35 % de lo que paga acaba en el bolsillo
	for caso: Array in [[0, 0.0, 0.0], [200, -60.0, 0.0], [200, -500.0, 5000.0], [30, -40.0, 5000.0], [0, 0.0, 5000.0]]:
		_nueva()
		Guardado.escribir("pedido", 3.0)
		Guardado.escribir("deuda", caso[2])
		if caso[1]:
			Partida.apuntar("Llegaste tarde", caso[1])
		c = Partida.cobrar(6, 20.0, caso[0])
		var paga6 := roundf(6 * Partida.euros_palet(3)) + 20 * Ajustes.EUROS_SEGUNDO
		_es("mínimo del 35 %%, caso %s" % [caso], Guardado.leer("dinero") >= Ajustes.MINIMO_BOLSILLO * paga6, true)
		_cuadra(c)

	_nueva()
	Partida.apuntar("No cogiste el teléfono", -60.0)
	Guardado.escribir("compras", ["maquina_flejes", "plastico"])
	Guardado.escribir("pedido", 2.0)
	c = Partida.cobrar(6, 10.0, 2, 0.5)
	_cuadra(c)
	_es("los apuntes se gastan", Guardado.leer("apuntes"), [])
	_es("unas cajas que no se usan no suman", Partida.paga_mejoras(), Ajustes.MEJORAS.maquina_flejes)

	_nueva()
	Guardado.escribir("fase", "descarga")
	Guardado.escribir("pedido_rotas", 2.0)
	Guardado.escribir("viaje_sobra", 12.0)
	Partida.acabar_descarga(6, 0, 1, 20.0, 100.0)
	_es("al entregar pasa al pedido siguiente", [Guardado.leer("pedido"), Guardado.leer("fase")], [2.0, "carga"])
	_es("sin arrastrar nada del anterior", [Guardado.leer("pedido_rotas"), Guardado.leer("viaje_sobra"), Guardado.leer("carga")], [0.0, 0.0, []])


# --- Pedidos -----------------------------------------------------------------

func _pedidos() -> void:
	for n in range(1, 20):
		var cuantos := Pedido.palets(n, 77, false).size()
		_es("pedido %d: con la misma semilla sale igual" % n, Pedido.cruzados(n, 77, cuantos), Pedido.cruzados(n, 77, cuantos))
		_es("pedido %d: caben sin apilar" % n, cuantos * 2 <= Ajustes.CAMION_COLUMNAS * Ajustes.CAMION_FILAS, true)
		_es("pedido %d: palets cruzados" % n, Pedido.cruzados(n, 77, cuantos).has(true), n >= Ajustes.PEDIDO_CRUZADOS and not Pedido.de_neveras(n))
	_es("en el 8 el jefe cambia la entrega", Pedido.cambio(8, 5) != "", true)
	for propio: bool in [false, true]:
		Guardado.escribir("almacen", "pequeno" if propio else "")
		for tipo: String in ["obras", "espera", "direccion"]:
			_es("%s: llama el %s" % [tipo, "cliente" if propio else "jefe"], Llamadas.del_cambio(tipo).quien, "cliente" if propio else "jefe")
	_es("por su cuenta también cambia", Pedido.cambio(8, 5) != "", true)


# --- El material del almacén --------------------------------------------------

## Cajas que se gastan, palets perdidos y el toro, que no va de lado.
func _gastar() -> void:
	_nueva()
	Guardado.escribir("dinero", 500.0)
	Guardado.escribir("pedido", 2.0)
	_es("se compra reforzado", Producto.uno("carton_reforzado").comprar(), true)
	Guardado.escribir("caja", "carton_reforzado")
	_es("dura dos pedidos", Producto.uno("carton_reforzado").usos(), 2)
	Partida._gastar_cajas()
	_es("queda uno", [Producto.uno("carton_reforzado").usos(), Partida.tiene("carton_reforzado")], [1, true])
	Partida._gastar_cajas()
	_es("se acaba y se vuelve al cartón", [Partida.tiene("carton_reforzado"), Guardado.leer("caja")], [false, "carton"])
	_es("se puede comprar otra vez", Producto.uno("carton_reforzado").comprar(), true)
	Partida._gastar_cajas()
	_es("el cartón no gasta las otras", Producto.uno("carton_reforzado").usos(), 2)
	_en_disco('{"version": 7, "actual": 0, "partidas": [{"dinero": 10.0, "fase": "carga", "compras": ["metalica", "toro"]}]}')
	_es("a quien la tenía se le devuelve la diferencia", [Guardado.leer("dinero"), Producto.uno("metalica").usos(), Partida.tiene("toro")], [10.0 + 800 - Producto.uno("metalica").precio, 1, true])
	_nueva()
	Guardado.escribir("compras", ["motor", "motor", "motor"])
	_es("el motor no gana a la policía en recta", Ajustes.CAMION_VELOCIDAD * Ajustes.MOTOR_VELOCIDAD[3] < Ajustes.POLICIA_VELOCIDAD, true)
	_es("sin viaje de otro mapa", ViajeGuardado.hay(2, 1), false)


func _material() -> void:
	_es("nunca hay un hueco delante del film", range(200).any(func(i: int) -> bool: return Pedido.DELANTE_DEL_FILM in Pedido.suelo(1 + i % 24, i * 37).huecos), false)
	Guardado.escribir("pedido", 4.0)
	_es("en el pedido 4, sin film", ["flejes", "film", "placa_madera", "placa_metal"].map(Partida.material), [5, 0, 2, 1])
	_es("ni retractiladora", Producto.uno("retractiladora").motivo(), "Se abre en el pedido 5")
	Guardado.escribir("pedido", 5.0)
	_es("en el 5 se abre", Partida.material("film"), 4)
	_es("se venden paquetes de flejes y de film", Producto.en_venta().filter(func(p: Producto) -> bool: return p.consumible).map(func(p: Producto) -> String: return String(p.id)), ["fleje", "film"])
	Guardado.escribir("fase", "carga")
	Guardado.escribir("dinero", 100.0)
	_es("se compra uno de cada", [Producto.uno("fleje").comprar(), Producto.uno("film").comprar()], [true, true])
	_es("y suman", ["flejes", "film"].map(Partida.material), [8, 6])
	_es("pero solo una vez por camión", Producto.uno("fleje").comprar(), false)
	Guardado.escribir("material_comprado", [])
	for caso: Array in [
			[{"pedido": 2, "flejes": 4.0, "quedan_placas": {"placa_madera": 2.0}}, 100.0],
			[{"pedido": 6, "flejes": 13.0, "film": 25.0, "quedan_placas": {"placa_madera": 3.0, "placa_metal": 2.0}}, 100.0 + 80 + 160 + 15 + 40],
			[{"pedido": 6, "flejes": 0.0, "film": 0.0}, 100.0]]:
		caso[0].dinero = 100.0
		_en_disco(JSON.stringify({"version": 5, "actual": 0, "partidas": [caso[0]]}))
		_es("se devuelve lo de los rollos, por el pedido %d" % caso[0].pedido, Guardado.leer("dinero"), caso[1])


# --- La carga en la carretera ------------------------------------------------

func _rotas(palet: Array) -> int:
	var c := CargaViaje.new([palet])
	for i in 30:
		c.sacudir(0.2)
	var r := c.rotas
	c.free()
	return r


func _carga_viaje() -> void:
	var suelto := _rotas(["estandar", 0, 0, 0, false, 0, false, false])
	_es("precintado se rompe menos", _rotas(["estandar", 0, 0, 0, true, 0, false, false]) < suelto, true)
	_es("el alto suelto se rompe más", _rotas(["alto", 0, 0, 0, false, 0, false, false]) > suelto, true)
	_es("cruzado se rompe más", _rotas(["estandar", 0, 0, 0, false, 0, false, true]) > suelto, true)
	_es("una carga guardada de antes vale", _rotas(["estandar", 0, 0, 0, false, 0]), suelto)


## Cuántas de 4000 veces se rompe la que le toca, en tanto por ciento.
func _se_rompen(caja: String, palet: Array) -> int:
	Guardado.escribir("pedido", 6.0)
	Guardado.escribir("caja", caja)
	var c := CargaViaje.new([palet])
	var n := 0
	for i in 4000:
		c.carga[0][5] = 0
		n += c.romper()
	c.free()
	return roundi(n / 40.0)


## Una curva en rojo, un frenazo y un susto, una caja; un frenazo largo, dos; los toques, nada.
func _romper_cajas() -> void:
	seed(7)
	var suelto := ["estandar", 0, 0, 0, false, 0, false, false, false]
	for d: Array in [["carton", 100], ["carton_reforzado", 92], ["plastico", 85], ["metalica", 50]]:
		_es("%s suelto se rompe el %d %%" % d, absi(_se_rompen(d[0], suelto) - d[1]) <= 3, true)
	_es("con flejes, el 70 %", absi(_se_rompen("carton", ["estandar", 0, 0, 0, true, 0, false, false, false]) - 70) <= 3, true)
	_es("el palet gris no se rompe", _se_rompen("carton", ["pesado", 0, 0, 0, true, 0, false, false, false]), 0)
	_nueva()
	var fila := range(6).map(func(k: int) -> Array: return ["estandar", k % 2 * 2, floori(k / 2.0), 0, false, 0, false, false, false])
	for d: Array in [["pedido", 2.0], ["fase", "viaje"], ["semilla", 1.0], ["explicacion", 4.0], ["conducir", "apuntar"], ["carga", fila]]:
		Guardado.escribir(d[0], d[1])
	var lastres := {}
	for caja: String in ["carton", "plastico", "metalica"]:
		Guardado.escribir("caja", caja)
		lastres[caja] = ["corre", "frena", "gira"].map(func(q: String) -> float: return Partida.lastre(q))
	var quita := func(caja: String) -> Array: return range(3).map(func(k: int) -> int: return roundi(100 - 100 * lastres[caja][k] / lastres.carton[k]))
	_es("el plástico quita un 10 % y el metal un 20 y un 40", [quita.call("plastico"), quita.call("metalica")], [[10, 10, 10], [20, 40, 40]])
	Guardado.escribir("caja", "carton")
	var v: Node = load("res://escenas/viaje.tscn").instantiate()
	add_child(v)
	await get_tree().process_frame
	await get_tree().process_frame
	v.set_physics_process(false)
	v._baches.clear()
	var frenar := func(segundos: float) -> int:
		var antes: int = v.carga.rotas
		v.camion.vel = 280.0
		for k in int(segundos * 60) + 20:
			var va: float = v.camion.vel
			var freno: bool = k < int(segundos * 60)
			v.camion.apuntar(Vector2.ZERO, freno, 1 / 60.0)
			v._hay_golpe = false
			v._mover_carga(va, v.camion.rumbo, 1 / 60.0)
		return v.carga.rotas - antes
	var toques := 0
	for k in 6:
		toques += frenar.call(0.25)
	_es("frenar a toques no rompe nada", toques, 0)
	_es("un frenazo, una", frenar.call(0.8), 1)
	_es("más de un segundo, dos", frenar.call(1.15), 2)
	var curva := func(segundos: float) -> void:
		for k in int(segundos * 60):
			v.camion.vel = 280.0
			v._mover_carga(280.0, v.camion.rumbo - 0.03, 1 / 60.0)
	var recta := func(segundos: float) -> void:
		for k in int(segundos * 60):
			v._mover_carga(280.0, v.camion.rumbo, 1 / 60.0)
	var habia: int = v.carga.rotas
	curva.call(1.5)
	_es("una curva en rojo, una, aunque dure", v.carga.rotas - habia, 1)
	recta.call(1.0)
	curva.call(0.5)
	_es("otra curva, otra", v.carga.rotas - habia, 2)
	habia = v.carga.rotas
	v._romper("¡CUIDADO! FRENAZO")
	_es("un susto, una", v.carga.rotas - habia, 1)
	v.queue_free()
	await get_tree().process_frame


# --- Apilar ------------------------------------------------------------------

## Cuanto más lleno y más pesada la caja, peor frena, acelera y gira.
func _peso() -> void:
	var fila := func(n: int) -> Array: return range(n).map(func(_i: int) -> Array: return ["estandar", 0, 0, 0, true, 0, false, false])
	Guardado.escribir("pedido", 1.0)
	Guardado.escribir("carga", [])
	_es("vacío no pesa", Partida.peso(), 0.0)
	var pesa: Array[float] = []
	for caja: String in ["carton", "carton_reforzado", "plastico", "metalica"]:
		Guardado.escribir("caja", caja)
		Guardado.escribir("carga", fila.call(10))
		pesa.append(Partida.peso())
	_es("cartón < reforzado < plástico < metálica", pesa[0] < pesa[1] and pesa[1] < pesa[2] and pesa[2] < pesa[3], true)
	_es("el reforzado casi no se nota y el plástico pesa menos de la mitad que la metálica de más", [pesa[1] - pesa[0] < 0.1, pesa[2] - pesa[0] < (pesa[3] - pesa[0]) / 2], [true, true])
	_es("a medio llenar pesa la mitad", [Partida.kilos(), (func() -> String: Guardado.escribir("carga", fila.call(5)); return Partida.kilos()).call()], ["8.400 kg", "4.200 kg"])
	Guardado.escribir("carga", [])


## Lo que llega al muelle, los tiempos, la cola y los palets de los lados.
func _camiones() -> void:
	_nueva()
	for grado in 4:
		for toro in 2:
			for semilla in 6:
				Guardado.escribir("compras", ["toro"] if toro else [])
				var l := Camiones.lista(4 + 12 * grado, semilla)
				if l.size() < 2 or not l.any(func(c: Dictionary) -> bool: return c.prisa):
					_es("grado %d, semilla %d: varios y alguno con prisa" % [grado, semilla], l, "")
	var corto := Camiones.lista(4, 0)
	_es("el que tiene prisa espera menos", corto[1].queda < corto[0].queda, true)
	Guardado.escribir("pedido", 1.0)
	_es("normalmente, solo el nuestro", [1, 2, 3, 6].map(Pedido.con_camiones), [false, false, false, false])
	Guardado.escribir("corto", {"pedido": 6.0, "cual": "camion", "hecho": true})
	_es("cuando toca, hay que vaciar otro", [Pedido.con_camiones(6), Pedido.con_camiones(8)], [true, false])
	_es("de uno en uno, luego dos y luego los tres", range(1, 9).map(func(p: int) -> int: return 3 if Pedido.especial(p) == "muelle" else 1 + int(Pedido.dos_camiones(p))), [1, 1, 1, 2, 2, 1, 3, 1])

	Guardado.escribir("juegos_semilla", 5.0)
	var n := 1
	while Vueltas.juego(n) != "muelle":
		n += 1
	Guardado.escribir("pedido", float(n))
	Guardado.escribir("fase", "carga")
	Guardado.escribir("compras", [])
	Guardado.escribir("caja", "plastico")
	Guardado.escribir("nave", {})
	var a: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(a)
	a.estado = Almacen.Estado.PAUSA
	await get_tree().process_frame
	var c: Camiones = a.camiones
	_es("tres camiones a la vez y el nuestro en el centro", [c.fase, c.es_nuestro(1)], [[Camiones.AQUI, Camiones.AQUI, Camiones.AQUI], true])
	var en_camion: Array = a.palets.filter(func(p: Palet) -> bool: return p.casilla.x >= 0)
	var en_suelo: Array = a.palets.filter(func(p: Palet) -> bool: return p.casilla.x < 0)
	_es("lo que se descarga va al muelle y es de cartón", en_camion.size() > 0 and en_camion.all(func(p: Palet) -> bool: return p.destino == Palet.AL_MUELLE and p.tipo.caja == Pedido.CAJAS.carton), true)
	_es("lo de Alex lleva el 2 y sus cajas", en_suelo.size() > 0 and en_suelo.all(func(p: Palet) -> bool: return p.destino == 1 and (p.tipo.id == &"pesado" or p.tipo.caja == Pedido.CAJAS.plastico)), true)
	var dentro := a._cajas_camion[1].centro(Vector2i(0, 1), Vector2i(2, 1)) as Vector2
	_es("en el camión de Alex entra lo suyo", a._destino(dentro, en_suelo[0]).is_empty(), false)
	_es("y no lo de otro camión", a._destino(dentro, en_camion[0]).is_empty(), true)
	NaveGuardada.guardar(a)
	_es("el número se guarda", Guardado.leer("nave").palets.map(func(x: Dictionary) -> int: return x.destino), a.palets.map(func(p: Palet) -> int: return p.destino))
	NaveGuardada.borrar()
	var total: int = c.total()
	var i := 0 if c.prisa(0) else 2
	c.datos[i].queda = 0.01
	c.tic(0.1)
	_es("si se acaba su tiempo se va, no se cobra y cuenta menos", [c.se_va(i), c.idos, c.euros, c.total()], [true, 1, 0.0, total - 4])
	await get_tree().create_timer(Camiones.ENTRA + 0.2).timeout
	_es("al irse deja la puerta cerrada y se lleva sus palets", [i in a._abiertas, a.palets.any(func(p: Palet) -> bool: return p.casilla.x >= 0 and p.puerta == i)], [false, false])
	# Los que faltan para nuestro camión entran por los lados
	var j := 2 - i
	for p: Palet in a.palets.duplicate():
		if p.casilla.x >= 0 and p.puerta == j:
			a.palets.erase(p)
			p.queue_free()
	c.tic(0.01)
	_es("vaciado a tiempo, se cobra", [c.hechos, c.euros > 0], [1, true])
	await get_tree().create_timer(Camiones.ENTRA + 0.2).timeout
	var hay: int = ([] + a.palets + c.por_lado + c.trayendo).filter(func(x: Variant) -> bool: return (x.destino if x is Palet else x[1]) == Camiones.NUESTRA).size()
	_es("los nuestros están todos y no sobra ninguno", hay, c.nuestros)
	# Uno que hay que llenar: le llegan los suyos y, si se va, se quedan en el muelle
	c._entrar(j, {"palets": 3, "prisa": false, "queda": 99.0, "centro": false})
	await get_tree().create_timer(Camiones.ENTRA + 0.6).timeout
	var suyos := func() -> int: return ([] + a.palets + c.por_lado + c.trayendo).filter(func(x: Variant) -> bool: return (x.destino if x is Palet else x[1]) == j).size()
	_es("al que se llena le llegan los suyos, con su número", suyos.call(), 3)
	a._poner_palet(Camiones.tipo("estandar", j), Vector2(5000, 500))
	a.palets[-1].numerar(j)
	c.equilibrar()
	_es("y ni uno de más", suyos.call(), 3)
	c.datos[j].queda = 0.0
	c.tic(0.01)
	_es("si se va, los que había en el suelo pasan a ser del muelle", [a.palets[-1].destino, suyos.call()], [Palet.AL_MUELLE, 0])
	await get_tree().create_timer(Camiones.ENTRA + 0.2).timeout
	c.nuestros = 20  # para que quepan todos esos en la cuenta
	c.por_lado.assign(range(12).map(func(_k: int) -> Array: return [Pedido.tipo("estandar"), Camiones.NUESTRA]))
	for k in 12:
		c._lado = 0.0
		c.tic(0.01)
		await get_tree().create_timer(0.15).timeout
	await get_tree().create_timer(1.3).timeout
	_es("sin sitio, se acumulan fuera", c.por_lado.size() > 0 and a.palets.size() > 3, true)
	a.free()
	_nueva()


func _almacen(compras: Array) -> Node:
	_nueva()
	Guardado.escribir("fase", "carga")
	Guardado.escribir("pedido", 9.0)
	Guardado.escribir("explicacion", 4.0)
	Guardado.escribir("compras", compras)
	var n: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	await get_tree().process_frame
	return n


## Todo lo que se vende se puede señalar y ver entero, y las filas vuelven a subir.
func _filas_tienda() -> void:
	_nueva()
	var t: Node = load("res://escenas/tienda.tscn").instantiate()
	add_child(t)
	for pagina in 3:
		t.abrir_pagina(pagina)
		await get_tree().process_frame
		await get_tree().process_frame
		for vuelta in 2:
			var orden: Array = t.fichas.duplicate()
			if vuelta:
				orden.reverse()
			var vistas := 0
			for f: Control in orden:
				f.grab_focus()
				await get_tree().process_frame
				vistas += int(t._zona.get_global_rect().grow(1).encloses(f.get_global_rect()))
			_es("tienda, página %d %s: se ven enteras" % [pagina, "subiendo" if vuelta else "bajando"], vistas, orden.size())
	t.free()


## Los toros no se meten en los palets del camión, pero llegan a cogerlos.
func _toro_en_camion() -> void:
	for id: String in ["toro", "toro_agil", "electrica", "traspaleta"]:
		var n: Node = await _almacen(["toro", "toro_agil", "electrica"])
		n.set_physics_process(false)
		n._subir(id)
		n.sala = Nave.MUELLE
		n.huecos.clear()
		n.baches.clear()
		var t: Traspaleta = n.traspaleta
		for p: Palet in n.palets:
			p.position = Vector2(-3000, -3000)
		var p: Palet = n.palets.filter(func(x: Palet) -> bool: return not x.girado)[0]
		p.puerta = 1
		p.casilla = Vector2i(1, 0)
		p.position = n._caja.centro(p.casilla, p.casillas())
		t.dir = Vector2i.UP
		t.set("rumbo", -PI / 2)
		t.position = Vector2(p.position.x, 330)
		_pasos(n, 240, Vector2.UP)
		_es("%s: se para donde se coge" % id, [t.punto_horquilla().y >= p.position.y - n.SE_PASA - 0.1, n.palet_en(t.punto_horquilla()) == p], [true, true])
		t.usar_horquilla()
		_es("%s: lo coge y sale" % id, t.palet == p, true)
		var antes := t.position.y
		_pasos(n, 60, Vector2.DOWN)
		_es("%s: marcha atrás" % id, t.position.y > antes + 40, true)
		n.free()


## Mil tableros de cada tamaño: empiezan sin resolver y, con los cambios que se pueden
## hacer jugando, el líquido llega al manómetro.
func _tuberias() -> void:
	for a in Ajustes.AVERIAS:
		var mal := 0
		var toques := 0
		var mas := 0
		var peor := 0.0
		for i in 1000:
			var t := Tuberias.crear(a, i)
			var pasos := t.pasos_para_ganar()
			var bien := not t.llega_a_la_salida(t.piezas)
			var suma := 0
			for p: Array in pasos:
				bien = bien and (t.destapar(p[0]) if p.size() == 1 else t.cambiar(p[0], p[1]))
				suma += p.size()
			t.soltar()
			t.correr(500.0)
			if not bien or t.estado != Tuberias.GANA:
				mal += 1
			toques += suma
			mas = maxi(mas, suma)
			peor = maxf(peor, suma / float(a.espera))
		_es("%s: mil tableros con solución" % a.id, mal, 0)
		_es("%s: da tiempo antes de que salga" % a.id, peor < 0.9, true)
		print("   %s: %.1f toques de media, %d como mucho, en %d s" % [a.id, toques / 1000.0, mas, a.espera])
	var t := Tuberias.crear(Ajustes.AVERIAS[0], 3)
	t.soltar()
	t.correr(500.0)
	_es("sin tocar nada, se derrama", t.estado, Tuberias.PIERDE)
	t = Tuberias.crear(Ajustes.AVERIAS[0], 3)
	for p: Array in t.pasos_para_ganar():
		if p.size() == 1:
			t.destapar(p[0])
		else:
			t.cambiar(p[0], p[1])
	t.soltar()
	t.correr(1.5)
	_es("lo que tiene líquido no se mueve", t.cambiar(t.camino[0], t.camino[-1]), false)


## Girar: dos tubos como mucho, y nunca deja el tablero sin solución.
func _girar_tubos() -> void:
	for a in Ajustes.AVERIAS:
		var mal := 0
		var sin_volver := 0
		for i in 300:
			var d := RandomNumberGenerator.new()
			d.seed = i
			var t := Tuberias.crear(a, i)
			for c in t.camino:
				t.destapar(c)
			for k in 40:  # a lo loco: girar y cambiar de sitio
				t.girar(Vector2i(d.randi() % t.n, d.randi() % t.n))
				t.cambiar(Vector2i(d.randi() % t.n, d.randi() % t.n), Vector2i(d.randi() % t.n, d.randi() % t.n))
				mal += int(t.giros() < 0 or t.piezas.filter(Tuberias.girada).size() > Ajustes.TUBOS_GIRADOS)
			for y in t.n:
				for x in t.n:
					while Tuberias.girada(t.en(Vector2i(x, y))) and t.girar(Vector2i(x, y)):
						pass
			for p: Array in t.pasos_para_ganar():
				if p.size() == 1:
					t.destapar(p[0])
				else:
					t.cambiar(p[0], p[1])
			t.soltar()
			t.correr(500.0)
			sin_volver += int(t.giros() != Ajustes.TUBOS_GIRADOS or t.estado != Tuberias.GANA)
		_es("%s: nunca más de dos girados" % a.id, mal, 0)
		_es("%s: después de girar a lo loco, sigue con solución" % a.id, sin_volver, 0)
	var t := Tuberias.crear(Ajustes.AVERIAS[0], 3)
	t.piezas[0] = {"forma": "curvo", "giro": 0, "era": 0, "ritmo": 0, "tapada": false, "fija": false}
	t.piezas[1] = {"forma": "vacia", "giro": 0, "era": 0, "ritmo": 0, "tapada": false, "fija": false}
	t.piezas[2] = {"forma": "recto", "giro": 1, "era": 1, "ritmo": 0, "tapada": true, "fija": false}
	_es("ni lo vacío ni lo tapado se gira", [t.girar(Vector2i(1, 0)), t.girar(Vector2i(2, 0)), t.giros()], [false, false, 2])
	var quedan := []
	for i in 4:
		t.girar(Vector2i.ZERO)
		quedan.append(t.giros())
	_es("un tubo gasta un giro y al volver lo devuelve", quedan, [1, 1, 1, 2])


## El piloto de pruebas llega por los dos caminos, y el de arriba ahorra entre 8 y 15 s.
func _moto() -> void:
	var pista := PistaMoto.new()
	var tarda := {}
	for arriesga: bool in [false, true]:
		var m := Motorista.new(pista)
		var p := PilotoMoto.new(m, arriesga)
		var pasos := 0
		while m.estado != Motorista.LLEGA and pasos < 60 * 120:
			var k := p.mandos()
			m.mover(k[0], k[1], k[2], 1 / 60.0)
			pasos += 1
		tarda[arriesga] = pasos / 60.0
		_es("%s: llega" % ("arriesgado" if arriesga else "fácil"), m.estado == Motorista.LLEGA and not m.roto() and tarda[arriesga] < Ajustes.MOTO_TIEMPO, true)
	print("   fácil %.1f s, arriesgado %.1f s" % [tarda[false], tarda[true]])
	_es("el arriesgado gana de 8 a 15 s", tarda[false] - tarda[true] > 8 and tarda[false] - tarda[true] < 15, true)
	var quieto := Motorista.new(pista)
	quieto.golpes = Ajustes.MOTO_GOLPES
	_es("a los tres golpes se rompe", quieto.roto(), true)
	Guardado.escribir("pedido", 6.0)
	Guardado.escribir("fase", "carga")
	Guardado.escribir("deuda", 1000.0)
	Guardado.escribir("dinero", 0.0)
	Guardado.escribir("suelo_pedido", 6.0)
	var c := Partida.acabar_moto(10.4, 1, 10, false)
	var total := Ajustes.MOTO_PAGO + 10 * Ajustes.MOTO_EUROS_SEGUNDO + Ajustes.MOTO_EUROS_PAQUETE + 10 * Ajustes.MOTO_EUROS_SALTO
	_es("cobra la moto", [c.total, Guardado.leer("dinero") + 1000.0 - Guardado.leer("deuda")], [total, total])
	_es("pasa al 7, en el mismo almacén", [Guardado.leer("pedido"), Guardado.leer("fase"), Guardado.leer("suelo_pedido")], [7.0, "carga", 6.0])
	Guardado.escribir("pedido", 6.0)
	_es("tarde, poco", Partida.acabar_moto(0, 3, 9, true).total, Ajustes.MOTO_TARDE)


func _averias() -> void:
	Guardado.escribir("dinero", 200.0)
	Partida.a_deber(150.0, "Mecánico")
	_es("el mecánico va a la deuda", [Guardado.leer("dinero"), Guardado.leer("deuda")], [200.0, 150.0])
	Averia.anotar(5, 9, false)
	_es("salir no la quita", [Averia.pendiente(5, 9), Averia.hecha(5, 9)], [true, false])
	Averia.anotar(5, 9, true)
	_es("una por pedido", [Averia.pendiente(5, 9), Averia.hecha(5, 9), Averia.hecha(6, 9)], [false, true, false])


## Jugar una prueba no cambia nada de la partida del jugador, ni en memoria ni en el disco.
func _menu_pruebas() -> void:
	_nueva()
	Guardado.escribir("dinero", 88.0)
	Guardado.leer("record_torre").traspaleta = 9.0
	Guardado.guardar()
	Guardado.sumar("puntos", 5)  # sin escribir todavía
	var ruta := Guardado.ruta
	var archivo := FileAccess.get_md5(ruta)
	var antes := JSON.stringify([Guardado.partidas, Guardado.actual])
	for p in Probar.LISTA:
		Probar.entrar()
		Probar.actual = p
		Probar.activa = true
		Probar._preparar()
		_es(p.id + ": otra partida", Guardado.ruta != ruta and Guardado.leer("nombre") == "PRUEBAS", true)
		_es(p.id + ": existe su escena", ResourceLoader.exists("res://escenas/%s.tscn" % p.escena), true)
		Guardado.leer("record_torre").traspaleta = 30.0
		Guardado.sumar("dinero", 1000)
		Guardado.guardar()
		Probar.salir()
	_es("la partida, igual", JSON.stringify([Guardado.partidas, Guardado.actual]), antes)
	_es("el archivo, igual", FileAccess.get_md5(ruta), archivo)
	_es("y se sigue guardando en el suyo", Guardado.ruta, ruta)
	DirAccess.remove_absolute(Probar.RUTA)


func _mando() -> void:
	for accion: String in Mando.BOTONES:
		var e := InputEventJoypadButton.new()
		e.button_index = Mando.BOTONES[accion]
		e.pressed = true
		_es("%s tiene botón" % accion, e.is_action_pressed(accion), true)


func _boton(n: Node, texto: String) -> Button:
	for b: Button in n.find_children("*", "Button", true, false):
		if b.text == texto and not b.is_queued_for_deletion():
			return b
	return null


## Se pulsa de verdad: tiene que salir el recibo con sus botones.
## Gira hacia donde se pulsa, pero solo se mueve hacia donde mira. Y dentro del camión se
## coge antes el palet más cercano a la puerta.
func _toro() -> void:
	_nueva()
	for d: Array in [["compras", ["toro"]], ["pedido", 9.0], ["semilla", 7.0], ["suelo_pedido", 8.0], ["fase", "carga"], ["explicacion", 4.0]]:
		Guardado.escribir(d[0], d[1])
	var n: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	n.set_physics_process(false)
	n.set_process(false)
	var fondo: Palet = n.palets[0]
	var delante: Palet = n.palets[1]
	for q: Array in [[fondo, 0], [delante, 1]]:
		q[0].puerta = 1
		q[0].girado = false
		q[0].casilla = Vector2i(0, q[1])
		q[0].position = n._caja.centro(q[0].casilla, q[0].casillas())
	_es("el del fondo no se coge", n.palet_en(fondo.position), null)
	_es("el de delante sí", n.palet_en(delante.position) == delante, true)
	var suelto: Palet = null
	for p: Palet in n.palets:
		if p.casilla.x < 0 and not p.precintado:
			suelto = p
	var antes: int = n.palets.size()
	n._tirar(suelto, 1.0)
	_es("un palet suelto que se cae se pierde", [n.palets.size(), n.perdidos], [antes - 1, 1])
	for p: Palet in n.palets:
		p.position = Vector2(2000, 2000)
	var t: Node2D = n.traspaleta
	var de_lado := 0.0
	for a in 16:
		for b in 16:
			t.position = Vector2(640, 460)
			t.vel = Vector2.ZERO
			t.rumbo = a * TAU / 16
			t.dir = Vector2i(Vector2.from_angle(snappedf(t.rumbo, PI / 2)).round())
			for k in 40:
				var p0: Vector2 = t.position
				t.mover(Vector2.from_angle(b * TAU / 16), 0.0, 1 / 60.0)
				de_lado = maxf(de_lado, absf((t.position - p0).cross(Vector2.from_angle(t.rumbo))))
	_es("el barato nunca va de lado: %.3f px" % de_lado, [t is ToroBarato, de_lado < 0.3], [true, true])
	n.queue_free()
	await get_tree().process_frame
	await _toro_agil()
	await _giro_visto()


## Al girar no se tuerce ningún dibujo y la carga no se separa de la horquilla.
func _giro_visto() -> void:
	Guardado.escribir("compras", ["toro", "toro_agil", "electrica"])
	var n: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	n.set_physics_process(false)
	n.set_process(false)
	var p: Palet = n.palets[0]
	for id: String in ["traspaleta", "electrica", "toro", "toro_agil"]:
		n._subir(id)
		var t: Traspaleta = n.traspaleta
		for q: Palet in n.palets:
			q.position = Vector2(2000, 2000)
		t.position = Vector2(640, 460)
		p.position = t.punto_horquilla()
		t.usar_horquilla()
		var giro := 0.0
		var separada := 0.0
		for k in 150:
			t.position = Vector2(640, 460)
			t.mover(Vector2.from_angle(k * TAU / 100), 0.0, 1 / 60.0)
			t.equilibrio = 0.0
			for s: Node in t.get_children():
				giro = maxf(giro, absf(s.rotation))
			var dibujo: float = t.tipo.punto_en(t.rumbo_visto()).angle()
			separada = maxf(separada, absf(angle_difference((p.position - t.position).angle(), dibujo)))
		_es("%s: inclina %.0f grados y la carga se separa %.0f" % [id, rad_to_deg(giro), rad_to_deg(separada)],
			[t.palet == p, giro, separada < deg_to_rad(12)], [true, 0.0, true])
		t.palet = null
	n.queue_free()
	await get_tree().process_frame


## El caro va de lado, coge un palet del suelo y lo deja, y manda sobre el barato.
func _toro_agil() -> void:
	for compras: Array in [["toro_agil"], ["toro", "toro_agil"]]:
		Guardado.escribir("compras", compras)
		var suyo := Almacen._toro_de_alex()
		_es("con %s vale como toro" % [compras], [Partida.tiene("toro"), suyo is ToroBarato], [true, false])
		suyo.free()
	Guardado.escribir("compras", [])
	Guardado.escribir("dinero", 5000.0)
	_es("el ágil es más caro", Producto.uno("toro_agil").precio > Producto.uno("toro").precio, true)
	_es("se compra sin tener el barato", Producto.uno("toro_agil").comprar(), true)
	_es("y el barato ya no se vende", [Producto.uno("toro").comprar(), Producto.uno("toro").motivo()], [false, "Ya tienes el ágil"])
	Partida._montar_compras()
	Guardado.escribir("maquina", "")
	_es("montado, hay toro", Partida.tiene("toro"), true)
	var n: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	n.set_physics_process(false)
	n.set_process(false)
	var t: Traspaleta = n.traspaleta
	_es("sale el ágil", [t is Toro, t is ToroBarato], [true, false])
	var p: Palet = n.palets.filter(func(q: Palet) -> bool: return not q.girado and not q.tipo.nada_encima)[0]
	for q: Palet in n.palets:
		q.position = Vector2(2000, 2000)
	t.position = Vector2(640, 460)
	for d: Vector2 in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		for k in 30:
			t.mover(d, 0.0, 1 / 60.0)
		_es("mira hacia %s" % d, Vector2(t.dir), d)
	t.position = Vector2(640, 460)
	t.vel = Vector2.ZERO
	t.dir = Vector2i.RIGHT
	for k in 30:
		t.mover(Vector2(1, 0.6), 0.0, 1 / 60.0)
	_es("mirando a la derecha también baja", [t.dir, t.position.y > 465], [Vector2i.RIGHT, true])
	t.position = Vector2(640, 460)
	t.vel = Vector2.ZERO
	p.position = t.punto_horquilla()
	t.usar_horquilla()
	_es("coge el palet", t.palet == p, true)
	for k in 40:
		t.mover(Vector2.LEFT, 0.0, 1 / 60.0)
	_es("se lo lleva y gira con él", [t.palet == p, t.dir, p.position.x < t.position.x], [true, Vector2i.LEFT, true])
	n.queue_free()
	await get_tree().process_frame


func _choque_policia() -> void:
	_nueva()
	for d: Array in [["pedido", 5.0], ["semilla", 7.0], ["fase", "viaje"], ["policia_explicada", true], ["carga", [["estandar", 0, 0, 0, true, 0]]]]:
		Guardado.escribir(d[0], d[1])
	var n: Node = load("res://escenas/viaje.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	n.set_physics_process(false)
	n.estado = n.Estado.CONDUCIENDO
	for tipo: String in ["coche_rojo", "policia"]:
		var c := Coche.crear("policia", n._ida, n.recorrido + 80, 0.0)
		n.coches.append(c)
		n._mundo.add_child(c)
		c._tipo = tipo
		n._ha_dado(c)
		_es("darle a " + tipo + ", ¿persigue?", [n.persecucion.activa(), n.persecucion.golpe], [tipo == "policia", tipo == "policia"])
	n.queue_free()
	await get_tree().process_frame


func _boton_cobrar() -> void:
	_nueva()
	for d: Array in [["fase", "descarga"], ["cobro_explicado", true], ["pedido", 6.0], ["explicacion", 4.0],
			["carga", [["estandar", 0, 0, 0, true, 0]]]]:
		Guardado.escribir(d[0], d[1])
	var n: Node = load("res://escenas/pantalla_1.tscn").instantiate()
	add_child(n)
	await get_tree().process_frame
	n._ganar()
	await get_tree().create_timer(1.5).timeout
	var b := _boton(n, "COBRAR")
	_es("sale el botón", b != null, true)
	if b:
		b.pressed.emit()
	await get_tree().create_timer(5.0).timeout
	_es("al pulsarlo se quita", _boton(n, "COBRAR") == null, true)
	_es("y se puede seguir", _boton(n, "VOLVER AL TALLER") != null and _boton(n, "TIENDA") != null, true)
	n.queue_free()


## Como lo manda Godot: el ratón y, a la vez, el toque. Directo a la pantalla, porque sin
## ventana los eventos normales no llegan.
func _clic(donde: Vector2) -> void:
	for baja: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = donde
		e.global_position = donde
		e.pressed = baja
		var t := InputEventScreenTouch.new()
		t.position = donde
		t.pressed = baja
		get_viewport().push_input(t, true)
		get_viewport().push_input(e, true)
		await get_tree().process_frame


## La primera vez se pasa tocando en medio de la pantalla, encima del recibo.
func _explica_cobro() -> void:
	_nueva()
	var capa := CanvasLayer.new()
	add_child(capa)
	var padre := Control.new()
	padre.mouse_filter = Control.MOUSE_FILTER_IGNORE  # como la interfaz del juego
	capa.add_child(padre)
	padre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pulsado := [false]
	var c := Partida.cobrar(5, 40.0, 3)
	Recibo.mostrar(padre, "COBRO", c, true, [["CONTINUAR", func() -> void: pulsado[0] = true]])
	var medio := get_viewport().get_visible_rect().size / 2
	for i in 60:
		if _boton(padre, "CONTINUAR"):
			break
		await _clic(medio)
	_es("se llega al final a clics", _boton(padre, "CONTINUAR") != null, true)
	if _boton(padre, "CONTINUAR"):
		await get_tree().process_frame
		await _clic(_boton(padre, "CONTINUAR").get_global_rect().get_center())
		_es("y el botón se puede tocar", pulsado[0], true)
	capa.queue_free()


func _apilar() -> void:
	var n := await _almacen(["toro"])
	var estandar := Palet.crear(Pedido.tipo("estandar"), Vector2.ZERO)
	var torre := Palet.crear(Pedido.tipo("alto"), Vector2.ZERO)
	var pesado := Palet.crear(Pedido.tipo("pesado"), Vector2.ZERO)
	var otro := Palet.crear(Pedido.tipo("estandar"), Vector2.ZERO)
	_es("uno encima de otro, bien", n._se_cae([estandar], otro), false)
	_es("encima de una torre, se cae", n._se_cae([torre], otro), true)
	_es("dos bajos y uno alto: en el almacén, sí", n._se_cae([estandar, otro], torre), false)
	_es("en el camión, no", n._alto_para_camion([estandar, otro], torre), true)
	_es("en el camión, tres bajos o uno bajo y uno alto", [n._alto_para_camion([estandar, otro], estandar), n._alto_para_camion([estandar], torre)], [false, false])
	_es("cuatro bajos, en el almacén", [n._se_cae([estandar, otro, estandar], otro), n._alto_para_camion([estandar, otro, estandar], otro)], [false, true])
	_es("cinco se caen", n._se_cae([estandar, otro, estandar, otro], estandar), true)
	_es("un pesado aplasta cajas", n._aplasta([estandar], pesado), true)
	_es("un pesado sobre otro, no", n._aplasta([pesado], pesado), false)

	otro.puerta = 1
	otro.casilla = Vector2i(0, 0)
	n.palets.append(otro)
	_es("con el toro se apila en la misma casilla", n._casilla_libre(Vector2i(0, 0), estandar), true)
	_es("a medias sobre otro, no", n._casilla_libre(Vector2i(1, 0), estandar), false)
	_es("al lado, sí", n._casilla_libre(Vector2i(2, 0), estandar), true)
	estandar.girado = true
	_es("cruzado no se apila", n._casilla_libre(Vector2i(0, 0), estandar), false)
	_es("cruzado ocupa dos filas: en la última no cabe", n._casilla_libre(Vector2i(2, 2), estandar), false)
	_es("y en la de antes, sí", n._casilla_libre(Vector2i(2, 1), estandar), true)
	otro.girado = true
	_es("lo que ocupa un cruzado no está libre", n._casilla_libre(Vector2i(0, 1), torre), false)
	n.palets.erase(otro)
	n.free()

	n = await _almacen([])
	otro.girado = false
	estandar.girado = false
	n.palets.append(otro)
	_es("con la traspaleta no se apila", n._casilla_libre(Vector2i(0, 0), estandar), false)
	n.palets.erase(otro)
	n.free()
	for p in [estandar, torre, pesado, otro]:
		p.free()


## Lo del 31 de diciembre: palets que no entraban, arreglos, borrar partidas, teclado y tiempos.
func _tanda_31() -> void:
	# Con una explicación a medias, los palets del camión siguen llegando
	for d: Array in [["pedido", 5.0], ["juegos", Ajustes.PRIMERA_VUELTA_10.duplicate()], ["compras", ["toro"]], ["explicacion", 1.0], ["explicado", ["camiones"]], ["semilla", 7.0], ["film_explicado", true]]:
		Guardado.escribir(d[0], d[1])
	var n: Node = await _abrir_muelle()
	_es("una explicación a medias no se repite", Guardado.leer("explicacion"), 4.0)
	n._explica.texto = "Coge un palet"  # aunque hubiera una a la vista
	var faltan: int = n.camiones.por_lado.size()
	n.traspaleta.position = Vector2(640, 420)
	for i in 60 * 40:
		n.camiones.idos = 0
		n._physics_process(1 / 60.0)
	_es("los palets de los lados entran (había %d fuera)" % faltan, [faltan > 0, n.camiones.por_lado.size() < faltan], [true, true])
	n.free()
	NaveGuardada.borrar()

	# Las herramientas: dos arreglos, a pie, y agujeros en los dos almacenes
	_nueva()
	_es("dos agujeros en cada almacén", [Nave.AGUJEROS[Nave.ANTESALA].size(), Nave.AGUJEROS[Nave.MEDIANO].size()], [2, 2])
	Guardado.escribir("dinero", 1000.0)
	var h := Producto.uno("herramientas")
	_es("la primera vez cuestan lo suyo", h.precio_normal(), h.precio)
	_es("se compran", [h.comprar(), Guardado.leer("arreglos"), h.comprado()], [true, 2.0, true])
	for d: Array in [["pedido", 3.0], ["explicacion", 4.0], ["maquina", "traspaleta"], ["semilla", 7.0]]:
		Guardado.escribir(d[0], d[1])
	n = await _abrir_muelle()
	_es("los de los almacenes están", n.agujeros_salas.size(), 4)
	_es("no cuentan como huecos que tapar", n.agujeros_salas.any(func(a: Vector2) -> bool: return a in n.huecos), false)
	var primero: Vector2 = n.agujeros_salas[0]
	_es("por encima se va lento", [n.factor_suelo(primero), n.factor_suelo(primero + Vector2(200, 0))], [Ajustes.VELOCIDAD_HUECO, 1.0])
	_es("con la máquina no se arreglan", n._para_arreglar(), Vector2.INF)
	n._arreglar(primero)
	_es("queda uno", [n.agujeros_salas.size(), Guardado.leer("arreglos"), n._herramientas], [3, 1.0, true])
	n._arreglar(n.agujeros_salas[0])
	_es("y se acaba", [Guardado.leer("arreglos"), n._herramientas, h.comprado()], [0.0, false, false])
	_es("más material, más barato", [h.precio_normal(), h.comprar(), Guardado.leer("arreglos"), Guardado.leer("compras").count("herramientas")], [Ajustes.EUROS_CEMENTO, true, 2.0, 1])
	n.free()
	n = await _abrir_muelle()
	_es("lo arreglado sigue arreglado", n.agujeros_salas.size(), 2)
	for s: int in Nave.AGUJEROS:
		for a: Vector2 in Nave.AGUJEROS[s]:
			_es("sala %d: el agujero está en ella y a mano" % s, [Nave.sala_de(Nave.punto(s, a)), n.cabe(Rect2(Nave.punto(s, a) + Vector2(-30, 40), Vector2(60, 30)), [] as Array[Palet])], [s, true])
	n.free()
	NaveGuardada.borrar()

	# Borrar una partida que no es la que se juega, y la que se juega
	_nueva()
	Guardado.nueva_partida("B")
	Guardado.nueva_partida("C")
	Guardado.borrar(0)
	_es("se borra otra y se sigue en la misma", [Guardado.lista().map(func(p: Dictionary) -> String: return p.nombre), Guardado.leer("nombre")], [["B", "C"], "C"])
	Guardado.cargar()
	_es("y en el disco también", Guardado.lista().size(), 2)
	Guardado.borrar(1)
	_es("y la que se juega", Guardado.lista().map(func(p: Dictionary) -> String: return p.nombre), ["B"])

	# El teclado
	var campo := LineEdit.new()
	campo.max_length = 4
	var t := Teclado.new(campo)
	add_child(campo)
	add_child(t)
	var teclas := {}
	for b: Button in t.find_children("*", "Button", true, false):
		teclas[b.text] = b
	_es("todas las letras, con la Ñ, espacio y borrar", teclas.size(), 29)
	_es("se pulsan bien con el dedo", teclas.values().all(func(b: Button) -> bool: return b.size.x >= 96 and b.size.y >= 96), true)
	for que: String in ["ESP.", "I", "Ñ", "ESP.", "A", "O"]:
		teclas[que].pressed.emit()
	_es("escribe, sin empezar por espacio ni pasarse", campo.text, "IÑ A")
	teclas["BORRAR"].pressed.emit()
	_es("y borra", campo.text, "IÑ ")
	campo.free()
	t.free()

	# Los tiempos
	Tiempos.ruta = "user://pruebas_tiempos.csv"
	Tiempos.anotar("CARGAR", 100.0, 200.0, true, 6, "toro")
	Tiempos.anotar("VIAJE", 50.0, 60.0)
	Tiempos.anotar("CARGAR", 80.0, 190.0, true, 6, "toro")
	Tiempos.anotar("CARGAR", 190.0, 190.0, false, 6, "toro")
	_es("los tiempos: veces, mejor, media, último y límite", Tiempos.resumen(), [["CARGAR", 3, 80.0, 90.0, 80.0, 190], ["VIAJE", 1, 50.0, 50.0, 50.0, 60]])
	DirAccess.remove_absolute(Tiempos.ruta)
	Tiempos.ruta = Tiempos.ARCHIVO
	Tiempos.anotar("NO", 1.0)
	_es("las pruebas no se apuntan con los suyos", FileAccess.file_exists(Tiempos.ARCHIVO) and "NO;" in FileAccess.get_file_as_string(Tiempos.ARCHIVO), false)

	# Saltar los minijuegos, solo desde la segunda vez. Las propinas, fuera
	_nueva()
	Guardado.escribir("corto", {"pedido": 2.0, "cual": "torre", "hecho": false, "previo": ""})
	var antes := Cortos.primera_vez()
	Cortos.anotar("torre")
	_es("la primera vez no se salta", [antes, Cortos.primera_vez()], [true, false])
	_es("sin propinas", Llamadas.datos().llamadas.filter(func(l: Dictionary) -> bool: return l.get("efecto", "") == "propina" and Llamadas._toca(l)).size(), 0)

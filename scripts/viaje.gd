extends "res://scripts/trayecto.gd"
## El viaje de cada pedido: camino al azar hasta el destino, con tiempo límite.
## Cada golpe a un coche cuesta dinero y rompe una caja. De frente y rápido, game over.
## Los frenazos, los baches y las curvas rápidas mueven la carga: ver carga_viaje.gd.

var pedido := 1
var tiempo := 0.0
var limite := 0.0
var carga: CargaViaje

var _semilla := 0
var _sin_choque := 0.0  # segundos que quedan sin poder recibir otro golpe
var _c_tiempo: Contador
var _c_metros: Contador
var _c_dinero: Contador
var _c_kmh: Contador
var _dolor := 0.0  # segundos que queda a la vista el aviso del golpe
var _que_duele := ""
var _baches: Array[Vector2] = []
var _medidor := MedidorCamion.new()
var _pisados := {}  # los que está pisando ahora
var _cruces: Array[Cruce] = []
var _desvios := []  # carreteras cortadas: {desde, hasta, piquete, caminos}
var _elegido: Array[int] = []  # por cuál de los caminos se rodea cada una. -1: ninguno
var _s_desde: Array[float] = []  # px de la ruta en los que está cada desvío
var _frenada := 0.0  # px/s perdidos en este frenazo
var _frenando_ya := 0.0  # segundos que lleva
var _sin_curva := 0.0  # lo que falta para que otra curva cuente aparte
var _hay_golpe := false
var _txt_carga: Label
var _minimapa: Minimapa
var _c_meritos: Contador

# El móvil, la policía y los cambios de entrega
var telefono: Telefono
var persecucion: Persecucion
var entrega: Entrega
var luz := CanvasModulate.new()  ## Para que se haga de noche o se vea en negro
var _otra: Array[Vector2i] = []
var _ruta_base: Array[Vector2i] = []  # sin los rodeos de los piquetes
var _timbres: Array[float] = []  # px de la ruta en los que suena el teléfono
var _del_jefe := {}  # la suya que está sin coger
var _vez := 0  # las veces que ha llamado el jefe con lo mismo
var _espera_otra := 0.0
var _propina := {}
var _manos_tarde := false  # manos libres comprado con la policía detrás: vale desde la próxima llamada
var _buzon := {}  # la llamada que está en el contestador
var _espera_buzon := 0.0
var _por_policia := false  # la sirena ha cortado la llamada
var _marcado := -1  # el piquete del que ha avisado el jefe
var _mensaje := ""
var _queda_mensaje := 0.0
var _edificio: Sprite2D
var _rotulo: Label
var _inicio := 0.0
var _averia := ""  ## La que toca en este viaje y no se ha arreglado
var _s_averia := 0.0  # px de la ruta en los que empieza a echar humo
var _humea := 0.0  # segundos que lleva echándolo
var _furgoneta: Sprite2D  # la del mecánico
var de_vuelta := false  ## Trae palets de un cliente al taller
var _alto_dado := false  # la policía ya ha salido en la contrarreloj
var _hielo: Array[Vector2] = []
var _nieve: Array[Vector2] = []
var _aparcados: Array[Vector2] = []
var _sin_guardar := 0.0  # segundos desde la última vez


func _preparar() -> void:
	pedido = int(Guardado.leer("pedido"))
	de_vuelta = Pedido.de_vuelta()
	_semilla = int(Guardado.leer("semilla")) + int(de_vuelta)  # otro camino que el de este pedido
	nevada = Pedido.helado(pedido)
	var c := Pedido.camino(pedido, _semilla)
	mapa = c.recorrido
	salida = c.salida
	llegada = c.llegada
	cortes = c.cortes
	_desvios = c.desvios
	_otra = c.otra
	_ruta_base = mapa.ruta_completa()
	for v in _desvios:
		_elegido.append(-1)
	for k in _aviso_dado:
		_aviso_dado[k] = true  # ya sabe conducir


func _poner_tierra() -> void:
	for v: Dictionary in _desvios:
		if v.has("atajo"):
			carretera.poner_tierra(v.caminos[0])


func _trafico(largo: float, vuelta: bool) -> Array:
	return Pedido.trafico(pedido, _semilla, largo, vuelta)


## Las casillas de la ruta, rodeando cada carretera cortada por el camino que se diga.
func _casillas(elegido: Array) -> Array[Vector2i]:
	var r := _ruta_base.duplicate()
	for i in _desvios.size():
		if elegido[i] < 0:
			continue
		var v: Dictionary = _desvios[i]
		var a := r.find(v.desde)
		var b := r.find(v.hasta)
		var nueva: Array[Vector2i] = r.slice(0, a + 1)
		nueva.append_array(v.caminos[elegido[i]])
		nueva.append_array(r.slice(b))
		r = nueva
	return r


func _ruta_trafico() -> Array[Vector2i]:
	return _casillas(_desvios.map(func(v: Dictionary) -> int: return -1 if v.has("atajo") else 0))


## Reparte los baches y los que cruzan por todos los caminos, y monta los piquetes.
func _llenar_carretera() -> void:
	var fin := Carretera.centro(llegada)
	for k in 2:
		var curva := carretera.trazar(_casillas(_desvios.map(func(v: Dictionary) -> int: return k - 1 if v.has("atajo") else mini(k, v.caminos.size() - 1))))
		var final := curva.get_closest_offset(fin)
		limite = maxf(limite, Pedido.segundos_viaje(pedido, final - recorrido) + _desvios.filter(func(v: Dictionary) -> bool: return not v.has("atajo")).size() * Ajustes.SEGUNDOS_PIQUETE)
		# La segunda vez, solo lo que hay en el otro camino
		var tramos := []
		for v in _desvios:
			if v.caminos.size() > 1 or v.has("atajo"):
				tramos.append([curva.get_closest_offset(Carretera.centro(v.desde)) + 400, curva.get_closest_offset(Carretera.centro(v.hasta)) - 400])
		var vale := func(s: float) -> bool:
			return k == 0 or tramos.any(func(t: Array) -> bool: return s > t[0] and s < t[1])
		for s in Pedido.baches_camino(pedido, _semilla, recorrido, final):
			if vale.call(s):
				_baches.append(curva.sample_baked(s))
		for c in Pedido.cruces_camino(pedido, _semilla, recorrido, final):
			var via := curva.sample_baked(c[1] + 150) - curva.sample_baked(c[1] - 150)
			# Solo en recta: en una curva o una rotonda no se les ve venir
			if not vale.call(c[1]) or via.length() < 298 or carretera.recorrido.letra(Carretera.casilla_en(curva.sample_baked(c[1]))) not in ["─", "│"]:
				continue
			var x := Cruce.crear(c[0], curva.sample_baked(c[1]), via.normalized(), c[2])
			_cruces.append(x)
			_mundo.add_child(x)
			if not nevada:
				_esconder(x)
	if nevada:
		_helar(fin)
	for v in _desvios:
		if v.has("atajo"):
			for f: float in Ajustes.HOYOS_ATAJO:
				_baches.append(Carretera.centro(v.desde).lerp(Carretera.centro(v.hasta), f) + Vector2(v.hasta - v.desde).normalized().orthogonal() * (44.0 if int(f * 10) % 4 == 0 else -44.0))
		else:
			_poner_piquete(Carretera.centro(v.piquete), Vector2(v.hasta - v.desde).normalized())
		_s_desde.append(_ida.get_closest_offset(Carretera.centro(v.desde)))


## El matorral del que sale quien cruza: así no aparece de la nada.
func _esconder(x: Cruce) -> void:
	var d := Pedido._dado(_semilla, 16 + int(x.position.x) % 1000)
	var bajo := x.tipo in ["gallina", "gato", "perro"]
	var cual: String = ["mata_flores", "mata_seca"][d.randi() % 2] if bajo else "mata_grande"
	var sitio := x.position - x._hacia * (22 if absf(x._hacia.x) > 0.5 else 0)
	if absf(x._hacia.x) > 0.5 or x._hacia.y > 0:
		sitio.y += 16
	else:
		sitio.y += 46  # sale hacia arriba: el matorral, por delante y sin pisar la calzada
	var s := _imagen(cual, sitio, 0.96)
	s.scale *= 0.85
	s.flip_h = d.randf() < 0.5
	s.set_meta("mata", true)
	_mundo.add_child(s)


## Se planta más tarde, cuando ya se sabe dónde están los piquetes y quién cruza.
func _con_plantas() -> bool:
	return false


func _semilla_plantas() -> int:
	return _semilla


## Además, lejos de los piquetes, que se rodean por el campo, y de quien cruza.
func _vale_para_planta(p: Vector2, alto: float) -> bool:
	return super(p, alto) and ([sitio_edificio(llegada)] + _otra.map(sitio_edificio)).all(func(o: Vector2) -> bool: return o.distance_to(p) > 420) \
		and _muros.all(func(o: Vector2) -> bool: return o.distance_to(p) > 620) \
		and _cruces.all(func(c: Cruce) -> bool: return c.position.distance_to(p) > 260)


## Placas de hielo y montículos en su carril, y camiones aparcados al borde.
func _helar(fin: Vector2) -> void:
	for h in Pedido.hielo_camino(pedido, _semilla, recorrido, _ida.get_closest_offset(fin)):
		var sitio := Vector2.INF
		for k in 9:  # si ahí no vale, un poco más adelante
			if _vale_para_hielo(h[1] + k * 170.0):
				h[1] += k * 170.0
				sitio = _ida.sample_baked(h[1])
				break
		if sitio == Vector2.INF:
			continue
		if h[0] == "camion_nevado":
			sitio -= _izquierda(h[1]) * (112 if absf(_izquierda(h[1]).y) > 0.5 else 165)
			_aparcados.append(sitio)
		elif h[0] == "monticulo_nieve":
			_nieve.append(sitio)
		else:
			_hielo.append(sitio)
		var s := _imagen(h[0], sitio, 0.72 if h[0] == "camion_nevado" else 0.55)
		if h[0] == "placa_hielo":
			add_child(s)
			move_child(s, carretera.get_index() + 1)
		else:
			_mundo.add_child(s)


## En recta, y lejos de quien cruza y de lo demás.
func _vale_para_hielo(s: float) -> bool:
	var p := _ida.sample_baked(s)
	if mapa.letra(Carretera.casilla_en(p)) not in ["─", "│"] or _ida.sample_baked(s + 170).distance_to(_ida.sample_baked(s - 170)) < 338:
		return false
	return not _cruces.any(func(c: Cruce) -> bool: return c._centro.distance_to(p) < 330) \
		and not (_nieve + _aparcados + _hielo).any(func(o: Vector2) -> bool: return o.distance_to(p) < 520)


func _mover_hielo(antes: Vector2, rumbo_antes: float) -> void:
	var pisa := func(p: Vector2) -> bool: return p.distance_to(camion.position) < 70
	camion.agarre = Ajustes.HIELO_AGARRE_PLACA if _hielo.any(pisa) else Ajustes.HIELO_AGARRE
	for p in _nieve:
		if p.distance_to(camion.position) < 66:
			if not _pisados.has(p) and camion.vel > 90:
				_hay_golpe = true
				_dolor = 2.0
				_que_duele = "¡NIEVE!"
				_sacudir(camion.vel / Ajustes.CAMION_VELOCIDAD * Ajustes.DANO_NIEVE, "¡NIEVE!")
				Sonido.sonar("frenazo", -6)
			_pisados[p] = true
			camion.vel = minf(camion.vel, 85.0)
		else:
			_pisados.erase(p)
	for p in _aparcados:
		for a in camion.circulos():
			if a.distance_to(Vector2(clampf(a.x, p.x - 60, p.x + 60), p.y)) < CamionReparto.RADIO + 38:
				var fuerza := absf(camion.vel)
				_rebotar(antes, rumbo_antes, p)
				if fuerza > 60 and not _inmune():
					_hay_golpe = true
					_pagar_golpe("¡GOLPE!", fuerza)
				return


## Los camiones de la competencia se ponen delante. Se despistan cada pocos segundos.
func _mover_trafico(delta: float) -> void:
	for c in coches:
		if not c.es_rival():
			continue
		var d := c.position - camion.position
		var delante := d.dot(c.rumbo())
		if c.cierra < 0:
			c.vel = 0.0
			c.velocidad = 0.0
			if d.length() < 900:
				c.cierra = 0.0
				c.velocidad = Ajustes.RIVAL_VELOCIDAD
				c.vel = Ajustes.RIVAL_VELOCIDAD
			continue
		if delante < -80:
			c.velocidad = Ajustes.TRAFICO_VELOCIDAD_IDA  # ya lo ha adelantado
		var quiere := 0.0
		if delante > 0 and delante < 460:
			c.cierra += delta
			var viene := coches.any(func(o: Coche) -> bool: return not o.ida and o.position.distance_to(c.position) < 520)
			if not viene and fmod(c.cierra, Ajustes.RIVAL_CIERRA + Ajustes.RIVAL_DESPISTE) < Ajustes.RIVAL_CIERRA:
				quiere = clampf((camion.position - _ida.sample_baked(recorrido)).dot(_izquierda(recorrido)), 0, CARRIL)
		c.lateral = move_toward(c.lateral, quiere, Ajustes.RIVAL_LATERAL * delta)
	super(delta)


func _rival_delante() -> bool:
	return coches.any(func(c: Coche) -> bool:
		var d := c.position - camion.position
		return c.es_rival() and c.cierra >= 0 and d.length() < 560 and d.dot(c.rumbo()) > 0)


## Corta la calzada y la hierba de los lados. Más allá se puede rodear campo a través.
func _poner_piquete(sitio: Vector2, via: Vector2) -> void:
	var ancho := via.orthogonal()
	var paso := 128.0 if absf(ancho.x) > 0.5 else 84.0
	var lados := ceili(430.0 / paso)
	for i in range(-lados, lados + 1):
		var p := sitio + ancho * i * paso
		_mundo.add_child(_imagen("piquete_barricada", p, 0.7))
		_muros.append(p)
		_muros.append(p + ancho * paso / 2)
	for i in [-1, 1]:
		_mundo.add_child(_imagen("piquete_grupo", sitio + via * 135 + ancho * i * 95, 0.9))
		_muros.append(sitio + via * 135 + ancho * i * 95)  # a la gente no se la atropella


func _ready() -> void:
	super()
	_llenar_carretera()
	tiempo = limite
	for p in _baches:
		_pintar_suelo(_que_bache(p)[0], p)
	if not nevada:
		_agrietar()
		_plantar()
	_medidor.visible = false
	add_child(_medidor)
	# El almacén de destino, al lado de la carretera
	_edificio = _imagen("tienda_almacen", sitio_edificio(llegada), 0.8)
	_edificio.scale = Vector2.ONE
	solido(sitio_edificio(llegada) + Vector2(0, -25), Vector2(148, 60))
	_mundo.add_child(_edificio)
	_rotulo = Ui.texto("TALLER" if de_vuelta else "DESTINO", 40, Ui.AMARILLO, 12)
	_rotulo.size = Vector2(300, 50)
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.position = sitio_edificio(llegada) + Vector2(-150, 60)
	_rotulo.z_index = 5
	add_child(_rotulo)
	add_child(luz)
	entrega = Entrega.new(self, Pedido.cambio(pedido, _semilla), _otra)
	add_child(entrega)
	_inicio = recorrido
	if Partida.peso() >= Ajustes.PESO_AVISO:
		avisar("LLEVAS %s: FRENA Y GIRA PEOR" % Partida.kilos().to_upper(), 4.0)
	_planear_llamadas()
	_planear_averia()
	if ViajeGuardado.hay(pedido, _semilla):
		ViajeGuardado.seguir(self)
		if estado == Estado.CONDUCIENDO:
			_pausar()  # se sigue cuando el jugador esté listo
	_marcar()


func _pintar_suelo(imagen: String, p: Vector2) -> Sprite2D:
	var b := _imagen(imagen, p, 0.5)
	add_child(b)
	move_child(b, carretera.get_index() + 1)
	return b


## Grietas por los dos carriles, lejos de los hoyos. No hacen nada.
func _agrietar() -> void:
	var d := Pedido._dado(_semilla, 14)
	var s := recorrido + 300.0
	while s < _s_accidente:
		var p := _ida.sample_baked(s) + _izquierda(s) * d.randf_range(-20, 110)
		if not _baches.any(func(b: Vector2) -> bool: return b.distance_to(p) < 260):
			var g := _pintar_suelo(Ajustes.GRIETAS[d.randi() % Ajustes.GRIETAS.size()], p)
			g.flip_h = d.randf() < 0.5
			g.modulate.a = 0.7
		s += Ajustes.HUECO_GRIETAS * d.randf_range(0.6, 1.4)


func es_horizontal(casilla: Vector2i) -> bool:
	return mapa.letra(casilla) in ["─", "═"]


## Al lado de la carretera, a la altura de esa casilla.
func sitio_edificio(casilla: Vector2i) -> Vector2:
	return Carretera.centro(casilla) + (Vector2(0, -250) if es_horizontal(casilla) else Vector2(330, 60))


func ver_edificio(si: bool) -> void:
	_edificio.visible = si


func _montar_interfaz() -> void:
	super()
	_c_tiempo = _contador("icono_tiempo", 176, 4)
	_c_metros = _contador("flecha_ruta", 200, 66)
	_c_kmh = _contador("icono_acelerar", 200, 128)
	# Estos dos salen solo unos segundos, cuando cambian. Las cajas rotas se ven en la carga
	_c_dinero = _contador("icono_moneda", 200, 190)
	_c_dinero.visible = false
	_c_dinero.poner(Ui.euros(Guardado.leer("dinero")))
	_c_meritos = _contador("icono_trofeo", 150, 252)
	_c_meritos.visible = false
	_c_meritos.poner(str(int(Guardado.leer("meritos"))))
	if Partida.cara_animo() != "":
		var cara := Ui.imagen(Partida.cara_animo(), Vector2(56, 56))
		_interfaz.add_child(cara)
		cara.position = Vector2(184, 6)
	telefono = Telefono.new()
	_interfaz.add_child(telefono)
	telefono.acabada.connect(_al_colgar)
	telefono.excusada.connect(_al_excusarse)
	persecucion = Persecucion.new(self)
	_interfaz.add_child(persecucion)
	persecucion.empieza.connect(_empieza_persecucion)
	persecucion.fuga.connect(func() -> void: avisar("¡TE HAS ESCAPADO!", 2.5))
	persecucion.multa.connect(_multar)
	if Partida.tiene("minimapa"):
		_poner_minimapa()
	# La carga, arriba en el centro, y los avisos debajo
	carga = CargaViaje.new(Guardado.leer("carga"))
	var marco := Ui.panel(0.82)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	marco.add_child(fila)
	fila.add_child(carga)
	_txt_carga = Ui.texto("OK", 26, Ui.VERDE)
	_txt_carga.custom_minimum_size.x = 104
	_txt_carga.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fila.add_child(_txt_carga)
	_interfaz.add_child(marco)
	marco.set_anchors_preset(Control.PRESET_CENTER_TOP)
	marco.grow_horizontal = Control.GROW_DIRECTION_BOTH
	marco.offset_left = 0
	marco.offset_right = 0
	marco.offset_top = 6
	_aviso.offset_top = 86


func _poner_minimapa() -> void:
	_minimapa = Minimapa.new(self)
	_interfaz.add_child(_minimapa)


func _contador(icono: String, ancho: float, y: float) -> Contador:
	var c := Contador.new(icono, ancho)
	_interfaz.add_child(c)
	c.position = Vector2(4, y)
	return c


func _marcar() -> void:
	var s := ceili(tiempo)
	@warning_ignore("integer_division")
	_c_tiempo.poner("%02d:%02d" % [s / 60, s % 60])
	_c_tiempo.color(Ui.ROJO if tiempo < Ajustes.AVISO_TIEMPO else Color.WHITE)
	_c_metros.poner("%d m" % maxi(0, int((_s_accidente - recorrido) / 10.0)))
	_ver_un_rato(_c_dinero, "dinero")
	_ver_un_rato(_c_meritos, "meritos")
	var e := carga.estado()
	_txt_carga.text = ["OK", "CUIDADO", "PELIGRO"][e]
	_txt_carga.add_theme_color_override("font_color", [Ui.VERDE, Ui.AMARILLO, Ui.ROJO][e])
	_c_kmh.poner("%d km/h" % roundi(absf(camion.vel) / Ajustes.CAMION_VELOCIDAD * Ajustes.CAMION_KMH))


## Un contador que solo sale cuando cambia su dato.
func _ver_un_rato(c: Contador, dato: String) -> void:
	var ahora: float = Guardado.leer(dato)
	if not c.has_meta("antes"):
		c.set_meta("antes", ahora)
	elif c.get_meta("antes") != ahora:
		c.set_meta("antes", ahora)
		c.set_meta("hasta", Time.get_ticks_msec() + 4000)
	c.visible = Time.get_ticks_msec() < c.get_meta("hasta", 0)


# --- Carreteras cortadas -----------------------------------------------------

## La que hay delante sin rodear, o -1.
func _cortada() -> int:
	for i in _desvios.size():
		if not _desvios[i].has("atajo") and _elegido[i] < 0 and recorrido > _s_desde[i] - 800 and recorrido < _s_desde[i] + Carretera.CASILLA * 2 + 100:
			return i
	return -1


## Cerca del cruce, por donde se mete el camión es por donde se rodea.
func _elegir_camino() -> void:
	for i in _desvios.size():
		var v: Dictionary = _desvios[i]
		var d := camion.position - Carretera.centro(v.desde)
		var aqui := Carretera.casilla_en(camion.position)
		for k in v.caminos.size():
			var sale := Vector2(v.caminos[k][0] - v.desde)
			var enfila := d.length() < 420 and d.dot(sale) > 40 and absf(angle_difference(camion.rumbo, sale.angle())) < 0.6
			if k != _elegido[i] and (enfila or aqui in v.caminos[k]):
				_cambiar_camino(i, k)
				return
		# Del atajo se puede volver a la carretera
		if v.has("atajo") and _elegido[i] >= 0:
			var sigue := _ruta_base[_ruta_base.find(v.desde) + 1]
			if aqui == sigue or (d.length() < 420 and d.dot(Vector2(sigue - v.desde)) > 40 and absf(angle_difference(camion.rumbo, Vector2(sigue - v.desde).angle())) < 0.6):
				_cambiar_camino(i, -1)
				return


## El atajo que hay delante sin coger, o -1.
func _atajo_delante() -> int:
	for i in _desvios.size():
		if _desvios[i].has("atajo") and _elegido[i] < 0 and recorrido > _s_desde[i] - 900 and recorrido < _s_desde[i] + 60:
			return i
	return -1


func _cambiar_camino(i: int, k: int) -> void:
	_elegido[i] = k
	trazar_ruta()


## La ruta que se sigue ahora, con los rodeos elegidos.
func trazar_ruta() -> void:
	_ida = carretera.trazar(_casillas(_elegido))
	recorrido = _ida.get_closest_offset(camion.position)
	_s_accidente = _ida.get_closest_offset(Carretera.centro(llegada))
	_s_desde.clear()
	for v in _desvios:
		_s_desde.append(_ida.get_closest_offset(Carretera.centro(v.desde)))


## A qué lado sale un camino: de la pantalla si se apunta, o yendo hacia el piquete.
func _lado_salida(v: Dictionary, k: int) -> String:
	if _apunta:
		return _lado_de(Vector2(v.caminos[k][0] - v.desde).angle()).to_upper()
	if v.has("atajo"):
		return "TODO RECTO"
	return "DERECHA" if Vector2(v.hasta - v.desde).cross(Vector2(v.caminos[k][0] - v.desde)) > 0 else "IZQUIERDA"


func _salidas(i: int) -> String:
	return " O ".join(range(_desvios[i].caminos.size()).map(func(k: int) -> String: return _lado_salida(_desvios[i], k)))


func _poner_flecha() -> void:
	super()
	_flecha.visible = _cortada() < 0


# --- Los que se cruzan -------------------------------------------------------

func _cruzando() -> PackedVector2Array:
	var lista := PackedVector2Array()
	for c in _cruces:
		if c.estorba():
			lista.append(c.position)
	return lista


func _mover_cruces(delta: float) -> void:
	for c in _cruces:
		if persecucion.activa() and c.estado == Cruce.ESPERA:
			continue  # nadie cruza en medio de una persecución
		if c.mover(camion, delta):
			camion.vel *= Ajustes.SUSTO_FRENA
			_hay_golpe = true  # para que no cuente además como frenazo
			Sonido.sonar("frenazo")
			_dolor = 2.0
			_que_duele = "¡CUIDADO! FRENAZO"
			_romper("¡CUIDADO! FRENAZO")


func _physics_process(delta: float) -> void:
	var vel := camion.vel
	var rumbo := camion.rumbo
	var antes := camion.position
	_hay_golpe = false
	var rodando := estado == Estado.CONDUCIENDO
	super(delta)
	if rodando and estado == Estado.CONDUCIENDO:
		_mover_cruces(delta)
		if nevada:
			_mover_hielo(antes, rumbo)
		_mover_carga(vel, rumbo, delta)
		_mover_movil(delta)
		if estado == Estado.CONDUCIENDO:
			_mover_averia(delta)
	if estado != Estado.CONDUCIENDO:
		return
	tiempo = maxf(0, tiempo - Probar.pasa(delta))
	_contar_inmune(delta)
	_marcar()
	if tiempo <= 0:
		_perder()
		return
	_sin_guardar += delta
	if _sin_guardar > Ajustes.SEGUNDOS_GUARDAR:
		_guardar()


func _guardar() -> void:
	if estado == Estado.CONDUCIENDO or estado == Estado.PAUSA:
		_guardar_ya()


func _guardar_ya() -> void:
	_sin_guardar = 0.0
	ViajeGuardado.guardar(self)


## Al pausar se guarda, y desde la pausa se sale al menú.
func _pausar() -> void:
	super()
	_guardar()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_guardar()


## Frenazos, curvas y baches de este tick.
func _mover_carga(vel: float, rumbo: float, delta: float) -> void:
	var pierde := vel - camion.vel
	if (camion.frenando or pierde > 190.0 * delta) and vel > 0 and not _hay_golpe:
		var antes := _frenada
		_frenada += maxf(0.0, pierde)
		_frenando_ya += delta
		var tope := Partida.frenada_suave()
		if antes < tope and _frenada >= tope:
			_romper("¡FRENAZO!")
		# Sin soltar el freno, otra
		if _frenada >= tope and _frenando_ya >= Ajustes.FRENAZO_LARGO and _frenando_ya - delta < Ajustes.FRENAZO_LARGO:
			_romper("¡FRENAZO LARGO!")
	else:
		_frenada = 0.0
		_frenando_ya = 0.0
	# La carga se va hacia fuera de la curva
	var tira := -angle_difference(rumbo, camion.rumbo) / delta * camion.vel
	if not camion.en_calzada() and absf(camion.vel) > 40:
		_sacudir(absf(camion.vel) / Ajustes.CAMION_VELOCIDAD * Ajustes.DANO_CAMPO * Ajustes.SUSPENSION_BACHE[Partida.pieza("suspension")] * delta, "¡CAMPO A TRAVÉS!")
	_medidor.visible = true
	_medidor.mover(camion, tira, _frenada, delta)
	# En rojo, una caja por curva
	if absf(_medidor.giro) >= MedidorCamion.ROJO:
		if _sin_curva <= 0.0:
			_romper("¡CURVA MUY RÁPIDA!")
		_sin_curva = Ajustes.CURVA_CALMA
	else:
		_sin_curva -= delta
	for b in _baches:
		var encima := camion.position.distance_to(b) < 52
		if encima and not _pisados.has(b) and absf(camion.vel) > Ajustes.VELOCIDAD_BACHE_CARRETERA:
			_sacudir(absf(camion.vel) / Ajustes.CAMION_VELOCIDAD * Ajustes.DANO_BACHE * _que_bache(b)[1] * Ajustes.SUSPENSION_BACHE[Partida.pieza("suspension")], _que_bache(b)[2])
			camion.vel *= _que_bache(b)[3]
			Sonido.sonar("palet_suelto")
		if encima:
			_pisados[b] = true
		else:
			_pisados.erase(b)


## Hoyo, hoyo con agua o piedras: en el mismo sitio, siempre el mismo.
func _que_bache(p: Vector2) -> Array:
	return Ajustes.BACHES[posmod(roundi(p.x) * 7 + roundi(p.y) * 13, Ajustes.BACHES.size())]


## Lo que rompe una caja de una vez: frenazos, sustos y curvas en rojo.
func _romper(motivo: String) -> void:
	_doler(carga.romper(), motivo)


func _sacudir(fuerza: float, motivo: String) -> void:
	_doler(carga.sacudir(fuerza * (Ajustes.HIELO_MENEO if nevada else 1.0)), motivo)


## En la contrarreloj, la policía sale una vez, a media ruta y en una recta.
## Mientras dura, la carretera se despeja: con un coche delante y otro de frente no hay salida.
func _dar_alto() -> void:
	if persecucion.activa() and persecucion.alto:
		_despejar(3000.0, true)
	if _alto_dado or Pedido.especial(pedido) != "contrarreloj" or persecucion.activa():
		return
	if recorrido < lerpf(_inicio, _s_accidente, Ajustes.ALTO_POLICIA) or not _tranquilo(true):
		return
	_alto_dado = true
	persecucion.dar_el_alto(_ida.sample_baked(recorrido - 520), _direccion(recorrido - 520))


func _doler(nuevas: int, motivo: String) -> void:
	if nuevas == 0:
		return
	Sonido.sonar("cajas_rotas")
	_dolor = 2.0
	_que_duele = "%s  %d %s" % [motivo, nuevas, "CAJA ROTA" if nuevas == 1 else "CAJAS ROTAS"]


func _inmune() -> bool:
	return _sin_choque > 0


## El camión parpadea mientras no se le puede dar. No acaba encima de un coche.
func _contar_inmune(delta: float) -> void:
	if _sin_choque <= 0:
		return
	_sin_choque -= delta
	if _sin_choque <= 0 and coches.any(func(c: Coche) -> bool: return c.position.distance_to(camion.position) < 190):
		_sin_choque = 0.1
	camion.modulate.a = 0.45 if _sin_choque > 0 and fmod(_sin_choque, 0.3) > 0.15 else 1.0


## Un golpe a una patrulla: sale detrás.
func _ha_dado(c: Coche) -> void:
	if c.es_policia() and estado == Estado.CONDUCIENDO and not persecucion.activa():
		persecucion.por_golpe(c)


func _golpe(fuerza: float) -> void:
	_hay_golpe = true
	# Con hielo, un derrape no acaba con el pedido. Adelantar mal, sí
	if fuerza >= Ajustes.CHOQUE_GRAVE and not en_su_carril() and (not nevada or _adelanta()):
		_accidente_grave()
		return
	_pagar_golpe("¡GOLPE!", fuerza)


## Lo que cuesta un golpe: deuda, cajas y unos segundos sin poder recibir otro.
func _pagar_golpe(que: String, fuerza: float, euros := Ajustes.MULTA_CHOQUE) -> void:
	_sin_choque = Ajustes.SEGUNDOS_SIN_CHOQUE
	var rotas := carga.golpear(fuerza / 100.0 * Ajustes.DANO_GOLPE)
	var multa := "%s  +%s DE DEUDA" % [que, Ui.euros(euros)]
	if rotas:
		_doler(rotas, multa + " Y")
	else:
		_dolor = 2.0
		_que_duele = multa
	Partida.multar(euros)
	_guardar()


func _avisar(gas: bool, delta: float) -> void:
	super(gas, delta)
	_dolor -= delta
	_txt_aviso.add_theme_color_override("font_color", Ui.ROJO if _dolor > 0 else Ui.AMARILLO)
	var c := _cortada()
	_queda_mensaje -= delta
	if _queda_mensaje <= 0 and Guardado.leer("estrena") and _dolor <= 0:
		avisar(Ajustes.ESTRENOS[Guardado.leer("estrena").pop_front()], 4.0)
	_aviso.offset_top = telefono.fondo()
	if _dolor > 0:
		_aviso.visible = true
		_txt_aviso.text = _que_duele
	elif _humea > 0.0:
		_aviso.visible = true
		_txt_aviso.text = "EL FRÍO DEL CAMIÓN HACE UN RUIDO RARO" if _averia == "frio" else "¡SALE HUMO DEL MOTOR!"
	elif _rival_delante():
		_aviso.visible = true
		_txt_aviso.text = "¡LA COMPETENCIA TE CIERRA EL PASO! ADELANTA"
	elif persecucion.aviso != "":
		_aviso.visible = true
		_txt_aviso.text = persecucion.aviso
	elif _queda_mensaje > 0:
		_aviso.visible = true
		_txt_aviso.text = _mensaje
	elif _marcado >= 0 and absf(recorrido - _s_desde[_marcado] + 400) < 500:
		_aviso.visible = true
		var v: Dictionary = _desvios[_marcado]
		_txt_aviso.text = "EL DESVÍO DEL JEFE: " + _lado_salida(v, maxi(0, _elegido[_marcado]))
	elif c >= 0:
		_aviso.visible = true
		if recorrido > _s_desde[c] + 200:
			_txt_aviso.text = "CARRETERA CORTADA: DA LA VUELTA"
		else:
			_txt_aviso.text = "¡CARRETERA CORTADA! OTRO CAMINO: " + _salidas(c)
	elif _atajo_delante() >= 0 and not _aviso.visible:
		_aviso.visible = true
		_txt_aviso.text = "ATAJO: %s. CAMINO DE TIERRA, CORTO PERO LENTO" % _lado_salida(_desvios[_atajo_delante()], 0)
	# Un cartel cada vez: con alguien hablando, solo lo urgente
	if telefono.fondo() > 90 and _dolor <= 0 and persecucion.aviso == "":
		_aviso.visible = false


## Las cajas saltan por los aires y se pierde el pedido.
func _accidente_grave() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	camion.vel = 0
	Partida.devolver_multas()
	Partida.multar(Ajustes.MULTA_CHOQUE)
	if de_vuelta:
		Partida.acabar_vuelta([])
		Guardado.leer("corto").hecho = true  # si se cierra aquí, sigue el pedido
		Guardado.guardar()
	else:
		Partida.game_over(carga.rotas)
	Sonido.sonar("frenazo")
	Sonido.sonar("cajas_accidente")
	for i in CAJAS.size() + 4:
		var caja := _imagen(CAJAS[i % CAJAS.size()], camion.position, 0.85)
		_mundo.add_child(caja)
		var destino := camion.position + Vector2.from_angle(i * 2.4) * randf_range(90, 210)
		create_tween().tween_property(caja, "position", destino, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		create_tween().tween_property(caja, "rotation", TAU * (1 if i % 2 else -1), 0.6)
	for i in 14:
		_camara.offset = Vector2(randf_range(-14, 14), randf_range(-14, 14)) * (1 - i / 14.0)
		await get_tree().create_timer(0.04).timeout
	_camara.offset = Vector2.ZERO
	await get_tree().create_timer(1.2).timeout
	if de_vuelta:
		_cuadro = Ui.game_over(_interfaz, "GAME OVER", "Accidente grave: has perdido los palets que traías.", Probar.al_acabar([
			["SEGUIR", Cortos.perder.bind(get_tree())], ["MENÚ", _al_menu]]))
		return
	_cuadro = Ui.game_over(_interfaz, "GAME OVER", "Accidente grave: has perdido toda la carga.\nHay que repetir el pedido.", Probar.al_acabar([
		["REPETIR PEDIDO", func() -> void: Partida.continuar(get_tree())], ["MENÚ", _al_menu]]))


func _ha_llegado() -> bool:
	if recorrido < _s_accidente or _desvio > CERCA:
		return false
	if persecucion.activa():
		persecucion.al_llegar()
		return false
	return true


func _final() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	camion.vel = 0
	_c_kmh.poner("0 km/h")
	if entrega.estado == Entrega.AVISADO or entrega.estado == Entrega.SABE:
		# Que se vea la puerta entera, por debajo de los marcadores
		create_tween().tween_property(_camara, "position", camion.position.lerp(sitio_edificio(llegada), 0.55), 0.7).set_trans(Tween.TRANS_SINE)
	_abrir_buzon(true)
	if not await entrega.llegar():
		return
	await _contestar_invitacion()
	if not _propina.is_empty() and tiempo >= Ajustes.SEGUNDOS_PROPINA:
		Partida.apuntar(_propina.get("motivo", ""), Llamadas.euros(_propina))
	Tiempos.anotar("VIAJE", limite - tiempo, limite)
	if de_vuelta:
		Partida.anotar(0, carga.rotas)
	var c := 0 if de_vuelta else Partida.acabar_viaje(carga.carga, carga.rotas, tiempo, limite)
	var frena := create_tween()
	frena.tween_property(camion, "position", _ida.sample_baked(recorrido + camion.vel * 0.5), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	camion.vel = 0
	Sonido.sonar("claxon")
	await get_tree().create_timer(1.3).timeout
	_cuadro = Llegada.new(carga.carga, c, func() -> void:
		if de_vuelta:
			Partida.acabar_vuelta(carga.carga)
		Partida.continuar(get_tree()))
	_interfaz.add_child(_cuadro)


## La que dejó un amigo en el contestador: se contesta con el camión parado.
func _contestar_invitacion() -> void:
	var l := Llamadas.una(Guardado.leer("invitacion"))
	Guardado.escribir("invitacion", "")
	if l.is_empty():
		return
	var p := Llamadas.persona(l.quien)
	var i := await Eleccion.pedir(_interfaz, {"nombre": p.nombre, "cara": p.cara, "texto": l.texto},
		l.respuestas.map(func(r: Dictionary) -> String: return r.texto))
	Llamadas.contestada(l, i)
	_c_dinero.poner(Ui.euros(Guardado.leer("dinero")))


func _perder() -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	Tiempos.anotar("VIAJE", limite, limite, false)
	ViajeGuardado.borrar(false)
	Partida.devolver_multas()
	if not de_vuelta:
		Partida.tarde()
	Partida.anotar(0, carga.rotas)
	var botones := [["REINTENTAR", func() -> void: get_tree().reload_current_scene()], ["MENÚ", _al_menu]]
	if de_vuelta:
		botones.insert(1, ["SEGUIR SIN ELLOS", func() -> void:
			Partida.acabar_vuelta([])
			Cortos.perder(get_tree())])
	_cuadro = Ui.cuadro(_interfaz, "TIEMPO AGOTADO", [], Probar.al_acabar(botones))


func _cuadro_pausa() -> Control:
	return Pausa.cuadro(self, _interfaz, _pausar)


## Lo que se compra desde la pausa y funciona al momento.
func al_comprar(id: String) -> void:
	if id == "minimapa":
		_poner_minimapa()
	if id == "movil_bueno":
		telefono.estrenar()
	elif id == "manos_libres" and persecucion.activa():
		_manos_tarde = true


func _objetivo() -> Array[String]:
	if de_vuelta:
		return ["DE VUELTA AL TALLER", "OBJETIVO: trae los %d palets que te ha dado el cliente.\nAl llegar, aparca marcha atrás y descárgalos." % carga.carga.size()]
	match Pedido.especial(pedido):
		"contrarreloj":
			return ["PEDIDO %d: CONTRARRELOJ" % pedido, "OBJETIVO: llega con el tiempo justo.\nLa policía te dará el alto: si paras, no llegas.\nCorre más que tú, pero gira peor y por la hierba va lenta.\nAléjate hasta que no te vea y aguanta %d segundos." % int(Ajustes.SEGUNDOS_FUGA)]
		"cambio":
			return ["PEDIDO %d: CARRETERA CORTADA" % pedido, "OBJETIVO: llega al destino antes de que acabe el tiempo.\nHay un piquete: busca otro camino." + ("" if Partida.propio() else "\nSi te llama el jefe, cógelo: puede cambiar la entrega.")]
		"rivales":
			return ["PEDIDO %d: LA COMPETENCIA" % pedido, "OBJETIVO: llega a tiempo.\nLos camiones de la competencia te cierran el paso.\nEspera a que se despisten o amaga por un lado y pasa por el otro."]
		"helada", "curling":
			return ["PEDIDO %d: CARRETERA HELADA" % pedido, "OBJETIVO: llega al destino antes de que acabe el tiempo.\nEl camión derrapa al girar y le cuesta frenar.\nCuidado con las placas de hielo, los montículos de nieve\ny los camiones aparcados."]
	return ["PEDIDO %d: VIAJE" % pedido, "OBJETIVO: llega al destino antes de que acabe el tiempo.\nSi el medidor del camión llega al rojo, se rompe una caja.\nFrena a toques, y con tiempo si se cruza alguien.\nCada golpe a un coche suma %s a la deuda y puede romper cajas.\nSi es de frente y rápido, ¡game over!" % Ui.euros(Ajustes.MULTA_CHOQUE)]


func _clave_ayuda() -> String:
	return ("vuelta%d" if de_vuelta else "viaje%d") % pedido


# --- El móvil ----------------------------------------------------------------

## Cuándo suena. Los sitios se eligen igual para todos, para no delatar a quien llama.
func _planear_llamadas() -> void:
	# Con el alto de la policía o el hielo ya hay bastante
	if de_vuelta or (pedido < Ajustes.PEDIDO_LLAMADAS and not Probar.suena()) or nevada or Pedido.especial(pedido) == "contrarreloj":
		return
	var largo := _s_accidente - recorrido
	_timbres.append(recorrido + (900.0 if Guardado.leer("novia_prisa") else randf_range(900.0, maxf(1000.0, largo * 0.3))))
	if largo / Carretera.CASILLA >= Ajustes.LLAMADAS_DOS:
		_timbres.append(recorrido + largo * randf_range(0.6, 0.72))


## Coches que se acercan de frente o que tiene al lado, y cruces a la vista.
func _hay_lio() -> bool:
	var frente := Vector2.from_angle(camion.rumbo)
	if coches.any(func(c: Coche) -> bool:
		var d := c.position - camion.position
		return d.length() < (Ajustes.LLAMADA_DE_FRENTE if not c.ida and d.dot(frente) > 0 and not c.es_policia() else Ajustes.LLAMADA_AL_LADO)):
		return true
	return [0.0, 300.0].any(func(d: float) -> bool: return mapa.letra(Carretera.casilla_en(_ida.sample_baked(recorrido + d))) in ["┼", "├", "┤", "┬", "┴", "O", "o"])


## Hay una llamada esperando: quita los coches que aún no se ven y el de delante acelera,
## para que llegue un rato sin tráfico. Las patrullas se quedan.
func _despejar(hasta := INF, policias := false) -> void:
	for c: Coche in coches.duplicate():
		if c.es_rival():
			continue
		var d := c.position - camion.position
		if d.length() > 950:
			if (policias or not c.es_policia()) and d.length() < hasta:
				coches.erase(c)
				c.queue_free()
		elif c.ida and d.dot(c.rumbo()) > 0:
			c.velocidad = Ajustes.TRAFICO_VELOCIDAD_IDA * 1.8  # el de delante se va


## Recta, sin piquete cerca, sin nadie cruzando y sin policía detrás.
func _tranquilo(otra_vez: bool) -> bool:
	if persecucion.activa() or _desvio > CERCA:
		return false
	# A la segunda, el jefe no espera a una recta larga: basta con que no haya curva
	if otra_vez and absf(angle_difference(_direccion(recorrido), _direccion(recorrido + 260))) > 0.3:
		return false
	for d: float in [] if otra_vez else [0.0, 225.0, 450.0]:
		if mapa.letra(Carretera.casilla_en(_ida.sample_baked(recorrido + d))) not in ["─", "│", "═", "║"]:
			return false
	for i in _desvios.size():
		if _elegido[i] < 0 and absf(_s_desde[i] - recorrido) < 1200:
			return false
	return not _cruces.any(func(c: Cruce) -> bool: return c.estorba() and c.position.distance_to(camion.position) < 700)


func cerca_del_final() -> bool:
	return _s_accidente - recorrido < 1800


## El primer piquete sin rodear que está a buena distancia, o -1.
func _piquete_que_viene() -> int:
	for i in _desvios.size():
		var falta := _s_desde[i] - recorrido
		if _elegido[i] < 0 and falta > 2600 and falta < 9000:
			return i
	return -1


func _mover_movil(delta: float) -> void:
	if entrega.tipo != "" and not Guardado.leer("jefe_explicado") and recorrido > _inicio + 150:
		Guardado.escribir("jefe_explicado", true)
		_cartel("EL MÓVIL", "Si te llama el %s, cógelo.\nPuede cambiar la entrega." % ("cliente" if Partida.propio() else "jefe"))
		return
	var tranquilo := _tranquilo(not _del_jefe.is_empty())
	telefono.tic(tranquilo, delta)
	if not telefono.ocupado():
		_manos_tarde = false
	var en_la_mano := telefono.hablando() and (_manos_tarde or not Partida.tiene("manos_libres"))
	camion.manejo = Ajustes.GIRO_HABLANDO if en_la_mano else 1.0
	persecucion.tic(en_la_mano, delta)
	_dar_alto()
	if _marcado >= 0 and camion.position.distance_to(Carretera.centro(_desvios[_marcado].piquete)) < 500:
		_elegido[_marcado] = -1  # se ha metido hacia el piquete: hay que volver a elegir
		_marcado = -1
	_espera_otra -= delta
	_espera_buzon -= delta
	if not _buzon.is_empty() and _espera_buzon <= 0 and not telefono.ocupado() and not persecucion.activa():
		_abrir_buzon()
		return
	if not telefono.ocupado() and (not _del_jefe.is_empty() or (not _timbres.is_empty() and recorrido > _timbres[0] - 1200)):
		_despejar()
	if telefono.ocupado() or not tranquilo or (_hay_lio() and not _ya_toca()):
		return
	if not _del_jefe.is_empty():
		if _espera_otra <= 0:
			_llamar_otra_vez()
	elif not _timbres.is_empty() and recorrido > _timbres[0]:
		_timbres.pop_front()
		_llamar()


## Un coche pegado todo el viaje dejaría a Alex sin el cambio de entrega: pasado un rato,
## suena igual. Las curvas, los animales y los piquetes se siguen respetando.
func _ya_toca() -> bool:
	var cambia: bool = entrega.tipo != "" and entrega.estado == Entrega.DORMIDO
	return (cambia or Probar.suena()) and not _timbres.is_empty() and recorrido - _timbres[0] > Ajustes.LLAMADA_INSISTE


func _llamar() -> void:
	var l := {}
	if entrega.estado == Entrega.DORMIDO and entrega.tipo != "":
		# Tiene que dar tiempo a que llame dos veces
		if recorrido < entrega.limite_aviso() - 5200 and entrega.se_puede():
			l = Llamadas.del_cambio(entrega.tipo)
	if l.is_empty():
		if cerca_del_final():
			return
		l = Llamadas.elegir(_piquete_que_viene() >= 0)
	if l.is_empty():
		return
	if l.has("cambio"):
		entrega.despertar()
	_vez = 1
	Llamadas.ha_sonado(l)
	telefono.sonar(l)


func _llamar_otra_vez() -> void:
	var l := _del_jefe
	_del_jefe = {}
	var tarde: bool = recorrido > entrega.limite_aviso() - 1200 if l.has("cambio") else (
		_piquete_que_viene() < 0 if l.get("efecto", "") == "desvio" else cerca_del_final())
	if tarde:
		# Ya no daría tiempo a hacerle caso: no se le castiga
		if l.has("cambio"):
			entrega.anular()
		return
	_vez = 2
	telefono.sonar(l)


## Lo que ha grabado el contestador. `callado`: al llegar, sin enseñarlo.
func _abrir_buzon(callado := false) -> void:
	var l := _buzon
	_buzon = {}
	if l.is_empty():
		return
	if Llamadas.manda(l):
		Partida.contestador_jefe()
		_c_meritos.poner(str(int(Guardado.leer("meritos"))))
		if not callado:
			_hacer_caso(l)
	var dice := Llamadas.al_contestador(l)
	if callado or dice == "":
		return
	if l.has("nota"):
		telefono.anotar(l.nota)
	telefono.mensaje(l.quien, dice, "CONTESTADOR")


## La novia o el jefe, después de no cogerles el teléfono.
func _al_excusarse(id: String, juicio: Dictionary) -> void:
	if id == "novia_telefono":
		var corta := Llamadas.excusa_novia(juicio.como)
		if corta != "":
			telefono.mensaje("novia", corta)
		elif juicio.como != "buena":
			avisar("TU NOVIA SE ENFADA: UN CORAZÓN MENOS", 3.0)
		telefono.pintar_novia()
	else:
		var meritos := Partida.planton(juicio.parte)
		_c_meritos.poner(str(int(Guardado.leer("meritos"))))
		avisar("ERA EL JEFE: -%d %s" % [meritos, "MÉRITO" if meritos == 1 else "MÉRITOS"], 3.0)


func _al_colgar(l: Dictionary, fin: String, respuesta: int) -> void:
	var oida := fin == "oida"
	if fin == "no" and Partida.contestador():
		_buzon = l
		_espera_buzon = Ajustes.SEGUNDOS_CONTESTADOR
		return
	if _por_policia and Llamadas.manda(l):
		_vez = 1  # la había cogido: volverá a llamar
	if oida and l.has("nota"):
		telefono.anotar(l.nota)
	match l.quien:
		"jefe", "cliente":
			if oida:
				_hacer_caso(l)
			elif _vez < 2:
				_del_jefe = l
				_espera_otra = Ajustes.SEGUNDOS_OTRA_LLAMADA
			elif not l.has("cambio"):
				# Si había cambio de entrega, se entera al llegar
				telefono.excusar("jefe_telefono")
			return
		"novia":
			if fin == "no":
				telefono.excusar("novia_telefono", Llamadas.persona("novia").no_cogida)
				return
			var antes: float = Guardado.leer("corazones")
			var dice := Llamadas.contestada(l, respuesta) if respuesta >= 0 else Llamadas.mover_corazones(-1)
			if dice != "":
				telefono.mensaje("novia", dice)
			elif Guardado.leer("corazones") < antes:
				avisar("TU NOVIA SE ENFADA: UN CORAZÓN MENOS", 3.0)
			return
	if respuesta >= 0:
		Llamadas.contestada(l, respuesta)
	elif oida:
		Llamadas.aplicar(l)
	elif fin == "no":
		Llamadas.ignorada(l)
	_c_dinero.poner(Ui.euros(Guardado.leer("dinero")))


func _hacer_caso(l: Dictionary) -> void:
	if l.has("cambio"):
		entrega.saber()
	elif l.get("efecto", "") == "propina":
		_propina = l
	elif l.get("efecto", "") == "desvio":
		var i := _piquete_que_viene()
		if i >= 0:
			_cambiar_camino(i, 0)
			_marcado = i
	else:
		Llamadas.aplicar(l)


## Un rótulo arriba durante unos segundos, también en las escenas.
func avisar(contenido: String, segundos: float) -> void:
	_mensaje = contenido
	_queda_mensaje = segundos
	_txt_aviso.add_theme_color_override("font_color", Ui.AMARILLO)
	_txt_aviso.text = contenido
	_aviso.visible = true


func anotar_nota(contenido: String) -> void:
	telefono.anotar(contenido)


func _process(delta: float) -> void:
	super(delta)
	telefono.visible = estado == Estado.CONDUCIENDO
	if not telefono.visible:
		telefono.mudo()
	else:
		# Con el texto arriba, la vista sube un poco para que no tape el camión
		_camara.offset.y = lerpf(_camara.offset.y, -84.0 if telefono.fondo() > 90 else 0.0, minf(1, 4 * delta))


func _recoger_mandos() -> void:
	_medidor.visible = false
	super()
	telefono.callar()


# --- Destino y tiempo --------------------------------------------------------

func segundos_justos(distancia: float) -> float:
	return distancia / Ajustes.CAMION_VELOCIDAD * Ajustes.HOLGURA_CAMBIO + 6.0


## Cambia la ruta y el destino. Si queda más lejos, da el tiempo que haga falta.
func poner_destino(ruta: Array[Vector2i], casilla: Vector2i, rotulo: String) -> void:
	var faltaba := _s_accidente - recorrido
	_ruta_base = ruta.duplicate()
	llegada = casilla
	if _desvios.any(func(v: Dictionary) -> bool: return v.desde not in ruta):
		_desvios.clear()
		_elegido.clear()
		_marcado = -1
	trazar_ruta()
	tiempo += maxf(0.0, _s_accidente - recorrido - faltaba) / Ajustes.CAMION_VELOCIDAD * Ajustes.HOLGURA_CAMBIO
	tiempo = maxf(tiempo, segundos_justos(_s_accidente - recorrido))
	_rotulo.text = rotulo
	_rotulo.position = sitio_edificio(casilla) + Vector2(-150, 60)


## De vuelta a la carretera después de una escena, con tiempo para poder llegar.
func seguir() -> void:
	tiempo = maxf(tiempo, segundos_justos(_s_accidente - recorrido))
	camion.vel = 0
	_poner_mandos()
	_btn_pausa.visible = true
	_aviso.visible = false
	_queda_mensaje = 0
	estado = Estado.CONDUCIENDO


# --- Averías -----------------------------------------------------------------

func _planear_averia() -> void:
	if Averia.hecha(pedido, _semilla):
		return
	_averia = Averia.toca(pedido, _semilla)
	if _averia == "hidraulico":
		_averia = ""
	var entre: Array = Ajustes.AVERIA_VIAJE
	_s_averia = recorrido + (500.0 if Probar.averia() != "" else (_s_accidente - recorrido) * lerpf(entre[0], entre[1], Pedido._dado(_semilla, 9).randf()))


## Avisa con humo y, en cuanto se puede parar sin peligro, al arcén.
func _mover_averia(delta: float) -> void:
	if _averia == "":
		return
	if _humea == 0.0:
		if recorrido < _s_averia and not Averia.pendiente(pedido, _semilla):
			return
		if cerca_del_final() and not Averia.pendiente(pedido, _semilla):
			_averia = ""  # ya no compensa parar
			return
		Averia.anotar(pedido, _semilla, false)
	if fmod(_humea, 0.22) < delta:
		_echar_humo()
	if fmod(_humea, 1.5) < delta:
		Sonido.sonar("palet_suelto", -6)
	_humea += delta
	# Mejor en una recta de lado, que la furgoneta del mecánico solo se ve así
	var de_lado := absf(cos(camion.rumbo)) > 0.95 or _humea > 14.0
	if de_lado and _humea > Ajustes.AVERIA_AVISO and not telefono.ocupado() and _tranquilo(true):
		_averiar()


func _echar_humo() -> void:
	var h := _imagen("humo", camion.position + Vector2.from_angle(camion.rumbo) * 50 + Vector2(0, -40), 0.5)
	h.scale = Vector2.ONE * 0.35
	h.modulate = Color(0.75, 0.9, 1.0, 0.9) if _averia == "frio" else Color(0.45, 0.45, 0.48, 0.9)
	h.z_index = 4
	add_child(h)
	var t := h.create_tween().set_parallel()
	t.tween_property(h, "position", h.position + Vector2(randf_range(-20, 20), -90), 1.1)
	t.tween_property(h, "scale", Vector2.ONE * 0.95, 1.1)
	t.tween_property(h, "modulate:a", 0.0, 1.1)
	t.chain().tween_callback(h.queue_free)


func _averiar() -> void:
	estado = Estado.ESCENA
	_guardar_ya()
	_recoger_mandos()
	camion.vel = 0
	Sonido.sonar("frenada", -6)
	var volver := camion.position
	var arcen := volver - _izquierda(recorrido) * 46
	await create_tween().tween_property(camion, "position", arcen, 0.7).set_trans(Tween.TRANS_SINE).finished
	await Averia.abrir(self, _averia, pedido, _viene_mecanico)
	_averia = ""
	_humea = 0.0
	if _furgoneta:  # se queda en el arcén hasta que ya no se ve
		var t := _furgoneta.create_tween()
		t.tween_interval(7.0)
		t.tween_callback(_furgoneta.queue_free)
	await create_tween().tween_property(camion, "position", volver, 0.5).set_trans(Tween.TRANS_SINE).finished
	var queda := tiempo
	seguir()
	tiempo = queda  # el reloj ha estado parado
	_sin_choque = Ajustes.SEGUNDOS_SIN_CHOQUE  # y nadie le da al salir del arcén
	_guardar()


## La furgoneta del mecánico aparca detrás del camión. La escena está parada: la mueve `a`.
func _viene_mecanico(a: Node) -> void:
	var atras := -Vector2.from_angle(roundf(camion.rumbo / (PI / 2)) * PI / 2)
	var sitio := camion.position + atras * 200
	_furgoneta = _imagen("furgoneta_mecanico", sitio + atras * 1100, 0.8)
	_furgoneta.flip_h = atras.x > 0.1
	_mundo.add_child(_furgoneta)
	Sonido.sonar("claxon", -6)
	await a.create_tween().tween_property(_furgoneta, "position", sitio, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).finished
	Sonido.sonar("frenada", -8)
	await a.get_tree().create_timer(0.4).timeout


# --- Policía -----------------------------------------------------------------

func _empieza_persecucion() -> void:
	_por_policia = true
	telefono.cortar()
	_por_policia = false
	_guardar()
	if persecucion.golpe:
		avisar("¡LE HAS DADO A LA POLICÍA!", 2.0)
	if persecucion.alto:
		_cartel("¡ALTO, POLICÍA!", "\n".join(["Si paras, no llegas a tiempo.", "",
			"ESCAPAR: aléjate hasta que no te vea y aguanta.", "Por la hierba va más lenta que tú.",
			"Esquívala cuando se ponga delante, o embístela."]))
		return
	if Guardado.leer("policia_explicada"):
		return
	Guardado.escribir("policia_explicada", true)
	_cartel("¡POLICÍA!", "\n".join(["Le has dado un golpe a la patrulla." if persecucion.golpe else "Te ha visto con el móvil en la mano.", "",
		"PARAR: frena del todo antes de %d segundos." % int(Ajustes.SEGUNDOS_DECIDIR),
		"Multa de %s y pierdes %d segundos." % [Ui.euros(Ajustes.MULTA_MOVIL), int(Ajustes.MULTA_SEGUNDOS)], "",
		"ESCAPAR: aléjate hasta que no te vea y aguanta.",
		"Si te alcanza huyendo, el doble de todo.", "",
		"Ten cuidado de no darles." if persecucion.golpe else "Si cuelgas antes de que se acerque, no pasa nada."]))


## Alex le da un golpe a la patrulla.
func embestida(fuerza: float) -> void:
	_hay_golpe = true
	_pagar_golpe("¡EMBESTIDA!", fuerza, Ajustes.EMBESTIDA_EUROS)


## Al arcén, con la patrulla detrás.
func _multar(doble: bool) -> void:
	estado = Estado.ESCENA
	_recoger_mandos()
	camion.vel = 0
	Sonido.sonar("frenada", -4)
	var frente := Vector2.from_angle(camion.rumbo)
	var volver := camion.position
	var t := create_tween().set_parallel()
	t.tween_property(camion, "position", camion.position - _izquierda(recorrido) * 46, 0.8).set_trans(Tween.TRANS_SINE)
	var coche := persecucion.ultima
	coche.rumbo = camion.rumbo
	coche.dibujar()
	coche._dibujo.modulate = Color.WHITE
	t.tween_property(coche, "position", camion.position - _izquierda(recorrido) * 46 - frente * 175, 0.8).set_trans(Tween.TRANS_SINE)
	await t.finished
	var veces := 2 if doble else 1
	var alto := persecucion.alto
	if alto:
		doble = false
	var golpe := persecucion.golpe
	var juicio := {"parte": 1.0} if alto or golpe else await Eleccion.excusa(_interfaz, "policia_movil")
	var multa := roundf(Ajustes.MULTA_MOVIL * juicio.parte)
	var parado := roundf(Ajustes.MULTA_SEGUNDOS * juicio.parte)
	Partida.multa_policia(multa * veces)
	if alto:
		# Parar en la contrarreloj es no llegar
		parado = maxf(parado, tiempo - (_s_accidente - recorrido) / Ajustes.CAMION_VELOCIDAD * 0.8)
	tiempo = maxf(1.0, tiempo - parado * veces)
	ViajeGuardado.guardar(self)  # cerrar el juego ahora no la quita ni la repite
	var filas := [["Ir con prisas" if alto else "Chocar con la policía" if golpe else "Hablar con el móvil en la mano", "-" + Ui.euros(multa)]]
	if doble:
		filas.append(["Huir de la policía", "-" + Ui.euros(multa)])
	filas.append(["Tiempo parado", "-%d s" % int(parado * veces)])
	filas.append(["Se descuenta del cobro" if Partida.propio() else "Se suma a la deuda", Ui.euros(multa * veces)])
	_cuadro = Ui.cuadro(_interfaz, "MULTA", filas, [["CONTINUAR", _despues_de_multa.bind(volver)]], -1, false)
	var fotos := HBoxContainer.new()
	fotos.alignment = BoxContainer.ALIGNMENT_CENTER
	fotos.add_theme_constant_override("separation", 30)
	fotos.add_child(Ui.imagen("cara_policia", Vector2(170, 170)))
	fotos.add_child(Ui.imagen("multa", Vector2(130, 160)))
	var columna: Control = _cuadro.get_meta("columna")
	columna.add_child(fotos)
	columna.move_child(fotos, 1)


func _despues_de_multa(volver: Vector2) -> void:
	var queda := tiempo
	_cuadro.queue_free()
	var t := create_tween()
	t.tween_property(camion, "position", volver, 0.5).set_trans(Tween.TRANS_SINE)
	await t.finished
	seguir()
	if persecucion.alto:
		tiempo = queda  # no se le regala el tiempo perdido

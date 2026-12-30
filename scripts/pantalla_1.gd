extends Almacen
## El almacén: cargar el camión y, en el destino, descargarlo. Con la traspaleta los
## palets van por el suelo; con el toro, que se compra, también unos encima de otros.
## El suelo del camión es una cuadrícula. Los límites para apilar están en ajustes.gd.

const LINEA_FINAL := [{"nombre": "JEFE", "cara": "jefe_cara_sonriente",
	"texto": "¡Bien hecho, chaval! No está mal para ser el primero. Bueno, el camión está listo. Tienes las direcciones en el GPS. ¡Y no te entretengas! Las entregas no se hacen solas."}]
const CAMION_X := 640.0
const CAMION_JUNTAS := [5.3, 61.3, 122.9, PARED]  # de las chapas del suelo, en el dibujo
const CAMION_MITAD_FONDO := 78.4
const CAMION_MITAD_PUERTA := 90.0
const NINGUNA := Vector2i(-1, -1)

const HUECO_SUELO := Vector2(92, 46)  ## Cada sitio para dejar un palet al descargar
## Dónde sale otro palet si uno se rompe y su sitio no vale
const RESERVA: Array[Vector2] = [Vector2(200, 535), Vector2(1085, 535)]
const BACHES_1: Array[Vector2] = [Vector2(640, 455), Vector2(960, 492)]
const HUECOS_1: Array[Vector2] = [Vector2(415, 470), Vector2(868, 440)]
const OBJETOS := [
	["caja_suelta", Vector2(985, 385), Vector2(42, 24)],
	["cono", Vector2(96, 505), Vector2(26, 14)],
	["pila_palets", Vector2(112, 290), Vector2(80, 40)],
]
## La rampa: única entrada al camión
const RAMPA := Rect2(540, PARED, 200, 104)
const RAMPA_MITAD := 100.0
const FLEJES := Vector2(480, 340)  ## Donde se deja el palet para precintarlo
const FLEJES_PUESTO := Vector2(480, 283)
const FLEJES_ESCALA := 0.86  ## Para que quepa entre las dos rampas
const FILM := Vector2(176, 372)  ## Donde se deja para envolverlo en film
const RETRACTILADORA := Vector2(-52, -46)  ## Del centro del plato al de la imagen
const ESTANTE := Vector2(1142, 285)
const ESTANTE_MADERA := Vector2(1114, 330)  ## Donde se cogen y se devuelven las placas
const ESTANTE_METAL := Vector2(1168, 330)
const ESTANTE_NAVE := 0.55  ## Tamaño de las estanterías del almacén mediano
const PARCHE := "res://assets/sprites/parche_cemento.png"
## Estado de una placa, en su `zona`
enum { EN_ESTANTE, EN_SUELO, PARTIDA }

var descarga := false  ## Se saca y se deja en sitios marcados: al descargar y en los trabajos
var trabajo := ""  ## El del almacén que se está haciendo, o nada si es un pedido: ver trabajo.gd
var quietos: Array[Palet] = []  ## Los guardados en la nave que ahora no se tocan
var con_toro := false  ## La máquina que lleva Alex es un toro
var tiene_toro := false  ## Lo ha comprado: el pedido se hace contando con él
var maquina := "traspaleta"  ## La que lleva: "traspaleta", "electrica", "toro" o "toro_agil"
var _txt_carga: Label  # lo que lleva cargado la eléctrica, en su plaza
var pedido := 1
var avisa := true  ## Dice si lo que se va a apilar se caerá

var placas: Array[Palet] = []

var muelle: Array[int] = []  ## Si hay más camiones, lo que toca en cada puerta: sacar (negativo) o meter
var camiones: Camiones  ## Los que van llegando. Null si hoy solo está el nuestro

var _cajas_camion: Array[Cuadricula] = []  # una por puerta
var _caja: Cuadricula  # la de nuestro camión
var _en_puerta: Array[Vector3i] = []  # de cada palet al empezar: puerta (o -1), columna y fila
var _c_cola: Contador
var _txt_lados: Array[Label] = []  # los palets que esperan sitio para entrar
var _txt_puertas := {}  # puerta -> su rótulo
var sala := Nave.MUELLE  ## En la que está Alex
var _antesala: Array[Vector2] = Nave.sitios_antesala()
var _aparcadas := {}  # máquina -> [su dibujo, lo que ocupa]
var _estantes := []  # las del almacén mediano
var _txt_antesala: Label  # los palets que hay en ella
var _lejos: Label  # lo que piden los camiones, si no se ven
var _marco_lejos: Control
var _tapado_paso := 0.0  # segundos que se avisa de que no se puede pasar
var _por_reponer := []  # palets precintados caídos que están a punto de volver
var _guardar_en := 0.0

var _explica: Explicaciones
var _cobro: Cobro  ## Guardado aquí: si no, se borra y el botón COBRAR no hace nada
var _ver_perdido := 0.0  # segundos que le quedan al aviso de palet perdido
var _pulsado := 0.0  # segundos con el botón apretado
var flejes := 0  ## Palets que se pueden precintar en este pedido
var _herramientas := false
var _arreglando := Vector2.INF  ## El bache o el hueco que se está arreglando
var _c_bateria: Contador
var _obra := {}  # sitio -> de 0 a 1, lo que lleva arreglado
var _txt_flejes: Label
var film := 0  ## Palets que se pueden envolver
var _txt_film: Label
var cinta: Cinta  ## Por la que llegan las neveras, si hoy toca
var _enflejadora := false
var _retractiladora := false
var _candado_film: Sprite2D
var _aviso_nuevo := ""  # lo que se explica una sola vez, en la barra de abajo
var _ver_aviso_nuevo := 0.0  # segundos a la vista que le quedan
var _hablando := false  # el jefe está explicando algo
var _se_lee := false  # se está viendo una explicación
var _btn_info: Button
var _info_hay := -1  # cuántas explicaciones hay en él
## Lo que cuenta el jefe la primera vez. Sin jefe, sale abajo
const PRIMERA_VEZ := {
	"almacen": ["Este es el almacén. Ya tienes aquí los palets para cargar, y ahí al lado, los flejes.",
		"Si no los flejas, lo más seguro es que en el camión se vayan y se rompan. Así que ten cuidado."],
	"camiones": ["Cuando hay varios camiones, cada palet lleva el número del suyo. Los que llevan una M se quedan aquí.",
		"A la izquierda tienes el almacén pequeño. Si descargas camiones y te estorban los palets, déjalos ahí."],
	"antesala": ["Este es el almacén pequeño. Deja aquí los palets que no necesites ahora. Cuando vuelvas, estarán donde los dejaste."],
	"maquinas": ["Esta es la sala de máquinas. Aquí cambias de máquina y se cargan las baterías."],
}
const TEXTO_NUMEROS := "Cada palet lleva el número de su camión. Los que llevan una M se quedan en el muelle. El tuyo es el 2."
const TEXTO_ALTURA := "En el camión caben tres palets bajos, o uno bajo y uno de cajas altas. En el almacén, hasta cuatro bajos. Cuanto más alta la carga, más despacio hay que girar."
const TEXTO_FILM := "Film: sujeta mejor que los flejes"
const TEXTO_ANTESALA := "¿No te cabe? Aparta palets en el almacén pequeño"
const TEXTO_DESPACIO := {"carga_alta_teclado": "Carga alta: mantén C para ir despacio", "carga_alta_palanca": "Carga alta: mueve la palanca solo a medias"}
const TEXTO_NO_CABE := "Hoy no cabe todo en el muelle.\nAparta palets en el almacén pequeño."
const POR_LLENO := "El muelle se llenó y no quedaba sitio para dejar palets.\nAparta los de la M en el almacén pequeño: el paso de la izquierda."
const TEXTO_ELECTRICA := "Esta pone un palet encima de otro: hasta tres bajos. Gasta batería. Para que se cargue, déjala en su plaza de la sala de máquinas."
var casi_lleno := false  ## En el muelle lleno, apenas queda dónde dejar palets
var _segundos_lleno := 0.0
var _mirar_lleno := 0.0
var _flecha_lleno: Sprite2D
var _puesto: Sprite2D  # el de los flejes
enum Ensena { NADA, HABLA, FLECHA }  ## La tienda, la primera vez
var _ensena := Ensena.NADA
var _flecha_pausa: Control
var _btn_girar: Control
var _falla := INF  ## Segundos de carga que faltan para que el toro haga el ruido raro
var _fallando := false  ## Ya lo hace: la próxima vez que se use, la horquilla no sube
var _barra: Node2D
var _barra_film: Node2D
var _txt_placas: Array[Label] = []  # las que quedan: madera y metal
var _zonas: Array[Vector2] = []  ## Al descargar, los sitios marcados en el suelo
var _motor: AudioStreamPlayer


func _ready() -> void:
	for x in PUERTAS:
		_cajas_camion.append(Cuadricula.new(x, CAMION_JUNTAS, CAMION_MITAD_FONDO, CAMION_MITAD_PUERTA))
	_caja = _cajas_camion[1]
	pedido = int(Guardado.leer("pedido"))
	descarga = Guardado.leer("fase") == "descarga" or trabajo != ""
	suelo = Nave.SUELO_MUELLE
	var antes := NaveGuardada.leer(pedido, descarga, trabajo)
	tiene_toro = antes.get("tiene_toro", Partida.tiene("toro"))
	con_toro = tiene_toro
	maquina = "traspaleta" if not con_toro else ("toro_agil" if Partida.toro_agil() else "toro")
	if Partida.tiene("electrica") and antes.is_empty():
		Electrica.empezar()
		if not con_toro and not Electrica.avisa():
			maquina = "electrica"
		Guardado.escribir("electrica_enchufada", maquina != "electrica")
	var semilla := int(Guardado.leer("semilla"))
	var carga: Array = Guardado.leer("carga").duplicate()
	_enflejadora = Partida.tiene("maquina_flejes")
	_herramientas = Partida.tiene("herramientas")
	flejes = Partida.material("flejes")
	film = Partida.material("film")
	_retractiladora = Partida.tiene("retractiladora")
	_explica = Explicaciones.new(self)
	# La retractiladora ocupa el sitio de los palets vacíos
	objetos = OBJETOS.filter(func(o: Array) -> bool: return o[0] != "pila_palets" or not _retractiladora)
	objetos = objetos.filter(func(o: Array) -> bool: return o[0] != "cono")  # el paso, despejado
	# El suelo es del almacén, no del pedido. Se carga siempre en el nuestro
	var almacen := int(Guardado.leer("suelo_pedido")) if es_fuera() else 0
	if en_casa():
		pass  # su suelo está nuevo
	elif almacen == 0:
		baches = BACHES_1.duplicate()
		huecos = HUECOS_1.duplicate()
	else:
		var suelo := Pedido.suelo(almacen, int(Guardado.leer("suelo_semilla")))
		baches = suelo.baches
		huecos = suelo.huecos
	if trabajo != "":
		carga = _planear()
	elif descarga:
		carga.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
		for c in carga:
			tipos.append(Pedido.tipo(c[0]))
			sitios.append(_caja.centro(Vector2i(c[1], c[2]), Ajustes.CASILLAS_CRUZADO if CargaViaje.cruzado(c) else Vector2i(2, 1)))
		@warning_ignore("integer_division")
		var cuantas := mini(Ajustes.SITIOS_ALMACEN, (carga.size() + 1) / 2 + 2) if con_toro else carga.size()
		for i in cuantas:
			_zonas.append(_sitio_suelo(i, cuantas))
	else:
		for t in Pedido.palets(pedido, semilla, con_toro):
			tipos.append(Pedido.tipo(t.id))
		if Pedido.con_camiones(pedido):
			muelle.assign([0, 0, 0])
			camiones = Camiones.new(self, tipos.size(), semilla)
			add_child(camiones)
		if Pedido.de_neveras(pedido):
			cinta = Cinta.new(self, tipos.size())
			objetos = objetos.filter(func(o: Array) -> bool: return o[0] != "caja_suelta" and o[0] != "cono")
	if not muelle.is_empty():
		if camiones.lleno and antes.is_empty():
			Existencias.despejar_antesala()
		_llenar_muelle(semilla)
		objetos = objetos.filter(func(o: Array) -> bool: return o[0] != "caja_suelta")  # estorba a la derecha
	elif not descarga and cinta == null:
		var abajo := mini(tipos.size(), Ajustes.SITIOS_ALMACEN)
		for i in tipos.size():
			sitios.append(_sitio_suelo(i % abajo, abajo))
	tiempo_total = Pedido.segundos_almacen(pedido, tipos.size(), descarga) if trabajo == "" else Ajustes.TRABAJO_BASE + tipos.size() * float(Ajustes.TRABAJO_PALET[trabajo])
	if not muelle.is_empty():
		var ajenos := camiones.total() - camiones.nuestros
		if camiones.lleno:
			tiempo_total = Pedido.segundos_almacen(pedido, camiones.nuestros, true) + Ajustes.SEGUNDOS_PLACAS + camiones.nuestros * Ajustes.MUELLE_LLENO_FLEJES + camiones.segundos()
		else:
			tiempo_total = Pedido.segundos_almacen(pedido, camiones.nuestros, false) + ajenos * Ajustes.VACIAR_SEGUNDOS
	if cinta:
		tiempo_total = Pedido.segundos_almacen(pedido, tipos.size(), true) + Ajustes.SEGUNDOS_PLACAS + tipos.size() * (0.0 if con_toro else 4.0)
	_montar()
	_preparar_averia()
	_montar_placas()
	_montar_girar()
	_barra = _montar_barra()
	_barra_film = _montar_barra()
	for i in 3 if camiones else 0:
		var t := Ui.texto("", 26, Ui.AMARILLO, 8)
		t.size.x = 200
		t.position = Vector2(PUERTAS[i] - 100, RAMPA.end.y - 40)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(t)
		move_child(t, _ras.get_index())
		_txt_puertas[i] = t
	if camiones and camiones.lleno:
		for x: float in [280, 931]:
			var l := Ui.texto("", 18, Ui.AMARILLO, 8)
			l.position = Vector2(x, 700)
			l.size.x = 80
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.z_index = 12
			add_child(l)
			_txt_lados.append(l)
		_c_cola = _contador("trasera_verde", 112, 1.0, Vector2(-4, 238))

	# Algunos del suelo vienen cruzados. Los que tienen otro encima o van debajo, no
	var cruzados := Pedido.cruzados(pedido, semilla, palets.size())
	var listos := {} if descarga else Existencias.preparados(pedido)  # los que ya se han traído de las estanterías
	for i in palets.size() if not descarga else 0:
		if cruzados[i] and not listos.has(i) and _pila(palets[i].origen).size() == 1 and (i >= _en_puerta.size() or _en_puerta[i].x < 0):
			palets[i].girar()
	# Los que van encima de otros o dentro del camión
	for i in palets.size():
		var p := palets[i]
		if camiones:
			p.numerar(Palet.AL_MUELLE if _en_puerta[i].x >= 0 else Camiones.NUESTRA)
		var pila := _pila(p.origen).filter(func(o: Palet) -> bool: return palets.find(o) < i)
		if i < _en_puerta.size() and _en_puerta[i].x >= 0:
			var c := _en_puerta[i]
			p.puerta = c.x
			p.casilla = Vector2i(c.y, c.z)
			if camiones.lleno and i % 2 and not p.precintado:
				p.precintar()  # la mitad de lo que llega viene ya con flejes
			p.scale = Vector2.ONE * escala_en(p.origen)
		if listos.has(i) and p.tipo.id == &"estandar":
			p.romper(listos[i][1])
			if listos[i][0]:
				p.precintar(listos[i][2])
		if i < carga.size() and descarga:
			p.casilla = Vector2i(carga[i][1], carga[i][2])
			p.romper(int(carga[i][5]))
			if CargaViaje.cruzado(carga[i]):
				p.girar()
			if carga[i][4] and not p.precintado:
				p.precintar(CargaViaje.con_film(carga[i]))
			p.scale = Vector2.ONE * escala_en(p.origen)
		p.apoyar(p.origen, pila.size(), _alto_pila(pila))
	if camiones:
		camiones.equilibrar()
	_guiar()
	traspaleta.carga_caida.connect(func(_p: Palet, _r: int) -> void: _contar_caida())
	_montar_nave()
	if antes:
		NaveGuardada.seguir(self, antes)
	elif trabajo == "" and en_casa() and not Guardado.leer("sala_vista"):
		traspaleta.dir = Vector2i.RIGHT
		traspaleta.position = Nave.punto(Nave.ANTESALA, Vector2(672, 480))
		sala = Nave.ANTESALA
	_mirar_camara(INF)
	avisa = Guardado.leer("pedidos_toro") < Ajustes.PEDIDOS_CON_AVISO
	if tiene_toro:
		_motor = Sonido.bucle(self, "motor_toro")


## Los nuestros, en el suelo, y los de los demás, en los camiones que hay que vaciar.
func _llenar_muelle(semilla: int) -> void:
	var traen: int = muelle.reduce(func(a: int, m: int) -> int: return a + maxi(0, -m), 0)
	var suelo := mini(tipos.size(), Ajustes.MUELLE_SUELO[Vueltas.grado(pedido)] if camiones.lleno else Ajustes.SITIOS_ALMACEN)
	var d := RandomNumberGenerator.new()
	d.seed = semilla * 10 + 7
	Pedido._barajar(tipos, d)
	# Los que no caben ahora entran luego por los lados
	for t in tipos.slice(suelo):
		camiones.por_lado.append([t, Camiones.NUESTRA])
	tipos.resize(suelo)
	for i in traen:
		tipos.append(Camiones.tipo("estandar", Palet.AL_MUELLE))
	for i in suelo:
		sitios.append(_sitio_suelo(i, suelo))
		_en_puerta.append(Vector3i(-1, 0, 0))
	for puerta in muelle.size():
		if muelle[puerta]:
			if puerta != 1:
				_abiertas.append(puerta)
		for i in maxi(0, -muelle[puerta]):
			# De dos en dos, desde el fondo
			@warning_ignore("integer_division")
			var c := Vector2i(2 * (i % 2), i / 2)
			_en_puerta.append(Vector3i(puerta, c.x, c.y))
			sitios.append(_cajas_camion[puerta].centro(c, Vector2i(2, 1)))


## Lo que le falta a un camión: palets que sacar o que meter.
func falta_en(puerta: int) -> int:
	if muelle.is_empty() or muelle[puerta] == 0 or camiones.se_va(puerta):
		return 0
	var hay := palets.filter(func(p: Palet) -> bool: return p.casilla.x >= 0 and p.puerta == puerta and not traspaleta.lleva(p)).size()
	return hay if muelle[puerta] < 0 else maxi(0, muelle[puerta] - hay)


## La puerta del camión abierto que hay a esa altura del muelle, o -1.
func _puerta_en(x: float, margen: float) -> int:
	for i in _abiertas:
		if absf(x - PUERTAS[i]) < margen:
			return i
	return -1


func _actualizar_marcadores() -> void:
	super()
	var lleva := traspaleta.palet
	if _btn_girar:
		_btn_girar.visible = estado != Estado.FIN and lleva != null and not lleva.tipo.placa and traspaleta.juntos.is_empty()
	_rotular_puertas()
	if _txt_antesala:
		_txt_antesala.text = "x%d" % (palets_en(Nave.ANTESALA) + quietos.filter(func(p: Palet) -> bool: return Nave.sala_de(p.position) == Nave.ANTESALA).size())
		var piden: Array = _txt_puertas.keys().filter(func(i: int) -> bool: return falta_en(i) > 0).map(func(i: int) -> String: return _txt_puertas[i].text.replace("\n", " "))
		_marco_lejos.visible = sala != Nave.MUELLE and not piden.is_empty() and estado != Estado.FIN
		_lejos.text = "     ".join(piden)
	if (tiene_toro or Partida.tiene("electrica")) and _c_bateria == null and _c_tiempo:
		_c_bateria = _contador("bateria_verde", 134, 0.0, Vector2(4, 94))
	if _c_bateria:
		var suya := maquina == "electrica"
		_c_bateria.visible = con_toro or suya
		_c_bateria.poner("%d %%" % ceili((Electrica.queda() if suya else Bateria.queda()) * 100))
		_c_bateria.color(Ui.ROJO if (Electrica.avisa() if suya else Bateria.avisa()) else Color.WHITE)
	if _txt_carga:
		_txt_carga.visible = _aparcadas.has("electrica")
		_txt_carga.text = "%d %%" % int(Electrica.queda() * 100)
		_txt_carga.add_theme_color_override("font_color", Ui.VERDE if Electrica.queda() >= 1.0 else Ui.AMARILLO)


## Alex, o parte de su máquina, está en ese camión o en su rampa.
func _dentro(i: int) -> bool:
	return absf(traspaleta.position.x - PUERTAS[i]) < 130 and minf(traspaleta.position.y, traspaleta.punto_horquilla().y) < RAMPA.end.y - 30


## El camión se va con lo que lleve dentro.
func _cerrar_puerta(i: int) -> void:
	for p: Palet in palets.duplicate():
		if p.casilla.x >= 0 and p.puerta == i and not traspaleta.lleva(p):
			palets.erase(p)
			p.queue_free()
	_abiertas.erase(i)
	muelle[i] = 0


func _abrir_puerta(i: int) -> void:
	vestir_puerta(i, "trasera_abierta")
	if i not in _abiertas:
		_abiertas.append(i)
	for k in maxi(0, -muelle[i]):
		@warning_ignore("integer_division")
		var c := Vector2i(2 * (k % 2), k / 2)
		var sitio := _cajas_camion[i].centro(c, Vector2i(2, 1))
		_poner_palet(Camiones.tipo("estandar", Palet.AL_MUELLE), sitio, k % 2 == 1)
		palets[-1].numerar(Palet.AL_MUELLE)
		palets[-1].puerta = i
		palets[-1].casilla = c
		palets[-1].scale = Vector2.ONE * escala_en(sitio)
	_actualizar_marcadores()


## Un hueco del suelo junto al paso de ese lado, o INF si está lleno.
func sitio_lado(izquierda: bool) -> Vector2:
	for x: float in [240, 320, 400]:
		var s := Vector2(x if izquierda else 1280 - x, 606)
		var zona := Rect2(s - Palet.HUELLA / 2, Palet.HUELLA).grow(6)
		if cabe(zona, []) and not traspaleta.pisa(zona):
			return s
	return Vector2.INF


## Vuelve a haber para cinco palets. Si quedaban más, no se quitan.
func _reponer_flejes() -> void:
	flejes = maxi(flejes, Ajustes.MATERIAL.flejes)  # los comprados son para un solo camión
	if _txt_flejes:
		_contar(_txt_flejes, flejes)


func _rotular_puertas() -> void:
	for i: int in _txt_puertas:
		var t: Label = _txt_puertas[i]
		var n := falta_en(i)
		var queda := camiones.queda(i)
		t.text = "" if camiones.se_va(i) else ("LISTO" if n == 0 else ("SACA %d" % n if muelle[i] < 0 else "METE %d" % n))
		if n and queda < INF:
			@warning_ignore("integer_division")
			t.text += "  %d:%02d" % [int(queda) / 60, int(queda) % 60]
		var corre := n > 0 and (camiones.prisa(i) or queda < Ajustes.AVISO_TIEMPO)
		if t.text != "":
			t.text = ("%d  ¡PRISA!\n" if corre else "CAMIÓN %d\n") % (i + 1) + t.text
		t.position.y = RAMPA.end.y - 76
		t.add_theme_color_override("font_color", Ui.VERDE if n == 0 else (Ui.ROJO if corre else Ui.AMARILLO))
	if _c_cola:
		_c_cola.visible = not camiones.cola.is_empty()
		_c_cola.poner("x%d" % camiones.cola.size())
	for t in _txt_lados:
		t.visible = not camiones.por_lado.is_empty()
		t.text = "FUERA\n%d PALETS" % camiones.por_lado.size() if camiones.por_lado.size() != 1 else "FUERA\n1 PALET"


func _sitio_suelo(i: int, de: int) -> Vector2:
	return Vector2(640 + (i - (de - 1) / 2.0) * (150 if de < 6 else 142), 606)


## El motor del toro sube con la velocidad y se calla en pausa y al acabar.
func _un_solo_cartel(ahora: bool) -> void:
	if estado == Estado.FIN:
		return
	var explica := _explica.texto if _explica.texto != "" else _aviso_nuevo
	_se_lee = explica != "" and not (ahora and _pista.text != "")
	if _se_lee:
		_pista.text = _en_lineas(explica)
	_titulo.visible = _pista.text != ""


static func _en_lineas(texto: String) -> String:
	return texto.replace(". ", ".\n")


func _process(delta: float) -> void:
	if _motor:
		var f := traspaleta.vel.length() / traspaleta.tipo.velocidad
		_motor.volume_linear = move_toward(_motor.volume_linear, 0.22 + 0.25 * f if estado == Estado.JUGANDO and con_toro else 0.0, delta)
		_motor.pitch_scale = 0.85 + 0.3 * f
	_mirar_info()
	if _aviso_nuevo != "":
		if _se_lee and estado == Estado.JUGANDO:
			_ver_aviso_nuevo -= delta
		if _ver_aviso_nuevo <= 0:
			_aviso_nuevo = ""
	elif estado == Estado.JUGANDO and film > 0 and not descarga and cinta == null and _explica.texto == "" and not Guardado.leer("film_explicado"):
		_presentar_film()
	elif estado == Estado.JUGANDO and camiones and camiones.lleno and _explica.texto == "" and tiempo_total - tiempo > Ajustes.AVISO_MATERIAL + 4.0 and not Guardado.leer("antesala_explicada"):
		Guardado.escribir("antesala_explicada", true)
		_ensenar_cartel(TEXTO_ANTESALA)
	if estado == Estado.JUGANDO and camiones and camiones.lleno and Vueltas.grado(pedido) > 0 and "no_cabe" not in Guardado.leer("explicado"):
		_avisar_no_cabe()
	if estado == Estado.JUGANDO and maquina == "electrica" and _explica.texto == "" and _aviso_nuevo == "" and "electrica" not in Guardado.leer("explicado"):
		Guardado.escribir("explicado", Guardado.leer("explicado") + ["electrica"])
		_ensenar_cartel(TEXTO_ELECTRICA)
	if estado == Estado.JUGANDO and traspaleta.palet and not traspaleta.palet.tipo.placa and _altura(traspaleta.todos()) >= 2 and _explica.texto == "" and _aviso_nuevo == "":
		var cual := "carga_alta_palanca" if Ui.tactil or Mando.activo else "carga_alta_teclado"
		if cual not in Guardado.leer("explicado"):
			Guardado.escribir("explicado", Guardado.leer("explicado") + [cual])
			_ensenar_cartel(TEXTO_DESPACIO[cual])
	if estado == Estado.JUGANDO and _explica.texto == "":
		_primera_vez("almacen" if pedido == 1 and not descarga and sala == Nave.MUELLE else "camiones" if camiones and sala == Nave.MUELLE else {Nave.ANTESALA: "antesala", Nave.MAQUINAS: "maquinas"}.get(sala, ""))
	if estado == Estado.JUGANDO and pedido == Ajustes.PEDIDO_TIENDA and not descarga and not Guardado.leer("tienda_presentada") and not Probar.activa and not Partida.propio():
		_presentar_tienda()


## Desde la segunda vuelta, el muelle lleno necesita el almacén pequeño. Una vez, antes de empezar.
func _avisar_no_cabe() -> void:
	Guardado.escribir("explicado", Guardado.leer("explicado") + ["no_cabe"])
	estado = Estado.PAUSA
	_soltar_dedos()
	_panel = Ui.cuadro(_interfaz, "MUELLE LLENO", [], [["ENTENDIDO", _continuar]], -1, false)
	Ui.poner_mensaje(_panel, TEXTO_NO_CABE)


## Los sitios del muelle donde aún cabe un palet, sin contar dos veces el mismo hueco.
func sitios_libres() -> int:
	var n := 0
	for y: float in [606, 540]:
		var x := 215.0
		while x < 1100:
			if _vale_para_dejar(Vector2(x, y)):
				n += 1
				x += Palet.HUELLA.x + 16
			else:
				x += 20
	return n


## Avisa cuando el muelle se está llenando y señala el almacén pequeño.
func _mirar_si_se_llena(delta: float) -> void:
	_mirar_lleno -= delta
	if _mirar_lleno <= 0.0:
		_mirar_lleno = 0.5
		var antes := casi_lleno
		casi_lleno = sitios_libres() <= Ajustes.MUELLE_CASI_LLENO + int(antes)
		if casi_lleno and not antes:
			camiones._decir("MUELLE CASI LLENO")
	if casi_lleno:
		_segundos_lleno += delta
	if _flecha_lleno == null:
		_flecha_lleno = _sprite(load("res://assets/sprites/flecha_ruta.png"), Vector2.ZERO)
		_flecha_lleno.scale = _flecha.scale
		_flecha_lleno.rotation = PI
		_flecha_lleno.z_index = 20
		add_child(_flecha_lleno)
	var sitio := Nave.centro_paso(0) + Vector2(56, 0)
	# Una sola flecha en el paso: la de lo que toca hacer va primero
	_flecha_lleno.visible = casi_lleno and sala == Nave.MUELLE and not (_flecha.visible and _flecha.position.distance_to(sitio) < 60)
	_flecha_lleno.position = sitio + Vector2(8 * sin(Time.get_ticks_msec() / 160.0), 0)


func _por_que() -> String:
	var sin_apartar := palets.filter(func(p: Palet) -> bool: return p.destino == Palet.AL_MUELLE and p.casilla.x < 0 and Nave.sala_de(p.position) == Nave.MUELLE).size()
	return POR_LLENO if sin_apartar >= Ajustes.MUELLE_LLENO_SIN_APARTAR and (casi_lleno or _segundos_lleno > Ajustes.MUELLE_LLENO_CULPA) else ""


## Lo explica una sola vez, con el juego parado.
func _primera_vez(que: String) -> void:
	if que == "" or que in Guardado.leer("explicado") or (en_casa() and not Guardado.leer("sala_vista")):
		return
	Guardado.escribir("explicado", Guardado.leer("explicado") + [que])
	if Partida.propio():
		_ensenar_cartel(" ".join(PRIMERA_VEZ[que]))
		return
	estado = Estado.PAUSA
	_soltar_dedos()
	traspaleta.vel = Vector2.ZERO
	var d := Dialogo.new(PRIMERA_VEZ[que].map(func(t: String) -> Dictionary: return {"nombre": "JEFE", "cara": "jefe_cara_serio", "texto": t}))
	_hablando = true
	_interfaz.add_child(d)
	await d.terminado
	d.queue_free()
	_hablando = false
	estado = Estado.JUGANDO


## La primera vez que se puede usar, una frase que se va sola.
func _presentar_film() -> void:
	Guardado.escribir("film_explicado", true)
	_ensenar_cartel(TEXTO_FILM)


## Una sola vez, en la barra de abajo. Después se lee con el botón "!".
func _ensenar_cartel(texto: String) -> void:
	_ver_aviso_nuevo = 7.0
	_aviso_nuevo = texto


## Todo lo explicado que vale para este pedido.
func _informacion() -> Array[String]:
	if descarga or cinta:
		return []
	var r := _explica.vistas()
	if camiones:
		r.append(TEXTO_NUMEROS)
	if con_toro:
		r.append(TEXTO_ALTURA)
	elif maquina == "electrica":
		r.append(TEXTO_ELECTRICA)
	if film > 0 and Guardado.leer("film_explicado"):
		r.append(TEXTO_FILM)
	if camiones and camiones.lleno and Guardado.leer("antesala_explicada"):
		r.append(TEXTO_ANTESALA)
	var de_ahora: String = "carga_alta_palanca" if Ui.tactil or Mando.activo else "carga_alta_teclado"
	if TEXTO_DESPACIO.keys().any(func(k: String) -> bool: return k in Guardado.leer("explicado")):
		r.append(TEXTO_DESPACIO[de_ahora])
	return r


## El botón "!": al lado de la pausa. Bota cuando hay algo nuevo.
func _montar_info() -> void:
	_btn_info = Ui.boton("!", 96)
	_btn_info.focus_mode = Control.FOCUS_NONE
	_btn_info.visible = false
	_btn_info.pressed.connect(_ver_informacion)
	_anclar(_btn_info, 1.0, 0.0, Vector2(-112, 6))
	_btn_info.pivot_offset = Vector2(48, 48)
	if not Ui.tactil:
		var t := Ui.texto("", 22, Ui.AMARILLO, 10)
		Mando.rotular(t, "info")
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_btn_info.add_child(t)
		t.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		t.offset_top = -6
		t.offset_bottom = 24


func _mirar_info() -> void:
	var n := _informacion().size()
	_btn_info.visible = n > 0 and estado != Estado.FIN
	if n > _info_hay and _info_hay >= 0:
		var t := _btn_info.create_tween().set_loops(3)
		t.tween_property(_btn_info, "scale", Vector2.ONE * 1.2, 0.18)
		t.tween_property(_btn_info, "scale", Vector2.ONE, 0.18)
	_info_hay = n


func _ver_informacion() -> void:
	if estado != Estado.JUGANDO or _informacion().is_empty():
		return
	estado = Estado.PAUSA
	_soltar_dedos()
	var botones := [["SEGUIR", _continuar]]
	if _explica.paso() >= 0:
		botones.append(["SALTAR", func() -> void:
			_explica.saltar()
			_continuar()])
	_panel = Ui.cuadro(_interfaz, "INFORMACIÓN", [], botones, -1, false)
	Ui.poner_mensaje(_panel, _en_lineas("\n".join(_informacion())))


## Endereza el palet que lleva, o lo cruza. Con varios juntos no se puede.
func _girar_palet() -> void:
	var p := traspaleta.palet
	if estado != Estado.JUGANDO or p == null or p.tipo.placa or not traspaleta.juntos.is_empty():
		return
	p.girar()
	Sonido.sonar("palet_suelto", -6)


func _montar_girar() -> void:
	_btn_girar = _boton_tactil("GIRAR", 1.0, -260.0 if Ui.tactil else -176.0)
	var icono := TextureRect.new()
	icono.texture = load("res://assets/sprites/icono_volver.png")
	_centrar_icono(_btn_girar, icono, Rect2(56, 8, 68, 68))
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not Ui.tactil:
		_letrero_tecla(_btn_girar, "girar")
	_btn_girar.visible = false
	_montar_info()


func factor_maquina() -> float:
	var vacia := Bateria.queda() <= 0.0 if con_toro else (maquina == "electrica" and Electrica.queda() <= 0.0)
	return Ajustes.BATERIA_LENTO if vacia else 1.0


## Si con la máquina que lleva se puede poner un palet encima de otro.
func eleva() -> bool:
	return con_toro or maquina == "electrica"


## El toro, vacío y con poca batería, delante del cargador.
func _para_bateria() -> bool:
	return con_toro and Bateria.avisa() and traspaleta.palet == null and sala == Nave.MAQUINAS and _zona_baterias().has_point(traspaleta.position)


func _zona_baterias() -> Rect2:
	return Rect2(Nave.punto(Nave.MAQUINAS, Nave.BATERIAS.position), Nave.BATERIAS.size * float(Nave.SALAS[Nave.MAQUINAS].k))


func _cambiar_bateria() -> void:
	_soltar_dedos()
	await Bateria.abrir(self)
	_actualizar_marcadores()


func _input(evento: InputEvent) -> void:
	super(evento)
	if evento.is_action_pressed("info"):
		_ver_informacion()
	elif evento.is_action_pressed("girar"):
		_girar_palet()


func _maquina() -> Traspaleta:
	var t := _crear_maquina(maquina)
	t.position = Vector2(640, 500) if con_toro else Vector2(650, 412)
	return t


func en_casa() -> bool:
	return Partida.propio() and not es_fuera()


## Si es el almacén de un cliente: allí solo se descarga el pedido.
func es_fuera() -> bool:
	return descarga and trabajo == ""


## El palet con sus cajas: las elegidas, solo para lo que carga Alex.
func tipo_de(id: String, destino: int) -> TipoPalet:
	return Camiones.tipo(id, destino) if trabajo == "" else Pedido.tipo(id, true)


## En los trabajos: qué palets hay que mover, desde dónde y a qué sitios. Ver trabajo.gd
func _planear() -> Array:
	return []


## Lo guardado de otros días se ve en su sitio y estorba, pero no se coge.
func _poner_quieto(tipo: TipoPalet, sitio: Vector2, piso := 0, precintado := false, rotas := 0, con_film := false) -> Palet:
	var debajo := quietos.filter(func(o: Palet) -> bool: return o.position.distance_to(sitio) < 6)
	var p := Palet.crear(tipo, sitio, precintado)
	p.film = con_film
	_mundo.add_child(p)
	p.romper(rotas)
	p.apoyar(sitio, piso, _alto_pila(debajo))
	quietos.append(p)
	_antesala.erase(sitio)
	if debajo.is_empty():
		_solidos.append(p.huella())
	return p


func _poner_existencias(menos := []) -> void:
	if es_fuera():
		return
	var lista := Existencias.todas().filter(func(e: Dictionary) -> bool: return e not in menos)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p < b.p)
	for e: Dictionary in lista:
		_poner_quieto(Pedido.tipo(e.t, true), Existencias.donde(e), int(e.p), e.x, int(e.r), e.f)


# --- Las salas ----------------------------------------------------------------

func _pintar_salas() -> void:
	var suelo_bajo := _sprite(load("res://assets/fondos/muelle_suelo.png"), Vector2(0, 720))
	suelo_bajo.centered = false
	suelo_bajo.scale = Vector2.ONE * 1280.0 / suelo_bajo.texture.get_width()
	add_child(suelo_bajo)
	var bajo := _sprite(load("res://assets/fondos/muelle_bajo.png"), Vector2(0, Nave.SUELO_MUELLE.end.y))
	bajo.centered = false
	bajo.scale = Vector2.ONE * 1280.0 / bajo.texture.get_width()
	add_child(bajo)
	for s: int in Nave.SALAS:
		var datos: Dictionary = Nave.SALAS[s]
		var o := Nave.origen(s)
		var fuera := Polygon2D.new()
		fuera.color = datos.fuera
		fuera.polygon = PackedVector2Array([o + Vector2(-1500, -900), o + Vector2(4500, -900), o + Vector2(4500, 1900), o + Vector2(-1500, 1900)])
		add_child(fuera)
		var fondo := _sprite(load("res://assets/fondos/%s.png" % datos.fondo), o)
		fondo.centered = false
		fondo.scale = Vector2.ONE * float(datos.k) * 1344.0 / fondo.texture.get_width()
		add_child(fondo)
	for i in Nave.PASOS.size():
		var p: Dictionary = Nave.PASOS[i]
		var c := Nave.centro_paso(i) - Vector2(p.lado) * (Vector2(124, 0) if p.lado.x else Vector2(0, 34))
		if p.lado.x:
			c.y += 34
		_texto_suelo(Nave.NOMBRES[Nave.PASOS[i ^ 1].sala], c, 26)
	if tiene_toro:
		_texto_suelo("BATERÍAS", _zona_baterias().get_center())
	for i in Nave.ESTANTES.size():
		var t := Ui.texto(char(65 + i), 64, Ui.AMARILLO, 0)
		t.modulate.a = 0.85
		t.size = Vector2(120, 80)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.position = Nave.punto(Nave.MEDIANO, Nave.ESTANTES[i]) + Vector2(-172, -66)
		add_child(t)


## Lo que va de pie en las salas: las máquinas aparcadas y las estanterías.
func _montar_nave() -> void:
	for id: String in _maquinas():
		if id != maquina:
			_aparcar(id)
	for e in Nave.ESTANTES:
		var sitio := Nave.punto(Nave.MEDIANO, e)
		var s := _poner_objeto("estanteria_hueco", sitio, Vector2(162, 38), ESTANTE_NAVE * 2)
		_estantes.append(s)
		# Se entra por delante o por detrás: solo estorban las patas
		_solidos.pop_back()
		_solidos.append_array([Rect2(sitio + Vector2(-81, -19), Vector2(28, 38)), Rect2(sitio + Vector2(53, -19), Vector2(28, 38))])
	if trabajo == "":
		_poner_existencias()
	_txt_antesala = Ui.texto("", 24, Color.WHITE, 8)
	_txt_antesala.position = Vector2(100, 420)
	add_child(_txt_antesala)
	move_child(_txt_antesala, _ras.get_index())
	var icono := _sprite(load("res://assets/sprites/icono_palet.png"), Vector2(84, 436))
	icono.scale = Vector2.ONE * 30.0 / icono.texture.get_width()
	add_child(icono)
	move_child(icono, _ras.get_index())
	_marco_lejos = Ui.panel()
	_lejos = Ui.texto("", 24, Ui.AMARILLO)
	_marco_lejos.add_child(_lejos)
	_anclar(_marco_lejos, 0.5, 0.0, Vector2(0, 6))
	_marco_lejos.visible = false


## Las que tiene Alex.
func _maquinas() -> Array[String]:
	var r: Array[String] = ["traspaleta"]
	if Partida.tiene("electrica"):
		r.append("electrica")
	if tiene_toro:
		for id: String in ["toro", "toro_agil"]:
			if id in Guardado.leer("compras") or id == maquina:
				r.append(id)
	return r


func _crear_maquina(id: String) -> Traspaleta:
	var t: Traspaleta = {"traspaleta": Traspaleta, "electrica": Electrica, "toro": ToroBarato, "toro_agil": Toro}[id].new()
	t.tipo = {"traspaleta": Ajustes.TRASPALETA, "electrica": Ajustes.ELECTRICA}.get(id, Ajustes.TORO)
	return t


func _aparcar(id: String) -> void:
	var donde := Nave.punto(Nave.MAQUINAS, Nave.PLAZAS[id])
	var s := _sprite(load("res://assets/sprites/%s.png" % {"traspaleta": "traspaleta_lado", "electrica": "electrica_aparcada"}.get(id, "toro_aparcado")), donde)
	s.offset.y = -s.texture.get_height() / 2.0 + 30
	if id == "electrica":
		Guardado.escribir("electrica_enchufada", true, false)
		if _txt_carga == null:
			_txt_carga = Ui.texto("", 24, Ui.AMARILLO, 8)
			_txt_carga.position = donde + Vector2(70, -30)
			add_child(_txt_carga)
			move_child(_txt_carga, _ras.get_index())
	_mundo.add_child(s)
	var r := Rect2(donde - Nave.PLAZA_HUELLA[id] / 2, Nave.PLAZA_HUELLA[id])
	_solidos.append(r)
	_aparcadas[id] = [s, r]


## La máquina aparcada que tiene al lado, si va vacío, o "".
func _para_cambiar() -> String:
	var mejor := ""
	if traspaleta.palet or sala != Nave.MAQUINAS:
		return mejor
	var cerca := 135.0
	for id: String in _aparcadas:
		var d := traspaleta.position.distance_to(Nave.punto(Nave.MAQUINAS, Nave.PLAZAS[id]))
		if d < cerca:
			cerca = d
			mejor = id
	return mejor


## Deja la que lleva en su plaza y se sube a la otra, en la suya.
func _cambiar_maquina(id: String) -> void:
	_aparcar(maquina)
	_subirse(id)
	Sonido.sonar("palet_colocado")


func _subirse(id: String) -> void:
	if _aparcadas.has(id):
		_aparcadas[id][0].queue_free()
		_solidos.erase(_aparcadas[id][1])
		_aparcadas.erase(id)
	traspaleta.queue_free()
	maquina = id
	con_toro = id in ["toro", "toro_agil"]
	if id == "electrica":
		Guardado.escribir("electrica_enchufada", false, false)
	traspaleta = _crear_maquina(id)
	traspaleta.nivel = self
	traspaleta.position = Nave.punto(Nave.MAQUINAS, Nave.PLAZAS[id])
	traspaleta.carga_caida.connect(_al_caer_carga)
	traspaleta.carga_caida.connect(func(_p: Palet, _r: int) -> void: _contar_caida())
	_mundo.add_child(traspaleta)
	if not con_toro:
		_falla = INF
		_fallando = false


## Los rectángulos de la máquina y de lo que lleva.
func _bultos() -> Array[Rect2]:
	var r := traspaleta._huellas(traspaleta.position, traspaleta.dir)
	if traspaleta.palet:
		r.append(Rect2(traspaleta.punto_horquilla() - Palet.HUELLA / 2, Palet.HUELLA))
	return r


## Al llegar a un paso, de frente o marcha atrás, se cambia de sala.
func _mirar_pasos() -> void:
	var t := traspaleta
	for i in Nave.PASOS.size():
		var p: Dictionary = Nave.PASOS[i]
		var lado := Vector2(p.lado)
		if p.sala != sala or t.vel.dot(lado) < 8.0 or absf(Vector2(t.dir).dot(lado)) < 0.5:
			continue
		var a_lo_largo := (t.position - Nave.origen(sala)).dot(lado.abs().orthogonal().abs())
		if a_lo_largo < p.entre[0] or a_lo_largo > p.entre[1]:
			continue
		if _bultos().any(func(r: Rect2) -> bool: return Nave.falta(sala, p.lado, r) < Nave.CERCA):
			_pasar(i)
			return


## Sale por el paso `i` y aparece al otro lado, andando hacia el mismo lado y con lo que lleve.
func _pasar(i: int) -> bool:
	var t := traspaleta
	var otro: Dictionary = Nave.PASOS[i ^ 1]
	var va := Vector2(Nave.PASOS[i].lado)
	var borde := Nave.centro_paso(i ^ 1)
	var antes := t.position
	for aparta: float in [0.0, 24.0, -24.0, 44.0, -44.0]:
		for lejos in range(20, 330, 6):
			t.position = borde + va * lejos + va.orthogonal() * aparta
			if t._cabe_en(t.position, t.dir) and _bultos().all(func(r: Rect2) -> bool: return Nave.falta(otro.sala, otro.lado, r) > Nave.CERCA):
				_llegar_a(otro.sala)
				return true
	t.position = antes
	t.vel = Vector2.ZERO
	_tapado_paso = 1.5
	return false


func _llegar_a(nueva: int) -> void:
	sala = nueva
	traspaleta._desvio = Vector2.ZERO
	traspaleta._desvio_palet = Vector2.ZERO
	for p in traspaleta.todos():
		p.position = traspaleta.punto_horquilla()
	traspaleta._animar(0.0)
	_mirar_camara(INF)
	if sala == Nave.MUELLE and not Guardado.leer("sala_vista") and en_casa():
		Guardado.escribir("sala_vista", true)


## La cámara sigue a Alex sin salirse de la sala.
func _mirar_camara(delta: float) -> void:
	var va := Nave.camara(traspaleta.position)
	_camara.position = va if delta == INF else _camara.position.lerp(va, 1.0 - exp(-5.0 * delta))


func palets_en(cual: int) -> int:
	return palets.filter(func(p: Palet) -> bool: return not traspaleta.lleva(p) and Nave.sala_de(p.position) == cual).size()


## El sitio de la antesala que hay en ese punto, o INF.
func _sitio_antesala(punto: Vector2) -> Vector2:
	var mejor := Vector2.INF
	for s in _antesala:
		var d := (s - punto).abs()
		if d.x < 50 and d.y < 30 and s.distance_to(punto) < mejor.distance_to(punto):
			mejor = s
	return mejor


## El primero que esté libre y al que se llegue, o INF.
func antesala_libre(p: Palet) -> Vector2:
	for s in _antesala:
		if _pila_sin(s, p).is_empty():
			return s
	return Vector2.INF


## Las paredes de las salas están inclinadas: al subir pegado a una, se resbala por ella.
func _despegar(t: Traspaleta, entrada: Vector2) -> float:
	if entrada.y > -0.3:
		return 0.0
	for r in t._huellas(t.position, t.dir):
		if Nave.falta(sala, Vector2i.LEFT, r) < 8.0:
			return 170.0
		if Nave.falta(sala, Vector2i.RIGHT, r) < 8.0:
			return -170.0
	return 0.0


## La flecha señala el paso si lo que hay que hacer está en otra sala.
func _guiar() -> void:
	super()
	_flecha.rotation = PI / 2
	var otra := Nave.sala_de(_flecha.position)
	if _flecha.visible and otra != sala:
		var i := Nave.paso_hacia(sala, otra, traspaleta.position)
		var va := Vector2(Nave.PASOS[i].lado)
		_flecha.rotation = va.angle()
		_flecha.position = Nave.centro_paso(i) - va * (56.0 - 8.0 * sin(Time.get_ticks_msec() / 160.0))


func _pintar_suelo() -> void:
	_pintar_salas()
	if cinta:
		add_child(cinta)
		_solidos.append(Rect2(0, Cinta.Y + 20, Cinta.TOPE + 75, 80))
	# Lo arreglado con cemento, en el almacén que sea, ya no vuelve a romperse
	for a: Array in Guardado.leer("arreglados"):
		var sitio := Vector2(a[0], a[1])
		if sitio in baches or sitio in huecos:
			baches.erase(sitio)
			huecos.erase(sitio)
			add_child(_sprite(load(PARCHE), sitio))
	for z in _zonas:
		if Nave.sala_de(z) != Nave.MUELLE:
			continue  # el almacén pequeño y las estanterías ya tienen los suyos
		var l := Line2D.new()
		var r := Rect2(z - HUECO_SUELO / 2, HUECO_SUELO)
		l.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		l.closed = true
		l.width = 4
		l.default_color = Color("d9a934", 0.9)
		add_child(l)
	_marcar_puesto(FLEJES)
	_marcar_puesto(FILM)
	_texto_suelo("FILM", FILM + Vector2(0, 42))
	_texto_suelo("FLEJES", FLEJES + Vector2(0, 56))
	_texto_suelo("PLACAS", ESTANTE + Vector2(0, 66))


## El recuadro donde se deja el palet.
func _marcar_puesto(sitio: Vector2) -> void:
	var f := Rect2(sitio - HUECO_SUELO / 2, HUECO_SUELO).grow(4)
	for r: Rect2 in [Rect2(f.position, Vector2(f.size.x, 4)), Rect2(f.position.x, f.end.y - 4, f.size.x, 4),
			Rect2(f.position, Vector2(4, f.size.y)), Rect2(f.end.x - 4, f.position.y, 4, f.size.y)]:
		var lado := ColorRect.new()
		lado.color = Color("d9a934", 0.9)
		lado.position = r.position
		lado.size = r.size
		add_child(lado)


## En el muelle propio, las puertas que sobran están cerradas. En los demás, según el almacén.
func _persianas() -> Array[int]:
	if en_casa():
		return [0, 2]
	var cerrada: Array = [[], [0], [], [2]][posmod(int(Guardado.leer("suelo_semilla")), 4)]
	return Array(cerrada, TYPE_INT, "", null)


func _poner_puestos() -> void:
	_poner_puesto.call_deferred()
	_poner_film()
	if not descarga:
		_txt_flejes = _poner_rollo("rollo_fleje", FLEJES + Vector2(-72, -8), 0.62)
		_contar(_txt_flejes, flejes)
	_poner_objeto.call_deferred("estante_placas", ESTANTE, Vector2(130, 30))


func _poner_puesto() -> void:
	_puesto = _poner_objeto("enflejadora" if _enflejadora else "puesto_flejes", FLEJES_PUESTO, Vector2(118, 30), FLEJES_ESCALA)


func _poner_rollo(imagen: String, sitio: Vector2, tam: float) -> Label:
	var rollo := _sprite(load("res://assets/sprites/%s.png" % imagen), sitio)
	rollo.scale = Vector2.ONE * tam
	add_child(rollo)
	var t := Ui.texto("", 20, Color.WHITE, 8)
	t.position = sitio + Vector2(-30, 18)
	t.size.x = 60
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(t)
	return t


## El film no se abre hasta el pedido 5: mientras, su rollo está con candado.
func _poner_film() -> void:
	if _retractiladora:
		_poner_retractiladora.call_deferred()
	if descarga:
		return
	_txt_film = _poner_rollo("rollo_film", FILM + Vector2(-66 if not _retractiladora else -96, -14 if not _retractiladora else 28), 0.5)
	_contar(_txt_film, film)
	if not Partida.film_abierto():
		_txt_film.text = ""
		var c := _sprite(load("res://assets/sprites/icono_candado.png"), FILM)
		_candado_film = c
		c.scale = Vector2.ONE * 40.0 / c.texture.get_width()
		add_child(c)


## Comprada a medio cargar: los palets vacíos se van y el rollo se aparta.
func _cambiar_a_retractiladora() -> void:
	_retractiladora = true
	for o: Array in OBJETOS:
		if o[0] == "pila_palets":
			_solidos.erase(Rect2(o[1] - o[2] / 2, o[2]))
	for s in _mundo.get_children():
		if s is Sprite2D and s.texture.resource_path.ends_with("/pila_palets.png"):
			s.queue_free()
	if is_instance_valid(_candado_film):
		_candado_film.queue_free()
	if _txt_film:
		_contar(_txt_film, film)
		for c in [_txt_film, get_child(_txt_film.get_index() - 1)]:
			c.position += Vector2(-30, 42)
	_poner_retractiladora()


func _poner_retractiladora() -> void:
	# El plato queda en el suelo, bajo el palet; lo que estorba es solo la columna
	var s := _sprite(load("res://assets/sprites/retractiladora.png"), FILM + RETRACTILADORA)
	add_child(s)
	move_child(s, _ras.get_index())
	_solidos.append(Rect2(FILM + Vector2(-88, -34), Vector2(44, 30)))


# --- Placas para los baches y los huecos -------------------------------------

func _montar_placas() -> void:
	for i in 2:
		var t := Ui.texto("", 20, Color.WHITE, 8)
		t.position = Vector2([ESTANTE_MADERA, ESTANTE_METAL][i].x - 30, 288)
		t.size.x = 60
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(t)
		_txt_placas.append(t)
	for tipo in Ajustes.PLACAS:
		for i in Partida.material(String(tipo.id)):
			_nueva_placa(tipo, EN_ESTANTE)
	_contar_placas()


func _nueva_placa(tipo: TipoPalet, estado_placa: int) -> Palet:
	var p := Palet.crear(tipo, _sitio_estante(tipo))
	p.zona = estado_placa
	placas.append(p)
	_ras.add_child(p)
	return p


func _sitio_estante(tipo: TipoPalet) -> Vector2:
	return ESTANTE_METAL if tipo.aguanta_toro else ESTANTE_MADERA


## Las del estante no se ven sueltas: están en su dibujo, con el número que queda.
func _contar_placas() -> void:
	for i in 2:
		var n := placas.filter(func(p: Palet) -> bool: return p.zona == EN_ESTANTE and p.tipo.aguanta_toro == (i == 1)).size()
		_txt_placas[i].text = "x%d" % n
		_txt_placas[i].add_theme_color_override("font_color", Color.WHITE if n else Ui.ROJO)
	for p in placas:
		p.visible = p.zona != EN_ESTANTE


func _tapado(centro: Vector2) -> bool:
	return placas.any(func(p: Palet) -> bool: return p.zona == EN_SUELO and p.position.distance_to(centro) < 8)


func huecos_sin_tapar() -> Array[Vector2]:
	return huecos.filter(func(h: Vector2) -> bool: return not _tapado(h))


func quedan_placas() -> bool:
	return placas.any(func(p: Palet) -> bool: return p.zona <= EN_ESTANTE)


func _sobre_agujero(sitio: Vector2) -> bool:
	return (baches + huecos).any(func(h: Vector2) -> bool: return h.distance_to(sitio) < 8)


## Dónde quedaría la placa que lleva: el estante o un agujero. Si no, INF.
func _destino_placa(punto: Vector2, p: Palet) -> Vector2:
	if _en_estante(punto):
		return _sitio_estante(p.tipo)
	for h: Vector2 in huecos + baches:
		var d := (h - punto).abs()
		if d.x < 48 and d.y < 32:
			return Vector2.INF if _tapado(h) else h
	return Vector2.INF


func _soltar_placa(p: Palet) -> void:
	var sitio := _destino_placa(traspaleta.punto_horquilla(), p)
	p.zona = EN_ESTANTE if sitio == _sitio_estante(p.tipo) else EN_SUELO
	p.position = sitio
	p.reparent(_ras)
	# Las partidas que hubiera debajo se quitan de en medio
	for o in placas:
		if o.zona == PARTIDA and o.position.distance_to(sitio) < 8:
			o.position = Vector2(-500, -500)
	Sonido.sonar("palet_suelto")
	_contar_placas()


## El toro parte las de madera que tapan un agujero.
func _pisar_placas() -> void:
	if not con_toro:
		return
	for p in placas:
		if p.zona == EN_SUELO and not p.tipo.aguanta_toro and _pisa(traspaleta.position, p.position) and _sobre_agujero(p.position):
			p.partir()
			p.zona = PARTIDA
			Sonido.sonar("cajas_rotas", -4)
			_contar_placas()


# --- Flejes ------------------------------------------------------------------

func _montar_barra() -> Node2D:
	var b := Node2D.new()
	var marco := _sprite(load("res://assets/sprites/barra_vacia.png"), Vector2.ZERO)
	marco.scale = Vector2.ONE * 0.6
	b.add_child(marco)
	var relleno := ColorRect.new()
	relleno.color = Ui.VERDE
	relleno.position = Vector2(-50, -5)
	b.add_child(relleno)
	b.set_meta("relleno", relleno)
	var mano := _sprite(null, Vector2(-82, -2))
	b.add_child(mano)
	b.set_meta("mano", mano)
	b.z_index = 60
	b.visible = false
	add_child(b)
	return b


## La barra de un trabajo: `avance` de 0 a 1, con el dibujo de lo que se usa.
func _ensenar_barra(b: Node2D, sitio: Vector2, avance: float, imagen: String, tam: float) -> void:
	b.visible = true
	b.position = sitio
	b.get_meta("relleno").size = Vector2(100 * minf(avance, 1.0), 10)
	b.get_meta("mano").texture = load("res://assets/sprites/%s.png" % imagen)
	b.get_meta("mano").scale = Vector2.ONE * tam


func _contar(t: Label, quedan: int) -> void:
	t.text = "x%d" % quedan
	t.add_theme_color_override("font_color", Color.WHITE if quedan else Ui.ROJO)


## El palet que hay en FLEJES o en FILM.
func palet_en_puesto(sitio: Vector2, sin: Palet = null) -> Palet:
	for p in palets:
		if not traspaleta.lleva(p) and p != sin and p.position.distance_to(sitio) < 6:
			return p
	return null


func precintados() -> int:
	return palets.filter(func(p: Palet) -> bool: return p.precintado and not p.tipo.viene_precintado).size()


## El palet que se está precintando en ese puesto, o null. Empieza solo al dejarlo.
func _para_precintar(sitio: Vector2) -> Palet:
	if descarga or cinta or (film if sitio == FILM else flejes) == 0:
		return null
	var p := palet_en_puesto(sitio)
	if p == null or p.tipo.viene_precintado or p.doble or (p.precintado and p.film == (sitio == FILM)):
		return null
	return p


## Los dos puestos trabajan solos y a la vez.
func _precintar(delta: float) -> void:
	var p := _para_precintar(FLEJES)
	if p:
		p.fleje += delta / (Ajustes.SEGUNDOS_ENFLEJADORA if _enflejadora else Ajustes.SEGUNDOS_PRECINTO)
		_ensenar_barra(_barra, p.position - Vector2(-16, p.alto_carga() + 24), p.fleje, "flejadora_mano", 0.26)
		if p.fleje >= 1.0:
			p.precintar()
			p.fleje = 0.0
			flejes -= 1
			_contar(_txt_flejes, flejes)
			_barra.visible = false
			Sonido.sonar("palet_colocado")
	p = _para_precintar(FILM)
	if p:
		p.fleje += delta / (Ajustes.SEGUNDOS_RETRACTILADORA if _retractiladora else Ajustes.SEGUNDOS_FILM)
		_ensenar_barra(_barra_film, p.position - Vector2(-16, p.alto_carga() + 24), p.fleje, "rollo_film", 0.32)
		if p.fleje >= 1.0:
			p.precintar(true)
			p.fleje = 0.0
			film -= 1
			_contar(_txt_film, film)
			_barra_film.visible = false
			Sonido.sonar("palet_colocado")


## El bache o el hueco que Alex tiene al alcance, si lleva las herramientas y las manos libres.
func _para_arreglar() -> Vector2:
	if not _herramientas or traspaleta.palet or palet_en(traspaleta.punto_horquilla()):
		return Vector2.INF
	var mejor := Vector2.INF
	for h: Vector2 in huecos + baches:
		var d := (h - traspaleta.punto_horquilla()).abs()
		if (d.x < 60 and d.y < 42 or _pisa(traspaleta.position, h)) and not _tapado(h):
			if h.distance_to(traspaleta.position) < mejor.distance_to(traspaleta.position):
				mejor = h
	return mejor


func _arreglar(sitio: Vector2) -> void:
	baches.erase(sitio)
	huecos.erase(sitio)
	_agujeros[sitio].texture = load(PARCHE)
	for p in placas:
		if p.zona == PARTIDA and p.position.distance_to(sitio) < 8:
			p.position = Vector2(-500, -500)
	Guardado.leer("arreglados").append([sitio.x, sitio.y])
	Partida.apuntar("Has arreglado el suelo", Ajustes.EUROS_ARREGLO)
	Guardado.guardar()
	_contar_placas()
	Sonido.sonar("palet_colocado")


## El hidráulico del toro avisa y, unos segundos después, la horquilla deja de subir.
func _preparar_averia() -> void:
	var semilla := int(Guardado.leer("semilla"))
	if descarga or not con_toro or Averia.hecha(pedido, semilla) or Averia.toca(pedido, semilla) != "hidraulico":
		return
	var entre: Array = Ajustes.AVERIA_TORO_SEGUNDOS
	_falla = 6.0 if Probar.averia() != "" or Averia.pendiente(pedido, semilla) else lerpf(entre[0], entre[1], Pedido._dado(semilla, 9).randf())


func _mover_averia(delta: float) -> void:
	_falla -= delta
	if _falla > 0.0:
		return
	if not _fallando:
		_fallando = true
		Averia.anotar(pedido, int(Guardado.leer("semilla")), false)
	if fmod(-_falla, 1.4) < delta:
		Sonido.sonar("palet_suelto", -4)
		traspaleta._echar_polvo()


func _averiar() -> void:
	_falla = INF
	_fallando = false
	_soltar_dedos()
	await Averia.abrir(self, "hidraulico", pedido)
	_actualizar_marcadores()


func _pulsar_accion() -> void:
	if _fallando and -_falla > Ajustes.AVERIA_AVISO and traspaleta.palet == null and palet_en(traspaleta.punto_horquilla()):
		_averiar()
		return
	if _para_bateria():
		_cambiar_bateria()
		return
	if _para_cambiar() != "":
		_cambiar_maquina(_para_cambiar())
		return
	_arreglando = _para_arreglar()
	_pulsado = 0.0
	if _arreglando == Vector2.INF:
		traspaleta.usar_horquilla()


func _soltar_accion() -> void:
	_arreglando = Vector2.INF


func _quieto() -> bool:
	return _arreglando != Vector2.INF and _pulsado >= Ajustes.TOQUE_CORTO


func _tiempo_parado() -> bool:
	return _explica.texto != "" or (en_casa() and not Guardado.leer("sala_vista"))


func _trabajar(delta: float) -> void:
	_mirar_pasos()
	_mirar_camara(delta)
	_tapado_paso -= delta
	for s: Sprite2D in _estantes:
		# Si tapa a Alex, se ve a través
		var d := traspaleta.position - s.position
		s.modulate.a = move_toward(s.modulate.a, 0.45 if absf(d.x) < 130 and d.y < 0 and d.y > -260 else 1.0, delta * 4)
	_guardar_en -= delta
	if _guardar_en <= 0.0:
		_guardar_en = Ajustes.SEGUNDOS_GUARDAR
		NaveGuardada.guardar(self)
	_ver_perdido -= delta
	if con_toro and traspaleta.vel.length() > 5.0:
		Bateria.gastar(delta)
	if maquina == "electrica" and traspaleta.vel.length() > 5.0:
		Electrica.gastar(delta)
	elif _aparcadas.has("electrica"):
		Electrica.cargar(delta)
	if _aviso_nuevo == "":
		_explica.tic(delta)
	if _explica.texto == "":
		_mover_averia(delta)
	_pisar_placas()
	_barra.visible = false
	_barra_film.visible = false
	_precintar(delta)
	if cinta and _explica.texto == "":
		cinta.tic(delta)
	if camiones and _explica.texto == "":
		camiones.tic(delta)
		if camiones.lleno and estado == Estado.JUGANDO:
			_mirar_si_se_llena(delta)
	if _arreglando != Vector2.INF:
		_pulsado += delta
		if _para_arreglar() != _arreglando:
			_arreglando = Vector2.INF
		elif _quieto():
			var avance: float = _obra.get(_arreglando, 0.0) + delta / Ajustes.SEGUNDOS_CEMENTO
			_obra[_arreglando] = avance
			_ensenar_barra(_barra, _arreglando - Vector2(-16, 62), avance, "caja_herramientas", 0.45)
			if avance >= 1.0:
				_arreglar(_arreglando)
				_arreglando = Vector2.INF
				_barra.visible = false
	# El botón cambia de dibujo cuando hay que mantenerlo
	var icono := "icono_horquilla"
	if _para_arreglar() != Vector2.INF:
		icono = "caja_herramientas"
	_btn_horquilla.get_meta("icono").texture = load("res://assets/sprites/%s.png" % icono)
	_btn_horquilla.get_child(0).text = "SUBIR / BAJAR" if icono == "icono_horquilla" else "MANTENER"


# --- Lo que la máquina pregunta al nivel -------------------------------------

func _cabe_en_camion(r: Rect2) -> bool:
	var i := _puerta_en(r.get_center().x, RAMPA_MITAD)
	if i < 0 or r.position.y < _caja.fondo():
		return false
	var mitad := _caja.mitad(r.position.y) + 6.0
	return r.position.x >= PUERTAS[i] - mitad and r.end.x <= PUERTAS[i] + mitad


## En la rampa solo se entra por abajo: los bordes no dejan pasar.
func cabe(r: Rect2, ignorar: Array[Palet]) -> bool:
	var en := Nave.sala_de(r.get_center())
	if en != Nave.MUELLE:
		return Nave.dentro(en, r) and not _solidos.any(func(s: Rect2) -> bool: return s.intersects(r)) \
			and palets.all(func(p: Palet) -> bool: return p in ignorar or not p.huella().grow(-3).intersects(r))
	if r.position.y >= CAMION.end.y and r.position.y < RAMPA.end.y:
		for i in _abiertas:
			var izq := PUERTAS[i] - RAMPA_MITAD
			var der := PUERTAS[i] + RAMPA_MITAD
			if r.end.x > izq and r.position.x < der and (r.position.x < izq or r.end.x > der):
				return false
	return super(r, ignorar)


## Para el palet que el toro lleva en alto: solo estorban paredes, camión y objetos.
func cabe_en_alto(r: Rect2) -> bool:
	return cabe(r, palets)


func en_camion(t: Traspaleta) -> bool:
	return t.dir == Vector2i.UP and t.punto_horquilla().y < CAMION.end.y + 10 and _puerta_en(t.position.x, CAMION_MITAD_PUERTA) >= 0


## Coge siempre el de arriba de la pila. Si no hay palet, una placa.
func palet_en(punto: Vector2) -> Palet:
	var p := super(punto)
	if p and _detras(p):
		return null
	if p and _pila(p.position)[-1].piso > _piso_maximo():
		return null  # con esta máquina no se llega al de arriba
	return _pila(p.position)[-1] if p else _placa_en(punto)


## El piso más alto del que se coge un palet.
func _piso_maximo() -> int:
	return 99 if con_toro else (Ajustes.ALTURA_ELECTRICA - 1 if eleva() else 0)


## Dentro de un camión, si tiene otro delante: hay que sacar antes el más cercano.
func _detras(p: Palet) -> bool:
	return p.casilla.x >= 0 and _tapada(p.casilla, p, p.puerta)


## Todo el estante y lo de delante: arrimado a él, la horquilla se mete debajo.
func _en_estante(punto: Vector2) -> bool:
	return absf(punto.x - ESTANTE.x) < 90 and punto.y > ESTANTE.y - 60 and punto.y < ESTANTE_MADERA.y + 30


## Las del estante y las que tapan un agujero. Las partidas no se recogen.
func _placa_en(punto: Vector2) -> Palet:
	if _en_estante(punto):
		var mejor: Palet = null
		for p in placas:
			if p.zona == EN_ESTANTE and (mejor == null or absf(p.position.x - punto.x) < absf(mejor.position.x - punto.x)):
				mejor = p
		if mejor:
			return mejor
	for p in placas:
		var d := (p.position - punto).abs()
		if p.zona == EN_SUELO and d.x < 48 and d.y < 32:
			return p
	return null


## Con equilibrio de sobra, otro palet más: el que queda justo delante de lo que lleva.
func para_juntar() -> Palet:
	var t := traspaleta
	if not t.tipo.apila or t.palet == null or t.palet.tipo.placa or t.juntos.size() + 2 > Partida.juntos():
		return null
	var lejos := 34.0 if t.dir.y != 0 else 80.0
	var mejor: Palet = null
	if t.palet.girado:
		return null
	var cerca := INF
	for p in palets:
		if t.lleva(p) or p.girado or p.destino != t.palet.destino or _colocado(p) or _pila(p.position)[-1] != p or (p.casilla.x >= 0 and _tapada(p.casilla, p, p.puerta)):
			continue
		var d := p.position - t.punto_horquilla()
		var delante := d.dot(Vector2(t.dir))
		var al_lado := absf(d.dot(Vector2(t.dir.y, t.dir.x)))
		if delante > -20 and delante < lejos + 14 and al_lado < (30 if t.dir.y != 0 else 22) and d.length() < cerca:
			cerca = d.length()
			mejor = p
	# Dos torres no: a una torre no se le puede poner nada encima
	var todos := t.juntos + [t.palet, mejor]
	if mejor == null or _altura(todos) > Ajustes.ALTURA_SUELO or todos.filter(func(p: Palet) -> bool: return p.tipo.nada_encima).size() > 1:
		return null
	return mejor


func palet_cogido(p: Palet) -> void:
	if p.tipo.placa:
		p.reparent(_mundo)
		p.zona = -1
		_contar_placas()
		super(p)
		return
	p.zona = -1
	p.piso = 0
	super(p)


## Palets apoyados en un sitio, de abajo arriba.
func _pila(sitio: Vector2) -> Array[Palet]:
	var pila: Array[Palet] = palets.filter(func(p: Palet) -> bool:
		return not (traspaleta and traspaleta.lleva(p)) and p.position.distance_to(sitio) < 6)
	pila.sort_custom(func(a: Palet, b: Palet) -> bool: return a.piso < b.piso)
	return pila


func _pila_sin(sitio: Vector2, p: Palet) -> Array[Palet]:
	return _pila(sitio).filter(func(o: Palet) -> bool: return o != p)


func _alto_pila(pila: Array) -> float:
	return 0.0 if pila.is_empty() else pila[-1].apoyo + pila[-1].alto_para_apilar()


## Dónde caería el palet que lleva: {sitio, casilla, zona, pila}. Vacío si no se puede.
func _destino(punto: Vector2, llevado: Palet) -> Dictionary:
	if _cerca_camion(punto):
		var c := casilla_para(punto, llevado)
		if c == NINGUNA:
			return {}
		var puerta := _puerta_cerca(punto)
		if camiones and (llevado.destino != puerta or not camiones.se_llena(puerta)):
			return {}  # cada palet, solo en el camión que lleva escrito
		var centro := _cajas_camion[puerta].centro(c, llevado.casillas())
		if _alto_para_camion(_pila_sin(centro, llevado), llevado):
			return {}
		return {"puerta": puerta, "sitio": centro, "casilla": c, "zona": -1, "pila": _pila_sin(centro, llevado)}
	var puesto := puesto_en(punto)
	if puesto != Vector2.INF:
		return {"sitio": puesto, "casilla": NINGUNA, "zona": -1, "pila": [], "flejes": true} if palet_en_puesto(puesto, llevado) == null else {}
	var apartado := _sitio_antesala(punto)
	if apartado != Vector2.INF and apartado not in _zonas:
		var pila := _pila_sin(apartado, llevado)
		if not pila.is_empty() and (not _llega_encima(pila, llevado) or llevado.girado or pila[-1].girado):
			return {}
		return {"sitio": apartado, "casilla": NINGUNA, "zona": -1, "pila": pila, "antesala": true}
	for i in _zonas.size():
		var d := (_zonas[i] - punto).abs()
		if d.x < 50 and d.y < 40:
			var pila := _pila_sin(_zonas[i], llevado)
			if not pila.is_empty() and (Nave.sala_de(_zonas[i]) == Nave.MEDIANO or not _llega_encima(pila, llevado) or llevado.girado or pila[-1].girado):
				return {}
			return {"sitio": _zonas[i], "casilla": NINGUNA, "zona": i, "pila": pila}
	if eleva():
		var mejor: Palet = null
		for p in palets:
			var d := (p.position - punto).abs()
			if not traspaleta.lleva(p) and p.piso == 0 and p.casilla.x < 0 and d.x < 42 and d.y < 30 and not llevado.girado and not p.girado and (mejor == null or d.length() < mejor.position.distance_to(punto)):
				mejor = p
		if mejor and not _llega_encima(_pila_sin(mejor.position, llevado), llevado):
			return {}
		if mejor:
			return {"sitio": mejor.position, "casilla": NINGUNA, "zona": mejor.zona, "pila": _pila_sin(mejor.position, llevado)}
	var sin := traspaleta.todos()
	sin.append(llevado)
	var r := Rect2(punto - Palet.HUELLA / 2, Palet.HUELLA)
	for z in _zonas:
		if Rect2(z - HUECO_SUELO / 2, HUECO_SUELO).intersects(r):
			return {}
	if Nave.tapa_paso(r) or _estorba(r):
		return {}
	return {"sitio": punto, "casilla": NINGUNA, "zona": -1, "pila": []} if cabe(r, sin) else {}


## Si la máquina sube lo bastante para dejarlo ahí encima.
func _llega_encima(pila: Array, p: Palet) -> bool:
	return con_toro or (eleva() and _altura(pila + [p]) <= Ajustes.ALTURA_ELECTRICA)


## En las plazas de las máquinas no se dejan palets, ni a medias en un sitio de la antesala.
func _estorba(r: Rect2) -> bool:
	return Nave.PLAZAS.keys().any(func(id: String) -> bool: return Rect2(Nave.punto(Nave.MAQUINAS, Nave.PLAZAS[id]) - Nave.PLAZA_HUELLA[id] / 2, Nave.PLAZA_HUELLA[id]).grow(12).intersects(r)) \
		or _antesala.any(func(s: Vector2) -> bool: return Rect2(s - Palet.HUELLA / 2, Palet.HUELLA).intersects(r))


func altura_en(punto: Vector2) -> float:
	if traspaleta.palet.tipo.placa:
		return 0.0
	var d := _destino(punto, traspaleta.palet)
	return 0.0 if d.is_empty() else _alto_pila(d.pila)


func altura_para_coger(punto: Vector2) -> float:
	var p := palet_en(punto)
	return p.apoyo if p else 0.0


## Encara el palet, la columna del camión o el sitio que tiene delante al ir recto hacia él.
func ayuda(t: Traspaleta, entrada: Vector2) -> float:
	if sala != Nave.MUELLE and _despegar(t, entrada) != 0.0:
		return _despegar(t, entrada)
	if t.dir.y == 0 or absf(entrada.x) > 0.3 or entrada.y * t.dir.y < 0.3:
		return 0.0
	var punto := t.punto_horquilla()
	var mejor := INF
	if t.palet and t.dir.y < 0 and _cerca_camion(punto - Vector2(0, 60)):
		if punto.y > RAMPA.end.y + 78 or _puerta_en(punto.x, 130) < 0:
			return 0.0
		for x in _carriles_libres(t.palet):
			if absf(x - punto.x) < absf(mejor):
				mejor = x - punto.x
	else:
		var objetivos: Array[Vector2] = _zonas.duplicate()
		if t.palet == null:
			objetivos.assign((palets + placas.filter(func(p: Palet) -> bool: return p.zona == EN_ESTANTE)).map(func(p: Palet) -> Vector2: return p.position))
		elif t.palet.tipo.placa:
			objetivos.assign(huecos_sin_tapar())
		else:
			objetivos.append_array(_antesala)
			objetivos.append(FLEJES)
			if hay_film():
				objetivos.append(FILM)
		for o in objetivos:
			var d := o - punto
			if absf(d.x) < minf(45, absf(mejor)) and d.y * t.dir.y > -20 and absf(d.y) < 130:
				mejor = d.x
	return 0.0 if mejor == INF else clampf(mejor * 6.0, -90, 90)


func puede_soltar(p: Palet) -> bool:
	if p.tipo.placa:
		return _destino_placa(traspaleta.punto_horquilla(), p) != Vector2.INF
	return not _destino(traspaleta.punto_horquilla(), p).is_empty()


## Se pasa del límite o va encima de una torre: cae la pila. Un pesado sobre cajas: las aplasta.
func _se_cae(pila: Array, p: Palet) -> bool:
	if not pila.is_empty() and pila[-1].tipo.nada_encima:
		return true
	var todos := pila + [p]
	if todos.all(func(x: Palet) -> bool: return x.tipo.vacio()):
		return todos.size() > Ajustes.MAX_VACIOS_APILADOS
	return _altura(todos) > Ajustes.ALTURA_SUELO


func _altura(pila: Array) -> int:
	return pila.reduce(func(a: int, x: Palet) -> int: return a + x.tipo.altura(), 0)


## En el camión caben tres bajos, o uno bajo y uno de cajas altas.
func _alto_para_camion(pila: Array, p: Palet) -> bool:
	return not pila.is_empty() and _altura(pila + [p]) > Ajustes.ALTURA_CAMION


func _aplasta(pila: Array, p: Palet) -> bool:
	return p.tipo.aplasta_cajas and not pila.is_empty() and not pila[-1].tipo.aplasta_cajas and not pila[-1].tipo.vacio()


## Lo está intentando poner en el camión encima de una pila en la que ya no cabe.
func _no_cabe_de_alto(p: Palet) -> bool:
	var punto := traspaleta.punto_horquilla()
	if not _cerca_camion(punto) or not eleva():
		return false
	var c := casilla_para(punto, p)
	return c != NINGUNA and _alto_para_camion(_pila_sin(_cajas_camion[_puerta_cerca(punto)].centro(c, p.casillas()), p), p)


func palet_soltado(p: Palet) -> void:
	if p.tipo.placa:
		_soltar_placa(p)
		return
	var d := _destino(traspaleta.punto_horquilla(), p)
	var pila: Array = d.pila
	p.scale = Vector2.ONE * escala_en(d.sitio)
	if _se_cae(pila, p):
		p.apoyar(d.sitio, pila.size(), _alto_pila(pila))
		for x: Palet in pila + [p]:
			_tirar(x, 1.0 if x.piso % 2 else -1.0)
		_contar_caida()
		_actualizar_marcadores()
		return
	if _aplasta(pila, p):
		_tirar(pila.pop_back(), 1.0)
		_contar_caida()
		if estado != Estado.JUGANDO:
			return
	p.apoyar(d.sitio, pila.size(), _alto_pila(pila))
	p.casilla = d.casilla
	p.puerta = d.get("puerta", 1)
	p.zona = d.zona
	_actualizar_marcadores()
	Sonido.sonar("palet_colocado" if _colocado(p) else "palet_suelto")
	if _todo_hecho():
		_ganar()


func _tirar(p: Palet, lado: float) -> void:
	p.casilla = NINGUNA
	p.zona = -1
	p.levantar(0)
	_al_caer_carga(p, p.volcar(lado))


## Se apunta en la partida: salir y volver a entrar no las borra.
func _contar_caida() -> void:
	Guardado.escribir("equilibrio", maxf(0.0, Guardado.leer("equilibrio") - Ajustes.EQUILIBRIO_POR_CAIDA), false)
	Guardado.sumar("pedido_caidas", 1)
	Guardado.guardar()
	if Guardado.leer("pedido_caidas") < Ajustes.MAX_CAIDAS or estado != Estado.JUGANDO:
		return
	_despedir("Se te ha caído la carga %d veces.\nHay que repetir el pedido." % Ajustes.MAX_CAIDAS)


func _despedir(motivo: String) -> void:
	estado = Estado.FIN
	NaveGuardada.borrar()
	_fin_de_partida()
	_actualizar_marcadores()
	Partida.game_over(cajas_rotas)
	await get_tree().create_timer(1.4).timeout
	_panel = Ui.game_over(_interfaz, "¡DESPEDIDO!", motivo, Probar.al_acabar([
		["REPETIR PEDIDO", _seguir], ["MENÚ", _ir_al_menu]]))


func _al_perder(destino: int) -> void:
	_ver_perdido = Ajustes.AVISO_MATERIAL
	_tras_perder.call_deferred(destino)


## Con un palet menos puede que ya esté todo, que no lleguen para otro camión o que no
## quede ninguno que llevar.
func _tras_perder(destino: int) -> void:
	if estado != Estado.JUGANDO:
		return
	if not muelle.is_empty():
		camiones.uno_menos(destino)
	_actualizar_marcadores()
	if camiones.nuestros <= 0 if camiones else por_cargar() == 0:
		_despedir("Se te han caído todos los palets.\nHay que repetir el pedido.")
	elif _todo_hecho():
		_ganar()


func _todo_hecho() -> bool:
	return camiones.listo() if camiones else palets_cargados() == por_cargar()


## Mientras el palet caído no ha vuelto, se guarda aparte: salir del juego no lo pierde.
func _reponer(tipo: TipoPalet, pos: Vector2, precintado: bool, rotas: int, con_film: bool, destino := Palet.SIN_NUMERO) -> void:
	var este := [String(tipo.id), pos.x, pos.y, rotas, con_film, destino]
	_por_reponer.append(este)
	await super(tipo, pos, precintado, rotas, con_film, destino)
	_por_reponer.erase(este)


## Los precintados caídos de ese camión que aún no se han levantado.
func por_volver(destino: int) -> int:
	return _por_reponer.filter(func(r: Array) -> bool: return int(r[5]) == destino).size()


func _rotulo_muelle() -> String:
	return "" if camiones else super()  # los camiones llevan su número


func sitios_para_reponer(origen: Vector2) -> Array[Vector2]:
	var lista: Array[Vector2] = RESERVA.duplicate()
	if not descarga and origen.y > SUELO.position.y:
		lista.push_front(origen)
	return lista


# --- Cuadrícula del camión ---------------------------------------------------

## Dentro del camión las cosas se ven más pequeñas cuanto más al fondo.
func escala_en(p: Vector2) -> float:
	if p.y > _caja.puerta() or _puerta_en(p.x, CAMION_MITAD_PUERTA) < 0:
		return 1.0
	return _caja.escala(p.y)


func _cerca_camion(p: Vector2) -> bool:
	return _puerta_cerca(p) >= 0


func _puerta_cerca(p: Vector2) -> int:
	return _puerta_en(p.x, RAMPA.size.x / 2 + 20) if p.y < RAMPA.end.y + 18 else -1


## Casilla que vale bajo ese punto, o NINGUNA.
func casilla_para(punto: Vector2, p: Palet) -> Vector2i:
	if punto.y > _caja.puerta() + 8:
		return NINGUNA
	var c := _casilla_cercana(punto, p)
	return c if _casilla_libre(c, p, _puerta_cerca(punto)) else NINGUNA


func _casilla_cercana(punto: Vector2, p: Palet) -> Vector2i:
	var tam := p.casillas()
	var mejor := Vector2i.ZERO
	var dist := INF
	for f in Ajustes.CAMION_FILAS - tam.y + 1:
		for c in Ajustes.CAMION_COLUMNAS - tam.x + 1:
			var d := _cajas_camion[maxi(0, _puerta_cerca(punto))].centro(Vector2i(c, f), tam).distance_to(punto)
			if d < dist:
				dist = d
				mejor = Vector2i(c, f)
	return mejor


## Libre o, con el toro, justo encima de otro palet.
func _casilla_libre(c: Vector2i, p: Palet, puerta := 1) -> bool:
	if c.y + p.casillas().y > Ajustes.CAMION_FILAS:
		return false
	var r := Rect2i(c, p.casillas())
	for o in palets:
		if o == p or o.casilla.x < 0 or o.puerta != puerta or (eleva() and o.casilla == c and not o.girado and not p.girado):
			continue
		if Rect2i(o.casilla, o.casillas()).intersects(r):
			return false
	return true


func _carriles_libres(p: Palet) -> Array[float]:
	var libres: Array[float] = []
	var tam := p.casillas()
	var puerta := maxi(0, _puerta_en(traspaleta.punto_horquilla().x, 130))
	for c in Ajustes.CAMION_COLUMNAS - tam.x + 1:
		if _casilla_libre(Vector2i(c, Ajustes.CAMION_FILAS - tam.y), p, puerta):
			libres.append(_cajas_camion[puerta].x_de_columna(c + tam.x / 2.0, clampf(p.position.y, _caja.fondo(), _caja.puerta())))
	return libres


## Si hay palets más cerca de la puerta que tapan el paso a esa casilla.
func _tapada(c: Vector2i, sin: Palet, puerta := 1) -> bool:
	return palets.any(func(o: Palet) -> bool:
		return o != sin and not traspaleta.lleva(o) and o.puerta == puerta and o.casilla.x >= 0 and o.casilla.y > c.y and absi(o.casilla.x - c.x) < 2)


func _marcar_casilla() -> void:
	var p := traspaleta.palet
	_casilla.visible = false
	if p == null:
		return
	var punto := traspaleta.punto_horquilla()
	if p.tipo.placa:
		var sitio := _destino_placa(punto, p)
		if sitio in huecos or sitio in baches:
			_pintar_casilla(Rect2(sitio - Vector2(55, 25), Vector2(110, 50)))
			_casilla.color = Color(Ui.VERDE, 0.45)
		return
	var d := _destino(punto, p)
	var mal: bool = d.is_empty() or _se_cae(d.pila, p) or _aplasta(d.pila, p)
	if _cerca_camion(punto):
		if punto.y > CAMION.end.y:
			return
		var c := _casilla_cercana(punto, p)
		var tam := p.casillas()
		var caja := _cajas_camion[_puerta_cerca(punto)]
		var y0 := caja.y_de_fila(c.y)
		var y1 := caja.y_de_fila(c.y + tam.y)
		_casilla.polygon = PackedVector2Array([
			Vector2(caja.x_de_columna(c.x, y0), y0), Vector2(caja.x_de_columna(c.x + tam.x, y0), y0),
			Vector2(caja.x_de_columna(c.x + tam.x, y1), y1), Vector2(caja.x_de_columna(c.x, y1), y1)])
	elif not d.is_empty() and (d.zona >= 0 or not d.pila.is_empty() or d.has("flejes") or d.has("antesala")):
		_pintar_casilla(Rect2(d.sitio - HUECO_SUELO / 2, HUECO_SUELO))
	else:
		return
	_casilla.visible = true
	if avisa or d.is_empty():
		_casilla.color = Color(Ui.ROJO if mal else Ui.VERDE, 0.45)
	else:
		_casilla.color = Color(Ui.AMARILLO, 0.35)  # ya no dice si se cae


func _pintar_casilla(r: Rect2) -> void:
	_casilla.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	_casilla.visible = true


# --- Qué toca hacer ----------------------------------------------------------

func _objetivo() -> Array[String]:
	var titulo := "NIVEL 1 - EL TETRIS DEL CAMIONERO" if pedido == 1 and not descarga else "PEDIDO %d: %s" % [pedido, "DESCARGA" if descarga else ("NEVERAS" if cinta else ("MUELLE LLENO" if camiones and camiones.lleno else "CARGA"))]
	var con_que := "el toro" if con_toro else ("la traspaleta eléctrica" if maquina == "electrica" else "la traspaleta")
	var texto := "OBJETIVO: con %s, mete los %d palets en el camión." % [con_que, tipos.size()]
	if descarga:
		texto = "OBJETIVO: con %s, saca los %d palets\ny déjalos en los sitios marcados." % [con_que, tipos.size()]
	if camiones:
		texto = _objetivo_muelle()
	elif con_toro and descarga:
		texto += " Hay %d: apila." % _zonas.size()
	elif con_toro:
		texto += "\nLlena desde el fondo y apila de dos en dos. Los grises, abajo.\nEncima de una torre no se puede poner nada."
	elif not descarga:
		texto += "\nEmpieza por el fondo. Después, a la carretera."
	if _herramientas and not (baches + huecos).is_empty():
		texto += "\nCon las herramientas, arregla los baches y los huecos."
	if cinta:
		texto = "OBJETIVO: con %s, mete en el camión las %d neveras que trae la cinta." % [con_que, tipos.size()]
		texto += "\nSi la cinta se llena, la primera se cae y se pierde."
		if con_toro:
			texto += "\nCuando el suelo del camión esté lleno, ponlas encima de las otras."
	elif not descarga and pedido > 1 and tipos[0].caja.fragilidad > 0:
		texto += "\nPrecinta los palets sueltos: si no, se romperán cajas por el camino."
	if not descarga and Partida.nivel() > 0:
		texto += "\nPor tus méritos, este pedido es de nivel %d: +%d %%." % [Partida.nivel() + 1, Partida.tanto_por_ciento()]
	texto += "\nSi un palet suelto se cae, se pierde. Si se te caen %d veces, ¡despedido!" % Ajustes.MAX_CAIDAS
	return [titulo, texto]


## "6 palets, 5 flejes": para saber al empezar si hay para todos.
func _aviso_material() -> String:
	var n: int = camiones.nuestros if camiones else tipos.size()
	if cinta:
		return "%d NEVERAS" % n
	return "%d PALETS, %d FLEJES" % [n, flejes] + (", %d FILM" % film if Partida.film_abierto() else "")


func _que_toca() -> Array:
	if en_casa() and not Guardado.leer("sala_vista"):
		return ["TU ALMACÉN. SAL AL MUELLE POR LA DERECHA", Vector2(640, 440)]
	if _tapado_paso > 0.0:
		return ["HAY ALGO AL OTRO LADO: NO SE PUEDE PASAR", Vector2.ZERO]
	if _fallando and (-_falla < Ajustes.AVERIA_AVISO or fmod(-_falla, 6.0) < 2.0):
		return ["LA HORQUILLA HACE UN RUIDO RARO...", Vector2.ZERO]
	if not descarga and _explica.texto == "" and tiempo_total - tiempo < Ajustes.AVISO_MATERIAL and _ver_perdido <= 0.0:  # explicando, el tiempo no corre
		return [_aviso_material(), Vector2.ZERO]
	if camiones and camiones.aviso != "" and _ver_perdido <= 0.0:
		return [camiones.aviso, Vector2.ZERO]
	if _ver_perdido > 0.0:
		return ["¡%s! NO SALE OTRA VEZ NI SE COBRA" % ("NEVERA PERDIDA" if cinta else "PALET PERDIDO"), Vector2.ZERO]
	if _para_bateria():
		return [_con_horquilla("PARA CAMBIAR LA BATERÍA"), Vector2.ZERO]
	if con_toro and traspaleta.palet == null and Bateria.avisa() and (Bateria.queda() <= 0.0 or fmod(tiempo, 12.0) < 4.0):
		return ["TORO SIN BATERÍA: LLÉVALO A CAMBIARLA" if Bateria.queda() <= 0.0 else "QUEDA POCA BATERÍA: LLEVA EL TORO A CAMBIARLA", _zona_baterias().get_center() - Vector2(0, 60)]
	if maquina == "electrica" and traspaleta.palet == null and Electrica.avisa() and _para_cambiar() == "" and (Electrica.queda() <= 0.0 or fmod(tiempo, 12.0) < 4.0):
		return ["SIN BATERÍA: DÉJALA CARGANDO Y COGE LA OTRA" if Electrica.queda() <= 0.0 else "QUEDA POCA BATERÍA: DÉJALA CARGANDO EN SU PLAZA", Nave.punto(Nave.MAQUINAS, Nave.PLAZAS.traspaleta) - Vector2(0, 90)]
	if _para_cambiar() != "":
		return [_con_horquilla("PARA COGER " + {"traspaleta": "LA TRASPALETA", "electrica": "LA ELÉCTRICA", "toro": "EL TORO", "toro_agil": "EL TORO ÁGIL"}[_para_cambiar()]), Vector2.ZERO]
	var llevado := traspaleta.palet
	var delante: Palet = null if llevado else palet_en(traspaleta.punto_horquilla())
	if traspaleta is ToroBarato and traspaleta.sin_sitio > 0.5:
		return ["AQUÍ NO PUEDE GIRAR: DA MARCHA ATRÁS", Vector2.ZERO]
	if llevado == null and delante == null and quietos.any(func(o: Palet) -> bool: return o.position.distance_to(traspaleta.punto_horquilla()) < 70):
		return ["ESE NO HACE FALTA AHORA", Vector2.ZERO]
	if llevado == null and delante == null:
		var tapado := super.palet_en(traspaleta.punto_horquilla())
		if tapado and _pila(tapado.position)[-1].piso > _piso_maximo():
			return ["ESTÁ EN ALTO: HACE FALTA " + ("EL TORO" if eleva() or tiene_toro or not Partida.tiene("electrica") else "LA ELÉCTRICA"), Vector2.ZERO]
		if tapado and _detras(tapado):
			return ["SACA ANTES EL QUE TIENE DELANTE", Vector2.ZERO]
	if delante and not traspaleta.recta():
		return ["PONTE RECTO PARA COGERLO", Vector2.ZERO]
	if llevado and llevado.tipo.placa:
		return _que_toca_placa(llevado)
	if _explica.paso() == Explicaciones.MUELLE and llevado == null and not huecos_sin_tapar().is_empty() and quedan_placas():
		if delante and delante.tipo.placa:
			return [_con_horquilla("PARA COGERLA"), Vector2.ZERO]
		return ["VE A POR UNA PLACA", _placa_libre() - Vector2(0, 150)]
	if _para_arreglar() != Vector2.INF:
		return ["MANTÉN PULSADO %s PARA ARREGLARLO" % ("EL BOTÓN" if Ui.tactil else Mando.tecla("horquilla")), Vector2.ZERO]
	var suelto := llevado if llevado else delante
	if not descarga and cinta == null and suelto and not suelto.tipo.placa and not suelto.precintado and suelto.casilla.x < 0:
		if flejes == 0 and _junto_a(FLEJES):
			return ["NO QUEDAN FLEJES: CÁRGALO SUELTO, CON CUIDADO", Vector2.ZERO]
		if film == 0 and Partida.film_abierto() and _junto_a(FILM):
			return ["NO QUEDA FILM", Vector2.ZERO]
		var altos := palets.filter(func(p: Palet) -> bool: return p.tipo.id == &"alto" and not p.precintado and p.casilla.x < 0).size()
		if llevado and suelto.tipo.id != &"alto" and flejes > 0 and flejes <= altos and _junto_a(FLEJES):
			return ["QUEDAN %d FLEJES: MEJOR PARA LOS ALTOS" % flejes if flejes > 1 else "QUEDA 1 FLEJE: MEJOR PARA UNO ALTO", Vector2.ZERO]
	if llevado and llevado.girado and not descarga:
		return ["VA CRUZADO: TOCA GIRAR" if Ui.tactil else "VA CRUZADO: PULSA %s PARA GIRARLO" % Mando.tecla("girar"), Vector2.ZERO]
	if llevado and para_juntar():
		return [_con_horquilla("PARA COGER OTRO MÁS"), Vector2.ZERO]
	if llevado and not llevado.precintado and llevado.tipo.se_rompe() and _avisa_flejes() and (muelle.is_empty() or (puerta_que_conviene() == 1 and camiones.es_nuestro(1))):
		var va := _destino(traspaleta.punto_horquilla(), llevado)
		if va.has("flejes"):
			return [_con_horquilla("PARA DEJARLO"), Vector2.ZERO]
		if not va.is_empty() and va.casilla.x >= 0:
			return ["VA SUELTO: SE ROMPERÁN CAJAS POR EL CAMINO", FLEJES - Vector2(0, 60)]
		if palet_en_puesto(FLEJES) == null and not (not va.is_empty() and not va.pila.is_empty()):
			return ["VA SUELTO: LLÉVALO A LOS FLEJES", FLEJES - Vector2(0, 60)]
	if delante and delante in [_para_precintar(FLEJES), _para_precintar(FILM)]:
		return ["SE ESTÁ PRECINTANDO: ESPERA UN MOMENTO", Vector2.ZERO]
	if llevado:
		var d := _destino(traspaleta.punto_horquilla(), llevado)
		var donde := Vector2.ZERO
		if maquina == "electrica" and d.is_empty() and palets.any(func(o: Palet) -> bool: return not traspaleta.lleva(o) and o.casilla.x < 0 and (o.position - traspaleta.punto_horquilla()).abs().x < 42 and absf(o.position.y - traspaleta.punto_horquilla().y) < 30 and not _llega_encima(_pila(o.position), llevado)):
			return ["TAN ALTO NO LLEGA", Vector2.ZERO]
		if d.is_empty() and _no_cabe_de_alto(llevado):
			return ["TAN ALTO NO CABE EN EL CAMIÓN", Vector2.ZERO]
		if d.has("antesala") and not _se_cae(d.pila, llevado) and not _aplasta(d.pila, llevado):
			return [_con_horquilla("PARA APARTARLO AQUÍ"), Vector2.ZERO]
		if d.is_empty() and Nave.tapa_paso(Rect2(traspaleta.punto_horquilla() - Palet.HUELLA / 2, Palet.HUELLA)):
			return ["AQUÍ NO: TAPARÍA EL PASO", Vector2.ZERO]
		if avisa:
			donde = _zona_para(llevado) if descarga else _hueco_camion_para(llevado)
		if not d.is_empty() and (d.zona >= 0 or d.casilla.x >= 0 or not d.pila.is_empty()):
			if avisa and (_se_cae(d.pila, llevado) or _aplasta(d.pila, llevado)):
				return ["AHÍ SE CAE: BUSCA OTRO SITIO", donde]
			if d.zona >= 0 if descarga else d.casilla.x >= 0:
				return [_con_horquilla("PARA DEJARLO"), Vector2.ZERO]
		if not descarga and (muelle.is_empty() or puerta_que_conviene() >= 0) and casilla_que_conviene(llevado, maxi(0, puerta_que_conviene())) == NINGUNA and palets.any(func(o: Palet) -> bool: return o.girado and o.casilla.x >= 0):
			return ["NO CABE: SACA EL CRUZADO Y GÍRALO", Vector2.ZERO]
		if not muelle.is_empty():
			var puerta := puerta_que_conviene()
			if llevado.destino < 0:
				return ["ESTE SE QUEDA EN EL MUELLE: DÉJALO DONDE NO ESTORBE", donde]
			return [("ESTE ES DEL CAMIÓN %d: AÚN NO SE PUEDE CARGAR" if puerta < 0 else "LLÉVALO AL CAMIÓN %d") % (llevado.destino + 1), donde]
		return [("LLEVA %s A UN SITIO MARCADO" if descarga else "LLEVA %s DENTRO DEL CAMIÓN") % _que_es(), donde]
	if delante and not delante.tipo.placa and not _colocado(delante):
		return [_con_horquilla("PARA COGERLO"), Vector2.ZERO]
	if delante and delante.tipo.placa and (delante.zona == EN_ESTANTE or (huecos + baches).any(func(h: Vector2) -> bool: return not _tapado(h))):
		return [_con_horquilla("PARA COGER LA PLACA"), Vector2.ZERO]
	var p := siguiente_palet()
	if p == null and camiones and not descarga:
		return ["ESPERA AL SIGUIENTE CAMIÓN", Vector2.ZERO]
	if p == null and cinta:
		return ["ESPERA A LA SIGUIENTE NEVERA", Vector2.ZERO]
	if p == null:
		return ["", Vector2.ZERO]
	return [("SACA %s DEL CAMIÓN" if p.casilla.x >= 0 else "VE A POR %s") % _que_es().replace("EL ", "UN ").replace("LA ", "UNA ") + ("" if camiones == null else (" %d" % (p.puerta + 1) if p.casilla.x >= 0 else " DEL %d" % (p.destino + 1))),
		p.position - Vector2(0, (p.apoyo + p.alto_para_apilar()) * p.scale.y + 40)]


func _que_es() -> String:
	return "LA NEVERA" if tipos[0].id == &"nevera" else "EL PALET"


func hay_film() -> bool:
	return not descarga and cinta == null and film > 0


## El puesto de precintar que hay en ese punto, o Vector2.INF. El del film, solo si se tiene.
func puesto_en(punto: Vector2) -> Vector2:
	for sitio: Vector2 in [FLEJES, FILM] if hay_film() else [FLEJES]:
		var d := (sitio - punto).abs()
		if d.x < 52 and d.y < 40 and not descarga and cinta == null:
			return sitio
	return Vector2.INF


func _junto_a(sitio: Vector2) -> bool:
	var d := (traspaleta.punto_horquilla() - sitio).abs()
	return d.x < 52 and d.y < 40


func _avisa_flejes() -> bool:
	return not descarga and cinta == null and flejes > 0 and (pedido == Ajustes.PEDIDO_FLEJES or _explica.paso() == Explicaciones.FLEJES)


func _que_toca_placa(p: Palet) -> Array:
	var punto := traspaleta.punto_horquilla()
	var sitio := _destino_placa(punto, p)
	if sitio in huecos or sitio in baches:
		return [_con_horquilla("PARA DEJARLA"), Vector2.ZERO]
	var mejor := Vector2.INF
	for h in huecos_sin_tapar():
		if h.distance_to(punto) < mejor.distance_to(punto):
			mejor = h
	var donde := Vector2.ZERO if mejor == Vector2.INF else mejor - Vector2(0, 60)
	if con_toro and not p.tipo.aguanta_toro:
		return ["OJO: EL TORO ROMPE LAS DE MADERA", donde]
	return ["DEJA LA PLACA SOBRE UN HUECO O UN BACHE", donde]


## Una que se pueda coger. Con el toro, mejor la de metal.
func _placa_libre() -> Vector2:
	var mejor := ESTANTE_MADERA
	for p in placas:
		if p.zona == EN_ESTANTE:
			mejor = p.position
			if p.tipo.aguanta_toro == con_toro:
				break
	return mejor


func _colocado(p: Palet) -> bool:
	if not muelle.is_empty():
		return p.casilla.x >= 0 and muelle[p.puerta] > 0
	return p.zona >= 0 if descarga else p.casilla.x >= 0


## El que conviene coger: de los que no tienen nada encima ni delante, el más cercano.
## Al cargar con el toro, los pesados y los bajos van antes que las torres, salvo que ya
## haya dónde ponerlas encima.
func siguiente_palet() -> Palet:
	var mejor: Palet = null
	var coste := INF
	var base := con_toro and not descarga and _hay_base_para_torre()
	var cabe_mas := camiones != null and sitio_libre(null) != Vector2.INF
	for p in palets:
		if traspaleta.lleva(p) or _colocado(p) or _pila(p.position)[-1] != p or (p.casilla.x >= 0 and _tapada(p.casilla, p, p.puerta)):
			continue
		if camiones and not camiones.pendiente(p):
			continue
		var c := Nave.distancia(traspaleta.position, p.position)
		if p.position.distance_to(FLEJES) < 6 or (p.film and p.position.distance_to(FILM) < 6):
			c -= 20000.0  # el que se ha dejado en los flejes
		elif p.precintado and _explica.paso() == Explicaciones.FLEJES:
			c += 3000.0  # para aprender a precintar hace falta uno suelto
		if camiones:
			var suyo := p.puerta if p.casilla.x >= 0 else p.destino
			if p.casilla.x >= 0 and not cabe_mas:
				c += 6000.0  # lo que se saque no tendría dónde ir
			elif suyo != Camiones.NUESTRA or muelle[suyo] < 0:
				c -= 4000.0 if camiones.prisa(suyo) else 1500.0
		if con_toro and not descarga:
			if p.tipo.nada_encima:
				c -= 9000.0 if base else 0.0
			else:
				c -= 5000.0 if p.tipo.aplasta_cajas and not base else 2500.0
		if c < coste:
			mejor = p
			coste = c
	return mejor


## Si en el camión hay un palet suelto y a mano que aguanta una torre encima.
func _hay_base_para_torre() -> bool:
	return palets.any(func(o: Palet) -> bool:
		return o.casilla.x >= 0 and o.piso == 0 and not o.tipo.nada_encima and _pila(o.position).size() == 1 and _colocado(o) and not _tapada(o.casilla, o, o.puerta))


## La casilla del camión que conviene: encima de otro si se puede y, si no, al fondo.
func casilla_que_conviene(p: Palet, puerta := 1) -> Vector2i:
	var mejor := NINGUNA
	var coste := INF
	for fila in Ajustes.CAMION_FILAS:
		for col in [0, 2]:
			var c := Vector2i(col, fila)
			if not _casilla_libre(c, p, puerta) or _tapada(c, p, puerta):
				continue
			var pila := _pila_sin(_cajas_camion[puerta].centro(c, p.casillas()), p)
			if _se_cae(pila, p) or _aplasta(pila, p) or _alto_para_camion(pila, p):
				continue
			var valor := fila - 10.0 * pila.size() if con_toro and pila.size() < Ajustes.ALTURA_COMODA else fila + 10.0 * pila.size()
			if valor < coste:
				coste = valor
				mejor = c
	return mejor


func _hueco_camion_para(p: Palet) -> Vector2:
	var puerta := puerta_que_conviene()
	if puerta < 0:
		var libre := sitio_libre(p)
		if libre == Vector2.INF:
			libre = antesala_libre(p)
		return Vector2.ZERO if libre == Vector2.INF else libre - Vector2(0, 40)
	var c := casilla_que_conviene(p, puerta)
	if c == NINGUNA:
		return Vector2(PUERTAS[puerta], RAMPA.end.y - 40)
	return Vector2(_cajas_camion[puerta].x_de_columna(c.x + 1, _caja.puerta()), RAMPA.end.y - 40)


## El camión del palet que lleva. -1 si se queda en el muelle o aún no se puede cargar.
func puerta_que_conviene() -> int:
	if muelle.is_empty():
		return 1
	var p := traspaleta.palet
	return p.destino if p and p.destino >= 0 and camiones.se_llena(p.destino) else -1


## Un sitio del suelo donde dejar un palet que sobra sin tapar las rampas, o INF.
func sitio_libre(_p: Palet) -> Vector2:
	var mejor := Vector2.INF
	for y in [606, 540]:
		for x in range(215, 1100, 20):
			var s := Vector2(x, y)
			if mejor.distance_to(traspaleta.position) > s.distance_to(traspaleta.position) and _vale_para_dejar(s):
				mejor = s
		if mejor != Vector2.INF:
			break
	return mejor


func _vale_para_dejar(s: Vector2) -> bool:
	if s.y == 540 and PUERTAS.any(func(q: float) -> bool: return absf(q - s.x) < 105):
		return false  # taparía el paso a un camión
	return (baches + huecos).all(func(h: Vector2) -> bool: return h.distance_to(s) > 70) and cabe(Rect2(s - Palet.HUELLA / 2, Palet.HUELLA).grow(8), traspaleta.todos())


func _objetivo_muelle() -> String:
	if not camiones.lleno:
		return "OBJETIVO: ha llegado un camión. Vacíalo: lo suyo lleva una M\ny se queda en el muelle. Carga el tuyo con los %d palets del 2." % camiones.nuestros
	return "¡MUELLE LLENO! Vacía o llena cada camión antes de que se vaya\ny carga el tuyo, el 2, con %d palets. Los que tienen prisa pagan el doble.\nCada palet lleva el número de su camión. Los de la M se quedan en el muelle." % camiones.nuestros


## El sitio del suelo que conviene al descargar. Los bajos van a un sitio vacío mientras
## falten torres por salir, para poder ponerlas encima.
func zona_que_conviene(p: Palet) -> int:
	var torres := 0
	var bases := 0
	for o in palets:
		if o != p and o.tipo.nada_encima and not _colocado(o):
			torres += 1
		elif o.zona >= 0 and o.piso == 0 and not o.tipo.nada_encima and _pila(o.position).size() == 1:
			bases += 1
	var reservar := not p.tipo.nada_encima and torres > bases - 1
	var mejor := -1
	var coste := INF
	for i in _zonas.size():
		var pila := _pila_sin(_zonas[i], p)
		if (not pila.is_empty() and not _llega_encima(pila, p)) or _se_cae(pila, p) or _aplasta(pila, p):
			continue
		var c := _zonas[i].distance_to(traspaleta.position) - (-2000.0 if reservar else 2000.0) * pila.size()
		if pila.size() >= Ajustes.ALTURA_COMODA:
			c += 20000.0
		if c < coste:
			coste = c
			mejor = i
	return mejor


func _zona_para(p: Palet) -> Vector2:
	var i := zona_que_conviene(p)
	return Vector2.ZERO if i < 0 else _zonas[i] - Vector2(0, _alto_pila(_pila_sin(_zonas[i], p)) + 46)


# --- Partida -----------------------------------------------------------------

## En un muelle lleno cuentan los que hay que meter y los que hay que sacar.
func por_cargar() -> int:
	return camiones.total() if camiones else super()


func palets_cargados() -> int:
	if camiones:
		return camiones.hecho()
	return palets.filter(_colocado).size()


func apilados() -> int:
	return palets.filter(func(p: Palet) -> bool: return _colocado(p) and p.piso > 0).size()


func puntos() -> int:
	return maxi(0, Partida.puntos_almacen(palets_cargados(), apilados(), cajas_rotas))


## La partida se guarda antes de enseñar nada, por si se cierra el juego.
func _ganar() -> void:
	estado = Estado.FIN
	NaveGuardada.borrar()
	_fin_de_partida()
	if descarga:
		_cobro = Cobro.new(self, _interfaz)
		var parte := await _cobro.broncas(cajas_rotas)
		Guardado.sumar("pedido_perdidos", perdidos)
		var c := Partida.acabar_descarga(por_cargar(), apilados(), cajas_rotas, tiempo, tiempo_total, parte)
		await get_tree().create_timer(0.8).timeout
		_cobro.entregado(pedido, c)
		return
	Sonido.sonar("claxon")
	Guardado.escribir("pedido_perdidos", float(perdidos), false)
	if camiones:
		Existencias.quedarse(palets.filter(func(p: Palet) -> bool: return p.casilla.x < 0 and not traspaleta.lleva(p) and Nave.sala_de(p.position) == Nave.ANTESALA))
	var nuestros := palets.filter(func(p: Palet) -> bool: return camiones == null or (p.casilla.x >= 0 and p.puerta == 1))
	if camiones and camiones.euros > 0:
		Partida.apuntar("Muelle lleno: %d %s a tiempo" % [camiones.hechos, "camión" if camiones.hechos == 1 else "camiones"], camiones.euros)
	var carga := nuestros.map(func(p: Palet) -> Array: return [String(p.tipo.id), p.casilla.x, p.casilla.y, p.piso, p.precintado, p.rotas, p.film, p.girado, p.doble])
	var sueltos := nuestros.filter(func(p: Palet) -> bool: return not p.precintado).size()
	var ganados := Partida.acabar_carga(carga, apilados(), cajas_rotas, tiempo, tiempo_total)
	await get_tree().create_timer(1.6).timeout
	if pedido == 1:
		var d := Dialogo.new(LINEA_FINAL)
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	Sonido.sonar("puntos")
	if cinta:
		_panel = Ui.cuadro(_interfaz, "¡CAMIÓN CARGADO!", [
			["Neveras cargadas", str(nuestros.size()), "nevera"], ["Neveras perdidas", str(perdidos), "nevera_rota"],
			["Puntos", "+%d" % ganados, "estrella"]], Probar.al_acabar([["A LA CARRETERA", _seguir]]))
		return
	_panel = Ui.cuadro(_interfaz, "¡CAMIÓN CARGADO!", ([["Palets perdidos", str(perdidos), "icono_caja_rota"]] if perdidos else []) + [
		["Palets precintados", str(nuestros.size() - sueltos), "cajas_enflejadas"],
		["Palets sueltos: cuidado en la carretera" if nuestros.any(func(p: Palet) -> bool: return not p.precintado and p.tipo.se_rompe()) else "Palets sueltos", str(sueltos), "cajas_desordenadas"],
		["Flejes sin usar", str(flejes), "rollo_fleje"],
		["Cajas rotas", str(cajas_rotas), "icono_caja_rota"],
		["Puntos", "+%d" % ganados, "estrella"],
		["Peso de la carga", Partida.kilos(), "icono_palet"],
	], Probar.al_acabar([["A LA CARRETERA", _seguir]]))


## Cargando o descargando sin más, al salir de la tienda no hace falta cuenta atrás.
func _cuadro_pausa() -> Control:
	NaveGuardada.guardar(self)
	var c := Pausa.cuadro(self, _interfaz, _continuar, [], cinta != null or (camiones != null and camiones.lleno))
	var columna: Control = c.get_meta("columna")
	var plano := PlanoNave.new(self)
	columna.add_child(plano)
	columna.move_child(plano, 1)
	return c


func _pausar() -> void:
	if _ensena == Ensena.HABLA or _hablando:
		return
	if _ensena == Ensena.FLECHA:
		_ensena = Ensena.NADA
		_flecha_pausa.queue_free()
		Guardado.escribir("tienda_presentada", true)
		estado = Estado.JUGANDO
		super()
		_ensenar_carrito()
		return
	super()


## Al empezar el pedido 3 el jefe habla de la tienda y una flecha dice dónde está.
func _presentar_tienda() -> void:
	_ensena = Ensena.HABLA
	estado = Estado.PAUSA
	_soltar_dedos()
	var d := Dialogo.new([{"nombre": "JEFE", "cara": "jefe_cara_serio", "texto": "Con lo que has ahorrado, igual te interesa comprar algo. Tú verás."}])
	_interfaz.add_child(d)
	await d.terminado
	d.queue_free()
	_flecha_pausa = _flecha_que_bota("derecha", _btn_pausa.get_global_rect().get_center() - _interfaz.global_position + Vector2(-146, -40), _interfaz)
	_ensena = Ensena.FLECHA


func _flecha_que_bota(lado: String, sitio: Vector2, padre: Control) -> Control:
	var f := Ayuda.flecha(lado, 80)
	padre.add_child(f)
	f.position = sitio
	var va := Vector2.from_angle(Ayuda.GIROS[lado]) * -22
	var bota := f.create_tween().set_loops()
	bota.tween_property(f, "position", sitio + va, 0.35).set_trans(Tween.TRANS_SINE)
	bota.tween_property(f, "position", sitio, 0.35).set_trans(Tween.TRANS_SINE)
	return f


## Dentro de la pausa: la flecha en el carrito y dos carteles, uno detrás de otro.
func _ensenar_carrito() -> void:
	var c := _panel
	await get_tree().process_frame
	for b: Button in c.get_meta("pie").get_children():
		if b.text == "TIENDA":
			_flecha_que_bota("izquierda", Vector2(b.get_global_rect().end.x - _interfaz.global_position.x + 26, b.get_global_rect().get_center().y - _interfaz.global_position.y - 40), c)
	for texto: String in ["Aquí gastas tu dinero en mejorar", "Puedes entrar cuando quieras desde la pausa"]:
		var cartel := Cartel.new(texto)
		c.add_child(cartel)
		cartel.position = Vector2(4, 4)
		await get_tree().create_timer(4.0).timeout
		if not is_instance_valid(c) or not c.is_inside_tree():
			return
		if texto.begins_with("Aquí"):
			cartel.queue_free()


## Lo que se compra desde la pausa y funciona al momento.
func al_comprar(id: String) -> void:
	match id:
		"maquina_flejes":
			_enflejadora = true
			_puesto.queue_free()
			_poner_puesto()
		"retractiladora":
			_cambiar_a_retractiladora()
		"herramientas":
			_herramientas = true
		"fleje":
			flejes += Ajustes.PAQUETE.fleje[1]
			_contar(_txt_flejes, flejes)
		"film":
			film += Ajustes.PAQUETE.film[1]
			if _txt_film:
				_contar(_txt_film, film)


func _fin_de_partida() -> void:
	_btn_girar.visible = false
	super()
	_barra.visible = false
	_btn_info.visible = false
	if _flecha_lleno:
		_flecha_lleno.visible = false


func _poner_dedo(dedo: int, pos: Vector2) -> void:
	if _btn_girar.visible and _btn_girar.get_global_rect().has_point(pos):
		_girar_palet()
		return
	if not (_btn_info.visible and _btn_info.get_global_rect().has_point(pos)):
		super(dedo, pos)


func _perder() -> void:
	NaveGuardada.borrar()
	super()


func _seguir() -> void:
	Partida.continuar(get_tree())

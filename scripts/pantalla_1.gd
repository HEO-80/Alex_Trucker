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

const MASTIL := 28.0  ## La mitad de lo que ocupa a lo ancho
const SE_PASA := 6.0  ## Px que la horquilla puede pasar del centro del palet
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
var _aparcadas := {}  ## Las que no lleva: máquina -> ella misma, donde la dejó y con su carga
var _ocupan := {}  # máquina parada -> los rectángulos que estorban
var bateria: Bateria  ## El cambio de batería, si hay toro
var suelto := false  ## Un reto del menú: no toca la partida
var _borde := Borde.new()
var _letrero := Letrero.new()  # la tecla y lo que hace, encima de lo que se puede usar
var _btn_montar: Control  # subirse o bajarse
var _btn_usar: Control
var _aviso_pie := ""  # por qué no se puede bajar o subir
var _ver_aviso_pie := 0.0
var _parada := 0.0  # segundos que lleva quieta la máquina
var _a_mano := Vector2.INF  # el puesto en el que Alex precinta él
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
var flejes := 0  ## Palets que se pueden precintar en este pedido
var _herramientas := false  # y le quedan arreglos
var agujeros_salas: Array[Vector2] = []  ## Los de los pasillos de las otras salas, sin arreglar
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
var _aviso_otra_vez := Callable()  # el mismo, con el botón de lo que se use
var _ver_aviso_nuevo := 0.0  # segundos a la vista que le quedan
var _hablando := false  # el jefe está explicando algo
var _se_lee := false  # se está viendo una explicación
var _btn_info: Button
var _info_hay := -1  # cuántas explicaciones hay en él
## Lo que cuenta el jefe la primera vez. Sin jefe, sale abajo
const PRIMERA_VEZ := {
	"almacen": ["Estos son los palets del camión, y si no los flejas ahí al lado, se rompen por el camino."],
	"camiones": ["Cada palet lleva el número de su camión, y los de la M se quedan aquí o en el almacén pequeño."],
	"antesala": ["Este es el almacén pequeño: deja aquí los palets que te estorben."],
	"maquinas": ["Esta es la sala de máquinas: aquí cambias de máquina y se cargan las baterías."],
}
const A_POR_LA_PRIMERA := "Ve a la sala de máquinas, a la derecha, pilla la traspaleta y empieza a cargar."
const TOROS: Array[String] = ["toro", "toro_agil"]
const DIBUJOS := {"": preload("res://assets/sprites/alex_a_pie.png"), "traspaleta": preload("res://assets/sprites/traspaleta_lado.png"),
	"electrica": preload("res://assets/sprites/electrica_lado.png"), "toro": preload("res://assets/sprites/toro_lado_vacio.png"), "toro_agil": preload("res://assets/sprites/toro_lado_vacio.png")}
const NOMBRES := {"traspaleta": "LA TRASPALETA", "electrica": "LA ELÉCTRICA", "toro": "EL TORO", "toro_agil": "EL TORO ÁGIL"}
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
var _hojas: Array[HojaModelo] = []  # las de todas sus máquinas, en memoria mientras dure


func _ready() -> void:
	for x in PUERTAS:
		_cajas_camion.append(Cuadricula.new(x, CAMION_JUNTAS, CAMION_MITAD_FONDO, CAMION_MITAD_PUERTA))
	_caja = _cajas_camion[1]
	pedido = int(Guardado.leer("pedido"))
	descarga = Guardado.leer("fase") == "descarga" or trabajo != ""
	suelo = Nave.SUELO_MUELLE
	var antes := {} if suelto else NaveGuardada.leer(pedido, descarga, trabajo)
	tiene_toro = antes.get("tiene_toro", Partida.tiene("toro") or trabajo == "bateria")
	if Partida.tiene("electrica") and antes.is_empty() and not suelto:
		Electrica.empezar()
	_hojas = HojaModelo.las_de([""] + _maquinas())
	maquina = _primera_maquina()
	con_toro = maquina in TOROS
	if Partida.tiene("electrica") and antes.is_empty() and not suelto:
		Guardado.escribir("electrica_enchufada", maquina != "electrica")
	var semilla := int(Guardado.leer("semilla"))
	var carga: Array = Guardado.leer("carga").duplicate()
	_enflejadora = Partida.tiene("maquina_flejes")
	_herramientas = Partida.tiene("herramientas") and Guardado.leer("arreglos") > 0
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
		var cuantas := mini(Ajustes.SITIOS_ALMACEN, (carga.size() + 1) / 2 + 2) if tiene_toro else carga.size()
		for i in cuantas:
			_zonas.append(_sitio_suelo(i, cuantas))
	else:
		for t in Pedido.palets(pedido, semilla, tiene_toro):
			tipos.append(Pedido.tipo(t.id))
		if Pedido.con_camiones(pedido) and (antes.is_empty() or antes.has("camiones")):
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
	tiempo_total = Pedido.segundos_almacen(pedido, tipos.size(), descarga) if trabajo == "" else Ajustes.TRABAJO_BASE + tipos.size() * float(Ajustes.TRABAJO_PALET.get(trabajo, 0.0))
	if not muelle.is_empty():
		var ajenos := camiones.total() - camiones.nuestros
		if camiones.lleno:
			tiempo_total = Pedido.segundos_almacen(pedido, camiones.nuestros, true) + Ajustes.SEGUNDOS_PLACAS + camiones.nuestros * Ajustes.MUELLE_LLENO_FLEJES + camiones.segundos()
		else:
			tiempo_total = Pedido.segundos_almacen(pedido, camiones.nuestros, false) + ajenos * Ajustes.VACIAR_SEGUNDOS
	if cinta:
		tiempo_total = Pedido.segundos_almacen(pedido, tipos.size(), true) + Ajustes.SEGUNDOS_PLACAS + tipos.size() * (0.0 if tiene_toro else 4.0)
	if tiene_toro and trabajo != "bateria":  # ir a por el toro, o a cambiarle la batería
		tiempo_total += Ajustes.A_PIE_SEGUNDOS * (int(not con_toro) + int(Bateria.avisa()))
	_montar()
	_preparar_averia()
	_montar_placas()
	_montar_girar()
	_montar_a_pie()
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
	if maquina != "":
		_estrenada(maquina)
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


## Alex, o parte de una máquina, está en ese camión o en su rampa.
func _dentro(i: int) -> bool:
	return _en_rampa(traspaleta, i) or parada_en(i)


func _en_rampa(t: Traspaleta, i: int) -> bool:
	return absf(t.position.x - PUERTAS[i]) < 130 and minf(t.position.y, t.punto_horquilla().y) < RAMPA.end.y - 30


## Se ha dejado una máquina en esa rampa.
func parada_en(i: int) -> bool:
	return _aparcadas.values().any(func(m: Traspaleta) -> bool: return _en_rampa(m, i))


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
		if cabe(zona, []) and not pisa_alguna(zona):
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
		var cual := _carga_alta()
		if cual not in Guardado.leer("explicado"):
			Guardado.escribir("explicado", Guardado.leer("explicado") + [cual])
			_ensenar_cartel(TEXTO_DESPACIO[cual], func() -> String: return TEXTO_DESPACIO[_carga_alta()])
	if estado == Estado.JUGANDO and _explica.texto == "":
		_primera_vez("almacen" if pedido == 1 and not descarga and sala == Nave.MUELLE else "camiones" if camiones and sala == Nave.MUELLE else {Nave.ANTESALA: "antesala", Nave.MAQUINAS: "maquinas"}.get(sala, ""))
	if estado == Estado.JUGANDO and Ayuda.automatica:
		var cual := Lecciones.toca(self)
		if cual != "":
			_explicar(cual, Lecciones.frases.bind(cual, self))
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
	_explicar(que, func() -> Array: return PRIMERA_VEZ[que] + ([A_POR_LA_PRIMERA] if que == "almacen" and por_estrenar() else []))


## `frases`: las da una función, para volver a pedirlas si se cambia de mando.
func _explicar(que: String, frases: Callable) -> void:
	Guardado.escribir("explicado", Guardado.leer("explicado") + [que])
	if Partida.propio():
		var junto := func() -> String: return " ".join(frases.call())
		_ensenar_cartel(junto.call(), junto)
		return
	estado = Estado.PAUSA
	_soltar_dedos()
	traspaleta.vel = Vector2.ZERO
	_letrero.visible = false
	var lineas := func() -> Array:
		return frases.call().map(func(t: String) -> Dictionary: return {"nombre": "JEFE", "cara": "jefe_cara_serio", "texto": t})
	var d := Dialogo.new(lineas.call())
	d.saltar = true
	Mando.al_cambiar(d, func() -> void: d.reescribir(lineas.call()))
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
func _ensenar_cartel(texto: String, otra_vez := Callable()) -> void:
	_ver_aviso_nuevo = 7.0
	_aviso_otra_vez = otra_vez
	_aviso_nuevo = texto


## Todo lo explicado que vale para este pedido.
func _informacion() -> Array[String]:
	if bateria and sala == Nave.MAQUINAS and bateria.toca():
		return [Lecciones.pasos()]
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
	if TEXTO_DESPACIO.keys().any(func(k: String) -> bool: return k in Guardado.leer("explicado")):
		r.append(TEXTO_DESPACIO[_carga_alta()])
	return r


static func _carga_alta() -> String:
	return "carga_alta_palanca" if Ui.tactil or Mando.activo else "carga_alta_teclado"


## El botón "!": al lado de la pausa. Bota cuando hay algo nuevo.
func _montar_info() -> void:
	_btn_info = Ui.boton("!", 96)
	_btn_info.focus_mode = Control.FOCUS_NONE
	_btn_info.visible = false
	_btn_info.pressed.connect(_ver_informacion)
	_anclar(_btn_info, 1.0, 0.0, Vector2(-112, 6))
	_btn_info.pivot_offset = Vector2(48, 48)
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
	var mensaje := Ui.poner_mensaje(_panel, _en_lineas("\n".join(_informacion())))
	Mando.al_cambiar(mensaje, func() -> void: mensaje.text = _en_lineas("\n".join(_informacion())))


## Endereza el palet que lleva, o lo cruza. Con varios juntos no se puede.
func _girar_palet() -> void:
	var p := traspaleta.palet
	if estado != Estado.JUGANDO or p == null or p.tipo.placa or not traspaleta.juntos.is_empty():
		return
	p.girar()
	Sonido.sonar("palet_suelto", -6)


func _montar_girar() -> void:
	_btn_girar = _boton_tactil("GIRAR", 1.0, -260.0)
	var icono := TextureRect.new()
	icono.texture = load("res://assets/sprites/icono_volver.png")
	_centrar_icono(_btn_girar, icono, Rect2(56, 8, 68, 68))
	icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_letrero_tecla(_btn_girar, "girar")
	_btn_girar.visible = false
	_montar_info()


func factor_maquina() -> float:
	if suelto:
		return 1.0
	var vacia := Bateria.queda() <= 0.0 if con_toro else (maquina == "electrica" and Electrica.queda() <= 0.0)
	return Ajustes.BATERIA_LENTO if vacia else 1.0


## Si con la máquina que lleva se puede poner un palet encima de otro.
func eleva() -> bool:
	return con_toro or maquina == "electrica"


func _zona_baterias() -> Rect2:
	return Rect2(Nave.punto(Nave.MAQUINAS, Nave.BATERIAS.position), Nave.BATERIAS.size * float(Nave.SALAS[Nave.MAQUINAS].k))


func _input(evento: InputEvent) -> void:
	if estado == Estado.JUGANDO and _boton_de_montar(evento):
		return
	super(evento)
	if evento.is_action_pressed("info"):
		_ver_informacion()
	elif evento.is_action_pressed("girar") and not a_pie():
		_girar_palet()


func _maquina() -> Traspaleta:
	var t := _crear_maquina(maquina)
	t.position = Vector2(640, 500) if con_toro or maquina == "" else Vector2(650, 412)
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
		_texto_suelo("BATERÍAS", _zona_baterias().get_center() + Vector2(30, 0))
		_marcar_recuadro(Rect2(Bateria.sitio_toro() - Vector2(50, 54), Vector2(100, 118)))
		for i in 2:
			_marcar_recuadro(Rect2(Bateria.sitio(i) - HUECO_SUELO / 2, HUECO_SUELO))
	for i in Nave.ESTANTES.size():
		var t := Ui.texto(char(65 + i), 64, Ui.AMARILLO, 0)
		t.modulate.a = 0.85
		t.size = Vector2(120, 80)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.position = Nave.punto(Nave.MEDIANO, Nave.ESTANTES[i]) + Vector2(-172, -66)
		add_child(t)


func _marcar_recuadro(r: Rect2) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	l.closed = true
	l.width = 4
	l.default_color = Color("d9a934", 0.9)
	add_child(l)


## Lo que va de pie en las salas: las máquinas aparcadas y las estanterías.
func _montar_nave() -> void:
	if tiene_toro:
		bateria = Bateria.new(self)
		add_child(bateria)
		bateria.montar()
	if Partida.tiene("electrica"):
		_txt_carga = Ui.texto("", 24, Ui.AMARILLO, 8)
		_txt_carga.position = _plaza("electrica") + Vector2(70, -30)
		add_child(_txt_carga)
		move_child(_txt_carga, _ras.get_index())
	_mundo.add_child(_borde)
	add_child(_letrero)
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
	var t: Traspaleta = {"": AlexAPie, "traspaleta": TraspaletaTimon, "electrica": Electrica, "toro": ToroBarato, "toro_agil": Toro}[id].new()
	t.tipo = {"": Ajustes.ALEX, "traspaleta": Ajustes.TRASPALETA, "electrica": Ajustes.ELECTRICA}.get(id, Ajustes.TORO)
	return t


## Con cuál se empieza: la última que usó. Alex solo empieza a pie la primera vez de todas.
func _primera_maquina() -> String:
	if trabajo == "bateria":
		return ""
	var ultima: String = Guardado.leer("maquina")
	if ultima == "" and pedido == 1 and not descarga and not tiene_toro and not Partida.tiene("electrica"):
		return ""
	if ultima == "":  # una partida de antes
		if tiene_toro:
			return "toro_agil" if Partida.toro_agil() else "toro"
		ultima = "electrica"
	return ultima if ultima in _maquinas() and not (ultima == "electrica" and Electrica.avisa()) else "traspaleta"


## Alex va andando, sin máquina.
func a_pie() -> bool:
	return maquina == ""


## Aún no ha cogido ninguna máquina en toda la partida: el tiempo espera.
func por_estrenar() -> bool:
	return a_pie() and trabajo == "" and pedido == 1 and Guardado.leer("maquina") == ""


func _plaza(id: String) -> Vector2:
	return Nave.punto(Nave.MAQUINAS, Nave.PLAZAS[id])


## Una nueva en su plaza, sin nadie.
func _aparcar(id: String) -> void:
	var t := _crear_maquina(id)
	t.nivel = self
	t.position = _plaza(id)
	t.carga_caida.connect(_al_caer_carga)
	t.carga_caida.connect(func(_p: Palet, _r: int) -> void: _contar_caida())
	_mundo.add_child(t)
	_parar(id, t)


## Se queda donde está, con lo que lleve. Eso ya no cuenta como palets sueltos.
func _parar(id: String, t: Traspaleta) -> void:
	_aparcadas[id] = t
	t.dejar(true)
	_ocupan[id] = _ocupa(t)
	for p in t.todos():
		palets.erase(p)
	if id == "electrica" and not suelto:
		Guardado.escribir("electrica_enchufada", _enchufada(), false)


## La eléctrica solo se carga en su plaza.
func _enchufada() -> bool:
	return _aparcadas.has("electrica") and _aparcadas.electrica.position.distance_to(_plaza("electrica")) < 4


## Lo que estorba una máquina sin Alex.
func _ocupa(t: Traspaleta) -> Array[Rect2]:
	var r: Array[Rect2] = [t._huellas(t.position, t.dir)[0]]
	if t.palet:
		r.append(Rect2(t.punto_horquilla() - Palet.HUELLA / 2, Palet.HUELLA))
	return r


## Los palets que llevan las máquinas paradas.
func en_paradas() -> Array[Palet]:
	var r: Array[Palet] = []
	for m: Traspaleta in _aparcadas.values():
		r.append_array(m.todos().filter(func(p: Palet) -> bool: return not p.tipo.placa))
	return r


## Si pisa esa zona la que lleva Alex, o él, o una parada.
func pisa_alguna(zona: Rect2) -> bool:
	return traspaleta.pisa(zona) or _ocupan.values().any(func(l: Array) -> bool: return l.any(func(r: Rect2) -> bool: return r.grow(8).intersects(zona)))


## Todas en su plaza y Alex a pie. Al montar una partida guardada.
func dejar_en_su_plaza() -> void:
	for t: Traspaleta in _aparcadas.values() + [traspaleta]:
		t.queue_free()
	_aparcadas.clear()
	_ocupan.clear()
	_a_pie_en(Vector2(640, 500), Vector2i.DOWN)
	for id in _maquinas():
		_aparcar(id)


func _a_pie_en(donde: Vector2, mira: Vector2i) -> void:
	maquina = ""
	con_toro = false
	traspaleta = _crear_maquina("")
	traspaleta.nivel = self
	traspaleta.position = donde
	traspaleta.dir = mira
	_mundo.add_child(traspaleta)


## La máquina que tiene al alcance, o "".
func _para_montar() -> String:
	var mejor := ""
	if not a_pie():
		return mejor
	var cerca := Ajustes.A_PIE_CERCA
	for id: String in _aparcadas:
		for r: Rect2 in _ocupan[id]:
			var p := traspaleta.position
			var d := p.distance_to(p.clamp(r.position, r.end))
			if d < cerca and Nave.sala_de(r.position) == sala:
				cerca = d
				mejor = id
	return mejor


## Se sube a esa, esté donde esté y con lo que lleve.
func _subir(id: String) -> void:
	if not a_pie():
		dejar_en_su_plaza()
	traspaleta.queue_free()
	traspaleta = _aparcadas[id]
	_aparcadas.erase(id)
	_ocupan.erase(id)
	for p in traspaleta.todos():
		if not p.tipo.placa:
			palets.append(p)
	maquina = id
	con_toro = id in TOROS
	sala = Nave.sala_de(traspaleta.position)
	traspaleta.dejar(false)
	_a_mano = Vector2.INF
	_arreglando = Vector2.INF
	if not suelto:
		Guardado.escribir("maquina", id, false)
		if id == "electrica":
			Guardado.escribir("electrica_enchufada", false, false)
	_estrenada(id)


func _montarse() -> void:
	var id := _para_montar()
	if id == "":
		return
	var no := bateria.impide(_aparcadas[id]) if bateria else ""
	if no != "":
		_avisar_pie(no)
		return
	_subir(id)
	Sonido.sonar("palet_suelto", -10)


## Por qué no se puede bajar ahora, o nada.
func _no_se_baja() -> String:
	if traspaleta.vel.length() > 20.0:
		return "PARA LA MÁQUINA ANTES DE BAJARTE"
	if sala == Nave.MUELLE and traspaleta.position.y < CAMION.end.y:
		return "SAL DEL CAMIÓN PARA BAJARTE"
	return ""


func _bajarse() -> void:
	var no := _no_se_baja()
	var t := traspaleta
	if no == "":
		_cuadrar(t)
		var donde := _sitio_para_bajar(t)
		if donde != Vector2.INF:
			_parar(maquina, t)
			_a_pie_en(donde, t.dir)
			Sonido.sonar("palet_suelto", -10)
			return
		no = "NO HAY SITIO PARA BAJAR"
	_avisar_pie(no)


## Recta y, si está casi en su plaza o en el recuadro de las baterías, justo en él.
func _cuadrar(t: Traspaleta) -> void:
	t.cuadrar()
	if t.palet == null and t.position.distance_to(_plaza(maquina)) < 50 and t.dir.x != 0 and t._cabe_en(_plaza(maquina), t.dir):
		t.position = _plaza(maquina)
	elif bateria:
		bateria.colocar(t)


## Al lado de la máquina: en el manillar, si lo tiene, o lo más cerca que quepa. INF si no hay.
func _sitio_para_bajar(t: Traspaleta) -> Vector2:
	var suyo := _ocupa(t)
	var vale := func(p: Vector2) -> bool:
		var r := Rect2(p - Traspaleta.PIES / 2, Traspaleta.PIES)
		return cabe_a_pie(r) and not suyo.any(func(o: Rect2) -> bool: return o.intersects(r))
	if not t is Toro and vale.call(t.position + t.pies()):
		return t.position + t.pies()
	var mejor := Vector2.INF
	for lejos in range(24, 110, 6):
		for i in 16:
			var p := t.position + Vector2.from_angle(i * TAU / 16) * lejos
			if vale.call(p) and p.distance_to(t.position) < mejor.distance_to(t.position):
				mejor = p
		if mejor != Vector2.INF:
			break
	return mejor


func _avisar_pie(texto: String) -> void:
	_aviso_pie = texto
	_ver_aviso_pie = 2.0


func cabe_a_pie(r: Rect2) -> bool:
	return cabe(r, [])


## El botón de subirse y bajarse, y el de usar. Dice si se lo ha quedado.
func _boton_de_montar(evento: InputEvent) -> bool:
	if evento.is_action_pressed("montar"):
		if a_pie():
			_montarse()
		else:
			_bajarse()
		return true
	if a_pie():
		if evento.is_action_pressed("usar"):
			_usar()
			return true
		return evento.is_action_pressed("horquilla")
	return false


# --- A pie: usar ---------------------------------------------------------------

## Lo que puede hacer Alex donde está: {texto, icono, nodo, hacer}. Vacío si nada.
func _para_usar() -> Dictionary:
	if not a_pie():
		return {}
	var p := traspaleta.position
	if bateria and sala == Nave.MAQUINAS:
		return bateria.para_usar(p)
	for sitio: Vector2 in [FLEJES, FILM] if sala == Nave.MUELLE else []:
		var d := (p - sitio).abs()
		if d.x < 82 and d.y < 60 and _a_mano != sitio and _para_precintar(sitio):
			return {"verbo": "PRECINTAR", "texto": "PARA PRECINTARLO TÚ: MÁS RÁPIDO", "icono": "rollo_film" if sitio == FILM else "flejadora_mano", "nodo": _para_precintar(sitio), "hacer": func() -> void: _a_mano = sitio}
	var h := _para_arreglar()
	if h != Vector2.INF and _arreglando == Vector2.INF:
		return {"verbo": "ARREGLAR", "texto": "PARA ARREGLARLO: " + ("QUEDA 1 ARREGLO" if int(Guardado.leer("arreglos")) == 1 else "QUEDAN %d ARREGLOS" % Guardado.leer("arreglos")), "icono": "caja_herramientas", "nodo": _agujeros[h], "hacer": func() -> void: _arreglando = h}
	return {}


func _usar() -> void:
	var que := _para_usar()
	if que:
		que.hacer.call()


## Lo que está haciendo se deja en cuanto se mueve.
func _trabajar_a_pie() -> void:
	if traspaleta.vel.length() > 5.0:
		_a_mano = Vector2.INF
		_arreglando = Vector2.INF
	if _a_mano != Vector2.INF and _para_precintar(_a_mano) == null:
		_a_mano = Vector2.INF


func _montar_a_pie() -> void:
	_btn_montar = _boton_tactil("BAJAR", 1.0, -12.0)
	_btn_usar = _boton_tactil("USAR", 1.0, -12.0)
	for b: Control in [_btn_montar, _btn_usar]:
		var icono := TextureRect.new()
		_centrar_icono(b, icono, Rect2(46, 6, 88, 72))
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.set_meta("icono", icono)
		b.visible = false
	_letrero_tecla(_btn_montar, "montar")
	_letrero_tecla(_btn_usar, "usar")
	_colocar_botones()


func _colocar_botones() -> void:
	super()
	if _btn_girar:
		_recolocar(_btn_girar, 1.0, -260.0 if Ui.tactil else -176.0)
	if _btn_montar:
		_recolocar(_btn_montar, 1.0 if Ui.tactil else 0.0, -12.0 if Ui.tactil else -176.0)
		_recolocar(_btn_usar, 1.0 if Ui.tactil else 0.0, -12.0)


## Lo que esté escrito abajo, con el botón de lo que se usa ahora.
func _al_cambiar_mando() -> void:
	super()
	if _aviso_nuevo != "" and _aviso_otra_vez.is_valid():
		_aviso_nuevo = _aviso_otra_vez.call()
	if traspaleta and estado != Estado.FIN:  # también con el juego parado: lo que se lee y dónde está cada botón
		_guiar()
		_ver_botones()


## Los botones salen solos, según lo que tenga cerca, y lo que se puede usar lleva un borde.
func _ver_botones() -> void:
	var pie := a_pie()
	var jugando := estado != Estado.FIN
	_btn_horquilla.visible = jugando and not pie
	_btn_inclinar.visible = jugando and not pie
	var id := _para_montar()
	if id != "" and bateria and bateria.impide(_aparcadas[id]) != "":
		id = ""  # a medias con la batería
	var que := _para_usar()
	_btn_montar.visible = jugando and (id != "" or (not pie and _parada > 0.25 and _no_se_baja() == ""))
	if Ui.tactil:  # con la máquina, al lado de los otros y por encima del texto de abajo; a pie, en su sitio
		_btn_montar.offset_right = -12.0 if pie else -204.0
		_btn_montar.offset_left = _btn_montar.offset_right - _btn_montar.custom_minimum_size.x
		_btn_montar.offset_bottom = -136.0
		_btn_montar.offset_top = _btn_montar.offset_bottom - _btn_montar.custom_minimum_size.y
	if _btn_montar.visible:
		_btn_montar.get_child(0).text = "SUBIR" if id in TOROS else ("COGER" if pie else "BAJARSE")
		_btn_montar.get_meta("icono").texture = DIBUJOS[id]
	_btn_usar.visible = jugando and not que.is_empty()
	if que:
		_btn_usar.get_meta("icono").texture = load("res://assets/sprites/%s.png" % que.icono)
		_btn_usar.get_child(0).text = que.verbo
	_borde.marcar(que.nodo if que else _aparcadas.get(id))
	_ver_letrero(que, id)


## Encima de lo que se puede tocar, coger o dejar ahora mismo.
func _ver_letrero(que: Dictionary, id: String) -> void:
	if estado != Estado.JUGANDO:
		_letrero.poner("", "")
	elif que:
		_letrero.poner("usar", que.verbo, que.get("donde", que.nodo.position - Vector2(0, 96)))
	elif id != "":
		_letrero.poner("montar", "SUBIR" if id in TOROS else "COGER", _aparcadas[id].position - Vector2(0, 150 if id in TOROS else 84))
	elif a_pie() or _btn_horquilla.visible == false:
		_letrero.poner("", "")
	else:
		var punto := traspaleta.punto_horquilla()
		var l := traspaleta.palet
		if l == null:
			var p := palet_en(punto)
			var vale := p != null and traspaleta.recta() and traspaleta.vel.length() < 90.0
			if vale and bateria and p in bateria.baterias and (bateria.conectada(p) or bateria.recien_puesta(p)):
				vale = false
			_letrero.poner("horquilla", "LEVANTAR" if vale else "", punto - Vector2(0, p.alto_para_apilar() + 46.0 if vale else 0.0))
		else:
			var de_bateria: bool = bateria != null and bateria.lleva() == l
			var vale: bool = bateria.donde(punto) != Vector2.INF if de_bateria else _aqui_se_deja(punto, l)
			if para_juntar():
				_letrero.poner("horquilla", "LEVANTAR", Vector2(punto.x, traspaleta.parte_mas_alta() - 40.0))
				return
			_letrero.poner("bajar", "BAJAR" if vale and traspaleta.vel.length() < 90.0 else "", Vector2(punto.x, traspaleta.parte_mas_alta() - 40.0))


## Un sitio donde el palet hace falta: en el camión, en lo marcado o en los flejes.
func _aqui_se_deja(punto: Vector2, l: Palet) -> bool:
	if l.tipo.placa:
		var s := _destino_placa(punto, l)
		return s in huecos or s in baches
	var d := _destino(punto, l)
	return not d.is_empty() and (d.has("flejes") or (d.zona >= 0 if descarga else d.casilla.x >= 0)) and not _se_cae(d.pila, l) and not _aplasta(d.pila, l)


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
	var apartados := [0.0, 24.0, -24.0, 44.0, -44.0]
	if a_pie():  # por él nunca queda: busca hueco en toda la sala
		for lejos in range(60, 400, 14):
			apartados.append_array([float(lejos), -float(lejos)])
	for aparta: float in apartados:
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
	elif _letrero.visible and _flecha.position.distance_to(_letrero.position) < 130.0:
		_flecha.visible = false  # el letrero ya está encima de lo mismo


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
	_poner_agujeros_salas()
	_marcar_puesto(FLEJES)
	_marcar_puesto(FILM)
	_texto_suelo("FILM", FILM + Vector2(0, 42))
	_texto_suelo("FLEJES", FLEJES + Vector2(0, 56))
	_texto_suelo("PLACAS", ESTANTE + Vector2(0, 66))


## Los de los pasillos de los almacenes pequeño y mediano, que son de la nave y no del pedido.
func _poner_agujeros_salas() -> void:
	for sala_de_agujero: int in Nave.AGUJEROS:
		for p: Vector2 in Nave.AGUJEROS[sala_de_agujero]:
			var sitio := Nave.punto(sala_de_agujero, p)
			if Guardado.leer("arreglados").any(func(a: Array) -> bool: return Vector2(a[0], a[1]).distance_to(sitio) < 2):
				add_child(_sprite(load(PARCHE), sitio))
			else:
				agujeros_salas.append(sitio)
				_poner_agujero("hueco", sitio)


func factor_suelo(p: Vector2) -> float:
	return Ajustes.VELOCIDAD_HUECO if agujeros_salas.any(func(h: Vector2) -> bool: return _pisa(p, h)) else super(p)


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
		p.fleje += delta / (Ajustes.SEGUNDOS_ENFLEJADORA if _enflejadora else Ajustes.SEGUNDOS_PRECINTO) * (Ajustes.A_PIE_AYUDA if _a_mano == FLEJES else 1.0)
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
		p.fleje += delta / (Ajustes.SEGUNDOS_RETRACTILADORA if _retractiladora else Ajustes.SEGUNDOS_FILM) * (Ajustes.A_PIE_AYUDA if _a_mano == FILM else 1.0)
		_ensenar_barra(_barra_film, p.position - Vector2(-16, p.alto_carga() + 24), p.fleje, "rollo_film", 0.32)
		if p.fleje >= 1.0:
			p.precintar(true)
			p.fleje = 0.0
			film -= 1
			_contar(_txt_film, film)
			_barra_film.visible = false
			Sonido.sonar("palet_colocado")


## El bache o el hueco que Alex tiene al alcance, a pie y con las herramientas. Nunca es obligatorio.
func _para_arreglar() -> Vector2:
	if not _herramientas or not a_pie():
		return Vector2.INF
	var mejor := Vector2.INF
	for h: Vector2 in huecos + baches + agujeros_salas:
		var d := (h - traspaleta.position).abs()
		if d.x < 76 and d.y < 50 and not _tapado(h) and h.distance_to(traspaleta.position) < mejor.distance_to(traspaleta.position):
			mejor = h
	return mejor


func _arreglar(sitio: Vector2) -> void:
	baches.erase(sitio)
	huecos.erase(sitio)
	agujeros_salas.erase(sitio)
	Guardado.sumar("arreglos", -1)
	_herramientas = Guardado.leer("arreglos") > 0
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
	if descarga or not tiene_toro or Averia.hecha(pedido, semilla) or Averia.toca(pedido, semilla) != "hidraulico":
		return
	var entre: Array = Ajustes.AVERIA_TORO_SEGUNDOS
	_falla = 6.0 if Probar.averia() != "" or Averia.pendiente(pedido, semilla) else lerpf(entre[0], entre[1], Pedido._dado(semilla, 9).randf())


func _mover_averia(delta: float) -> void:
	if not con_toro:
		return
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
	if a_pie():
		return
	if con_toro and _fallando and -_falla > Ajustes.AVERIA_AVISO and traspaleta.palet == null and palet_en(traspaleta.punto_horquilla()):
		_averiar()
		return
	_usar_horquilla()


func _pulsar_subir() -> void:
	if a_pie() or traspaleta.palet == null or para_juntar():
		_pulsar_accion()


func _pulsar_bajar() -> void:
	if not a_pie() and traspaleta.palet:
		traspaleta.usar_horquilla(false)


## La batería del toro no se levanta si está enchufada.
func _usar_horquilla() -> void:
	var p: Palet = null if traspaleta.palet else palet_en(traspaleta.punto_horquilla())
	if bateria == null or p not in bateria.baterias:
		traspaleta.usar_horquilla()
		return
	var encajada := bateria.cambio.encajada
	if traspaleta.recta() and bateria.levantar(p):
		traspaleta.usar_horquilla()
		if traspaleta.palet != p:
			bateria.cambio.encajada = encajada


func _tiempo_parado() -> bool:
	return _explica.texto != "" or por_estrenar() or (bateria != null and sala == Nave.MAQUINAS and bateria.cambio.en_marcha()) or (en_casa() and not Guardado.leer("sala_vista"))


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
		if not suelto:
			NaveGuardada.guardar(self)
	_ver_perdido -= delta
	_ver_aviso_pie -= delta
	if _ver_aviso_pie <= 0.0:
		_aviso_pie = ""
	_parada = _parada + delta if traspaleta.vel.length() < 5.0 else 0.0
	if bateria:
		bateria.tic(delta)
	if a_pie():
		_trabajar_a_pie()
	if con_toro and not suelto and traspaleta.vel.length() > 5.0:
		Bateria.gastar(delta)
	if maquina == "electrica" and traspaleta.vel.length() > 5.0:
		Electrica.gastar(delta)
	elif _enchufada() and not suelto:
		Electrica.cargar(delta)
	if _aviso_nuevo == "":
		_explica.tic(delta)
	if _explica.texto == "":
		_mover_averia(delta)
	_pisar_placas()
	_barra.visible = false
	_barra_film.visible = false
	_precintar(delta)
	var espera := bateria != null and sala == Nave.MAQUINAS and bateria.cambio.en_marcha()  # cambiando la batería, los demás esperan. Una explicación no los para: faltarían palets
	if cinta and not espera:
		cinta.tic(delta)
	if camiones and not espera:
		camiones.tic(delta)
		if camiones.lleno and estado == Estado.JUGANDO:
			_mirar_si_se_llena(delta)
	if _arreglando != Vector2.INF:
		if _para_arreglar() != _arreglando:
			_arreglando = Vector2.INF
		else:
			var avance: float = _obra.get(_arreglando, 0.0) + delta / Ajustes.SEGUNDOS_CEMENTO
			_obra[_arreglando] = avance
			_ensenar_barra(_barra, _arreglando - Vector2(-16, 62), avance, "caja_herramientas", 0.45)
			if avance >= 1.0:
				_arreglar(_arreglando)
				_arreglando = Vector2.INF
				_barra.visible = false
	_ver_botones()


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
	if en == Nave.MAQUINAS and bateria and bateria.estorba(r, ignorar):
		return false
	for id: String in _ocupan:
		if _ocupan[id].any(func(o: Rect2) -> bool: return o.intersects(r)):
			if bateria == null or _aparcadas[id] != bateria.toro() or r.size.x != Palet.HUELLA.x or not bateria.deja_entrar(r):
				return false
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


## Dentro del camión: ni el mástil se mete en los palets ni lo que lleva atraviesa uno.
func topa(t: Traspaleta, punto: Vector2) -> bool:
	if sala != Nave.MUELLE or punto.y > CAMION.end.y:
		return false
	var carga := Rect2(punto - Palet.HUELLA / 2, Palet.HUELLA).grow(-4)
	var no_sube := t.palet != null and not t.palet.tipo.placa and _destino(punto, t.palet).is_empty()
	return palets.any(func(p: Palet) -> bool:
		if t.lleva(p):
			return false
		var h := p.huella()
		var delante: bool = h.position.x < punto.x + MASTIL and h.end.x > punto.x - MASTIL and p.position.y < t.position.y
		return (delante and punto.y < p.position.y - SE_PASA) or (no_sube and h.intersects(carga)))


func en_camion(t: Traspaleta) -> bool:
	return t.dir == Vector2i.UP and t.punto_horquilla().y < CAMION.end.y + 10 and _puerta_en(t.position.x, CAMION_MITAD_PUERTA) >= 0


## Coge siempre el de arriba de la pila. Si no hay palet, una placa.
func palet_en(punto: Vector2) -> Palet:
	if bateria and sala == Nave.MAQUINAS:
		var b := bateria.en(punto)
		if b:
			return b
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
	if p.tipo == Bateria.TIPO:
		return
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
		if bateria and sala == Nave.MAQUINAS:
			objetivos.assign([Bateria.sitio(0), Bateria.sitio(1)])
		elif t.palet == null:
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
	if p.tipo == Bateria.TIPO:
		return traspaleta.recta() and bateria.donde(traspaleta.punto_horquilla()) != Vector2.INF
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
	if p.tipo == Bateria.TIPO:
		bateria.soltar(p, traspaleta.punto_horquilla())
		return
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
	if bateria:
		bateria.alumbrar()
	if p == null or p.tipo == Bateria.TIPO:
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
	var con_que := "el toro" if tiene_toro else ("la traspaleta eléctrica" if maquina == "electrica" else "la traspaleta")
	var texto := "OBJETIVO: con %s, mete los %d palets en el camión." % [con_que, tipos.size()]
	if descarga:
		texto = "OBJETIVO: con %s, saca los %d palets\ny déjalos en los sitios marcados." % [con_que, tipos.size()]
	if camiones:
		texto = _objetivo_muelle()
	elif tiene_toro and descarga:
		texto += " Hay %d: apila." % _zonas.size()
	elif tiene_toro:
		texto += "\nLlena desde el fondo y apila de dos en dos. Los grises, abajo.\nEncima de una torre no se puede poner nada."
	elif not descarga:
		texto += "\nEmpieza por el fondo. Después, a la carretera."
	if cinta:
		texto = "OBJETIVO: con %s, mete en el camión las %d neveras que trae la cinta." % [con_que, tipos.size()]
		texto += "\nSi la cinta se llena, la primera se cae y se pierde."
		if tiene_toro:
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
	if _aviso_pie != "":
		return [_aviso_pie, Vector2.ZERO]
	if por_estrenar():
		return _que_toca_a_pie()
	if con_toro and _fallando and (-_falla < Ajustes.AVERIA_AVISO or fmod(-_falla, 6.0) < 2.0):
		return ["LA HORQUILLA HACE UN RUIDO RARO...", Vector2.ZERO]
	if not descarga and sala == Nave.MUELLE and _explica.texto == "" and tiempo_total - tiempo < Ajustes.AVISO_MATERIAL and _ver_perdido <= 0.0:  # explicando, el tiempo no corre
		return [_aviso_material(), Vector2.ZERO]
	if camiones and camiones.aviso != "" and _ver_perdido <= 0.0:
		return [camiones.aviso, Vector2.ZERO]
	if _ver_perdido > 0.0:
		return ["¡%s! NO SALE OTRA VEZ NI SE COBRA" % ("NEVERA PERDIDA" if cinta else "PALET PERDIDO"), Vector2.ZERO]
	if a_pie():
		return _que_toca_a_pie()
	if bateria and bateria.que_toca():
		return bateria.que_toca()
	if con_toro and Bateria.avisa() and sala == Nave.MAQUINAS and traspaleta.palet == null:
		if traspaleta.position.distance_to(Bateria.sitio_toro()) < Bateria.DEL_TORO and traspaleta.dir == Vector2i.UP:
			return [_con_boton("montar", "PARA BAJARTE Y CAMBIAR LA BATERÍA"), Vector2.ZERO]
		return ["PON EL TORO EN SU RECUADRO, MIRANDO HACIA ARRIBA", Bateria.sitio_toro() - Vector2(0, 60)]
	var nueva := _por_probar()
	if nueva != "" and traspaleta.palet == null and palets_cargados() == 0:
		return [("TOCA BAJARSE" if Ui.tactil else _con_boton("montar", "PARA BAJARTE")) + " Y VE A LA SALA DE MÁQUINAS A POR " + NOMBRES[nueva], _aparcadas[nueva].position - Vector2(0, 100)]
	if con_toro and traspaleta.palet == null and Bateria.avisa() and (Bateria.queda() <= 0.0 or fmod(tiempo, 12.0) < 4.0):
		return ["TORO SIN BATERÍA: LLÉVALO A CAMBIARLA" if Bateria.queda() <= 0.0 else "QUEDA POCA BATERÍA: LLEVA EL TORO A CAMBIARLA", Bateria.sitio_toro() - Vector2(0, 60)]
	if maquina == "electrica" and traspaleta.palet == null and Electrica.avisa() and (Electrica.queda() <= 0.0 or fmod(tiempo, 12.0) < 4.0):
		return ["SIN BATERÍA: DÉJALA CARGANDO Y COGE LA OTRA" if Electrica.queda() <= 0.0 else "QUEDA POCA BATERÍA: DÉJALA CARGANDO EN SU PLAZA", _plaza("electrica") - Vector2(0, 90)]
	var llevado := traspaleta.palet
	var delante: Palet = null if llevado else palet_en(traspaleta.punto_horquilla())
	if (traspaleta is ToroBarato or traspaleta is TraspaletaTimon) and traspaleta.sin_sitio > 0.5:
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
			return [_con_bajar("PARA DEJARLO"), Vector2.ZERO]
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
			return [_con_bajar("PARA APARTARLO AQUÍ"), Vector2.ZERO]
		if d.is_empty() and Nave.tapa_paso(Rect2(traspaleta.punto_horquilla() - Palet.HUELLA / 2, Palet.HUELLA)):
			return ["AQUÍ NO: TAPARÍA EL PASO", Vector2.ZERO]
		if avisa:
			donde = _zona_para(llevado) if descarga else _hueco_camion_para(llevado)
		if not d.is_empty() and (d.zona >= 0 or d.casilla.x >= 0 or not d.pila.is_empty()):
			if avisa and (_se_cae(d.pila, llevado) or _aplasta(d.pila, llevado)):
				return ["AHÍ SE CAE: BUSCA OTRO SITIO", donde]
			if d.zona >= 0 if descarga else d.casilla.x >= 0:
				return [_con_bajar("PARA DEJARLO"), Vector2.ZERO]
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
	if p == null and _con_palet() != "":
		return ["FALTA EL PALET QUE LLEVA " + NOMBRES[_con_palet()], _aparcadas[_con_palet()].position - Vector2(0, 100)]
	if p == null and camiones and not descarga:
		return ["ESPERA AL SIGUIENTE CAMIÓN", Vector2.ZERO]
	if p == null and cinta:
		return ["ESPERA A LA SIGUIENTE NEVERA", Vector2.ZERO]
	if p == null:
		return ["", Vector2.ZERO]
	return [("SACA %s DEL CAMIÓN" if p.casilla.x >= 0 else "VE A POR %s") % _que_es().replace("EL ", "UN ").replace("LA ", "UNA ") + ("" if camiones == null else (" %d" % (p.puerta + 1) if p.casilla.x >= 0 else " DEL %d" % (p.destino + 1))),
		p.position - Vector2(0, (p.apoyo + p.alto_para_apilar()) * p.scale.y + 40)]


## "PULSA E..." o "TOCA BAJAR...".
func _con_boton(accion: String, para: String) -> String:
	if Ui.tactil:
		return ("TOCA EL BOTÓN " if accion == "usar" else "TOCA %s " % _btn_montar.get_child(0).text) + para
	return "PULSA %s " % Mando.tecla(accion) + para


## Una máquina comprada que aún no ha llevado nunca, o "". Con el ágil, el otro toro ya no hace falta.
func _por_probar() -> String:
	for id: String in ["toro_agil", "toro", "electrica"]:
		if _aparcadas.has(id) and not (id == "toro" and Partida.toro_agil()) and "usa_" + id not in Guardado.leer("explicado"):
			return id
	return ""


func _estrenada(id: String) -> void:
	var cual := "usa_" + id
	if not suelto and cual not in Guardado.leer("explicado"):
		Guardado.escribir("explicado", Guardado.leer("explicado") + [cual], false)


## Una parada que lleva un palet, o "".
func _con_palet() -> String:
	for id: String in _aparcadas:
		if _aparcadas[id].palet and not _aparcadas[id].palet.tipo.placa:
			return id
	return ""


## Andando: lo que tiene cerca o a por qué máquina ir.
func _que_toca_a_pie() -> Array:
	if _aparcadas.is_empty():
		return ["", Vector2.ZERO]  # aún se está montando la nave
	var de_bateria: Array = bateria.que_toca() if bateria else []
	var que := _para_usar()
	if bateria and bateria.aviso != "" and de_bateria:
		return de_bateria
	if que:
		return [_con_boton("usar", que.texto), de_bateria[1] if de_bateria else Vector2.ZERO]
	if _a_mano != Vector2.INF or _arreglando != Vector2.INF:
		return ["NO TE MUEVAS HASTA ACABAR", Vector2.ZERO]
	var id := _para_montar()
	if de_bateria and (id == "" or _aparcadas[id] == bateria.toro()):
		return de_bateria
	if id != "":
		return [_con_boton("montar", "PARA COGER " + NOMBRES[id]), Vector2.ZERO]
	id = _por_probar()
	if id == "" and siguiente_palet() == null:
		id = _con_palet()
	if id == "":
		id = Guardado.leer("maquina")
	if not _aparcadas.has(id):
		id = "traspaleta"
	var arriba: Vector2 = _aparcadas[id].position - Vector2(0, 100)
	if Nave.sala_de(arriba) == Nave.MAQUINAS and sala != Nave.MAQUINAS:
		return ["VE A LA SALA DE MÁQUINAS, A LA DERECHA, A POR " + NOMBRES[id] if sala == Nave.MUELLE else "VE A LA SALA DE MÁQUINAS A POR " + NOMBRES[id], arriba]
	return ["COGE " + NOMBRES[id], arriba]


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
		return [_con_bajar("PARA DEJARLA"), Vector2.ZERO]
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
	_apuntar_tiempo(true)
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
	if not suelto:
		NaveGuardada.guardar(self)
	var c := Pausa.cuadro(self, _interfaz, _continuar, [], cinta != null or (camiones != null and camiones.lleno), suelto)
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


## El toro ya anda con la otra batería: lo que se gana, y a seguir.
func bateria_cambiada(c: CambioBateria, carga: float, cargando: bool) -> void:
	var antes := estado
	estado = Estado.PAUSA
	_soltar_dedos()
	Sonido.sonar("record")
	var estrellas := c.estrellas()
	Tiempos.anotar("CAMBIAR LA BATERÍA", c.tiempo, 0.0, true, 0, c.maquina)
	var filas := [["Tiempo", "%.1f s" % c.tiempo, "icono_tiempo"], ["Fallos", str(c.fallos), "icono_caja_rota"]]
	var titulo := "¡BATERÍA CAMBIADA!"
	Guardado.escribir("bateria_jugada", true, false)
	if suelto:
		var record: float = Guardado.leer("record_bateria")
		if record == 0.0 or c.tiempo < record:
			titulo = "¡NUEVO RÉCORD!"
			record = snappedf(c.tiempo, 0.1)
			Guardado.escribir("record_bateria", record, false)
		filas.append(["Récord", "%.1f s" % record, "icono_trofeo"])
	else:
		Guardado.escribir("bateria", carga, false)
		if not Cortos.activo:  # ya se ha hecho en la sala de máquinas: cuenta como la de esta ronda
			Cortos.anotar("bateria")
		Guardado.escribir("bateria_explicada", true, false)
		Guardado.escribir("bateria_cargando", cargando, false)
		Guardado.escribir("bateria_dura", Ajustes.BATERIA_PREMIO if estrellas == 3 else 1.0, false)
		Guardado.sumar("meritos", Ajustes.BATERIA_MERITOS)
		Partida.apuntar("Batería cambiada", Ajustes.BATERIA_EUROS[estrellas])
		filas.append(["Al cobrar", "+" + Ui.euros(Ajustes.BATERIA_EUROS[estrellas]), "icono_moneda"])
		filas.append(["Méritos", "+%d" % Ajustes.BATERIA_MERITOS, "icono_trofeo"])
		if estrellas == 3:
			filas.append(["La batería durará", "un 50 % más", "bateria_verde"])
		if trabajo == "bateria":
			NaveGuardada.borrar()
	Guardado.guardar()
	_hablando = true
	await get_tree().create_timer(0.8).timeout
	var frase: Dictionary = Bateria.FRASE_BIEN if estrellas == 3 else (Bateria.FRASE_CHISPAZO if c.chispazos else {})
	if frase and not Partida.propio():
		var d := Dialogo.new([frase])
		_interfaz.add_child(d)
		await d.terminado
		d.queue_free()
	_hablando = false
	if trabajo == "bateria":
		_fin_de_partida()
		estado = Estado.FIN
	_panel = Ui.cuadro(_interfaz, titulo, filas, _botones_bateria(func() -> void:
		_panel.queue_free()
		estado = antes), estrellas, false)


func _botones_bateria(seguir: Callable) -> Array:
	return Probar.al_pausar([["SEGUIR", seguir]])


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
			_herramientas = Guardado.leer("arreglos") > 0
		"fleje":
			flejes += Ajustes.PAQUETE.fleje[1]
			_contar(_txt_flejes, flejes)
		"film":
			film += Ajustes.PAQUETE.film[1]
			if _txt_film:
				_contar(_txt_film, film)


func _fin_de_partida() -> void:
	_btn_girar.visible = false
	_btn_montar.visible = false
	_btn_usar.visible = false
	_borde.marcar(null)
	super()
	_barra.visible = false
	_btn_info.visible = false
	if _flecha_lleno:
		_flecha_lleno.visible = false


func _poner_dedo(dedo: int, pos: Vector2) -> void:
	if _btn_girar.visible and _btn_girar.get_global_rect().has_point(pos):
		_girar_palet()
		return
	if _btn_montar.visible and _btn_montar.get_global_rect().has_point(pos):
		if a_pie():
			_montarse()
		else:
			_bajarse()
		return
	if _btn_usar.visible and _btn_usar.get_global_rect().has_point(pos):
		_usar()
		return
	if not (_btn_info.visible and _btn_info.get_global_rect().has_point(pos)):
		super(dedo, pos)


## Lo que ha tardado, para ajustar los tiempos.
func _apuntar_tiempo(bien: bool) -> void:
	var que: String = {"descargar": "DESCARGAR AL ALMACÉN", "traer": "DESCARGAR LOS DE VUELTA", "guardar": "GUARDAR EN ESTANTERÍAS", "preparar": "PREPARAR UN PEDIDO"}.get(trabajo, "DESCARGAR" if descarga else "CARGAR")
	if camiones:
		que = "MUELLE LLENO" if camiones.lleno else "DOS CAMIONES"
	elif cinta:
		que = "CARGAR NEVERAS"
	Tiempos.anotar(que, tiempo_total - tiempo, tiempo_total, bien, por_cargar(), maquina)


func _perder() -> void:
	_apuntar_tiempo(false)
	NaveGuardada.borrar()
	super()


func _seguir() -> void:
	Partida.continuar(get_tree())

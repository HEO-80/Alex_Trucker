class_name Bateria
extends Node2D
## La batería del toro. Se cambia en la sala de máquinas, con cualquier otra máquina y maniobrando
## como con un palet: se deja el toro en su recuadro, se apaga, se abre la puerta, se desenchufa, se
## saca la gastada, se deja en su sitio y se enchufa; y lo mismo al revés con la cargada. Una luz
## verde dice cuándo se puede levantar o dejar, y entonces se coloca sola. Las reglas están en cambio_bateria.gd y el nivel es pantalla_1.gd.

const Nivel := preload("res://scripts/pantalla_1.gd")
const TIPO: TipoPalet = preload("res://datos/placas/bateria.tres")
## Dónde se deja el toro, mirando arriba, y los dos sitios debajo de los cargadores. En px de la imagen
const TORO := Vector2(840, 520)
const SITIOS: Array[Vector2] = [Vector2(755, 348), Vector2(980, 348)]
const HUECO := Vector2(18, -8)  ## Del centro del toro a la batería encajada. Se entra por la derecha
const FONDO := 18.0  ## Lo que se puede pasar de largo antes de chocar
const ANCHO := 26.0  ## Lo que puede ir torcida al entrar
const DEL_TORO := 60.0  ## Dejándolo así de cerca, queda en su recuadro
const SIN_CABLE := 0.868  ## Hasta aquí, el dibujo sin el cable que cuelga
const EXPLICA := {
	"chispazo": "¡CHISPAZO! ESTABA ENCHUFADA. 5 SEGUNDOS PERDIDOS",
	"chispazo_llave": "¡CHISPAZO! EL TORO ESTABA ENCENDIDO. 5 SEGUNDOS PERDIDOS",
	"roja": "SE APAGA: LA BATERÍA ESTÁ SIN CARGA",
	"sin_enchufar": "NO ARRANCA: LA BATERÍA NO ESTÁ ENCHUFADA",
	"puerta": "CIERRA ANTES LA PUERTA",
	"sin_cargar": "LA GASTADA SE QUEDA SIN ENCHUFAR: LA PRÓXIMA VEZ NO HABRÁ NINGUNA CARGADA",
}
const FRASE_BIEN := {"nombre": "JEFE", "cara": "jefe_cara_sonriente", "texto": "Mira tú, si al final sirves para algo."}
const FRASE_CHISPAZO := {"nombre": "JEFE", "cara": "jefe_cara_furioso", "tipo": "grito", "texto": "¡La llave, alma de cántaro! ¡Primero la llave!"}

var nivel: Nivel
var cambio := CambioBateria.new()
var baterias: Array[Palet] = []  ## La del toro y la de repuesto
var aviso := ""

var _ver_aviso := 0.0
var _chispas: Sprite2D
var _ver_chispas := 0.0
var _enchufe: Sprite2D  # el del toro
var _llave: Sprite2D
var _luz := Polygon2D.new()  # por encima del toro, para que se vea


# --- Lo que queda ------------------------------------------------------------

static func queda() -> float:
	return Guardado.leer("bateria")


static func avisa() -> bool:
	return queda() <= Ajustes.BATERIA_AVISO


## Lo que se gasta moviéndose. Con tres estrellas en el último cambio, menos.
static func gastar(delta: float) -> void:
	Guardado.escribir("bateria", maxf(0.0, queda() - delta / Ajustes.BATERIA_DURA / float(Guardado.leer("bateria_dura"))), false)


# --- En la sala --------------------------------------------------------------

static func sitio_toro() -> Vector2:
	return Nave.punto(Nave.MAQUINAS, TORO)


static func sitio(i: int) -> Vector2:
	return Nave.punto(Nave.MAQUINAS, SITIOS[i])


static func dentro() -> Vector2:
	return sitio_toro() + HUECO


func _init(p_nivel: Nivel) -> void:
	nivel = p_nivel


## La gastada va en el toro. La de repuesto está cargada si la última vez se dejó enchufada.
func montar() -> void:
	for i in 2:
		var p := Palet.crear(TIPO, dentro() if i == 0 else sitio(0))
		baterias.append(p)
		nivel._mundo.add_child(p)
		p._base.offset = Vector2(5, -TIPO.textura.get_height() / 2.0 + 34)
		var unido := _poner(p, "nave_enchufes", Vector2(24, -34))
		p.set_meta("unido", unido)
		p.set_meta("enchufada", i == 1 and bool(Guardado.leer("bateria_cargando")))
		p.set_meta("carga", 0.0 if i == 0 else float(Guardado.leer("bateria_cargando")))
	_enchufe = _poner(nivel, "nave_enchufes", dentro() + Vector2(44, -22))
	_llave = _poner(nivel, "nave_llave", sitio_toro() + Vector2(-50, -20))
	_chispas = _poner(nivel, "nave_chispas", Vector2.ZERO)
	_luz.z_index = 10
	nivel.add_child(_luz)
	cambio.fallo.connect(_al_fallar)
	_dibujar()


func _poner(padre: Node, imagen: String, donde: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % imagen)
	s.scale = Palet.MEDIA_ESCALA
	s.position = donde
	if padre == nivel:
		s.z_index = 11
	padre.add_child(s)
	return s


## El toro parado en su recuadro, o null.
func toro() -> Traspaleta:
	for id: String in ["toro", "toro_agil"]:
		var t: Traspaleta = nivel._aparcadas.get(id)
		if t and t.dir == Vector2i.UP and t.position.distance_to(sitio_toro()) < 2.0:
			return t
	return null


## Al bajarse cerca del recuadro y mirando arriba, el toro queda en su sitio.
func colocar(t: Traspaleta) -> void:
	if t is Toro and t.palet == null and t.dir == Vector2i.UP and t.position.distance_to(sitio_toro()) < DEL_TORO and toro() == null and t._cabe_en(sitio_toro(), t.dir):
		t.position = sitio_toro()


## Hay algo que cambiar, o ya se está en ello.
func toca() -> bool:
	return toro() != null and (cambio.en_marcha() or nivel.trabajo == "bateria" or avisa())


## Por qué no se puede llevar ese toro, o nada.
func impide(t: Traspaleta) -> String:
	return "" if t != toro() or cambio.listo() else "EL TORO ESTÁ A MEDIAS: ACABA DE CAMBIAR LA BATERÍA"


func lleva() -> Palet:
	return nivel.traspaleta.palet if nivel.traspaleta.palet in baterias else null


## La que está en el toro, encajada o no.
func la_de_dentro() -> Palet:
	for p in baterias:
		if not en_maquina(p) and p.position.distance_to(dentro()) < 4:
			return p
	return null


func en_maquina(p: Palet) -> bool:
	return nivel.traspaleta.lleva(p) or nivel._aparcadas.values().any(func(m: Traspaleta) -> bool: return m.lleva(p))


func en_sitio(i: int) -> Palet:
	for p in baterias:
		if not en_maquina(p) and p.position.distance_to(sitio(i)) < 4:
			return p
	return null


func _cargada(p: Palet) -> bool:
	return p.get_meta("carga") >= 1.0


# --- Con la máquina ----------------------------------------------------------

## La que queda en la horquilla. La del toro, solo con la puerta abierta.
func en(punto: Vector2) -> Palet:
	for p in baterias:
		var d := (p.position - punto).abs()
		if d.x < Ajustes.BATERIA_COGE.x and d.y < Ajustes.BATERIA_COGE.y and not en_maquina(p) and (p != la_de_dentro() or cambio.puerta):
			return p
	return null


## Si se puede levantar. Enchufada, salta un chispazo.
func levantar(p: Palet) -> bool:
	if p == la_de_dentro():
		return cambio.levantar()
	if p.get_meta("enchufada"):
		cambio.tirar_del_cable()
		return false
	return true


## Dónde quedaría: en un sitio de los cargadores o encajada en el toro. Si no, INF.
func donde(punto: Vector2) -> Vector2:
	for i in 2:
		var d := (sitio(i) - punto).abs()
		if d.x < 42 and d.y < 30:
			return sitio(i) if en_sitio(i) == null else Vector2.INF
	var falta := (punto - dentro()).abs()
	if cambio.puerta and toro() and la_de_dentro() == null and falta.x < Ajustes.BATERIA_ENCAJA.x and falta.y < Ajustes.BATERIA_ENCAJA.y:
		return dentro()
	return Vector2.INF


func conectada(p: Palet) -> bool:
	return cambio.enchufada if p == la_de_dentro() else p.get_meta("enchufada")


## La cargada, ya en el toro: no hay que volver a sacarla.
func recien_puesta(p: Palet) -> bool:
	return p == la_de_dentro() and cambio.encajada and cambio.carga > Ajustes.BATERIA_AVISO


## La luz: verde donde se puede levantar o dejar ya, y roja si al levantarla saltaría un chispazo.
func alumbrar() -> void:
	var t := nivel.traspaleta
	var punto := t.punto_horquilla()
	var va := Vector2.INF
	var bien := true
	if nivel.sala == Nave.MAQUINAS and not nivel.a_pie() and t.recta():
		if lleva():
			va = donde(punto)
		elif t.palet == null:
			var p := en(punto)
			if p and not recien_puesta(p):
				va = p.position
				bien = not conectada(p)
	var habia := _luz.visible and _luz.color.g > _luz.color.r
	_luz.visible = va != Vector2.INF
	if not _luz.visible:
		return
	var r := Rect2(va - Palet.HUELLA / 2, Palet.HUELLA).grow(4)
	_luz.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	_luz.color = Color(Ui.VERDE if bien else Ui.ROJO, 0.55 + 0.2 * sin(Time.get_ticks_msec() / 150.0))
	if bien and not habia:
		Sonido.sonar("palet_suelto", -14)


func soltar(p: Palet, punto: Vector2) -> void:
	cambio.con(nivel.maquina)
	p.position = Vector2.INF  # que no se estorbe a sí misma
	p.position = donde(punto)
	p.rotation = 0.0
	p.levantar(0)
	if p == la_de_dentro():
		cambio.encajar(p.get_meta("carga"))
		Sonido.sonar("palet_colocado")
	else:
		Sonido.sonar("palet_suelto")
	_dibujar()


## Las que están en los cargadores estorban como un palet.
func estorba(r: Rect2, ignorar: Array[Palet]) -> bool:
	return baterias.any(func(p: Palet) -> bool:
		return p not in ignorar and p != la_de_dentro() and not en_maquina(p) and p.huella().grow(-3).intersects(r))


## Con la puerta abierta, la batería entra en el toro por la derecha.
func deja_entrar(r: Rect2) -> bool:
	var c := r.get_center() - dentro()
	return lleva() != null and cambio.puerta and la_de_dentro() == null and absf(c.y) < ANCHO and c.x > -FONDO


# --- A pie -------------------------------------------------------------------

## Lo que puede hacer Alex donde está: {texto, icono, nodo, hacer}. Vacío si nada.
func para_usar(p: Vector2) -> Dictionary:
	for i in 2:
		var b := en_sitio(i)
		var d := (p - sitio(i)).abs()
		if b and d.x < 66 and d.y < 52:
			var puesta: bool = b.get_meta("enchufada")
			if puesta and not cambio.en_marcha():
				return {}
			return {"verbo": "DESENCHUFAR" if puesta else "ENCHUFAR", "donde": sitio(i) - Vector2(0, 66), "texto": "PARA DESENCHUFARLA DEL CARGADOR" if puesta else "PARA ENCHUFARLA AL CARGADOR", "icono": "nave_enchufes", "nodo": b, "hacer": _enchufar.bind(b, not puesta)}
	var t := toro()
	if t == null or not toca():
		return {}
	var d := p - sitio_toro()
	if d.x > 34 and d.x < 96 and absf(d.y) < 62:
		var que := cambio.toca_lado()
		if que == "":
			return {}
		var texto: String = {"abrir": "PARA ABRIR LA PUERTA", "desenchufar": "PARA DESENCHUFAR LA BATERÍA", "enchufar": "PARA ENCHUFAR LA BATERÍA", "cerrar": "PARA CERRAR LA PUERTA"}[que]
		return {"verbo": que.to_upper(), "donde": dentro() + Vector2(54, -66), "texto": texto, "icono": "nave_enchufes" if "enchufar" in que else "icono_brazo", "nodo": t, "hacer": _lado}
	if d.x > -86 and d.x <= 34 and absf(d.y) < 92:
		return {"verbo": "APAGAR" if cambio.llave else "ENCENDER", "donde": sitio_toro() - Vector2(10, 140), "texto": "PARA APAGAR EL TORO" if cambio.llave else "PARA ENCENDER EL TORO", "icono": "nave_llave", "nodo": t, "hacer": _cabina}
	return {}


func _enchufar(p: Palet, si: bool) -> void:
	p.set_meta("enchufada", si)
	if not cambio.en_marcha() and not nivel.suelto:
		Guardado.escribir("bateria_cargando", si, false)  # la de repuesto, más tarde
	Sonido.sonar("palet_colocado", -8)
	_dibujar()


## Al empezar: lo que le queda a la que lleva puesta.
func _empezar() -> void:
	if not cambio.empezado:
		var suya := la_de_dentro()
		suya.set_meta("carga", 0.0 if nivel.trabajo == "bateria" else queda())
		cambio.carga = suya.get_meta("carga")


func _lado() -> void:
	_empezar()
	cambio.tocar_lado()
	Sonido.sonar("palet_colocado", -8)
	_dibujar()


func _cabina() -> void:
	_empezar()
	cambio.tocar_llave()
	Sonido.sonar("palet_suelto", -10)
	_dibujar()
	if cambio.hecho:
		_acabar()


## La de repuesto que se ha dejado enchufada estará cargada la próxima vez.
func _acabar() -> void:
	var c := cambio
	var otra: Palet = baterias.filter(func(p: Palet) -> bool: return p != la_de_dentro())[0]
	var cargando: bool = otra.get_meta("enchufada")
	if not cargando:
		cambio._fallar("sin_cargar")
	cambio = CambioBateria.new()
	cambio.fallo.connect(_al_fallar)
	nivel.bateria_cambiada(c, la_de_dentro().get_meta("carga"), cargando)
	_dibujar()


# --- Cada paso ---------------------------------------------------------------

func tic(delta: float) -> void:
	_ver_aviso -= delta
	_ver_chispas -= delta
	if _ver_aviso <= 0:
		aviso = ""
	if cambio.en_marcha():
		cambio.tiempo += delta
	for p in baterias:
		if p.get_meta("enchufada") and not _cargada(p):
			p.set_meta("carga", minf(1.0, p.get_meta("carga") + delta / Ajustes.BATERIA_CARGA))
	_dibujar()


func _al_fallar(cual: String) -> void:
	aviso = EXPLICA["chispazo_llave" if cual == "chispazo" and cambio.llave else cual]
	_ver_aviso = 3.5
	if cual == "chispazo":
		_ver_chispas = 0.8
		var l := lleva()
		_chispas.position = (l.position if l else nivel.traspaleta.punto_horquilla()) - Vector2(0, 24)
		Sonido.sonar("cajas_rotas", -6)
	else:
		Sonido.sonar("frenada", -12)


func _dibujar() -> void:
	var suya := la_de_dentro()
	var en_su_sitio := toro() != null
	for p in baterias:
		var puesta: bool = p.get_meta("enchufada")
		var tex: Texture2D = load("res://assets/sprites/nave_bateria_%s.png" % ("verde" if _cargada(p) or (p == suya and p.get_meta("carga") > Ajustes.BATERIA_AVISO) else "roja"))
		p._base.texture = tex
		p.visible = p != suya or (en_su_sitio and cambio.puerta)
		var sin_cable := puesta or (p == suya and cambio.enchufada)
		p._base.region_enabled = sin_cable
		p._base.region_rect = Rect2(0, 0, tex.get_width() * SIN_CABLE, tex.get_height())
		p._base.offset.x = 5.0 - (tex.get_width() * (1.0 - SIN_CABLE) / 2 if sin_cable else 0.0)
		p.get_meta("unido").visible = puesta
	for m: Traspaleta in nivel._aparcadas.values():
		if m is Toro:
			m.puerta_abierta = m == toro() and cambio.puerta
			m._animar(0.0)
	_enchufe.visible = en_su_sitio and cambio.puerta and cambio.enchufada and suya != null
	_llave.visible = en_su_sitio and not cambio.llave
	_chispas.visible = _ver_chispas > 0.0


# --- Qué toca hacer ----------------------------------------------------------

## [texto, sitio que señala la flecha], o vacío si aquí no hay nada que hacer.
func que_toca() -> Array:
	if nivel.sala != Nave.MAQUINAS:
		return []
	if aviso != "":
		return [aviso, Vector2.ZERO]
	if not toca():
		return []
	var a_pie: bool = nivel.a_pie()
	var suya := la_de_dentro()
	var cabina := sitio_toro() + Vector2(-30, -130)
	var lado := dentro() + Vector2(34, -46)
	var c := cambio
	var l := lleva()
	var maquina := "" if a_pie else "BÁJATE Y "
	if l:
		if _cargada(l) and suya == null:
			return [nivel._con_bajar("PARA DEJARLA EN EL TORO") if donde(nivel.traspaleta.punto_horquilla()) == dentro() else "MÉTELA EN EL TORO POR LA DERECHA, HASTA LA LUZ VERDE", lado]
		for i in 2:
			if en_sitio(i) == null:
				return [nivel._con_bajar("PARA BAJARLA AQUÍ") if donde(nivel.traspaleta.punto_horquilla()) == sitio(i) else "DEJA LA BATERÍA EN EL SITIO LIBRE, BAJO EL CARGADOR", sitio(i) - Vector2(0, 50)]
	if not a_pie:
		var delante := en(nivel.traspaleta.punto_horquilla())
		if delante and not recien_puesta(delante):
			if conectada(delante):
				return ["BÁJATE Y APAGA EL TORO" if delante == suya and c.llave else "BÁJATE Y DESENCHUFA ANTES LA BATERÍA", Vector2.ZERO]
			return [_boton("PARA LEVANTARLA"), Vector2.ZERO]
	if c.llave:
		return [maquina + "APAGA EL TORO", cabina]
	if suya and c.carga <= Ajustes.BATERIA_AVISO:
		match c.toca_lado():
			"abrir":
				return [maquina + "ABRE LA PUERTA, POR LA DERECHA", lado]
			"desenchufar":
				return [maquina + "DESENCHUFA LA BATERÍA", lado]
			"cerrar":
				return [maquina + "ESTÁ SIN CARGA: CIERRA Y ABRE OTRA VEZ", lado]
		return ["COGE UNA MÁQUINA PARA SACAR LA BATERÍA" if a_pie else "SACA LA BATERÍA, POR LA DERECHA", _maquina() if a_pie else lado]
	if suya:
		match c.toca_lado():
			"enchufar":
				return [maquina + "ENCHUFA LA BATERÍA", lado]
			"cerrar", "desenchufar":
				return [maquina + "CIERRA LA PUERTA", lado]
		return [maquina + "ENCIENDE EL TORO", cabina]
	for i in 2:
		var b := en_sitio(i)
		if b and not _cargada(b) and not b.get_meta("enchufada"):
			return [maquina + "ENCHUFA LA GASTADA A SU CARGADOR", sitio(i) - Vector2(0, 50)]
	for i in 2:
		var b := en_sitio(i)
		if b and _cargada(b):
			if b.get_meta("enchufada"):
				return [maquina + "DESENCHUFA LA CARGADA, LA DE LA LUZ VERDE", sitio(i) - Vector2(0, 50)]
			return ["COGE UNA MÁQUINA PARA LLEVARLA" if a_pie else "LEVANTA LA CARGADA, LA DE LA LUZ VERDE", _maquina() if a_pie else sitio(i) - Vector2(0, 50)]
	return ["NINGUNA CARGADA: ESPERA A LA LUZ VERDE", Vector2.ZERO]


func _boton(para: String) -> String:
	return nivel._con_horquilla(para)


## La máquina más cercana que no sea el toro que se cambia.
func _maquina() -> Vector2:
	var mejor := Vector2.ZERO
	var cerca := INF
	for m: Traspaleta in nivel._aparcadas.values():
		var d := Nave.distancia(nivel.traspaleta.position, m.position)
		if m != toro() and d < cerca:
			cerca = d
			mejor = m.position - Vector2(0, 90)
	return mejor


# --- A medias ----------------------------------------------------------------

func guardar() -> Dictionary:
	return {"cambio": cambio.guardar(), "baterias": baterias.map(func(p: Palet) -> Dictionary:
		var quien := nivel.maquina if nivel.traspaleta.lleva(p) else ""
		for id: String in nivel._aparcadas:
			if nivel._aparcadas[id].lleva(p):
				quien = id
		return {"pos": [p.position.x, p.position.y], "carga": p.get_meta("carga"), "enchufada": p.get_meta("enchufada"), "lleva": quien})}


func seguir(d: Dictionary) -> void:
	cambio.seguir(d.cambio)
	for i in 2:
		var x: Dictionary = d.baterias[i]
		var p := baterias[i]
		p.position = Vector2(x.pos[0], x.pos[1])
		if x.lleva == "" and p.position.distance_to(dentro()) < 72:  # en las partidas de antes podía quedar a medio meter
			p.position = dentro()
			cambio.encajada = true
		p.set_meta("carga", float(x.carga))
		p.set_meta("enchufada", x.enchufada)
		var m: Traspaleta = nivel.traspaleta if x.lleva == nivel.maquina else nivel._aparcadas.get(x.lleva)
		if x.lleva != "" and m:
			m.palet = p
			m._ignorados.append(p)
			if m == nivel.traspaleta:
				m._alzado = m._altura_horquilla()
			m._animar(0.0)
	_dibujar()

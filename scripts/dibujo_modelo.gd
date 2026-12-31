class_name DibujoModelo
extends RefCounted
## Las dos traspaletas y Alex, sacados de un modelo 3D: herramientas/modelos/traspaletas.py. Solo es
## el dibujo, como en el toro: todo se mueve, choca y coge igual. Alex es el mismo empujando y a pie. Con tantas
## direcciones no se tuerce ni se funde nada, y no parpadea.

const HONDO := 0.925  ## Lo que se ve del suelo a lo hondo en el dibujo de las máquinas
const DE_FRENTE := 0.156  ## Y en el de Alex, que está visto más de frente
const PIVOTE := 31.0  ## De los pies de Alex a donde nace el timón
const PIVOTE_TIRA := 46.0  ## Lo mismo cuando tira de ella: va delante y el timón, tumbado
const TIMON := {"m": -24.0, "e": -33.0}  ## Y de ahí al centro de la máquina
const LARGO := {"m": 48.0, "e": 56.0}  ## Del centro de la máquina al del palet, en el modelo
const POSTURAS := 6  ## De un paso entero. La siguiente es la de quieto
const ZANCADA := 84.0  ## Px que avanza en un paso entero
const SUBE_LIBRE := 54.0  ## Lo que sube el carro de la eléctrica antes de sacar el mástil
const VUELTA := 11.0  ## Radianes por segundo que gira Alex a pie

var _dueno: Traspaleta
var _capas := {}
var _que := ""  # "m", "e" o "" si va a pie
var _vista := 0.0
var _fase := 0.0
var _anda := false


func _init(dueno: Traspaleta) -> void:
	_dueno = dueno
	_que = "" if dueno is AlexAPie else ("e" if dueno is Electrica else "m")
	_vista = Vector2(dueno.dir).angle()
	if _que == "":
		_nueva("alex", "alex_anda")
		return
	var capas: Array = ["puas", "carro", "mastil", "mastil2", "cuerpo", "timon"] if _que == "e" else ["puas", "cuerpo", "timon"]
	for c: String in capas:
		_nueva(c, "electrica" if _que == "e" else "traspaleta")
	_nueva("alex", "alex_empuja")
	if dueno is TraspaletaTimon:
		_nueva("tira", "alex_tira")


func _nueva(capa: String, hoja: String) -> void:
	_capas[capa] = Calco.new(HojaModelo.tomar(hoja))
	_dueno.add_child(_capas[capa])


func _direcciones() -> int:
	return 32 if _que == "" else 64


## Hacia dónde apunta el dibujo que se ve. La carga va con él, no con el ángulo de verdad.
func rumbo() -> float:
	return _numero() * TAU / _direcciones()


func _numero() -> int:
	return posmod(roundi(_vista / TAU * _direcciones()), _direcciones())


func mirar(vista: float) -> void:
	_vista = vista


## Las piernas: lo que avanza, o lo que retrocede si va marcha atrás.
func andar(vel: Vector2, delta: float) -> void:
	_anda = vel.length() > 8.0
	if _que == "" and _anda:
		_vista = rotate_toward(_vista, vel.angle(), VUELTA * delta)
	if _anda:
		_fase = fposmod(_fase + vel.length() * (-1.0 if not _tira() and vel.dot(Vector2.from_angle(_vista)) < -1.0 else 1.0) * delta / ZANCADA, 1.0)


## Alex va delante, de espaldas a la máquina.
func _tira() -> bool:
	return _dueno is TraspaletaTimon and _dueno.tirando and not _dueno.vacia


func _postura() -> int:
	return int(_fase * POSTURAS) % POSTURAS if _anda else POSTURAS


## Pone cada capa en su sitio y en su orden, para que el palet quede entre ellas.
func colocar(alzado: float, desvio: Vector2) -> void:
	if _que == "":
		_capa("alex", "anda%d" % _postura(), Vector2.ZERO, 0.0)
		return
	var hacia := Vector2.from_angle(rumbo())
	var punto := _dueno.tipo.punto_en(rumbo())
	var baja := desvio + Vector2(0, punto.y - LARGO[_que] * HONDO * hacia.y)
	var atras := punto.y + desvio.y
	var delante := atras
	for p in _dueno.todos():
		atras = minf(atras, p.position.y - _dueno.position.y)
		delante = maxf(delante, p.position.y - _dueno.position.y)
	var de_espaldas := punto.y < -2.0  # entonces todo lo demás tapa el palet
	var orden := maxf(0.0, delante + 0.5) if de_espaldas else minf(0.0, atras - 0.5)
	var paso := 0.1 if de_espaldas else -0.1
	if _que == "e":
		var sube := alzado - Traspaleta.ALZADO
		var saca := maxf(0.0, sube - SUBE_LIBRE)
		_capa("puas", "e_puas", baja - Vector2(0, sube), atras - 0.1)
		_capa("carro", "e_carro", baja - Vector2(0, sube), orden - paso * 3)
		_capa("mastil", "e_mastil", baja - Vector2(0, saca), orden - paso * 2)
		_capa("mastil2", "e_mastil", baja - Vector2(0, saca / 2), orden - paso)
	else:
		_capa("puas", "m_puas", baja, atras - 0.1)
	_capa("cuerpo", _que + "_cuerpo", baja, orden)
	# Alex y el timón, por detrás de la máquina cuando viene de frente
	var suyo := orden + (-0.05 if hacia.y > 0.1 else 0.05)
	var tira := _tira()
	_capas.alex.visible = not _dueno.vacia and not tira
	if _capas.has("tira"):
		_capas.tira.visible = tira
	_capas.timon.visible = _dueno.vacia
	if _dueno.vacia:
		_capa("timon", _que + "_timon", baja, suyo)
	elif tira:
		# Tiene la mitad de direcciones: los pies se ponen para que el timón nazca en su sitio
		var n := posmod(roundi(_numero() / 2.0) + 16, 32)
		var suya := Vector2.from_angle(n * TAU / 32)
		var pies := Vector2(TIMON[_que] * hacia.x + PIVOTE_TIRA * suya.x, TIMON[_que] * HONDO * hacia.y + PIVOTE_TIRA * DE_FRENTE * suya.y)
		_capa("tira", "tira%d" % _postura(), baja + pies, suyo, n)
	else:
		var pies := Vector2((TIMON[_que] - PIVOTE) * hacia.x, (TIMON[_que] * HONDO - PIVOTE * DE_FRENTE) * hacia.y)
		_capa("alex", "empuja%d" % _postura(), baja + pies, suyo)


## `donde`: lo que se aparta el dibujo. `orden`: a qué altura se ordena con lo demás, que no se nota.
func _capa(capa: String, dibujo: String, donde: Vector2, orden: float, numero := _numero()) -> void:
	var s: Calco = _capas[capa]
	s.position = Vector2(donde.x, orden)
	s.poner(dibujo, numero, Vector2(0, donde.y - orden) * 2.0)

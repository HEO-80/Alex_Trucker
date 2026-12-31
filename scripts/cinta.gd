class_name Cinta
extends Node2D
## La cinta de las neveras: las trae una a una, a ritmo constante. Si se llena y llega
## otra, la primera cae por el tope y se rompe. El nivel es pantalla_1.gd.

const Nivel := preload("res://scripts/pantalla_1.gd")
const Y := 612.0  ## Donde se apoyan
const TOPE := 760.0  ## Donde se para la primera
const HUECO := 112.0
const ENTRA := 40.0
const CORRE := 210.0  ## Px por segundo
const PIEZA := 170.0

var por_llegar := 0
var _nivel: Nivel
var _falta := 1.0  # segundos para la siguiente


func _init(nivel: Node2D, cuantas: int) -> void:
	_nivel = nivel
	por_llegar = cuantas


func _ready() -> void:
	for i in range(-2, 5):
		_pieza("cinta", 30.0 + PIEZA * i)
	_pieza("cinta_final", TOPE - 20.0)


func _pieza(imagen: String, x: float) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % imagen)
	s.scale = Palet.MEDIA_ESCALA
	s.centered = false
	s.offset.y = -40
	s.position = Vector2(x - (PIEZA / 2 if imagen == "cinta" else 85.0), Y - 14)
	add_child(s)


## Las que esperan, de la primera a la última.
func cola() -> Array[Palet]:
	var lista: Array[Palet] = _nivel.palets.filter(func(p: Palet) -> bool:
		return p.casilla.x < 0 and absf(p.position.y - Y) < 2 and not _nivel.traspaleta.lleva(p) and p.has_meta("cinta"))
	lista.sort_custom(func(a: Palet, b: Palet) -> bool: return a.position.x > b.position.x)
	return lista


func tic(delta: float) -> void:
	var hay := cola()
	var hasta := TOPE
	for p in hay:
		if p.position.x < hasta:
			var sitio := Vector2(minf(hasta, p.position.x + CORRE * delta), Y)
			# No empuja a Alex
			var zona := Rect2(sitio - Palet.HUELLA / 2, Palet.HUELLA)
			var lleva: Palet = _nivel.traspaleta.palet  # ni se mete debajo de la que acaba de coger
			if not _nivel.pisa_alguna(zona) and not (lleva and lleva.huella().grow(6).intersects(zona)):
				p.position = sitio
		hasta = minf(hasta - HUECO, p.position.x - HUECO)
	if por_llegar == 0:
		return
	_falta -= delta
	if _falta > 0:
		return
	if hay.size() >= Ajustes.NEVERAS_COLA:
		_caer(hay[0])
	elif not hay.is_empty() and hay[-1].position.x < ENTRA + HUECO:
		return
	_falta = (Ajustes.SEGUNDOS_NEVERA_TORO if _nivel.con_toro else Ajustes.SEGUNDOS_NEVERA) * Ajustes.NEVERAS_PRISA[Vueltas.grado(_nivel.pedido)]
	por_llegar -= 1
	_nivel._poner_palet(Pedido.tipo("nevera"), Vector2(ENTRA, Y))
	_nivel.palets[-1].set_meta("cinta", true)
	Sonido.sonar("palet_suelto", -10)


func _caer(p: Palet) -> void:
	p.remove_meta("cinta")
	_nivel._tirar(p, 1.0)
	_nivel._contar_caida()

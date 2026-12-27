class_name Cruce
extends Node2D
## Una persona o un animal que cruza la carretera. Nunca se le atropella: si el camión se
## le echa encima, se aparta de un salto.

enum { ESPERA, CRUZA, SALTA, FUERA }

const LADO := 200.0  ## Px del carril al sitio de donde sale
const VER := 640.0  ## A esta distancia del camión echa a andar
const SUSTO := 150.0  ## A esta distancia por delante, salta
const VELOCIDAD := {"nino": 165.0, "perro": 175.0, "gato": 185.0, "gallina": 120.0, "jabali": 150.0, "alce": 130.0,
	"oveja": 115.0, "vaca": 95.0, "anciana": 90.0}

var tipo := ""
var estado := ESPERA

var _centro := Vector2.ZERO  # donde corta la ruta
var _hacia := Vector2.ZERO  # hacia dónde anda
var _dibujo := Sprite2D.new()
var _alto := 0.0
var _tiempo := 0.0


## `via`: dirección de la carretera en ese punto. `lado`: 1 o -1, según de qué lado sale.
static func crear(p_tipo: String, centro: Vector2, via: Vector2, lado: int) -> Cruce:
	var c := Cruce.new()
	c.tipo = p_tipo
	c._centro = centro
	c._hacia = via.orthogonal() * lado
	c.position = centro - c._hacia * LADO
	return c


static func hay_dibujo(p_tipo: String) -> bool:
	return ResourceLoader.exists("res://assets/sprites/cruza_%s.png" % p_tipo)


func _ready() -> void:
	_dibujo.scale = Palet.MEDIA_ESCALA
	_poner("cruza_" + tipo)
	add_child(_dibujo)


func _poner(imagen: String) -> void:
	_dibujo.texture = load("res://assets/sprites/%s.png" % imagen)
	_dibujo.flip_h = _hacia.x < -0.1
	_alto = -_dibujo.texture.get_height() * 0.45
	_dibujo.offset.y = _alto


## Estorba a los coches, que esperan a que pase.
func estorba() -> bool:
	return estado == CRUZA


## Devuelve true si el camión le ha dado un susto en este tick.
func mover(camion: CamionReparto, delta: float) -> bool:
	_tiempo += delta
	var d := position - camion.position
	var frente := Vector2.from_angle(camion.rumbo) * signf(camion.vel)
	match estado:
		ESPERA:
			var falta := _centro - camion.position
			if falta.length() < VER and falta.dot(frente) > 0:
				estado = CRUZA
		CRUZA:
			position += _hacia * VELOCIDAD[tipo] * delta
			_dibujo.offset.y = _alto - absf(sin(_tiempo * 9.0)) * 10.0
			var delante := d.dot(frente)
			if (delante > 0 and delante < SUSTO and absf(d.dot(frente.orthogonal())) < 74) or d.length() < 95:
				_saltar(camion)
				return absf(camion.vel) > Ajustes.VELOCIDAD_SUSTO
			if (position - _centro).dot(_hacia) > LADO + 60:
				estado = FUERA
	return false


## Se aparta hacia el lado del que está más cerca, lejos de las ruedas.
func _saltar(camion: CamionReparto) -> void:
	estado = SALTA
	var fuera := Vector2.from_angle(camion.rumbo).orthogonal()
	if fuera.dot(position - camion.position) < 0:
		fuera = -fuera
	var asustado := "cruza_anciana_enfadada" if tipo == "anciana" else "cruza_%s_salta" % tipo
	if ResourceLoader.exists("res://assets/sprites/%s.png" % asustado):
		_poner(asustado)
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", position + fuera * 170, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_dibujo, "offset:y", _alto - 90, 0.16)
	t.tween_property(_dibujo, "offset:y", _alto, 0.16).set_delay(0.16)

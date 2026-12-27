class_name PaletTorre
extends Palet
## El palet del reto: una caja encima de otra, sin límite. La torre se calcula, no usa
## física: las mismas pulsaciones dan siempre el mismo resultado. El nivel es torre.gd.

const CAJA: Texture2D = preload("res://assets/sprites/caja.png")
const CAJA_ROTA: Texture2D = preload("res://assets/sprites/caja_rota.png")
const ANCHO := 50.0  ## De cada caja, en pantalla
const PISO := 29.0  ## Lo que sube la torre con cada una

var centros: Array[float] = []  ## Lo que se aparta cada caja del centro del palet

var _torcida := 0.0  # se enseña inclinada, poco a poco


static func nueva(p_tipo: TipoPalet, pos: Vector2) -> PaletTorre:
	var p := PaletTorre.new()
	p.tipo = p_tipo.duplicate()
	p.tipo.caja = null
	p.tipo.alturas = 0
	p.tipo.textura_suelta = null
	p.origen = pos
	p.position = pos
	return p


func cuantas() -> int:
	return centros.size()


func alto_carga() -> float:
	return cuantas() * PISO + 16.0


## Dónde está la de arriba, contando lo inclinada que se ve la torre.
func cima() -> Vector2:
	if centros.is_empty():
		return Vector2.ZERO
	return Vector2(centros[-1] + _lado(cuantas() - 1, 0.0), -cuantas() * PISO)


func poner(x: float) -> void:
	centros.append(x)
	var c := _caja(CAJA)
	_carga.add_child(c)
	_cajas.append(c)
	tambalear(0.0)


## Una copia quieta, tal como está, para la foto del final.
func copiar(de: PaletTorre) -> void:
	for x in de.centros:
		poner(x)


## Lo cerca que está de caerse sola, de -1 a 1: el peso de lo que hay encima de cada caja
## frente a lo que esa caja puede sostener.
func torcida() -> float:
	var peor := 0.0
	var suma := 0.0
	for i in range(cuantas() - 1, -1, -1):
		var apoyo_x := centros[i - 1] if i > 0 else 0.0
		suma += centros[i]
		var fuera := (suma / (cuantas() - i) - apoyo_x) / (ANCHO / 2)
		if absf(fuera) > absf(peor):
			peor = fuera
	return peor


## Lo que se mueve una caja hacia un lado. Las de arriba, mucho más.
func _lado(i: int, equilibrio: float) -> float:
	return equilibrio / 100.0 * (i * 1.3 + i * i * 0.09) + _torcida * i * 1.6


func tambalear(equilibrio: float) -> void:
	_torcida = lerpf(_torcida, torcida(), 0.12)
	for i in _cajas.size():
		_cajas[i].position = Vector2(centros[i] + _lado(i, equilibrio), -PISO / 2 - i * PISO - 4)
		_cajas[i].rotation = (equilibrio / 100.0 * 0.12 + _torcida * 0.07) * (i + 1) / _cajas.size()


## Se cae la de arriba hacia ese lado.
func tirar_una(lado: float) -> void:
	var c: Sprite2D = _cajas.pop_back()
	centros.pop_back()
	_caer(c, lado, cuantas())


## Se cae todo.
func volcar(lado: float) -> int:
	var todas := cuantas()
	while not _cajas.is_empty():
		tirar_una(lado)
	return todas


## Ya no es de la torre: cada una cae por su cuenta.
func _caer(c: Sprite2D, lado: float, altura: int) -> void:
	c.reparent(get_parent())
	c.z_index = 5
	var dur := 0.25 + sqrt(altura) * 0.13
	var suelo := Vector2(c.position.x + lado * (40.0 + altura * 9.0), global_position.y + (altura * 7) % 24 - 6.0)
	var t := c.create_tween().set_parallel()
	t.tween_property(c, "position:x", suelo.x, dur)
	t.tween_property(c, "position:y", suelo.y, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(c, "rotation", lado * (1.0 + altura % 3), dur)
	t.chain().tween_callback(func() -> void:
		c.texture = CAJA_ROTA
		c.rotation = 0.0
		c.z_index = 0)
	t.chain().tween_interval(2.0)
	t.chain().tween_property(c, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(c.queue_free)


static func _caja(tex: Texture2D) -> Sprite2D:
	var c := Sprite2D.new()
	c.texture = tex
	c.scale = Vector2.ONE * ANCHO / tex.get_width()
	return c

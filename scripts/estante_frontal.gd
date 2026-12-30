class_name EstanteFrontal
extends Node2D
## Una estantería vista de frente. Se centra la horquilla, se sube a su altura y se entra
## despacio para coger o dejar un palet. Torcido, a mala altura o deprisa, da un golpe.

signal golpe(fuerte: bool)
signal no_llega
signal terminado(altura: int)  ## Se ha cogido o dejado en esa altura

const ESCALA := 1.35  ## Del dibujo de la estantería
const AUMENTO := ESCALA / 0.42  ## De lo que se ve desde arriba a esto
const BASE := Vector2(640, 628)
const BALDA := 270.0  ## Px del dibujo, del suelo a la balda de la altura 1

var alturas := 2
var llega := 0  ## Hasta qué altura sube la máquina
var hay := {}  ## altura -> Palet que hay en ella
var lleva: Palet  ## El que trae la máquina, o null

var x := 0.0  ## Px que se aparta del centro
var alto := 0.0  ## En alturas
var fondo := 0.0  ## 0: fuera. 1: dentro del todo
var v := 0.0

var _sale := false  # vuelve solo hacia fuera
var _hecho := -1
var _horquilla := Sprite2D.new()
var _carga: Palet
var _copias := {}


## `imagen` y `trozo`: la horquilla de esa máquina, vista desde atrás.
func montar(letra: String, imagen: String, trozo: Rect2) -> void:
	var e := Sprite2D.new()
	e.texture = load("res://assets/sprites/estanteria_hueco.png")
	e.scale = Vector2.ONE * ESCALA
	e.position = BASE
	e.offset.y = -e.texture.get_height() / 2.0 + 10
	add_child(e)
	for h in alturas:
		if hay.has(h):
			_copias[h] = _copia(hay[h])
			_copias[h].position = sitio(h)
			add_child(_copias[h])
		var t := Ui.texto("%s-%d" % [letra, h], 38, Ui.AMARILLO, 12)
		t.position = Vector2(BASE.x - 295, sitio(h).y - 58)
		add_child(t)
	_horquilla.texture = load("res://assets/sprites/%s.png" % imagen)
	if not trozo.has_area():
		trozo = Rect2(Vector2.ZERO, _horquilla.texture.get_size())
	_horquilla.region_enabled = true
	_horquilla.region_rect = trozo
	_horquilla.centered = false
	_horquilla.offset = Vector2(-trozo.size.x / 2, -trozo.size.y)
	add_child(_horquilla)
	if lleva:
		_carga = _copia(lleva)
		add_child(_carga)
	_dibujar()


func _copia(p: Palet) -> Palet:
	var c := Palet.crear(p.tipo, Vector2.ZERO, p.precintado, p.rotas)
	c.scale = Vector2.ONE * AUMENTO
	Estanterias.etiquetar(c, p.get_meta("ubicacion"), 9)
	return c


func sitio(h: float) -> Vector2:
	return BASE - Vector2(0, 12 + h * BALDA * ESCALA)


## `entrada`: a los lados y arriba o abajo. `entra`: el botón, pulsado.
func mover(entrada: Vector2, entra: bool, delta: float) -> void:
	if _sale:
		fondo = move_toward(fondo, 0.0, Ajustes.ESTANTE_SALE * delta)
		if fondo == 0.0:
			_sale = false
			if _hecho >= 0:
				terminado.emit(_hecho)
		_dibujar()
		return
	if fondo < Ajustes.ESTANTE_TOCA:
		x = clampf(x + entrada.x * Ajustes.ESTANTE_LADO * delta, -170, 170)
		if entrada.y < -0.3 and alto >= llega:
			if llega < alturas - 1:
				no_llega.emit()
		alto = clampf(alto - entrada.y * Ajustes.ESTANTE_SUBE * delta, 0.0, mini(llega, alturas - 1))
	v = move_toward(v, Ajustes.ESTANTE_CORRE if entra else 0.0, (Ajustes.ESTANTE_ARRANCA if entra else Ajustes.ESTANTE_FRENA) * delta)
	var antes := fondo
	fondo = minf(fondo + v * delta, 1.0)
	if antes < Ajustes.ESTANTE_TOCA and fondo >= Ajustes.ESTANTE_TOCA and not _bien():
		_chocar()
	elif fondo >= 1.0:
		_llegar()
	_dibujar()


## Centrada, a la altura justa y, si lleva un palet, con el hueco libre.
func _bien() -> bool:
	return absf(x) <= Ajustes.ESTANTE_CENTRO and absf(alto - roundf(alto)) <= Ajustes.ESTANTE_ALTURA and not (lleva and hay.has(roundi(alto)))


func _chocar() -> void:
	golpe.emit(v > Ajustes.ESTANTE_SUAVE)
	v = 0.0
	_sale = true
	for i in 6:
		create_tween().tween_property(self, "position:x", 0.0, 0.3).from(randf_range(-12, 12))


func _llegar() -> void:
	if v > Ajustes.ESTANTE_SUAVE:
		_chocar()
		return
	v = 0.0
	_sale = true
	var h := roundi(alto)
	if lleva == null and not hay.has(h):
		return  # hueco vacío: no hay nada que coger
	_hecho = h
	alto = h
	if lleva:
		_copias[h] = _carga
		_carga.position = sitio(h)
		_carga.scale = Vector2.ONE * AUMENTO
		_carga = null
	else:
		_carga = _copias[h]
		move_child(_carga, -1)
	Sonido.sonar("palet_colocado", -4)


func _dibujar() -> void:
	# Fuera se ve más cerca: más grande y un poco más abajo
	var cerca := 1.0 + 0.16 * (1.0 - fondo)
	var p := sitio(alto) + Vector2(x, 44.0 * (1.0 - fondo))
	_horquilla.position = p + Vector2(0, 14)
	_horquilla.scale = Vector2.ONE * AUMENTO * 0.5 * cerca
	if _carga:
		_carga.position = p - Vector2(0, 8)
		_carga.scale = Vector2.ONE * AUMENTO * cerca

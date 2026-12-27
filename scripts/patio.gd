class_name Patio
extends RefCounted
## Aparcar marcha atrás, sin gráficos: cómo gira el camión, con qué choca, qué le dice el
## obrero y cuándo está bien metido. Las medidas son las de la pantalla de 1280x720.

const PLAZAS := [155.0, 398.0, 640.0, 882.0, 1124.0]
const MUELLE := 180.0  ## Hasta aquí llega la trasera
const MEDIA_PLAZA := 62.0
const BATALLA := 128.0  ## Entre ejes
const MEDIO := Vector2(102, 43)  ## Media carrocería
const AL_CENTRO := 66.0  ## Del eje de atrás al centro del camión
const SUR := PI / 2  ## Hacia dónde mira la cabina ya aparcado
const ENTRADA := Vector2(640, 692)
## Mitad de ancho y de alto, y cómo se dibuja
const COSAS := {
	"verde": Vector2(104, 46), "naranja": Vector2(104, 46), "coche": Vector2(72, 36),
	"cono": Vector2(13, 13), "palet": Vector2(40, 40), "barrera": Vector2(73, 23), "muro": Vector2.ZERO,
}

var nivel: Dictionary
var plaza: float  ## Centro de la que toca
var cosas: Array[Dictionary] = []  ## {que, sitio, medio, ang, tirado}
var pos := ENTRADA  ## El eje de atrás
var ang := -PI / 2
var v := 0.0  ## Negativa, marcha atrás
var volante := 0.0  ## -1 izquierda, 1 derecha
var marcha := 0
var maniobras := 0  ## Cambios de marcha
var golpes := 0
var rapidez := 1.0  ## Del volante, con la dirección mejorada
var pasa: Array[String] = []  ## Lo de este paso: "golpe" o "cono"

var _quiere := 0.0  # px seguidos en la otra marcha
var _sitio_golpe := Vector2.INF


func _init(p_nivel: Dictionary) -> void:
	nivel = p_nivel
	plaza = PLAZAS[nivel.plaza]
	for i: int in nivel.camiones:
		_poner(nivel.camiones[i], Vector2(PLAZAS[i], MUELLE + 106), 90)
	for c: Array in nivel.cosas:
		_poner(c[0], Vector2(c[1], c[2]), c[3])
	for m: Array in [[235.0, 235.0], [1045.5, 234.5]]:
		_poner("muro", Vector2(m[0], 663), 0, Vector2(m[1], 25))


func _poner(que: String, sitio: Vector2, grados: float, medio := Vector2.ZERO) -> void:
	cosas.append({"que": que, "sitio": sitio, "medio": medio if medio else COSAS[que], "ang": deg_to_rad(grados), "tirado": false})


static func esquinas(centro: Vector2, medio: Vector2, a: float) -> PackedVector2Array:
	var x := Vector2.from_angle(a) * medio.x
	var y := Vector2.from_angle(a + PI / 2) * medio.y
	return [centro + x + y, centro + x - y, centro - x - y, centro - x + y]


## Las cuatro del camión: las dos primeras, delante.
static func carroceria(p: Vector2, a: float) -> PackedVector2Array:
	return esquinas(p + Vector2.from_angle(a) * AL_CENTRO, MEDIO, a)


## Dos rectángulos girados se tocan si ninguno de sus cuatro lados los separa.
static func se_tocan(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for r: PackedVector2Array in [a, b]:
		for lado: Vector2 in [r[0] - r[1], r[1] - r[2]]:
			var pa := _sombra(a, lado)
			var pb := _sombra(b, lado)
			if pa.y < pb.x or pb.y < pa.x:
				return false
	return true


static func _sombra(r: PackedVector2Array, eje: Vector2) -> Vector2:
	var s := Vector2(INF, -INF)
	for p in r:
		var d := p.dot(eje)
		s = Vector2(minf(s.x, d), maxf(s.y, d))
	return s


## Con qué daría ahí: una de las cosas, {"que": "muelle"}, {"que": "borde"} o nada.
func choca(p: Vector2, a: float) -> Dictionary:
	var r := carroceria(p, a)
	for e in r:
		if e.y < MUELLE:
			return {"que": "muelle"}
		if e.x < 2 or e.x > 1278 or e.y > 850:
			return {"que": "borde"}
	for c in cosas:
		if not c.tirado and c.sitio.distance_squared_to(p) < 202500 and se_tocan(r, esquinas(c.sitio, c.medio, c.ang)):
			return c
	return {}


## Avanza `d` px con el volante así. Devuelve [sitio, ángulo].
static func rodar(p: Vector2, a: float, giro: float, d: float) -> Array:
	var gira := d * tan(giro * deg_to_rad(Ajustes.APARCAR_GIRO)) / BATALLA
	return [p + Vector2.from_angle(a + gira / 2) * d, wrapf(a + gira, -PI, PI)]


## `pedal`: 1 adelante, -1 atrás. `giro`: a dónde se lleva el volante.
func mover(pedal: int, giro: float, delta: float) -> void:
	pasa.clear()
	volante = move_toward(volante, giro, Ajustes.APARCAR_VOLANTE * rapidez * delta)
	if pedal == 0:
		v = move_toward(v, 0, Ajustes.APARCAR_FRENADA * 0.6 * delta)
	elif v * pedal < 0:
		v = move_toward(v, 0, Ajustes.APARCAR_FRENADA * delta)
	else:
		v = move_toward(v, Ajustes.APARCAR_VELOCIDAD[0 if pedal > 0 else 1] * pedal, Ajustes.APARCAR_ACELERACION * delta)
	if v == 0.0:
		return
	_contar_maniobra(v * delta)
	var va := rodar(pos, ang, volante, v * delta)
	var con := choca(va[0], va[1])
	if con.is_empty():
		pos = va[0]
		ang = va[1]
		return
	match con.que:
		"muelle":  # recto se apoya en los topes; torcido o de morro, golpe
			if v > 0 or torcido() > 15:
				_golpe()
			elif torcido() > nivel.grados * 0.9 and pedal < 0:  # contra los topes se va poniendo recto
				ang = rotate_toward(ang, SUR, deg_to_rad(9) * delta)
				pos.y += 0.35
			v = 0.0
		"borde":
			v = 0.0
		"cono":
			con.tirado = true
			con.hacia = signf(v) * Vector2.from_angle(ang)
			golpes += 1
			pasa.append("cono")
			v *= 0.6
		_:
			_golpe()
			v *= -0.3


func _golpe() -> void:
	if pos.distance_to(_sitio_golpe) < 14:  # sigue empujando contra lo mismo
		return
	_sitio_golpe = pos
	golpes += 1
	pasa.append("golpe")


## Cambiar de marcha cuenta cuando ya se ha movido un poco: un toque sin querer, no.
func _contar_maniobra(d: float) -> void:
	var hacia := int(signf(d))
	if hacia == marcha:
		_quiere = 0.0
		return
	_quiere += absf(d)
	if _quiere > 5:
		if marcha != 0:
			maniobras += 1
		marcha = hacia
		_quiere = 0.0


## Grados que le faltan para estar recto.
func torcido() -> float:
	return absf(rad_to_deg(angle_difference(ang, SUR)))


func aparcado() -> bool:
	if absf(v) > 3 or torcido() > nivel.grados:
		return false
	for e in carroceria(pos, ang):
		if absf(e.x - plaza) > MEDIA_PLAZA + nivel.holgura:
			return false
	return carroceria(pos, ang)[2].y < MUELLE + 12 or carroceria(pos, ang)[3].y < MUELLE + 12


func estrellas(segundos: float) -> int:
	if golpes == 0 and maniobras <= int(nivel.buenas) and torcido() < 4 and segundos <= Ajustes.APARCAR_RAPIDO:
		return 3
	return 1 if golpes > 2 or maniobras >= Ajustes.APARCAR_RISAS else 2


# --- El obrero ---------------------------------------------------------------

## "para", "dale", "derecha", "izquierda", "sal" o nada. Prueba de verdad lo que pasaría con cada
## giro: nunca dice algo que no sea cierto.
func indicacion() -> String:
	if absf(v) > 6 and _tropieza(signf(v), absf(v) * 0.35 + 22):
		return "para"
	if v > 6 or marcha > 0 and v != 0.0 or absf(angle_difference(ang, SUR)) > deg_to_rad(115):
		return ""
	var queda := pos.y - MUELLE - 36
	if queda < 14:
		return "dale" if torcido() < 13 and absf(pos.x - plaza) < 10 + nivel.holgura else "sal"
	var asi := _mejor(volante)
	var der := _mejor(1.0)
	var izq := _mejor(-1.0)
	var recto := _mejor(0.0)
	var top := minf(minf(asi, recto), minf(der, izq))
	if top > 45:  # por ahí no entra: que lo intente de otra manera
		return ""
	if asi <= top + 4 and not _tropieza(-1, 45):
		return "dale"
	if der < izq and der <= recto + 4 or recto <= der and recto <= izq and volante < -0.15:
		return "derecha"
	if izq < der and izq <= recto + 4 or recto <= der and recto <= izq and volante > 0.15:
		return "izquierda"
	return ""


## Si en los próximos px, siguiendo así, da con algo que no sea el muelle de frente.
func _tropieza(hacia: float, px: float) -> bool:
	var p := pos
	var a := ang
	for i in ceili(px / 6):
		var va := rodar(p, a, volante, hacia * 6)
		p = va[0]
		a = va[1]
		var con := choca(p, a)
		if not con.is_empty() and con.que != "borde":
			return con.que != "muelle" or hacia > 0 or absf(angle_difference(a, SUR)) > deg_to_rad(17)
	return false


## Lo mal que quedaría yendo atrás con ese giro primero y los mejores después.
func _mejor(primero: float) -> float:
	var tramo := clampf((pos.y - MUELLE - 36) / 3.0, 9, 80)
	var uno := _tramo(pos, ang, primero, tramo)
	if uno.is_empty():
		return 999.0
	var top := 999.0
	for b: float in [-1.0, -0.4, 0.0, 0.4, 1.0]:
		var dos := _tramo(uno[0], uno[1], b, tramo)
		if dos.is_empty():
			continue
		for c: float in [-1.0, -0.4, 0.0, 0.4, 1.0]:
			var tres := _tramo(dos[0], dos[1], c, tramo)
			if not tres.is_empty():
				top = minf(top, absf(tres[0].x - plaza) + 90 * absf(angle_difference(tres[1], SUR)))
	return top


func _tramo(p: Vector2, a: float, giro: float, px: float) -> Array:
	for i in 3:
		var va := rodar(p, a, giro, -px / 3)
		p = va[0]
		a = va[1]
		var con := choca(p, a)
		if not con.is_empty():
			return [p, a] if con.que == "muelle" else []
	return [p, a]


## Lo que hay hasta lo primero que tocaría yendo atrás, hasta 160 px. Para el pitido.
func hueco_atras() -> float:
	var p := pos
	var a := ang
	for i in 16:
		var va := rodar(p, a, volante, -10)
		p = va[0]
		a = va[1]
		if not choca(p, a).is_empty():
			return i * 10.0
	return 160.0


## Por dónde irán las dos esquinas de atrás con el volante así: [izquierda, derecha].
func lineas(px := 200.0) -> Array[PackedVector2Array]:
	var l: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
	var p := pos
	var a := ang
	for i in int(px / 10) + 1:
		var r := carroceria(p, a)
		l[0].append(r[2])
		l[1].append(r[3])
		var va := rodar(p, a, volante, -10)
		if choca(va[0], va[1]).get("que", "") in ["muelle", "borde"]:
			break
		p = va[0]
		a = va[1]
	return l

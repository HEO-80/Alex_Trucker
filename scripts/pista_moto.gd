class_name PistaMoto
extends RefCounted
## El recorrido del paquete urgente, hecho a mano: siempre el mismo, para aprendérselo.
## Aquí está el suelo y lo que hay en él; la moto la mueve motorista.gd.

const PASO := 8.0  ## Px entre muestras del suelo
const RAMPA := [[0, 0], [80, -26], [160, -66], [290, -118]]  ## La forma de la de madera
const RAMPA_ANCHO := 300.0

## Pieza a pieza. "llano" largo · "loma" largo, alto · "badenes" cuántos, largo, alto ·
## "sube" y "baja" largo, alto · "salta" qué, sitio llano de después · "charco" largo ·
## "agua" largo · "vuela" hondo: rampa y mucho aire, para hacer piruetas ·
## "dos" largo, hondo, alto del de arriba: por la rampa se va por arriba y, despacio o
## cayéndose, por el de abajo · "cima" largo, alto: lo mismo, con una montaña de la que tirarse · "bicho" cuál
const TRAZADO := [
	["llano", 500], ["loma", 700, 60], ["bicho", "gallina"], ["llano", 400], ["badenes", 3, 420, 34], ["llano", 300],
	["salta", "tronco", 800], ["sube", 800, 180], ["loma", 560, 70], ["vuela", 300], ["llano", 300],
	["dos", 3500, 260, 60], ["llano", 500], ["bicho", "oveja"], ["loma", 800, 110], ["agua", 700], ["llano", 200],
	["salta", "roca", 900], ["badenes", 4, 380, 38], ["vuela", 260], ["llano", 300],
	["dos", 3800, 300, 90], ["llano", 400], ["loma", 520, 80], ["loma", 520, 80], ["bicho", "gallina"],
	["salta", "tronco", 800], ["vuela", 320], ["agua", 600], ["llano", 200],
	["cima", 4000, 620], ["llano", 400], ["bicho", "oveja"], ["badenes", 5, 360, 36], ["salta", "roca", 900],
	["loma", 640, 100], ["vuela", 280], ["llano", 300],
	["dos", 4000, 320, 90], ["llano", 400], ["loma", 700, 100], ["llano", 400],
]

## Por donde se puede rodar: {x0, x1, altos, tipo}. tipo: "suelo", "arriba" o "rampa"
var vias: Array[Dictionary] = []
var adornos: Array[Dictionary] = []  ## Como las vías, pero solo se dibujan
var cosas: Array[Dictionary] = []  ## Lo que hay encima: {que, x, y}
var bichos: Array[Dictionary] = []  ## Los que se apartan: {que, x, y}
var cruces: Array[Vector2] = []  ## Dónde empiezan y acaban los dos caminos
var largo := 0.0

var _x := 0.0
var _y := 0.0
var _puntos := PackedVector2Array()


func _init() -> void:
	_puntos.append(Vector2(-900, 0))
	_puntos.append(Vector2.ZERO)
	for p: Array in TRAZADO:
		match p[0]:
			"llano": _a(p[1], 0)
			"sube": _a(p[1], -p[2])
			"baja": _a(p[1], p[2])
			"loma": _loma(p[1], p[2])
			"badenes":
				for i in p[1]:
					_loma(p[2], p[3])
			"bicho": bichos.append({"que": p[1], "x": _x, "y": 0.0})
			"charco", "agua":
				_a(p[1] * 0.5, 14)
				cosas.append({"que": p[0], "x": _x, "y": 0.0})
				_a(p[1] * 0.5, -14)
			"vuela":
				_rampa()
				_a(RAMPA_ANCHO + 20, 4)
				_a(900, p[1])
				_a(300, 0)
			"salta":
				_rampa()
				cosas.append({"que": p[1], "x": _x + RAMPA_ANCHO + 130, "y": 0.0})
				_a(p[2], 0)
			"dos": _dos_caminos(p[1], p[2], p[3])
			"cima": _montana(p[1], p[2])
	largo = _x
	_a(1500, 0)
	vias.insert(0, _via(_puntos, "suelo"))
	for v in vias:
		if v.tipo == "rampa":
			v.altos = _altos_rampa(v.x0, v.y)
	for c: Dictionary in cosas + bichos:
		c.y = alto(vias[0], c.x)


func _a(dx: float, dy: float) -> void:
	_x += dx
	_y += dy
	_puntos.append(Vector2(_x, _y))


func _loma(ancho: float, sube: float) -> void:
	_a(ancho * 0.5, -sube)
	_a(ancho * 0.5, sube)


func _rampa() -> void:
	_a(20, 0)
	vias.append({"x0": _x, "x1": _x + RAMPA_ANCHO, "y": _y, "tipo": "rampa"})


## La rampa lleva a las lomas de arriba, cortas y con huecos entre ellas. Debajo, una
## hondonada con barro.
func _dos_caminos(ancho: float, hondo: float, encima: float) -> void:
	_a(300, 0)
	cruces.append(Vector2(_x, _x + ancho))
	_rampa()
	var x := _x + RAMPA_ANCHO
	var y := _y
	_a(RAMPA_ANCHO + 20, 6)
	var queda := ancho - RAMPA_ANCHO - 20
	_a(queda * 0.13, hondo)
	for i in 3:
		_a(queda * 0.08, 14)
		if i == 1:
			cosas.append({"que": "charco", "x": _x, "y": 0.0})
		_a(queda * 0.08, -14)
		_loma(queda * 0.09, 46)
	_a(queda * 0.22, -hondo - 6)
	# Arriba: tres tramos. El último baja hasta el suelo, para juntarse
	var trozo := (queda - 210.0) / 3.0
	for i in 3:
		var a := x + 180 + trozo * i
		var b := a + trozo - (250.0 if i < 2 else 0.0)
		var p := PackedVector2Array([Vector2(a, y - encima + 6), Vector2(a + 120, y - encima)])
		p.append(Vector2(lerpf(a, b, 0.55), y - encima - 26))
		if i < 2:
			p.append_array([Vector2(b - 180, y - encima - 6), Vector2(b, y - encima - 54)])  # acaba hacia arriba: otro salto
		else:
			p.append_array([Vector2(b - 60, y - 6), Vector2(b + 40, y + 6)])
		vias.append(_via(p, "arriba"))


## Por la rampa se sube a la montaña y desde la cima se salta a la ladera de detrás. Por
## abajo se pasa por delante, entre badenes y barro.
func _montana(ancho: float, alta: float) -> void:
	_a(300, 0)
	cruces.append(Vector2(_x, _x + ancho))
	_rampa()
	var x := _x + RAMPA_ANCHO
	var y := _y
	_a(RAMPA_ANCHO + 20, 6)
	var queda := ancho - RAMPA_ANCHO - 20
	_a(queda * 0.1, 60)
	for i in 4:
		_a(queda * 0.05, 14)
		if i % 2 == 0:
			cosas.append({"que": "charco", "x": _x, "y": 0.0})
		_a(queda * 0.05, -14)
		_loma(queda * 0.1, 50)
	_a(queda * 0.1, -66)
	var p := PackedVector2Array([Vector2(x + 170, y - 60), Vector2(x + 420, y - 110), Vector2(x + 1000, y - alta * 0.55),
		Vector2(x + 1400, y - alta * 0.8), Vector2(x + 1660, y - alta * 0.86), Vector2(x + 1860, y - alta)])
	vias.append(_via(p, "monte"))
	p = PackedVector2Array([Vector2(x + 2180, y - alta * 0.72), Vector2(x + 2360, y - alta * 0.6), Vector2(x + 2900, y - alta * 0.12), Vector2(x + 3300, y - 6), Vector2(x + 3400, y + 6)])
	vias.append(_via(p, "monte"))
	# Solo para verlo: el arranque de la ladera y el barranco de la cima
	adornos.append(_via(PackedVector2Array([Vector2(x + 40, y + 60), Vector2(x + 110, y - 10), Vector2(x + 170, y - 60)]), "monte"))
	adornos.append(_via(PackedVector2Array([Vector2(x + 1860, y - alta), Vector2(x + 1880, y - alta * 0.94), Vector2(x + 1950, y - alta * 0.42),
		Vector2(x + 2040, y - alta * 0.34), Vector2(x + 2120, y - alta * 0.44), Vector2(x + 2180, y - alta * 0.72)]), "monte"))


## Curva suave por esos puntos, muestreada cada PASO.
static func _via(p: PackedVector2Array, tipo: String) -> Dictionary:
	var altos := PackedFloat32Array()
	var x0 := p[0].x
	var k := 0
	for i in int((p[-1].x - x0) / PASO) + 1:
		var x := x0 + i * PASO
		while k < p.size() - 2 and x > p[k + 1].x:
			k += 1
		var a := p[k]
		var b := p[k + 1]
		var ancho := b.x - a.x
		altos.append(cubic_interpolate_y(a.y, b.y, _tangente(p, k) * ancho, _tangente(p, k + 1) * ancho, (x - a.x) / ancho))
	return {"x0": x0, "x1": p[-1].x, "altos": altos, "tipo": tipo}


static func cubic_interpolate_y(a: float, b: float, ta: float, tb: float, t: float) -> float:
	var t2 := t * t
	var t3 := t2 * t
	return (2 * t3 - 3 * t2 + 1) * a + (t3 - 2 * t2 + t) * ta + (-2 * t3 + 3 * t2) * b + (t3 - t2) * tb


## Plana en las cimas y en los fondos: así no se pasa de largo ni hace olas en los llanos.
static func _tangente(p: PackedVector2Array, i: int) -> float:
	if i == 0 or i == p.size() - 1:
		var j := maxi(1, i)
		return (p[j].y - p[j - 1].y) / (p[j].x - p[j - 1].x)
	var d0 := (p[i].y - p[i - 1].y) / (p[i].x - p[i - 1].x)
	var d1 := (p[i + 1].y - p[i].y) / (p[i + 1].x - p[i].x)
	return 0.0 if d0 * d1 <= 0.0 else 2.0 * d0 * d1 / (d0 + d1)


static func _altos_rampa(x0: float, y: float) -> PackedFloat32Array:
	var r := PackedVector2Array()
	for p: Array in RAMPA:
		r.append(Vector2(x0 + p[0], y + p[1]))
	r.append(Vector2(x0 + RAMPA_ANCHO, y + RAMPA[-1][1] - 3))
	return _via(r, "rampa").altos


static func alto(via: Dictionary, x: float) -> float:
	var f := clampf((x - via.x0) / PASO, 0, via.altos.size() - 1.001)
	return lerpf(via.altos[int(f)], via.altos[int(f) + 1], f - int(f))


static func pendiente(via: Dictionary, x: float) -> float:
	return atan2(alto(via, x + 12) - alto(via, x - 12), 24.0) if x - 12 > via.x0 and x + 12 < via.x1 \
		else atan2(alto(via, minf(x + 8, via.x1)) - alto(via, maxf(minf(x + 8, via.x1) - 16, via.x0)), 16.0)


## La primera superficie que hay por debajo de esa altura.
func debajo(x: float, y: float) -> Dictionary:
	var mejor := vias[0]
	var h := alto(mejor, x)
	for v in vias:
		if v.tipo != "suelo" and x >= v.x0 and x <= v.x1:
			var a := alto(v, x)
			if a >= y and a < h:
				mejor = v
				h = a
	return mejor

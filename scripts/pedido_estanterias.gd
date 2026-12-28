class_name PedidoEstanterias
extends RefCounted
## Un pedido del almacén de estanterías, sin gráficos: la hoja, qué hay en cada sitio, los
## fallos, las estrellas y lo que paga. Una ubicación es letra y altura: "C-1".

var nivel := 1
var guardar := false  ## Si no, preparar
var lista: Array[String] = []  ## La hoja
var hechas: Array[String] = []
var ocupadas: Array[String] = []  ## Las que tienen palet al empezar
var errores := 0
var golpes := 0
var tiempo := 0.0


static func crear(p_nivel: int, p_guardar: bool, semilla: int) -> PedidoEstanterias:
	var p := PedidoEstanterias.new()
	p.nivel = p_nivel
	p.guardar = p_guardar
	var n: Dictionary = Ajustes.ESTANTERIAS[p_nivel]
	var d := RandomNumberGenerator.new()
	d.seed = semilla
	# Primero uno de cada altura y luego los que toquen, para que haya que cambiar de máquina
	var por_altura := []
	for h in n.alturas:
		var suyas := []
		for i in n.letras:
			suyas.append("%s-%d" % [char(65 + i), h])
		Pedido._barajar(suyas, d)
		por_altura.append(suyas)
	var todas := []
	for i in n.letras:
		for h in n.alturas:
			todas.append(por_altura[h][i])
	for u: String in todas.slice(0, n.palets):
		p.lista.append(u)
	Pedido._barajar(p.lista, d)
	for u: String in todas:
		if not p_guardar or u not in p.lista:
			p.ocupadas.append(u)
	return p


static func altura(ubicacion: String) -> int:
	return int(ubicacion.get_slice("-", 1))


static func letra(ubicacion: String) -> String:
	return ubicacion.get_slice("-", 0)


func pendientes() -> Array[String]:
	return lista.filter(func(u: String) -> bool: return u not in hechas)


## Un palet en la salida. Dice si estaba en la hoja.
func entregar(ubicacion: String) -> bool:
	if ubicacion in pendientes():
		hechas.append(ubicacion)
		return true
	errores += 1
	return false


## Un palet de los que llegan, en una estantería. Los que ya estaban no cuentan.
func colocar(ubicacion: String, donde: String) -> bool:
	if ubicacion == donde:
		if ubicacion in pendientes():
			hechas.append(ubicacion)
		return true
	hechas.erase(ubicacion)
	errores += 1
	return false


func limpio() -> bool:
	return errores == 0 and golpes == 0


func estrellas() -> int:
	var n: Dictionary = Ajustes.ESTANTERIAS[nivel]
	if limpio() and tiempo <= n.segundos:
		return 3
	return 2 if errores <= 1 and golpes <= 2 and tiempo <= n.segundos * 1.6 else 1


## `racha`: los pedidos seguidos sin fallos que llevaba antes de este.
func paga(racha: int) -> float:
	var euros := lista.size() * Ajustes.ESTANTERIA_EUROS
	if limpio():
		euros *= 1.0 + mini(racha, Ajustes.ESTANTERIA_RACHA_MAX) * Ajustes.ESTANTERIA_RACHA
	return maxf(0.0, roundf(euros - errores * Ajustes.ESTANTERIA_ERROR))

class_name Cobro
extends RefCounted
## Lo que pasa al acabar un pedido: las broncas del jefe, el resumen, el recibo y la
## tienda. Lo usan el almacén y el curling. Los cuadros quedan en `nivel._panel`.

const MUCHAS := "¡¿Pero cómo has roto tantas cajas?!"

var nivel: Node
var interfaz: Control


func _init(p_nivel: Node, p_interfaz: Control) -> void:
	nivel = p_nivel
	interfaz = p_interfaz


## El jefe pregunta por las cajas rotas y por el retraso. Devuelve qué parte de las
## cajas rotas se paga, según la excusa.
func broncas(rotas: int) -> float:
	if Partida.propio():
		return 1.0
	if Guardado.leer("pedido_tarde"):
		await nivel.get_tree().create_timer(0.6).timeout
		var j := await Eleccion.excusa(interfaz, "jefe_tarde")
		Partida.apuntar("Llegaste tarde", -roundf(Ajustes.RETRASO_EUROS * j.parte))
	var todas := int(Guardado.leer("pedido_rotas")) + rotas
	if todas <= 0:
		return 1.0
	await nivel.get_tree().create_timer(0.6).timeout
	return (await Eleccion.excusa(interfaz, "jefe_cajas", MUCHAS if todas >= Ajustes.ROTAS_MUCHAS else "", _quien_paga)).parte


## Por qué se descuentan las cajas rotas.
func _quien_paga(j: Dictionary) -> String:
	if Guardado.leer("pedido") <= Ajustes.PEDIDO_SIN_DESCUENTO:
		return "Por ser el primer día, estas las pago yo. Las próximas salen de tu sueldo."
	return "Pero la mitad de lo que has roto te lo descuento del sueldo." if j.como == "buena" else "Yo no voy a pagar lo que tú has roto. Te lo descuento del sueldo."


## `c`: lo que devuelve Partida.acabar_descarga().
func entregado(pedido: int, c: Dictionary) -> void:
	Sonido.sonar("puntos")
	nivel._panel = Ui.cuadro(interfaz, "PEDIDO %d ENTREGADO" % pedido, c.filas, [["COBRAR", _ver.bind(c)]], c.estrellas, false)


## La primera vez el jefe explica el recibo. Cuando ya
## se puede comprar el almacén, la tienda va primero.
func _ver(c: Dictionary) -> void:
	nivel._panel.queue_free()
	var explica: bool = not Guardado.leer("cobro_explicado")
	Guardado.escribir("cobro_explicado", true)
	var botones := [["VOLVER AL TALLER", seguir], ["TIENDA", tienda], ["MENÚ", _menu]]
	if not Partida.tienda_abierta():
		botones.remove_at(1)
	elif Partida.puede_irse():
		botones = [["TU ALMACÉN", _al_almacen], ["VOLVER AL TALLER", seguir], ["MENÚ", _menu]]
	if Probar.activa and Probar.actual.id != "cobro":
		botones = Probar.al_acabar(botones)
	nivel._panel = Recibo.mostrar(interfaz, "COBRO", c, explica, botones)


func _al_almacen() -> void:
	Partida.producto_senalado = "almacen"
	tienda()


func seguir() -> void:
	Partida.continuar(nivel.get_tree())


func tienda() -> void:
	Guardado.escribir("tienda_presentada", true)  # ya sabe que está: el jefe no se la enseña
	Partida.a_la_tienda = true
	nivel.get_tree().change_scene_to_file("res://escenas/tienda.tscn")


func _menu() -> void:
	nivel.get_tree().change_scene_to_file("res://escenas/menu.tscn")

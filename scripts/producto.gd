class_name Producto
extends Resource
## Un producto de la tienda. Los datos están en datos/productos/, en su orden.

@export var id: StringName
@export var nombre := ""
@export var precio := 0  ## Euros del juego
@export var descripcion := ""  ## Para qué sirve
@export var foto: Texture2D
## Solo si ya hace algo en el juego. Si no, sale con candado y "Próximamente".
@export var disponible := false
@export var de_serie := false  ## Alex lo tiene desde el principio


func comprado() -> bool:
	return de_serie or String(id) in Guardado.leer("compras")


## Devuelve false si no se puede o no llega el dinero.
func comprar() -> bool:
	if not disponible or comprado() or Guardado.leer("dinero") < precio:
		return false
	Guardado.sumar("dinero", -precio)
	Guardado.leer("compras").append(String(id))
	Guardado.guardar()
	return true

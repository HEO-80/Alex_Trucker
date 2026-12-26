class_name TipoCaja
extends Resource
## Un tipo de caja. Los datos están en datos/cajas/.

@export var id: StringName
@export var nombre := ""
## Largo y ancho en casillas de 10 cm
@export var medida := Vector2i(6, 4)
@export var peso := 10.0  ## kg. Aún no se usa: fase 2
@export var aguante := 30.0  ## kg que soporta encima. Aún no se usa: fase 2
@export var textura: Texture2D
## Vacía si no hay dibujo de rota: se queda con la normal
@export var textura_rota: Texture2D
## Parte del alto del dibujo que es cara frontal: lo que sube cada altura
@export var altura_frontal := 0.77

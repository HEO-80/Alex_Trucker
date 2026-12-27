class_name TipoCaja
extends Resource
## Un tipo de caja. Los datos están en datos/cajas/.

@export var id: StringName
@export var nombre := ""
@export var resumen := ""  ## Lo que se lee al elegirla
## Largo y ancho en casillas de 10 cm
@export var medida := Vector2i(6, 4)
@export var peso := 10.0  ## kg. Aún no se usa: fase 2
@export var aguante := 30.0  ## kg que soporta encima. Aún no se usa: fase 2
@export_group("Golpes")
@export var fragilidad := 1.0  ## Multiplica lo que sufre en la carretera
## Las sacudidas más flojas que esto no le hacen nada
@export var sacudida_minima := 0.0
@export var rotas_al_caer := 1.0  ## Fracción que se rompe si cae el palet suelto
@export var velocidad_traspaleta := 1.0  ## Las que pesan la frenan. Al toro le da igual
@export_group("Dibujos")
@export var foto: Texture2D  ## La de la tienda
@export var textura: Texture2D
## Vacía si no se rompe
@export var textura_rota: Texture2D
## Parte del alto del dibujo que es cara frontal: lo que sube cada altura
@export var altura_frontal := 0.77
@export var monton: Texture2D  ## Un palet estándar sin precintar
@export var ancho_monton := 82.0  ## Px en pantalla
@export var cubo: Texture2D  ## Precintado
@export var ancho_cubo := 76.0
@export var torre: Texture2D  ## Un palet alto precintado
@export var ancho_torre := 66.0

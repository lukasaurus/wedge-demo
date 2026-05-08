@tool
class_name WedgeConfig
extends Resource

## The text shown on the wedge label
@export var label_text: String = "0"
## Base fill colour for this wedge
@export var color: Color = Color(0.78, 0.08, 0.08)
## Optional texture blended with the colour
@export var texture: Texture2D = null

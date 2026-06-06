extends Panel

@export var min_bounds = Vector2(0, 0)
@export var max_bounds = Vector2(0, 0)

var dragging:bool = false
var pos = Vector2(0,0)
# Called when the node enters the scene tree for the first time.

func _process(delta: float) -> void:
	if dragging:
		position = get_global_mouse_position() - pos
		position = position.clamp(min_bounds, max_bounds)
		
func _on_drag_button_button_down() -> void:
	dragging = true
	pos = get_global_mouse_position() - global_position

func _on_drag_button_button_up() -> void:
	dragging = false

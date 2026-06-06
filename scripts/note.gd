extends Node2D

var hit_time: float = 0.0
var type: String = "tap"
var duration: float = 0.0 
var target_y: float = 0.0 
var is_being_held: bool = false 

@onready var visual = $ColorRect 

func _ready():

	if type == "tap":
		visual.color = Color(1.0, 0.0, 0.0, 1.0)
		visual.size = Vector2(100, 20)
		
		visual.position = Vector2(-50, -10) 
		
	elif type == "hold":
		visual.color = Color(1.0, 1.0, 0.0, 1.0) 

func update_visuals(current_time: float, scroll_speed: float):
	var time_left = hit_time - current_time
	position.y = target_y - (time_left * scroll_speed)
	
	if type == "hold":
		var hold_height = duration * scroll_speed
		visual.size = Vector2(100, hold_height)
		visual.position = Vector2(-50, -hold_height)
		
		if is_being_held:
			visual.color = Color(1.0, 0.4, 0.0)
		else:
			visual.color = Color(1.0, 0.9, 0.2) 

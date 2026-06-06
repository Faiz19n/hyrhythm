extends Sprite2D

var dragging:bool = false
var pos = Vector2(0,0)
@export var partner:String = Global.partner
@onready var partner_anim = $PartnerAnimation
@onready var partner_sprite = $Partner

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	partner_sprite.play(partner + "_good")

# Called every frame. 'delta' is the elapsed time since the previous frame.
@warning_ignore("unused_parameter")
func _process(delta: float) -> void:
	if dragging:
		position = get_global_mouse_position() - pos

func _on_drag_button_button_down() -> void:
	dragging = true
	pos = get_global_mouse_position() - global_position

func _on_drag_button_button_up() -> void:
	dragging = false

func _on_windows_button_pressed() -> void:
	queue_free()

func update_animation(judgement:String):
	if judgement == "PERFECT":
		partner_anim.stop()
		partner_anim.play("perfect")
		partner_sprite.play(partner + "_great")
	elif judgement == "GREAT" or judgement =="GOOD":
		partner_anim.stop()
		partner_sprite.play(partner + "_good")
	else:
		partner_anim.stop()
		partner_sprite.play(partner + "_miss")

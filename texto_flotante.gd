extends Node2D

const TEXT_SPEED = 30

@onready var label: RichTextLabel = $RichTextLabel
@onready var timer: Timer = $Timer


func _ready() -> void:
	timer.timeout.connect(_on_timer_timeout)
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(2, 2), 0.1)
	tween.tween_property(self, "scale", Vector2(1, 1), 0.1)
	
	
func _process(delta: float) -> void:
	label.position.y -= TEXT_SPEED * delta
	
	
func _on_timer_timeout() -> void:
	var tween = create_tween()
	tween.tween_property(label, "modulate",Color("ffffff00"), 1)
	await tween.finished
	call_deferred("queue_free")

extends Area2D

signal collected

const SFX_BITE = preload("res://assets/bite.mp3")

var _taken := false
var _sfx: AudioStreamPlayer


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_sfx = AudioStreamPlayer.new()
	_sfx.stream = SFX_BITE
	_sfx.volume_db = -3.0
	add_child(_sfx)


func _process(delta: float) -> void:
	# Small bob animation
	$Sprite2D.position.y = sin(Time.get_ticks_msec() / 300.0) * 1.5


func _on_body_entered(body: Node) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	_sfx.play()
	collected.emit()
	var tween := create_tween()
	tween.tween_property($Sprite2D, "position:y", $Sprite2D.position.y - 12, 0.25)
	tween.parallel().tween_property($Sprite2D, "modulate:a", 0.0, 0.25)
	tween.tween_callback(queue_free)


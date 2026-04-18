extends CanvasLayer

const MARK_SCRIPT := preload("res://scripts/mark.gd")

@onready var _coin_label: Label = $CoinLabel
@onready var _message_label: Label = $MessageLabel

var _coins := 0
var _level := 1
var _mark: Node = null


func _ready() -> void:
	_message_label.visible = false
	_update_coin_label()


func set_coins(n: int) -> void:
	_coins = n
	_update_coin_label()



func set_level(n: int) -> void:
	_level = n
	_update_coin_label()


func show_message(text: String) -> void:
	_message_label.text = text
	_message_label.visible = true


func hide_message() -> void:
	_message_label.visible = false


func show_mark(kind: String) -> void:
	if is_instance_valid(_mark):
		_mark.queue_free()
	var m := Control.new()
	m.set_script(MARK_SCRIPT)
	m.kind = kind
	# Place at screen center, above the message text.
	m.position = Vector2(256, 100)
	add_child(m)
	_mark = m


func _update_coin_label() -> void:
	_coin_label.text = "LEVEL %d   COINS: %d" % [_level, _coins]

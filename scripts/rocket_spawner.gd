extends Node2D

const ROCKET_SCRIPT := preload("res://scripts/rocket.gd")

var dir: Vector2 = Vector2.LEFT
var speed: float = 160.0
var interval: float = 2.0
var life: float = 8.0
# Random offset applied per spawn, in pixels. (min, max).
var y_range: Vector2 = Vector2.ZERO
var x_range: Vector2 = Vector2.ZERO


func _ready() -> void:
	var t := Timer.new()
	t.wait_time = interval
	t.autostart = true
	t.one_shot = false
	add_child(t)
	t.timeout.connect(_spawn)
	# Fire one immediately so the player sees rockets right away.
	_spawn()


func _spawn() -> void:
	var r := Area2D.new()
	r.collision_layer = 0
	r.collision_mask = 2

	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(18, 6)
	shape.shape = rs
	r.add_child(shape)

	# Rocket body (local forward = +x).
	var body := ColorRect.new()
	body.offset_left = -9.0
	body.offset_right = 9.0
	body.offset_top = -3.0
	body.offset_bottom = 3.0
	body.color = Color(0.85, 0.2, 0.12)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(body)

	# Flame trails behind (local -x).
	var flame := ColorRect.new()
	flame.offset_left = -16.0
	flame.offset_right = -9.0
	flame.offset_top = -2.0
	flame.offset_bottom = 2.0
	flame.color = Color(1.0, 0.75, 0.15)
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(flame)

	r.set_script(ROCKET_SCRIPT)
	r.direction = dir
	r.speed = speed
	r.life = life

	var ox := randf_range(x_range.x, x_range.y)
	var oy := randf_range(y_range.x, y_range.y)
	r.global_position = global_position + Vector2(ox, oy)
	r.rotation = dir.angle()

	# Add to the level's World node (our parent) so rockets are siblings of the spawner.
	get_parent().add_child(r)

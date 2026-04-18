extends CharacterBody2D

const SPEED := 40.0
const GRAVITY := 900.0

var _dir := -1.0
var _dead := false


func _ready() -> void:
	$StompArea.body_entered.connect(_on_stomp)
	$HurtArea.body_entered.connect(_on_hurt)


func _physics_process(delta: float) -> void:
	if _dead:
		return

	velocity.y += GRAVITY * delta
	velocity.x = _dir * SPEED

	move_and_slide()

	if is_on_wall():
		_flip()
		return

	# Edge detection: if the forward-down raycast has no floor, flip.
	var edge := $RayEdge as RayCast2D
	edge.position.x = 8 * _dir
	edge.force_raycast_update()
	if is_on_floor() and not edge.is_colliding():
		_flip()


func _flip() -> void:
	_dir = -_dir
	$Sprite2D.flip_h = _dir > 0


func _on_stomp(body: Node) -> void:
	if _dead or not body.is_in_group("player"):
		return
	_dead = true
	if body.has_method("bounce"):
		body.bounce()
	# Squish + fade
	$Sprite2D.scale.y = 0.5
	$Sprite2D.position.y += 4
	$CollisionShape2D.set_deferred("disabled", true)
	$StompArea/CollisionShape2D.set_deferred("disabled", true)
	$HurtArea/CollisionShape2D.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property($Sprite2D, "modulate:a", 0.0, 0.4)
	tween.tween_callback(queue_free)


func _on_hurt(body: Node) -> void:
	if _dead or not body.is_in_group("player"):
		return
	# If player is above us and falling, treat as a stomp instead of damage.
	# This guards against HurtArea firing before StompArea in the same frame.
	var vy := 0.0
	if "velocity" in body:
		vy = body.velocity.y
	if vy > 0.0 and body.global_position.y + 2.0 < global_position.y:
		_on_stomp(body)
		return
	if body.has_method("die"):
		body.die()

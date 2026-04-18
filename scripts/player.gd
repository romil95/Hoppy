extends CharacterBody2D

const Level = preload("res://scripts/level.gd")

const SFX_JUMP = preload("res://assets/jump.mp3")
const SFX_MEOW = preload("res://assets/meow.mp3")

var _sfx_jump: AudioStreamPlayer
var _sfx_meow: AudioStreamPlayer

# Animation state
var _idle_frames: Array = []
var _walk_frames: Array = []
var _jump_frames: Array = []
var _anim_state  := "idle"
var _anim_timer  := 0.0
var _frame_idx   := 0

# Walk animation plays at 8 FPS; idle breathes at 3 FPS
const WALK_FPS  := 8.0
const IDLE_FPS  := 3.0

signal died

const SPEED          := 120.0
const JUMP_VELOCITY  := -300.0
const GRAVITY        := 900.0
const MAX_FALL_SPEED := 600.0
const STOMP_BOUNCE   := -220.0
const DEATH_Y        := 400.0

var _dead          := false
var _coyote_timer  := 0.0
var _jump_buffer   := 0.0
var _air_jumps     := 0


func _ready() -> void:
	var orig_idle: Texture2D = load("res://assets/cat_idle.png")
	var orig_walk: Texture2D = load("res://assets/cat_walk.png")
	var orig_jump: Texture2D = load("res://assets/cat_jump.png")

	var i1: Texture2D = load("res://assets/cat_idle_1.png")
	var i2: Texture2D = load("res://assets/cat_idle_2.png")
	_idle_frames = [i1 if i1 else orig_idle, i2 if i2 else orig_idle]

	var w1: Texture2D = load("res://assets/cat_walk_1.png")
	var w2: Texture2D = load("res://assets/cat_walk_2.png")
	var w3: Texture2D = load("res://assets/cat_walk_3.png")
	var w4: Texture2D = load("res://assets/cat_walk_4.png")
	_walk_frames = [
		w1 if w1 else orig_walk,
		w2 if w2 else orig_walk,
		w3 if w3 else orig_walk,
		w4 if w4 else orig_walk,
	]

	var j1: Texture2D = load("res://assets/cat_jump_1.png")
	_jump_frames = [j1 if j1 else orig_jump]

	_sfx_jump = AudioStreamPlayer.new()
	_sfx_jump.stream = SFX_JUMP
	_sfx_jump.volume_db = -5.0
	add_child(_sfx_jump)
	_sfx_meow = AudioStreamPlayer.new()
	_sfx_meow.stream = SFX_MEOW
	_sfx_meow.volume_db = -3.0
	add_child(_sfx_meow)


func _physics_process(delta: float) -> void:
	if _dead:
		velocity.y += GRAVITY * delta
		global_position += velocity * delta
		return

	if is_on_floor():
		_coyote_timer = 0.1
		_air_jumps = 1 if Level.mode == "easy" else 0
	else:
		_coyote_timer -= delta

	if Input.is_action_just_pressed("jump"):
		_jump_buffer = 0.1
	else:
		_jump_buffer -= delta

	var is_forgiving := (Level.mode == "easy" or Level.mode == "medium")
	var current_gravity := 750.0 if is_forgiving else GRAVITY
	var current_jump   := -320.0 if is_forgiving else JUMP_VELOCITY

	velocity.y += current_gravity * delta
	if velocity.y > MAX_FALL_SPEED:
		velocity.y = MAX_FALL_SPEED

	var dir := Input.get_axis("ui_left", "ui_right")
	velocity.x = dir * SPEED

	if _jump_buffer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y    = current_jump
			_jump_buffer  = 0.0
			_coyote_timer = 0.0
			_sfx_jump.play()
		elif Level.mode == "easy" and _air_jumps > 0:
			velocity.y   = current_jump
			_jump_buffer = 0.0
			_air_jumps  -= 1
			_sfx_jump.play()

	if Input.is_action_just_released("jump") and velocity.y < 0:
		velocity.y *= 0.5

	if dir > 0:
		$Sprite2D.flip_h = false
	elif dir < 0:
		$Sprite2D.flip_h = true

	# ---- Determine animation state ----
	var new_state := "idle"
	if not is_on_floor():
		new_state = "jump"
	elif abs(velocity.x) > 10.0:
		new_state = "walk"

	if new_state != _anim_state:
		_anim_state = new_state
		_frame_idx  = 0
		_anim_timer = 0.0
	else:
		var fps := WALK_FPS if _anim_state == "walk" else IDLE_FPS
		_anim_timer += delta
		if _anim_timer >= 1.0 / fps:
			_anim_timer = 0.0
			var frames := _get_frames()
			_frame_idx  = (_frame_idx + 1) % frames.size()

	# ---- Apply texture ----
	var frames := _get_frames()
	var tex: Texture2D = frames[clamp(_frame_idx, 0, frames.size() - 1)]
	$Sprite2D.texture = tex

	var tex_size := tex.get_size()
	if tex_size.y > 0:
		var s := 24.0 / tex_size.y
		$Sprite2D.scale    = Vector2(s, s)
		# Align cat's feet with the bottom of the collision box (half-h = 8 game units)
		$Sprite2D.position = Vector2(0.0, -4.0)

	move_and_slide()

	if global_position.y > DEATH_Y:
		die()


func _get_frames() -> Array:
	match _anim_state:
		"walk": return _walk_frames
		"jump": return _jump_frames
		_:      return _idle_frames


func bounce() -> void:
	velocity.y = STOMP_BOUNCE


func die() -> void:
	if _dead:
		return
	_dead = true
	_sfx_meow.play()
	$CollisionShape2D.set_deferred("disabled", true)
	velocity = Vector2(0, -300)
	died.emit()

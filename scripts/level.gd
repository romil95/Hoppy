extends Node2D

# Persists across scene reloads while the game is running.
static var current_level: int = 0
static var start_level: int = 0
static var mode: String = "easy"
static var total_coins: int = 0

const TOTAL_LEVELS := 15
const EASY_START := 0
const EASY_END := 7      # exclusive — levels 0..6
const MEDIUM_START := 7
const MEDIUM_END := 15   # exclusive — levels 7..14

const GOOMBA_SCRIPT := preload("res://scripts/goomba.gd")
const COIN_SCRIPT := preload("res://scripts/coin.gd")
const GOAL_SCRIPT := preload("res://scripts/goal.gd")
const LAVA_SCRIPT := preload("res://scripts/lava.gd")
const SPAWNER_SCRIPT := preload("res://scripts/rocket_spawner.gd")
const GOOMBA_TEX = preload("res://assets/goomba.png")
const COIN_TEX = preload("res://assets/chocolate_icecream.png")
const FLAG_TEX := preload("res://assets/flag.png")
const GROUND_TEX := preload("res://assets/tile_ground.png")
const STONE_TEX  := preload("res://assets/tile_stone.png")
# Background textures loaded at runtime (files may not be imported yet at parse time)
var _bg_mountain:  Texture2D = null
var _bg_cloud:     Texture2D = null
var _bg_tree:      Texture2D = null
var _bg_waterfall: Texture2D = null
const SFX_BGM = preload("res://assets/backround.mp3")
const SFX_LEVEL_FINISH = preload("res://assets/level_finish.mp3")

@onready var _hud:    CanvasLayer      = $HUD
@onready var _player: CharacterBody2D = $Player
@onready var _world:  Node2D           = $World
@onready var _sky:    ColorRect        = $Sky
@onready var _camera: Camera2D         = $Camera2D

var _background: Node2D = null

var _ending := false
var _bgm: AudioStreamPlayer
var _sfx_finish: AudioStreamPlayer

# Level data. Each ground / platform is [x_left, y_top, width, height].
# Coordinates are in scene pixels; ground surface sits at y=256.
var _levels: Array = [
	# ---------- LEVEL 1: Gentle intro ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 640,
		"grounds": [[0, 256, 640, 32]],
		"platforms": [[288, 208, 64, 16]],
		"goombas": [Vector2(200, 240), Vector2(430, 240)],
		"coins": [Vector2(80, 220), Vector2(120, 220), Vector2(160, 220),
				  Vector2(300, 180), Vector2(340, 180)],
		"goal": Vector2(610, 240),
	},
	# ---------- LEVEL 2: First gap ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 880,
		"grounds": [[0, 256, 280, 32], [360, 256, 520, 32]],
		"platforms": [[290, 220, 40, 12]],
		"goombas": [Vector2(150, 240), Vector2(500, 240), Vector2(700, 240)],
		"coins": [Vector2(100, 220), Vector2(140, 220), Vector2(290, 200),
				  Vector2(450, 220), Vector2(600, 220), Vector2(700, 200)],
		"goal": Vector2(850, 240),
	},
	# ---------- LEVEL 3: Multi-platform ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1000,
		"grounds": [[0, 256, 200, 32], [260, 256, 200, 32], [520, 256, 480, 32]],
		"platforms": [[210, 220, 40, 12], [420, 190, 40, 12],
					  [490, 220, 40, 12], [700, 200, 64, 16]],
		# Invisible stepping stone to reach the high [700,200] platform.
		"invisible": [[660, 224, 30, 8]],
		"goombas": [Vector2(100, 240), Vector2(340, 240),
					Vector2(580, 240), Vector2(780, 184)],
		"coins": [Vector2(60, 220), Vector2(100, 220), Vector2(210, 200),
				  Vector2(420, 170), Vector2(700, 176), Vector2(730, 176),
				  Vector2(760, 176), Vector2(900, 220)],
		"goal": Vector2(960, 240),
	},
	# ---------- LEVEL 4: Stairs + more pits + first rocket ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1140,
		"grounds": [[0, 256, 180, 32], [260, 256, 120, 32],
					[460, 256, 160, 32], [700, 256, 380, 32]],
		# Raised the previously-unreachable platforms (were at y=200 / y=160).
		# Jump peak is ~50px, so high platforms live at y>=214 and climb stairs.
		"platforms": [[190, 220, 40, 12], [390, 214, 40, 12],
					  [630, 214, 40, 12], [810, 214, 50, 12],
					  [880, 186, 50, 12], [950, 156, 50, 12]],
		"goombas": [Vector2(100, 240), Vector2(300, 240), Vector2(530, 240),
					Vector2(820, 208), Vector2(960, 240), Vector2(1030, 240)],
		"coins": [Vector2(40, 220), Vector2(80, 220), Vector2(190, 200),
				  Vector2(290, 220), Vector2(390, 194), Vector2(630, 194),
				  Vector2(810, 194), Vector2(880, 166), Vector2(950, 136),
				  Vector2(1050, 220)],
		"rockets": [{"pos": Vector2(1110, 200), "dir": Vector2(-1, 0),
					 "speed": 140.0, "interval": 2.2, "life": 10.0,
					 "y_range": Vector2(0, 60)}],
		"goal": Vector2(1080, 240),
	},
	# ---------- LEVEL 5: Tight platforming ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1320,
		"grounds": [[0, 256, 120, 32], [200, 256, 80, 32], [360, 256, 80, 32],
					[520, 256, 100, 32], [700, 256, 120, 32], [900, 256, 400, 32]],
		"platforms": [[140, 210, 40, 12], [290, 195, 40, 12],
					  [450, 195, 40, 12], [630, 195, 40, 12],
					  [820, 195, 40, 12], [1000, 210, 64, 12],
					  [1100, 170, 48, 12]],
		# Invisible stepping stones next to each high (y=195) platform —
		# otherwise the 61px rise from ground exceeds the jump peak.
		"invisible": [[282, 225, 20, 6], [442, 225, 20, 6],
					  [622, 225, 20, 6], [825, 225, 20, 6]],
		"goombas": [Vector2(60, 240), Vector2(240, 240), Vector2(390, 240),
					Vector2(560, 240), Vector2(740, 240), Vector2(1000, 240),
					Vector2(1150, 240), Vector2(1220, 240)],
		"coins": [Vector2(40, 220), Vector2(80, 220), Vector2(140, 190),
				  Vector2(290, 175), Vector2(450, 175), Vector2(630, 175),
				  Vector2(820, 175), Vector2(1000, 190), Vector2(1100, 150),
				  Vector2(1260, 220)],
		"lava": [[120, 272, 80, 16], [280, 272, 80, 16], [440, 272, 80, 16],
				 [620, 272, 80, 16], [820, 272, 80, 16]],
		"rockets": [{"pos": Vector2(1300, 170), "dir": Vector2(-1, 0),
					 "speed": 150.0, "interval": 1.9, "life": 10.0,
					 "y_range": Vector2(0, 90)}],
		"goal": Vector2(1280, 240),
	},
	# ---------- LEVEL 6: Brutal — mostly pits ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1560,
		"grounds": [[0, 256, 100, 32], [800, 256, 120, 32], [1200, 256, 340, 32]],
		"platforms": [[130, 220, 40, 12], [200, 200, 40, 12],
					  [270, 180, 40, 12], [340, 200, 40, 12],
					  [410, 220, 40, 12], [480, 200, 40, 12],
					  [550, 180, 40, 12], [620, 200, 40, 12],
					  [690, 220, 40, 12], [870, 210, 50, 12],
					  [950, 180, 50, 12], [1050, 200, 50, 12],
					  [1150, 220, 40, 12], [1250, 170, 50, 12],
					  [1350, 200, 50, 12], [1430, 160, 50, 12]],
		# Invisible stepping stone: [1150,220] -> [1250,170] is 50px rise
		# over 60px gap, outside the jump window. Mid-height rescue.
		"invisible": [[1200, 200, 30, 6]],
		"goombas": [Vector2(50, 240), Vector2(200, 184), Vector2(410, 204),
					Vector2(690, 204), Vector2(860, 240), Vector2(1260, 240),
					Vector2(1350, 240), Vector2(1430, 144), Vector2(1480, 240)],
		"coins": [Vector2(40, 220), Vector2(130, 200), Vector2(270, 160),
				  Vector2(550, 160), Vector2(870, 190), Vector2(950, 160),
				  Vector2(1050, 180), Vector2(1250, 150), Vector2(1430, 140),
				  Vector2(1500, 220)],
		"lava": [[100, 272, 700, 16], [920, 272, 280, 16]],
		"rockets": [
			{"pos": Vector2(1540, 150), "dir": Vector2(-1, 0),
			 "speed": 165.0, "interval": 1.7, "life": 10.0,
			 "y_range": Vector2(0, 110)},
			{"pos": Vector2(80, 140), "dir": Vector2(1, 0),
			 "speed": 155.0, "interval": 2.3, "life": 10.0,
			 "y_range": Vector2(0, 100)},
		],
		"goal": Vector2(1520, 240),
	},
	# ---------- LEVEL 7: The Gauntlet (hardest) ----------
	{
		"player_start": Vector2(30, 220),
		"world_right": 1960,
		"grounds": [[0, 256, 80, 32], [1700, 256, 240, 32]],
		"platforms": [[110, 220, 36, 10], [170, 190, 36, 10],
					  [230, 220, 36, 10], [290, 200, 36, 10],
					  [350, 170, 36, 10], [410, 200, 36, 10],
					  [470, 170, 36, 10], [540, 200, 36, 10],
					  [600, 170, 36, 10], [670, 200, 36, 10],
					  [740, 180, 36, 10], [810, 200, 36, 10],
					  [880, 170, 36, 10], [950, 200, 36, 10],
					  [1020, 170, 36, 10], [1090, 200, 36, 10],
					  [1160, 230, 36, 10], [1230, 200, 36, 10],
					  [1300, 170, 36, 10], [1370, 200, 36, 10],
					  [1440, 170, 36, 10], [1510, 200, 36, 10],
					  [1580, 220, 36, 10], [1650, 240, 36, 10]],
		"goombas": [Vector2(30, 240), Vector2(350, 154), Vector2(540, 184),
					Vector2(740, 164), Vector2(950, 184), Vector2(1160, 214),
					Vector2(1300, 154), Vector2(1510, 184), Vector2(1740, 240),
					Vector2(1800, 240), Vector2(1860, 240)],
		"coins": [Vector2(40, 220), Vector2(110, 200), Vector2(230, 200),
				  Vector2(350, 150), Vector2(540, 180), Vector2(740, 160),
				  Vector2(950, 180), Vector2(1160, 210), Vector2(1440, 150),
				  Vector2(1730, 220), Vector2(1790, 220), Vector2(1850, 220)],
		"lava": [[80, 272, 1620, 16]],
		"rockets": [
			{"pos": Vector2(1930, 140), "dir": Vector2(-1, 0),
			 "speed": 180.0, "interval": 1.5, "life": 12.0,
			 "y_range": Vector2(0, 120)},
			{"pos": Vector2(60, 140), "dir": Vector2(1, 0),
			 "speed": 170.0, "interval": 1.8, "life": 12.0,
			 "y_range": Vector2(0, 100)},
			{"pos": Vector2(1000, 150), "dir": Vector2(-1, 0),
			 "speed": 160.0, "interval": 2.2, "life": 8.0,
			 "y_range": Vector2(-10, 90)},
		],
		"goal": Vector2(1900, 240),
	},
	# ---------- LEVEL 8: Rolling Hills ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 960,
		"grounds": [[0, 256, 240, 32], [320, 256, 200, 32], [600, 256, 360, 32]],
		"platforms": [[250, 224, 50, 12], [530, 218, 50, 12],
					  [750, 210, 60, 12]],
		"goombas": [Vector2(120, 240), Vector2(400, 240), Vector2(700, 240)],
		"coins": [Vector2(60, 220), Vector2(100, 220), Vector2(250, 200),
				  Vector2(400, 220), Vector2(530, 196), Vector2(750, 186),
				  Vector2(850, 220)],
		"goal": Vector2(920, 240),
	},
	# ---------- LEVEL 9: Two Big Gaps ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1040,
		"grounds": [[0, 256, 200, 32], [300, 256, 240, 32], [640, 256, 400, 32]],
		"platforms": [[210, 222, 50, 12], [560, 220, 50, 12],
					  [800, 208, 60, 16]],
		"goombas": [Vector2(100, 240), Vector2(380, 240), Vector2(500, 240),
					Vector2(750, 240), Vector2(900, 240)],
		"coins": [Vector2(60, 220), Vector2(140, 220), Vector2(210, 200),
				  Vector2(350, 220), Vector2(440, 220), Vector2(560, 196),
				  Vector2(800, 184), Vector2(950, 220)],
		"goal": Vector2(1000, 240),
	},
	# ---------- LEVEL 10: Stepping Stones ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1120,
		"grounds": [[0, 256, 160, 32], [500, 256, 140, 32], [880, 256, 240, 32]],
		"platforms": [[180, 224, 44, 12], [260, 216, 44, 12],
					  [340, 224, 44, 12], [420, 232, 44, 12],
					  [660, 220, 50, 12], [750, 210, 50, 12],
					  [830, 224, 44, 12]],
		"goombas": [Vector2(80, 240), Vector2(260, 200), Vector2(540, 240),
					Vector2(750, 194), Vector2(950, 240)],
		"coins": [Vector2(50, 220), Vector2(180, 200), Vector2(260, 192),
				  Vector2(340, 200), Vector2(540, 220), Vector2(660, 196),
				  Vector2(750, 186), Vector2(1000, 220), Vector2(1060, 220)],
		"goal": Vector2(1080, 240),
	},
	# ---------- LEVEL 11: First Lava Introduction ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1100,
		"grounds": [[0, 256, 200, 32], [280, 256, 200, 32],
					 [560, 256, 200, 32], [840, 256, 260, 32]],
		"platforms": [[210, 222, 50, 12], [490, 222, 50, 12],
					  [770, 214, 50, 12], [950, 206, 60, 12]],
		"lava": [[200, 272, 80, 16], [480, 272, 80, 16]],
		"goombas": [Vector2(100, 240), Vector2(350, 240), Vector2(630, 240),
					Vector2(900, 240), Vector2(1000, 240)],
		"coins": [Vector2(60, 220), Vector2(140, 220), Vector2(210, 198),
				  Vector2(350, 220), Vector2(490, 198), Vector2(630, 220),
				  Vector2(770, 190), Vector2(950, 182), Vector2(1040, 220)],
		"goal": Vector2(1060, 240),
	},
	# ---------- LEVEL 12: Climb and Jump ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1200,
		"grounds": [[0, 256, 160, 32], [360, 256, 160, 32],
					 [720, 256, 120, 32], [1000, 256, 200, 32]],
		"platforms": [[180, 224, 44, 12], [260, 212, 44, 12],
					  [320, 230, 40, 12], [540, 220, 50, 12],
					  [630, 208, 50, 12], [860, 218, 50, 12],
					  [940, 206, 50, 12], [1100, 200, 60, 14]],
		"invisible": [[250, 236, 20, 6]],
		"lava": [[160, 272, 80, 16], [520, 272, 80, 16]],
		"goombas": [Vector2(80, 240), Vector2(260, 196), Vector2(420, 240),
					Vector2(630, 192), Vector2(780, 240),
					Vector2(1050, 240), Vector2(1140, 240)],
		"coins": [Vector2(50, 220), Vector2(180, 200), Vector2(260, 188),
				  Vector2(400, 220), Vector2(540, 196), Vector2(630, 184),
				  Vector2(860, 194), Vector2(1050, 220), Vector2(1100, 176)],
		"goal": Vector2(1160, 240),
	},
	# ---------- LEVEL 13: First Rocket Encounter ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1280,
		"grounds": [[0, 256, 200, 32], [300, 256, 200, 32],
					 [600, 256, 200, 32], [900, 256, 380, 32]],
		"platforms": [[210, 222, 48, 12], [520, 218, 48, 12],
					  [810, 214, 50, 12], [1000, 204, 60, 12],
					  [1100, 190, 50, 12]],
		"lava": [[200, 272, 100, 16], [500, 272, 100, 16]],
		"goombas": [Vector2(100, 240), Vector2(370, 240), Vector2(670, 240),
					Vector2(950, 240), Vector2(1050, 240), Vector2(1200, 240)],
		"coins": [Vector2(60, 220), Vector2(140, 220), Vector2(210, 198),
				  Vector2(370, 220), Vector2(520, 194), Vector2(670, 220),
				  Vector2(810, 190), Vector2(1000, 180), Vector2(1100, 166),
				  Vector2(1220, 220)],
		"rockets": [{"pos": Vector2(1260, 200), "dir": Vector2(-1, 0),
					 "speed": 120.0, "interval": 2.8, "life": 10.0,
					 "y_range": Vector2(0, 40)}],
		"goal": Vector2(1240, 240),
	},
	# ---------- LEVEL 14: Zigzag Platforms ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1400,
		"grounds": [[0, 256, 140, 32], [600, 256, 140, 32],
					 [1100, 256, 300, 32]],
		"platforms": [[160, 224, 44, 12], [240, 210, 44, 12],
					  [320, 224, 44, 12], [400, 210, 44, 12],
					  [480, 224, 44, 12], [560, 236, 40, 12],
					  [760, 220, 50, 12], [850, 204, 50, 12],
					  [940, 220, 50, 12], [1030, 210, 50, 12]],
		"invisible": [[230, 238, 20, 6], [390, 238, 20, 6]],
		"lava": [[140, 272, 120, 16], [740, 272, 120, 16],
				 [920, 272, 100, 16]],
		"goombas": [Vector2(70, 240), Vector2(240, 194), Vector2(400, 194),
					Vector2(620, 240), Vector2(850, 188), Vector2(1150, 240),
					Vector2(1250, 240), Vector2(1350, 240)],
		"coins": [Vector2(40, 220), Vector2(160, 200), Vector2(240, 186),
				  Vector2(320, 200), Vector2(400, 186), Vector2(480, 200),
				  Vector2(620, 220), Vector2(760, 196), Vector2(850, 180),
				  Vector2(1030, 186), Vector2(1200, 220), Vector2(1300, 220)],
		"rockets": [{"pos": Vector2(1380, 190), "dir": Vector2(-1, 0),
					 "speed": 130.0, "interval": 2.4, "life": 10.0,
					 "y_range": Vector2(0, 60)}],
		"goal": Vector2(1360, 240),
	},
	# ---------- LEVEL 15: The Bridge ----------
	{
		"player_start": Vector2(40, 220),
		"world_right": 1560,
		"grounds": [[0, 256, 120, 32], [700, 256, 140, 32],
					 [1320, 256, 240, 32]],
		"platforms": [[140, 224, 44, 12], [220, 210, 44, 12],
					  [300, 224, 44, 12], [380, 206, 44, 12],
					  [460, 224, 44, 12], [540, 214, 44, 12],
					  [620, 230, 44, 12], [860, 218, 50, 12],
					  [950, 204, 50, 12], [1040, 218, 50, 12],
					  [1130, 204, 50, 12], [1220, 220, 50, 12]],
		"invisible": [[210, 238, 20, 6], [370, 238, 20, 6],
					  [940, 236, 20, 6], [1120, 236, 20, 6]],
		"lava": [[120, 272, 580, 16], [840, 272, 480, 16]],
		"goombas": [Vector2(60, 240), Vector2(220, 194), Vector2(380, 190),
					Vector2(540, 198), Vector2(730, 240), Vector2(950, 188),
					Vector2(1130, 188), Vector2(1360, 240), Vector2(1480, 240)],
		"coins": [Vector2(40, 220), Vector2(140, 200), Vector2(220, 186),
				  Vector2(380, 182), Vector2(540, 190), Vector2(730, 220),
				  Vector2(770, 220), Vector2(860, 194), Vector2(950, 180),
				  Vector2(1040, 194), Vector2(1130, 180), Vector2(1400, 220),
				  Vector2(1480, 220)],
		"rockets": [
			{"pos": Vector2(1540, 180), "dir": Vector2(-1, 0),
			 "speed": 140.0, "interval": 2.2, "life": 10.0,
			 "y_range": Vector2(0, 70)},
			{"pos": Vector2(100, 160), "dir": Vector2(1, 0),
			 "speed": 130.0, "interval": 2.6, "life": 10.0,
			 "y_range": Vector2(0, 60)},
		],
		"goal": Vector2(1520, 240),
	},
]


func _ready() -> void:
	# Background music
	_bgm = AudioStreamPlayer.new()
	_bgm.stream = SFX_BGM
	_bgm.volume_db = -10.0
	_bgm.autoplay = true
	add_child(_bgm)
	# Ensure the stream loops
	if _bgm.stream is AudioStreamMP3:
		(_bgm.stream as AudioStreamMP3).loop = true
	_bgm.finished.connect(func(): _bgm.play())
	
	# Level finish sound
	_sfx_finish = AudioStreamPlayer.new()
	_sfx_finish.stream = SFX_LEVEL_FINISH
	_sfx_finish.volume_db = -5.0
	add_child(_sfx_finish)

	# Sky must be furthest back so background elements appear in front of it.
	_sky.z_index = -10

	var data := _get_level_data()
	_build_level(data)
	_camera.make_current()
	_hud.set_level(current_level - start_level + 1)
	_hud.set_coins(total_coins)
	_player.died.connect(_on_player_died)
	for coin in get_tree().get_nodes_in_group("coins"):
		coin.collected.connect(func():
			total_coins += 1
			_hud.set_coins(total_coins)
		)
	for goal in get_tree().get_nodes_in_group("goal"):
		goal.reached.connect(_on_goal_reached)


func _process(_delta: float) -> void:
	if _player == null or _camera == null:
		return
	# Camera tracks player horizontally; y stays fixed so jumps don't scroll.
	var vw_half := 240.0
	var world_right := float(_levels[current_level].get("world_right", 640))
	var min_x := vw_half
	var max_x := maxf(min_x, world_right - vw_half)
	_camera.position.x = clampf(_player.global_position.x, min_x, max_x)
	_camera.position.y = 192.0


func _get_level_data() -> Dictionary:
	var data: Dictionary = _levels[current_level].duplicate(true)
	if mode == "easy":
		data["goombas"] = []
		data.erase("rockets")
		data.erase("lava")
		
		# Expand their widths mildly to ensure jump distances are slightly smaller 
		# but gaps and platforms still exist.
		var new_grounds = []
		for g in data.get("grounds", []):
			var g_copy = g.duplicate()
			g_copy[0] -= 15 # Expand left slightly
			g_copy[2] += 30 # Expand width (+15 right)
			new_grounds.append(g_copy)
		
		var new_platforms = []
		for p in data.get("platforms", []):
			var p_copy = p.duplicate()
			p_copy[0] -= 10 # Expand left slightly
			p_copy[2] += 20 # Expand width (+10 right)
			new_platforms.append(p_copy)
			
		data["grounds"] = new_grounds
		if new_platforms.size() > 0:
			data["platforms"] = new_platforms
	return data


func _build_level(data: Dictionary) -> void:
	for c in _world.get_children():
		c.queue_free()

	if is_instance_valid(_background):
		_background.queue_free()
	_background = Node2D.new()
	_background.z_index = -4
	add_child(_background)
	_create_background(data)

	_player.global_position = data["player_start"]
	_player.velocity = Vector2.ZERO

	_sky.offset_left = -200.0
	_sky.offset_right = float(data["world_right"]) + 200.0
	_sky.offset_top = -400.0
	_sky.offset_bottom = 500.0

	for g in data["grounds"]:
		_create_ground(g[0], g[1], g[2], g[3], false)
	for p in data.get("platforms", []):
		_create_ground(p[0], p[1], p[2], p[3], true)
	for i in data.get("invisible", []):
		_create_invisible_platform(i[0], i[1], i[2], i[3])
	for l in data.get("lava", []):
		_create_lava(l[0], l[1], l[2], l[3])
	for pos in data.get("goombas", []):
		_create_goomba(pos)
	for pos in data.get("coins", []):
		_create_coin(pos)
	for r in data.get("rockets", []):
		_create_rocket_spawner(r)
	_create_goal(data["goal"])

	var left_wall := StaticBody2D.new()
	left_wall.position = Vector2(-20, 256)
	var lw_shape := CollisionShape2D.new()
	var lw_rect := RectangleShape2D.new()
	lw_rect.size = Vector2(40, 1000)
	lw_shape.shape = lw_rect
	left_wall.add_child(lw_shape)
	_world.add_child(left_wall)

	var right_wall := StaticBody2D.new()
	right_wall.position = Vector2(float(data["world_right"]) + 20, 256)
	var rw_shape := CollisionShape2D.new()
	var rw_rect := RectangleShape2D.new()
	rw_rect.size = Vector2(40, 1000)
	rw_shape.shape = rw_rect
	right_wall.add_child(rw_shape)
	_world.add_child(right_wall)


func _bg_sprite(tex: Texture2D, pos: Vector2, z: int) -> void:
	var spr := Sprite2D.new()
	spr.texture      = tex
	spr.position     = pos
	spr.z_index      = z
	spr.z_as_relative = false   # use absolute z so layering is predictable
	_background.add_child(spr)


func _create_background(data: Dictionary) -> void:
	_bg_mountain  = load("res://assets/bg_mountain.png")
	_bg_cloud     = load("res://assets/bg_cloud.png")
	_bg_tree      = load("res://assets/bg_tree.png")
	_bg_waterfall = load("res://assets/bg_waterfall.png")
	if not _bg_mountain or not _bg_cloud or not _bg_tree or not _bg_waterfall:
		return

	var world_right := float(data.get("world_right", 640))
	var ground_y    := 256.0
	var sky_top     := -180.0

	# ---- Mountains: tile 256-wide segments across the full level ----
	var mt_w   := float(_bg_mountain.get_width())
	var mt_h   := float(_bg_mountain.get_height())
	var mt_cnt := int(ceil((world_right + mt_w * 2.0) / mt_w)) + 1
	for i in range(-1, mt_cnt):
		_bg_sprite(_bg_mountain,
				   Vector2(i * mt_w + mt_w * 0.5, ground_y - mt_h * 0.5),
				   -5)

	# ---- Trees: every ~120 game-units, deterministic scatter ----
	var tree_h := float(_bg_tree.get_height())
	var tree_x := 60.0
	var rng    := current_level * 999983 + 12345
	while tree_x < world_right - 30.0:
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var x_off := float(rng % 40) - 20.0
		_bg_sprite(_bg_tree,
				   Vector2(tree_x + x_off, ground_y - tree_h * 0.5),
				   -3)
		rng    = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		tree_x += 100.0 + float(rng % 60)

	# ---- Waterfall: one per level at ~35 % of width ----
	var wf_x := world_right * 0.35
	var wf_h := float(_bg_waterfall.get_height())
	_bg_sprite(_bg_waterfall,
			   Vector2(wf_x, ground_y - wf_h * 0.5),
			   -2)

	# ---- Clouds: 8 scattered across the sky ----
	var cl_w     := float(_bg_cloud.get_width())
	var cloud_ys := [sky_top + 20.0, sky_top + 55.0, sky_top + 95.0, sky_top + 130.0]
	rng = current_level * 31337 + 7
	for i in range(8):
		rng = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var cx := float(rng % int(world_right + cl_w))
		rng    = (rng * 1664525 + 1013904223) & 0x7FFFFFFF
		var cy: float = cloud_ys[rng % cloud_ys.size()]
		_bg_sprite(_bg_cloud, Vector2(cx, cy), -1)


func _create_ground(x: float, y: float, w: float, h: float, is_platform: bool) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(x + w * 0.5, y + h * 0.5)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	shape.shape = rect
	body.add_child(shape)

	var tex := STONE_TEX if is_platform else GROUND_TEX
	var trect := TextureRect.new()
	trect.texture = tex
	trect.size = Vector2(w, h)
	trect.position = Vector2(-w * 0.5, -h * 0.5)
	trect.stretch_mode = TextureRect.STRETCH_TILE
	trect.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	trect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(trect)

	_world.add_child(body)


func _create_invisible_platform(x: float, y: float, w: float, h: float) -> void:
	# A collidable but invisible stepping stone used to rescue jumps that
	# would otherwise be impossible with the player's ~50px jump peak.
	var body := StaticBody2D.new()
	body.position = Vector2(x + w * 0.5, y + h * 0.5)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, h)
	shape.shape = rect
	body.add_child(shape)
	_world.add_child(body)


func _create_lava(x: float, y: float, w: float, h: float) -> void:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	area.position = Vector2(x + w * 0.5, y + h * 0.5)

	var shape := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(w, h)
	shape.shape = rs
	area.add_child(shape)

	var crust := ColorRect.new()
	crust.offset_left = -w * 0.5
	crust.offset_right = w * 0.5
	crust.offset_top = -h * 0.5
	crust.offset_bottom = -h * 0.5 + 3.0
	crust.color = Color(1.0, 0.85, 0.2)
	crust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(crust)

	var body := ColorRect.new()
	body.offset_left = -w * 0.5
	body.offset_right = w * 0.5
	body.offset_top = -h * 0.5 + 3.0
	body.offset_bottom = h * 0.5
	body.color = Color(0.95, 0.25, 0.05)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(body)

	area.set_script(LAVA_SCRIPT)
	_world.add_child(area)


func _create_rocket_spawner(data: Dictionary) -> void:
	var s := Node2D.new()
	s.position = data["pos"]
	s.set_script(SPAWNER_SCRIPT)
	s.dir = data.get("dir", Vector2.LEFT)
	s.speed = float(data.get("speed", 160.0))
	s.interval = float(data.get("interval", 2.0))
	s.life = float(data.get("life", 8.0))
	s.y_range = data.get("y_range", Vector2.ZERO)
	s.x_range = data.get("x_range", Vector2.ZERO)
	_world.add_child(s)


func _create_goomba(pos: Vector2) -> void:
	var g := CharacterBody2D.new()
	g.add_to_group("enemies")
	g.collision_layer = 4
	g.collision_mask = 1
	g.position = pos

	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = GOOMBA_TEX
	# 32x32 mouse at 0.65 scale = ~21 game units tall, matching cat visually
	sprite.scale = Vector2(0.65, 0.65)
	# Offset up so mouse feet align with the collision box bottom (body half=5)
	sprite.position = Vector2(0, -4)
	g.add_child(sprite)

	var body_shape := CollisionShape2D.new()
	body_shape.name = "CollisionShape2D"
	body_shape.position = Vector2(0, 1)
	var brs := RectangleShape2D.new()
	brs.size = Vector2(12, 10)
	body_shape.shape = brs
	g.add_child(body_shape)

	var stomp := Area2D.new()
	stomp.name = "StompArea"
	stomp.collision_layer = 0
	stomp.collision_mask = 2
	var stomp_shape := CollisionShape2D.new()
	stomp_shape.name = "CollisionShape2D"
	stomp_shape.position = Vector2(0, -6)
	var srs := RectangleShape2D.new()
	srs.size = Vector2(12, 4)
	stomp_shape.shape = srs
	stomp.add_child(stomp_shape)
	g.add_child(stomp)

	var hurt := Area2D.new()
	hurt.name = "HurtArea"
	hurt.collision_layer = 0
	hurt.collision_mask = 2
	var hurt_shape := CollisionShape2D.new()
	hurt_shape.name = "CollisionShape2D"
	hurt_shape.position = Vector2(0, 1)
	var hrs := RectangleShape2D.new()
	hrs.size = Vector2(12, 10)
	hurt_shape.shape = hrs
	hurt.add_child(hurt_shape)
	g.add_child(hurt)

	var ray := RayCast2D.new()
	ray.name = "RayEdge"
	ray.position = Vector2(-8, 6)
	ray.target_position = Vector2(0, 10)
	ray.collision_mask = 1
	g.add_child(ray)

	g.set_script(GOOMBA_SCRIPT)
	_world.add_child(g)


func _create_coin(pos: Vector2) -> void:
	var c := Area2D.new()
	c.add_to_group("coins")
	c.collision_layer = 0
	c.collision_mask = 2
	c.position = pos

	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = COIN_TEX
	var tex_size = COIN_TEX.get_size()
	if tex_size.y > 0:
		var s = 16.0 / tex_size.y
		sprite.scale = Vector2(s, s)
	c.add_child(sprite)

	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rs := RectangleShape2D.new()
	rs.size = Vector2(12, 12)
	shape.shape = rs
	c.add_child(shape)

	c.set_script(COIN_SCRIPT)
	_world.add_child(c)


func _create_goal(pos: Vector2) -> void:
	var g := Area2D.new()
	g.add_to_group("goal")
	g.collision_layer = 0
	g.collision_mask = 2
	g.position = pos

	var sprite := Sprite2D.new()
	sprite.name = "Sprite2D"
	sprite.texture = FLAG_TEX
	g.add_child(sprite)

	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var rs := RectangleShape2D.new()
	rs.size = Vector2(16, 500)
	shape.position.y = -234.0
	shape.shape = rs
	g.add_child(shape)

	g.set_script(GOAL_SCRIPT)
	_world.add_child(g)


func _on_player_died() -> void:
	if _ending:
		return
	_ending = true
	if mode == "easy" or mode == "medium":
		_hud.show_mark("cross")
	_hud.show_message("Oops!")
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()


func _get_end_level() -> int:
	if mode == "medium":
		return MEDIUM_END
	return EASY_END


func _on_goal_reached() -> void:
	if _ending:
		return
	_ending = true
	_bgm.stop()
	_sfx_finish.play()
	var display_num := current_level - start_level + 1
	current_level += 1
	var end_lvl := _get_end_level()
	if current_level >= end_lvl:
		if mode == "easy" or mode == "medium":
			_hud.show_mark("tick")
		_hud.show_message("GAME COMPLETE!")
		await get_tree().create_timer(3.0).timeout
		current_level = 0
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	else:
		if mode == "easy" or mode == "medium":
			_hud.show_mark("tick")
		_hud.show_message("LEVEL %d CLEARED!" % display_num)
		await get_tree().create_timer(1.5).timeout
		get_tree().reload_current_scene()

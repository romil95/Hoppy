extends Control

const Level = preload("res://scripts/level.gd")


func _ready() -> void:
	var easy = get_node_or_null("VBox/EasyButton")
	var med  = get_node_or_null("VBox/MediumButton")
	if easy:
		easy.pressed.connect(_on_easy)
		easy.grab_focus()
	if med:
		med.pressed.connect(_on_medium)


func _on_easy() -> void:
	Level.mode          = "easy"
	Level.current_level = Level.EASY_START
	Level.start_level   = Level.EASY_START
	Level.total_coins   = 0
	get_tree().change_scene_to_file("res://scenes/Level1.tscn")


func _on_medium() -> void:
	Level.mode          = "medium"
	Level.current_level = Level.MEDIUM_START
	Level.start_level   = Level.MEDIUM_START
	Level.total_coins   = 0
	get_tree().change_scene_to_file("res://scenes/Level1.tscn")

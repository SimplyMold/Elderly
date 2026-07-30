extends Control

@onready var start_button = $MarginContainer/VBoxContainer/StartButton
@onready var options_button = $MarginContainer/VBoxContainer/OptionsButton
@onready var exit_button = $MarginContainer/VBoxContainer/ExitButton

func _ready():
	# VERY IMPORTANT: Unlock the mouse so the player can actually click the buttons!
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Connect the buttons
	start_button.pressed.connect(_on_start_pressed)
	options_button.pressed.connect(_on_options_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

func _on_start_pressed():
	# Replace "res://main.tscn" with your actual main level file path!
	get_tree().change_scene_to_file("res://scenes/Main_Game.tscn")

func _on_options_pressed():
	# We will build this next!
	print("Options menu clicked!")

func _on_exit_pressed():
	get_tree().quit()

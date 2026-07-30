extends StaticBody3D

@export var max_hunger: float = 100.0
@export var hunger_drain_rate: float = 2.0 # She loses 2 hunger per second
var current_hunger: float

var is_dead: bool = false

# References to our UI
@onready var game_over_screen = $GameOverScreen
@onready var retry_button = $GameOverScreen/ColorRect/RetryButton 

func _ready():
	current_hunger = max_hunger
	game_over_screen.visible = false
	
	# Connect the retry button so it actually clicks!
	retry_button.pressed.connect(_on_retry_pressed)

func _process(delta):
	# Stop draining if she is already gone
	if is_dead:
		return
		
	# Drain hunger over time
	current_hunger -= hunger_drain_rate * delta
	
	# Check for game over
	if current_hunger <= 0:
		die()

# The player will trigger this function
func feed(amount: float):
	if is_dead:
		return
		
	current_hunger += amount
	current_hunger = clamp(current_hunger, 0.0, max_hunger) # Prevents hunger from going over 100
	print("Grandma fed! Current hunger: ", current_hunger)

func die():
	is_dead = true
	game_over_screen.visible = true
	
	# UNLOCK THE MOUSE! Since the mouse is captured for the FPS camera, 
	# we must free it so the player can actually click the Try Again button.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE 

func _on_retry_pressed():
	# This instantly reloads whatever scene you are currently playing
	get_tree().reload_current_scene()

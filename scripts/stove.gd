extends StaticBody3D

@onready var raw_meat_mesh = $RawMeatMesh
@onready var cooked_meat_mesh = $CookedMeatMesh
@onready var cook_timer = $Timer

var is_cooking: bool = false
var has_cooked_meat: bool = false
var player_ref = null

func _ready():
	# Hide both meats when the game starts and set timer to one-shot
	raw_meat_mesh.visible = false
	cooked_meat_mesh.visible = false
	cook_timer.one_shot = true
	cook_timer.timeout.connect(_on_cook_timer_timeout)

func start_cooking(player):
	player_ref = player
	is_cooking = true
	has_cooked_meat = false
	
	# Show raw meat and start the 10 second timer
	raw_meat_mesh.visible = true
	cook_timer.start(10.0)

func _on_cook_timer_timeout():
	is_cooking = false
	has_cooked_meat = true
	
	# Swap the visual meshes
	raw_meat_mesh.visible = false
	cooked_meat_mesh.visible = true
	
	# Send the prompt to the player's screen!
	if player_ref and player_ref.has_method("show_message"):
		player_ref.show_message("Meat is ready!")

func take_cooked_meat():
	has_cooked_meat = false
	cooked_meat_mesh.visible = false

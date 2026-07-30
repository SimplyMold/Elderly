extends CharacterBody3D

@export_category("Movement Settings")
@export var walk_speed: float = 3.0       
@export var sprint_speed: float = 6.0
@export var mouse_sensitivity: float = 0.002 

@export_category("Stamina Settings")
@export var max_stamina: float = 100.0
@export var stamina_drain_rate: float = 20.0
@export var stamina_regen_rate: float = 15.0

@export_category("UI & Camera")
@export var stamina_bar: ProgressBar 
@export var ui_fade_speed: float = 3.0 
@export var camera: Camera3D 
@export var flashlight: SpotLight3D 

@export_category("Combat")
@export var raycast: RayCast3D 

@export_category("Combat Effects")
@export var gun_sound: AudioStreamPlayer  # <-- DRAG GunSound HERE
@export var screen_flash: ColorRect       # <-- DRAG ScreenFlash HERE
@export var flash_decay_speed: float = 25.0 # Very high number = lightning fast fade

@export_category("Head Bobbing")
@export var bob_frequency: float = 2.0  
@export var bob_amplitude: float = 0.05

@export_category("Inventory")
@export var pickup_label: Label 
var meat_count: int = 0
var cooked_meat_count: int = 0
var label_alpha: float = 0.0 

var current_stamina: float
var is_sprinting: bool = false

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var bob_time: float = 0.0
var camera_initial_pos: Vector3

func _ready():
	current_stamina = max_stamina
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	if stamina_bar:
		stamina_bar.max_value = max_stamina
		stamina_bar.value = current_stamina
		stamina_bar.modulate.a = 0.0 
		
	if camera:
		camera_initial_pos = camera.position

func _unhandled_input(event):
	# 1. MOUSE LOOK
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		
		if camera:
			camera.rotate_x(-event.relative.y * mouse_sensitivity)
			camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-89), deg_to_rad(89))
			
	# 2. FLASHLIGHT TOGGLE
	if event.is_action_pressed("toggle_flashlight"):
		if flashlight:
			flashlight.visible = !flashlight.visible
			
	# 3. SHOOTING
	if event.is_action_pressed("shoot"):
		fire_weapon()
		
	# 4. INTERACT (Pick up items / Use Stove)
	if event.is_action_pressed("interact"):
		try_interact()
			
	# 5. ESCAPE TO QUIT
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
	# 1. APPLY GRAVITY
	if not is_on_floor():
		velocity.y -= gravity * delta

	# 2. GET INPUT DIRECTION
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	var is_moving = direction.length() > 0
	var sprint_input = Input.is_action_pressed("sprint")

	# 3. STAMINA LOGIC
	if sprint_input and current_stamina > 0 and is_moving:
		is_sprinting = true
		current_stamina -= stamina_drain_rate * delta
	else:
		is_sprinting = false
		if current_stamina < max_stamina:
			current_stamina += stamina_regen_rate * delta
			
	current_stamina = clamp(current_stamina, 0.0, max_stamina)
	
	# 4. UPDATE AND FADE THE UI BAR
	if stamina_bar:
		stamina_bar.value = current_stamina
		var target_alpha = 0.0
		if current_stamina < max_stamina:
			target_alpha = 1.0
		stamina_bar.modulate.a = move_toward(stamina_bar.modulate.a, target_alpha, delta * ui_fade_speed)

	# 5. CALCULATE VELOCITY
	var current_speed = sprint_speed if is_sprinting else walk_speed

	if direction:
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)

	# 6. HEAD BOBBING
	if camera:
		if is_moving and is_on_floor():
			bob_time += delta * current_speed
			var bob_offset = Vector3.ZERO
			
			bob_offset.y = sin(bob_time * bob_frequency) * bob_amplitude
			bob_offset.x = cos(bob_time * bob_frequency * 0.5) * bob_amplitude
			
			camera.position = camera.position.lerp(camera_initial_pos + bob_offset, delta * 10.0)
		else:
			camera.position = camera.position.lerp(camera_initial_pos, delta * 10.0)
			
			if camera.position.distance_to(camera_initial_pos) < 0.01:
				bob_time = 0.0

	# 7. FADE THE PICKUP LABEL
	if pickup_label:
		label_alpha = move_toward(label_alpha, 0.0, delta * 1.5)
		pickup_label.modulate.a = label_alpha
		
	# 8. FADE THE SCREEN FLASH (IMPACT FRAME)
	if screen_flash:
		screen_flash.modulate.a = move_toward(screen_flash.modulate.a, 0.0, delta * flash_decay_speed)

	# 9. MOVE THE PLAYER
	move_and_slide()

# --- HELPER FUNCTION FOR UI ---
func show_message(msg: String):
	if pickup_label:
		pickup_label.text = msg
		label_alpha = 1.0 # Make fully visible so it starts fading out

# --- COMBAT & INTERACTION FUNCTIONS ---

func fire_weapon():
	print("Bang!")
	
	# Play the gunshot sound
	if gun_sound:
		gun_sound.play()
		
	# Flash the screen (Alpha to 0.8 so it's punchy but doesn't perfectly blind you)
	if screen_flash:
		screen_flash.modulate.a = 0.8
	
	if raycast and raycast.is_colliding():
		var target = raycast.get_collider()
		
		if target.is_in_group("deer"):
			if target.has_method("die"):
				target.die()

func try_interact():
	if raycast and raycast.is_colliding():
		var target = raycast.get_collider()
		
		# 1. Did we look at raw meat on the ground?
		if target.is_in_group("meat"):
			target.queue_free() 
			meat_count += 1     
			print("Raw Meat: ", meat_count)
			show_message("+1 Raw Meat")
			
		# 2. Did we look at the stove?
		elif target.is_in_group("stove"):
			if target.has_cooked_meat:
				target.take_cooked_meat()
				cooked_meat_count += 1
				print("Cooked Meat: ", cooked_meat_count)
				show_message("+1 Cooked Meat")
				
			elif not target.is_cooking:
				if meat_count > 0:
					meat_count -= 1 
					target.start_cooking(self) 
					show_message("Cooking started...")
				else:
					show_message("You need raw meat!")
					
		# 3. Did we look at Grandma?
		elif target.is_in_group("grandma"):
			if cooked_meat_count > 0:
				cooked_meat_count -= 1 
				target.feed(30.0)      
				show_message("Fed Grandma!")
				print("Cooked Meat: ", cooked_meat_count)
			else:
				if meat_count > 0:
					show_message("She needs COOKED meat!")
				else:
					show_message("You have no food!")

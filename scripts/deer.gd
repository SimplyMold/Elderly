extends CharacterBody3D

@export var meat_scene: PackedScene
@export var deer_scene: PackedScene # (Optional) Drag your deer.tscn here in the Inspector
@export var min_respawn_time: float = 10.0 # Minimum seconds until respawn
@export var max_respawn_time: float = 20.0 # Maximum seconds until respawn

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var wander_direction: Vector3 = Vector3.ZERO
var speed: float = 2.0

@onready var timer = $Timer
# This finds the AnimationPlayer inside your new imported model!
@onready var anim_player = $DeerModel/AnimationPlayer 

func _ready():
	if timer:
		timer.timeout.connect(_on_timer_timeout)
		# Start the timer for a random time between 2 and 4 seconds
		timer.start(randf_range(2.0, 4.0))
	pick_new_direction()

func _physics_process(delta):
	# 1. Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# 2. Apply the wander direction to our velocity
	velocity.x = wander_direction.x * speed
	velocity.z = wander_direction.z * speed
	
	# 3. Look direction and Animation Logic
	if wander_direction != Vector3.ZERO:
		var look_target = global_position - wander_direction
		var target_transform = transform.looking_at(look_target, Vector3.UP)
		transform = transform.interpolate_with(target_transform, delta * 5.0)
		
		# If we are moving, play the walk animation!
		if anim_player:
			anim_player.play("Deer|Deer_WalkFast_F")
	else:
		# If we are standing still, play the idle animation!
		if anim_player:
			anim_player.play("Deer|Deer_Idle")

	move_and_slide()

func pick_new_direction():
	# 50% chance to just stand still (like it's eating grass)
	if randi() % 2 == 0:
		wander_direction = Vector3.ZERO
	else:
		# Pick a random X and Z direction
		var random_x = randf_range(-1.0, 1.0)
		var random_z = randf_range(-1.0, 1.0)
		# Normalize it so the deer doesn't walk faster diagonally
		wander_direction = Vector3(random_x, 0, random_z).normalized()

func _on_timer_timeout():
	pick_new_direction()
	# Restart the timer with a new random time
	if timer:
		timer.start(randf_range(2.0, 4.0))

func die():
	# 1. Spawn Meat on death
	if meat_scene:
		var spawned_meat = meat_scene.instantiate()
		get_tree().current_scene.add_child(spawned_meat)
		spawned_meat.global_position = self.global_position + Vector3(0, 1, 0)
	
	# 2. Schedule a new deer to respawn after a random delay
	schedule_respawn()

	# 3. Destroy this deer node
	queue_free()

func schedule_respawn():
	var current_scene = get_tree().current_scene
	var respawn_delay = randf_range(min_respawn_time, max_respawn_time)
	
	# Choose a spawn position near where this deer died
	var spawn_pos = global_position + Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))
	
	# SAVE THESE LOCALLY: This prevents the timer from looking for a deleted deer!
	var saved_deer_scene = deer_scene
	var backup_path = self.scene_file_path # Automatically finds the exact file path of this deer scene
	
	# Create a timer directly on the SceneTree so it outlives this deer
	get_tree().create_timer(respawn_delay).timeout.connect(func():
		if is_instance_valid(current_scene):
			var new_deer: Node3D = null
			
			# Check if you dragged it into the inspector first
			if saved_deer_scene:
				new_deer = saved_deer_scene.instantiate()
			# If not, use the automatic backup path!
			elif backup_path != "":
				var loaded_scene = load(backup_path)
				if loaded_scene:
					new_deer = loaded_scene.instantiate()
			
			if new_deer:
				current_scene.add_child(new_deer)
				new_deer.global_position = spawn_pos
				print("A new deer has spawned!")
	)

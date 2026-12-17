extends XRController3D

@export var throw_multiplier: float = 5
@export var velocity_samples: int = 6
@export var flag: bool = false
@export var return_dist: int = 30

@onready var grab_area: Area3D = $Area3D
@onready var ball: RigidBody3D = $"../../WorldEnvironment/Ball"


var held_body: RigidBody3D = null
var candidate_body: RigidBody3D = null
var static_candidate_body: StaticBody3D = null
var spawned_scene: Node = null

var last_pos: Vector3
var velocity_history: Array[Vector3] = []
var v: Vector3
var spot: Vector3
var path: String


func _ready():
	last_pos = global_position


func _physics_process(delta):
	# Track hand velocity (world space), keep a short rolling history
	v = (global_position - last_pos) / delta
	last_pos = global_position
	velocity_history.append(v)
	if velocity_history.size() > velocity_samples:
		velocity_history.pop_front()

	# Carry the held ball with the hand
	if held_body:
		held_body.global_position = grab_area.global_position
	
#	if !flag:
#		if ball.global_position.x > global_position.x + return_dist or ball.global_position.z > global_position.z + return_dist:
##			ball.angular_velocity = Vector3.ZERO
#			velocity_history.clear()
#			spot = global_position
#			spot.x = .5
#			ball.global_position = Vector3(-.5,2,.1)
#			
#		if ball.global_position.x < global_position.x - return_dist or ball.global_position.z < global_position.z - return_dist:
#			ball.linear_velocity = Vector3.ZERO
#			ball.angular_velocity = Vector3.ZERO
#			velocity_history.clear()
##			spot.x = .5
	#		ball.global_position = Vector3(-.5,2,.1)
	##
#	if flag:
#		var distance := global_position.distance_to(ball.global_position)
#		print(distance)
#
func _get_throw_velocity() -> Vector3:
	if velocity_history.is_empty():
		return Vector3.ZERO
	var total := Vector3.ZERO
	for v in velocity_history:
		total += v
	return (total / velocity_history.size()) * throw_multiplier


func _on_body_entered(body):
	if body is RigidBody3D:
		candidate_body = body
	if body is StaticBody3D:
		print("static")
		static_candidate_body = body

func _on_body_exited(body):
	if body == candidate_body:
		candidate_body = null
	if body == static_candidate_body:
		print("body")
		static_candidate_body = null

func _on_button_pressed(button_name: String):
#	if button_name == "by_button":
		#print("return")
#		ball.global_position = Vector3(-.5,2,.1)
#		ball.linear_velocity = Vector3.ZERO
#		ball.angular_velocity = Vector3.ZERO
	
	if button_name == "trigger_click" and candidate_body:
		held_body = candidate_body
		held_body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		held_body.freeze = true
		held_body.linear_velocity = Vector3.ZERO
		held_body.angular_velocity = Vector3.ZERO
		
	if button_name == "ax_button" and static_candidate_body:
		print("game")
		
		if static_candidate_body.name == "Scene2_Button" and path != "res://scenes/BasketballHoop.tscn":
			path = "res://scenes/BasketballHoop.tscn"
			TargetScore.score = 0
			var points_label = get_tree().root.find_child("Points", true, false)
			if points_label:
				points_label.text = "0"
			print("Basketball")
		elif static_candidate_body.name == "Scene1_Button" and path != "res://scenes/BaseballTargets.tscn":
			path = "res://scenes/BaseballTargets.tscn"
			TargetScore.score = 0
			var points_label = get_tree().root.find_child("Points", true, false)
			if points_label:
				points_label.text = "0"
			print("Baseball")
		elif static_candidate_body.name == "Planets":
			path = "res://scenes/PlanetSelect.tscn"
			TargetScore.score = 0
			var points_label = get_tree().root.find_child("Points", true, false)
			if points_label:
				points_label.text = "0"
			print("Planets")

		if path != "" and path != "res://scenes/PlanetSelect.tscn":
			# remove the previous one so they don't stack up
			if is_instance_valid(spawned_scene):
				spawned_scene.queue_free()
			print("end")
			spawned_scene = load(path).instantiate()
			get_tree().current_scene.add_child(spawned_scene)
		elif path == "res://scenes/PlanetSelect.tscn":
			get_tree().change_scene_to_file(path)


func _on_button_released(button_name: String):
	if button_name == "trigger_click" and held_body:
		var ball1 := held_body
		held_body = null

		var throw_velocity := _get_throw_velocity()

		ball1.freeze = false
		ball1.linear_velocity = throw_velocity

		# Re-apply after the physics server has processed the unfreeze
		await get_tree().physics_frame
		if is_instance_valid(ball1):
			ball1.linear_velocity = throw_velocity
		
		await get_tree().create_timer(5).timeout
		ball1.linear_velocity = Vector3.ZERO
		ball1.angular_velocity = Vector3.ZERO
		ball1.global_position = Vector3(-.5,2,.05)

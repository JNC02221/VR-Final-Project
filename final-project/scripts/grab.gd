extends XRController3D

@export var throw_multiplier: float = 5
@export var velocity_samples: int = 6
@export var flag: bool = false
@export var return_dist: int = 30

# Where the ball sits relative to this controller (controller's own space).
# (0, 0, 0) = exactly on the controller. Negative Z = in front of it.
@export var hold_offset: Vector3 = Vector3.ZERO

@onready var grab_area: Area3D = $Area3D
@onready var ball: RigidBody3D = $"../../WorldEnvironment/Ball"

var held_body: RigidBody3D = null
var held_home: Node = null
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
	# Track hand velocity (world space)
	if delta > 0:
		v = (global_position - last_pos) / delta

	last_pos = global_position

	velocity_history.append(v)

	if velocity_history.size() > velocity_samples:
		velocity_history.pop_front()

	# Do not reset the ball while it is being held
	if held_body != ball:

		if !flag:
			if ball.global_position.x > global_position.x + return_dist or ball.global_position.z > global_position.z + return_dist:
				ball.linear_velocity = Vector3.ZERO
				ball.angular_velocity = Vector3.ZERO
				velocity_history.clear()
				spot = global_position
				spot.x = .5
				ball.global_position = Vector3(-1.26, 2, -1)

			if ball.global_position.x < global_position.x - return_dist or ball.global_position.z < global_position.z - return_dist:
				ball.linear_velocity = Vector3.ZERO
				ball.angular_velocity = Vector3.ZERO
				velocity_history.clear()
				spot = global_position
				spot.x = .5
				ball.global_position = Vector3(-1.225, 2, 0.267)

	if flag:
		var distance := global_position.distance_to(ball.global_position)
		print(distance)


func _get_throw_velocity() -> Vector3:
	if velocity_history.is_empty():
		return Vector3.ZERO

	var total := Vector3.ZERO

	for sample in velocity_history:
		total += sample

	return (total / velocity_history.size()) * throw_multiplier


# Nearest ball touching the grab area
func _get_target_ball() -> RigidBody3D:
	var closest: RigidBody3D = null
	var best := INF

	for b in grab_area.get_overlapping_bodies():
		if b is RigidBody3D and not (b.get_parent() is XRController3D):
			var d := b.global_position.distance_to(global_position)

			if d < best:
				best = d
				closest = b

	if closest == null and is_instance_valid(candidate_body):
		if not (candidate_body.get_parent() is XRController3D):
			closest = candidate_body

	return closest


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

	if button_name == "trigger_click" and held_body == null:
		var target := _get_target_ball()

		if target:
			held_body = target
			held_home = target.get_parent()

			# Stop physics before attaching
			held_body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
			held_body.freeze = true

			held_body.linear_velocity = Vector3.ZERO
			held_body.angular_velocity = Vector3.ZERO

			# Attach to controller
			held_body.reparent(self, true)

			# Move ball to holding position
			held_body.transform = Transform3D(Basis.IDENTITY, hold_offset)

			# Clear old velocity samples
			velocity_history.clear()
			last_pos = global_position

	if button_name == "ax_button" and static_candidate_body:
		print("game")

		if static_candidate_body.name == "Scene2_Button" and path != "res://scenes/BasketballHoop.tscn":
			path = "res://scenes/BasketballHoop.tscn"
			print("Basketball")

		elif static_candidate_body.name == "Scene1_Button" and path != "res://scenes/BaseballTargets.tscn":
			path = "res://scenes/BaseballTargets.tscn"
			print("Baseball")

		elif static_candidate_body.name == "Planets":
			path = "res://scenes/PlanetSelect.tscn"
			print("Planets")

		if path != "" and path != "res://scenes/PlanetSelect.tscn":

			# Remove previous scene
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
		var home := held_home

		held_body = null
		held_home = null

		# Calculate throw velocity before releasing
		var throw_velocity := _get_throw_velocity()

		# Find original parent
		if not is_instance_valid(home):
			home = get_tree().current_scene

		# Detach ball while keeping world position
		ball1.reparent(home, true)

		# Restore physics
		ball1.freeze = false

		# Apply throw velocity
		ball1.linear_velocity = throw_velocity

		# Apply again after physics updates
		await get_tree().physics_frame

		if is_instance_valid(ball1):
			if not ball1.freeze:
				ball1.linear_velocity = throw_velocity

		# Reset ball after 5 seconds
		await get_tree().create_timer(5).timeout

		if is_instance_valid(ball1):
			if ball1 != held_body and not (ball1.get_parent() is XRController3D):
				ball1.linear_velocity = Vector3.ZERO
				ball1.angular_velocity = Vector3.ZERO
				ball1.global_position = Vector3(1.26, 2, 1)

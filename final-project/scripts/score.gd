class_name TargetScore
extends Node3D

signal scored(total_score: int)

@export var score_cooldown: float = 0.5

@onready var cart: Node3D = get_node("../Basket")

# Area3D name : points
const ZONES := {"Hoop": 1,"Hoop2": 2,"Hoop3": 3, "Hit": 1, "Hit2": 4, "Hit3": 3, "Hit4":5, "Hit5": 7, "Hit6": 15}

static var score: int = 0
var can_score: bool = true
var label: Label3D
var spot: Vector3


func _ready():
	label = get_tree().root.find_child("Points", true, false)

	for zone_name in ZONES:
		var area := get_node_or_null(zone_name) as Area3D
		if area:
			area.body_entered.connect(_on_zone_entered.bind(ZONES[zone_name]))

func _on_zone_entered(body: Node3D, points: int):
	if not body is RigidBody3D or not can_score:
		return
	
	
	
	score += points
	print("Score: ", score)
	if label:
		label.text = str(score)
	scored.emit(score)

	can_score = false
	await get_tree().create_timer(score_cooldown).timeout
	can_score = true
	
	await get_tree().create_timer(3).timeout
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.global_position = Vector3(-.5,2,.05)
	print(cart.global_position)

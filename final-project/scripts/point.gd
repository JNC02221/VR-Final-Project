extends CollisionShape3D

signal scored(total_score: int)

@onready var label: Label3D = $"../Score_Board/Points"
@export var score_cooldown: float = 0.5   # seconds before the ball can score again

var score: int = 0
var can_score: bool = true





func _on_body_entered(body: Node):
	#print(body.name)
	if body.name == "Hoop" and can_score:
		score += 2
		print("Score: ", score)
		label.text = str(score)
		scored.emit(score)
		

		can_score = false
		await get_tree().create_timer(score_cooldown).timeout
		can_score = true
		
	if body.name == "Hit" and can_score:
		score += 1
		print("Score: ", score)
		label.text = str(score)
		scored.emit(score)

		can_score = false
		await get_tree().create_timer(score_cooldown).timeout
		can_score = true
		
	if body.name == "Hoop3" and can_score:
		score += 4
		print("Score: ", score)
		label.text = str(score)
		scored.emit(score)

		can_score = false
		await get_tree().create_timer(score_cooldown).timeout
		can_score = true


func _on_area_3d_area_entered(area: Area3D) -> void:
	score += 1
	label.text = str(score)

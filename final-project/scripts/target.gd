extends StaticBody3D

signal target_hit

@onready var hit_area: Area3D = $HitArea
@onready var model: Node3D = $Sketchfab_Scene/Sketchfab_model
@onready var normal_scale: Vector3 = model.scale

var recently_hit := false

func _ready():
	hit_area.body_entered.connect(_on_body_entered)

func _on_body_entered(body):
	if body.is_in_group("baseball") and not recently_hit:
		recently_hit = true
		print("Target hit!")
		target_hit.emit()
		_pop()
		# Wait a second so one throw doesn't count twice
		await get_tree().create_timer(1.0).timeout
		recently_hit = false

func _pop():
	# Quick "bump" animation so the player sees the hit
	var tween = create_tween()
	tween.tween_property(model, "scale", normal_scale * 1.15, 0.08)
	tween.tween_property(model, "scale", normal_scale, 0.15)

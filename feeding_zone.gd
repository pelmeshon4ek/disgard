extends Area3D

# Сколько еды давать игроку в секунду
const FOOD_PER_SECOND = 10.0

var player_inside: CharacterBody3D = null

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.has_method("calculate_stats_from_attributes"):
		player_inside = body
		print("Игрок зашел в зону кормёжки.")

func _on_body_exited(body):
	if body == player_inside:
		player_inside = null
		print("Игрок вышел из зоны кормёжки.")

func _physics_process(delta):
	# Если игрок внутри, каждую секунду наполняем шкалу еды
	if player_inside:
		player_inside.eat += FOOD_PER_SECOND * delta

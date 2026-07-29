extends Area3D

# Сколько опыта давать игроку в секунду
const EXP_PER_SECOND = 20.0

var player_inside: CharacterBody3D = null

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	# Проверяем, что вошел именно наш игрок
	if body.has_method("calculate_stats_from_attributes"):
		player_inside = body
		print("Игрок вошел в зону опыта!")

func _on_body_exited(body):
	if body == player_inside:
		player_inside = null
		print("Игрок вышел из зоны опыта.")

func _physics_process(delta):
	# Если игрок стоит в фиолетовом кубе
	if player_inside:
		# Добавляем опыт
		player_inside.current_exp += EXP_PER_SECOND * delta
		
		# Проверяем, набрался ли уровень
		if player_inside.current_exp >= player_inside.max_exp:
			player_inside.level_up()

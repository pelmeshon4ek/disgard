extends Area3D

# Сколько урона наносить игроку в секунду
const DAMAGE_PER_SECOND = 2.0

# Храним ссылку на игрока, если он внутри зоны
var player_inside: CharacterBody3D = null

func _ready():
	# Подключаем встроенные сигналы Godot к функциям ниже
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	# Проверяем, что в зону вошел именно игрок
	if body.has_method("calculate_stats_from_attributes"):
		player_inside = body
		print("Игрок наступил в зону урона!")

func _on_body_exited(body):
	if body == player_inside:
		player_inside = null
		print("Игрок вышел из зоны урона.")

func _physics_process(delta):
	# Если игрок внутри, каждую секунду отнимаем ХП
	if player_inside:
		player_inside.health -= DAMAGE_PER_SECOND * delta

extends Area3D

# Делаем эти переменные наследуемые, чтобы их можно было изменять в инспекторе
@export var base_damage: float = 2.0
@export var base_speed: float = 1.0
var direction: Vector3 = Vector3.FORWARD
var lifetime: float = 4.0

func _ready() -> void:
	# 📡 Подключаем стандартный сигнал на всякий случай
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	var old_position = global_position
	
	# Двигаем файрбол
	global_position += direction * base_speed * delta

	# Проверка пути между старой и новой позицией
	var space_state = get_world_3d().direct_space_state
	
	var query = PhysicsRayQueryParameters3D.create(
		old_position,
		global_position
	)

	# Игнорируем самого себя
	query.exclude = [self]

	var result = space_state.intersect_ray(query)

	if result:
		var hit_object = result.collider

		print(" Снаряд столкнулся с: ", hit_object.name)

		if hit_object.has_method("take_damage"):
			hit_object.take_damage(base_damage)

		queue_free()
		return


	# Таймер жизни
	lifetime -= delta

	if lifetime <= 0:
		queue_free()


func _on_body_entered(body):
	print(" Area столкновение: ", body.name)

	if body.has_method("take_damage"):
		body.take_damage(base_damage)
		
	queue_free()

func set_type(type: String) -> void:
	match type:
		"air":
			base_damage = 1.0
			base_speed = 2.0
		"fire":
			base_damage = 2.0
			base_speed = 1.0
		"water":
			base_damage = 1.5
			base_speed = 0.8
		"stone":
			base_damage = 3.0
			base_speed = 0.6
		_:
			print("Тип '%s' не распознан!" % type)

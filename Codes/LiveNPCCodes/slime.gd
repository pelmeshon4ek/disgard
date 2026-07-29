extends CharacterBody3D

@export var hp: float = 3.0              # Здоровье слизня (умрет от пары файерболов)
var is_enemy_dead: bool = false          # Флаг, чтобы мертвый моб нас не кусал
@export var jump_force_y: float = 6.0    # Сила прыжка вверх
@export var jump_force_forward: float = 5.0 # Сила толчка в сторону игрока
@export var damage: float = 1.0          # Урон игроку
@export var knockback_power: float = 35.0 # Вот она, экстремальная сила слизня!


var player: CharacterBody3D = null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var jump_timer: float = 0.0
var damage_timer: float = 0.0

func _ready() -> void:
	player = get_tree().current_scene.get_node_or_null("player")

func _physics_process(delta: float) -> void:
	# Стандартная гравитация Системы
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		# Когда слизень на земле — он тормозит и копит силы на прыжок
		velocity.x = move_toward(velocity.x, 0.0, delta * 15.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 15.0)
		
		# Моб копит таймер всегда (даже если игрок мертв, он прыгнет в случайную сторону!)
		jump_timer += delta
		if jump_timer >= 1.0: # Прыжок раз в 1 секунду
			jump_timer = 0.0
			_jump_towards_player()

	move_and_slide()
	_handle_body_collisions()

func _jump_towards_player() -> void:
	var dir = Vector3.ZERO
	
	# Если игрок существует и ЖИВ — прыгаем строго на него
	if player and not player.is_dead:
		dir = (player.global_position - global_position)
		dir.y = 0.0
		dir = dir.normalized()
	else:
		# 🌀 СИСТЕМА СБОЯ: Если игрок мертв, слизень хаотично прыгает куда угодно!
		var random_angle = randf_range(0.0, 6.28)
		dir = Vector3(sin(random_angle), 0.0, cos(random_angle)).normalized()
	
	# Толкаем слизня
	velocity.y = jump_force_y
	velocity.x = dir.x * jump_force_forward
	velocity.z = dir.z * jump_force_forward


func _handle_body_collisions() -> void:
	if is_enemy_dead: return
	
	var touched_player: bool = false
	
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var hit_body = collision.get_collider()
		
		if hit_body == self:
			continue
			
		if hit_body == player and not player.is_dead:
			touched_player = true
			damage_timer += get_physics_process_delta_time()
			
			if damage_timer >= 0.5 or damage_timer <= get_physics_process_delta_time():
				if damage_timer >= 0.5:
					damage_timer = 0.0
				
				if player.has_method("take_damage"):
					player.take_damage(damage)
				
				var push_dir = (player.global_position - global_position)
				push_dir.y = 0.0
				
				if push_dir.length() < 0.1:
					push_dir = -player.global_transform.basis.z.normalized()
				else:
					push_dir = push_dir.normalized()
					
				if player.has_method("apply_knockback"):
					# 🥊 Швыряем игрока по горизонтали со всей дури слизня
					player.apply_knockback(push_dir * knockback_power)
					# 🚀 Подкидываем индивидуально на 7 метров вверх!
					player.velocity.y = 7.0
	
	if not touched_player:
		damage_timer = 0.0
		
func take_damage(amount: float) -> void:
	if is_enemy_dead: return
	
	hp -= amount
	print("СИСТЕМА: Слизень получил урон! Осталось HP: ", hp)
	
	# Глитч-эффект: подкинем его немного на месте от взрыва
	velocity.y = 2.0
	
	if hp <= 0.0:
		_die()

func _die() -> void:
	is_enemy_dead = true
	print("СИСТЕМА: Структура Слизня полностью аннигилирована! Начисляем опыт...")
	
	# Триггерим начисление опыта игроку (если у тебя в игроке опыт копится в current_exp)
	if player and player.has_method("calculate_stats_from_attributes"):
		player.current_exp += 25.0 # Даем 25 опыта за слизня
		print("СИСТЕМА: Игрок получил 25 опыта! Текущий опыт: ", player.current_exp)
		# Проверяем, не апнул ли игрок уровень
		if player.current_exp >= player.max_exp:
			player.level_up()
	
	# Удаляем моба из мира
	queue_free()

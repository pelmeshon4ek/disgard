class_name SpecialRecipes
extends Node

# Временный прелоад снаряда (в Шаге 4 мы заменим его на универсальный BaseProjectile)
const BALL_SCENE = preload("res://Scene/magicSpells/BaseProjectileBall.tscn")

# Основная функция проверки рецептов
static func execute_recipe(code: String, player: CharacterBody3D, manager: Node) -> bool:
	match code:
		"414141": # --- РЕЦЕПТ: ПУЛЕМЕТ ---
			var mana_cost = 3.0
			if _has_resources(player, mana_cost):
				_consume_resources(player, mana_cost)
				_cast_machinegun(player)
				print("ВЗЛОМ: Активирован пулеметный каст!")
				return true
			else:
				print("СИСТЕМА: Недостаточно маны для пулемета!")
				return true # Возвращаем true, чтобы код не ушел в процедурный парсер

		"41231": # --- РЕЦЕПТ: НЕСТАБИЛЬНАЯ МАГМА ---
			var mana_cost = 3.5
			if _has_resources(player, mana_cost):
				_consume_resources(player, mana_cost)
				_spawn_custom_projectile(player, 8.0, 3.0, 8.0)
				print("ВЗЛОМ: Сгенерирована нестабильная магма!")
				return true
			else:
				print("СИСТЕМА: Недостаточно маны для магмы!")
				return true

	# Если код не совпал ни с одним уникальным рецептом
	return false

# --- ЛОГИКА УНИКАЛЬНЫХ ЗАКЛИНАНИЙ ---

# Каст пулемета (3 снаряда с задержкой 0.15 сек)
static func _cast_machinegun(player: CharacterBody3D) -> void:
	for i in range(3):
		if not is_instance_valid(player): break
		_spawn_custom_projectile(player, 25.0, 0.8, 0.8)
		await player.get_tree().create_timer(0.15).timeout

# Универсальный спавнер для уникальных рецептов
static func _spawn_custom_projectile(player: CharacterBody3D, speed: float, scale_val: float, damage: float) -> void:
	if BALL_SCENE == null: return

	var projectile = BALL_SCENE.instantiate()
	player.get_tree().current_scene.add_child(projectile)

	var cast_node = player.get_node_or_null("Head/CastPoint")
	projectile.global_position = cast_node.global_position if cast_node else player.global_position

	# Направление выстрела
	if player.get("head"):
		projectile.direction = -player.head.global_transform.basis.z.normalized()
	else:
		projectile.direction = -player.global_transform.basis.z.normalized()
	
	# Применение параметров
	if "base_speed" in projectile: projectile.base_speed = speed
	if "base_damage" in projectile: projectile.base_damage = damage
	projectile.scale = Vector3(scale_val, scale_val, scale_val)

# --- ПРОВЕРКА И СНИТИЕ РЕСУРСОВ ---

static func _has_resources(player: CharacterBody3D, mana_cost: float) -> bool:
	var stamina_cost = player.MAGIC_STAMINA_COST if "MAGIC_STAMINA_COST" in player else 0.0
	return player.mana >= mana_cost and player.stamina >= stamina_cost

static func _consume_resources(player: CharacterBody3D, mana_cost: float) -> void:
	player.mana -= mana_cost
	if "MAGIC_STAMINA_COST" in player:
		player.stamina -= player.MAGIC_STAMINA_COST

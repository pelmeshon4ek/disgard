extends Node
class_name AchievementTracker

# Ссылка на игрока (родительский узел)
@onready var player = get_parent()

# База данных ачивок
var achievements: Dictionary = {
	"beta_test": {
		"id": "beta_test",
		"title": "Бета-тест",
		"description": "Вы одним из первых ступили в этот несовершенный, но полный тайн мир.",
		"bonus_text": "+10 к Макс. HP",
		"unlocked": false
		,
		"Storng": {
		"id": "Storng",
		"title": "Сила титана",
		"description": "Прокачали только силу и достигли значения 100.",
		"bonus_text": "+100 к урону",
		"unlocked": false
		
			}
		}
	}

func _ready() -> void:
	# Выдаем ачивку Бета-теста при старте
	call_deferred("unlock_achievement", "beta_test")
	
	call_deferred("unlock_achievement", "Strong")
	
func unlock_achievement(ach_id: String) -> void:
	if achievements.has(ach_id):
		var ach = achievements[ach_id]
		if not ach["unlocked"]:
			ach["unlocked"] = true
			
			# Применяем награду
			_apply_reward(ach_id)
			
			SystemLog.log_achievement("Получено новое достижение: «%s»!" % ach["title"])
			
			# ⬇️ ДОБАВЬ ЭТУ СТРОЧКУ (обновляем UI сразу после выдачи ачивки):
			if player and player.has_method("sync_stats_to_menu"):
				player.sync_stats_to_menu()

# Выдача конкретных бонусов игроку
func _apply_reward(ach_id: String) -> void:
	match ach_id:
		"beta_test":
			if "max_health" in player:
				player.max_health += 10.0
				player.health += 10.0 # Сразу подлечиваем на новые 10 HP
				
		"Strong":
			if "base_damage" in player:
				player.base_damage += 100.0

# Возвращает список ТОЛЬКО РАЗБЛОКИРОВАННЫХ ачивок для передачи в UI
func get_unlocked_achievements() -> Array:
	var unlocked_list: Array = []
	for id in achievements:
		if achievements[id]["unlocked"]:
			unlocked_list.append(achievements[id])
	return unlocked_list

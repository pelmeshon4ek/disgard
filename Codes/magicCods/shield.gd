# shield.gd (скрипт на корне сцены shield.tscn)
extends Area3D

# Здоровье одной пластины щита
var hp: float = 10.0

func _ready() -> void:
	# Добавим щит в группу "shields", чтобы враги понимали, во что стреляют
	add_to_group("shields")

# Функция получения урона (её будут вызывать враги или снаряды при контакте)
func take_damage(amount: float) -> void:
	hp -= amount
	print("ЩИТ: Получен урон! Осталось ХП у этой пластины: ", hp)
	if hp <= 0.0:
		print("ЩИТ: Пластина разрушена!")
		queue_free() # Удаляем только эту конкретную пластину из орбиты!

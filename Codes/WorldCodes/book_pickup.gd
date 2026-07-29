extends Area3D

# Настройки книги, которые можно менять в Инспекторе для каждой копии
@export var item_id: String = "rookie_chronicles"
@export var item_name: String = "Хроники Новичка"

func _ready() -> void:
	# Подключаем встроенный сигнал Godot: когда тело заходит в зону книги
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	# Проверяем, что в зону вошел именно наш игрок (у него есть ссылка на normal_hotbar)
	if body.has_node("HUD/UI_Root/NormalHotbar"):
		var hotbar = body.get_node("HUD/UI_Root/NormalHotbar")
		
		# Запускаем поиск свободного слота среди всех ячеек хотбара предметов
		for i in range(hotbar.slots.size()):
			var slot_num = i + 1
			var label = hotbar.slots[i].get_node("ItemLabel" + str(slot_num))
			
			# Если нашли пустую ячейку, кладем туда книгу
			if label and (label.text == "" or label.text == "---"):
				label.text = item_name # Записываем имя в интерфейс
				print("СИСТЕМА: Игрок подобрал книгу: ", item_name)
				
				# Уничтожаем 3D-модель книги на земле
				queue_free()
				return # Прерываем цикл, чтобы книга не заняла все слоты сразу

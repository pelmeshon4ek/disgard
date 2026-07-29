extends HBoxContainer

# Массив для быстрого доступа к слотам
@onready var slots = [$Slot1, $Slot2, $Slot3]

# Текущий активный слот (0 = Slot1, 1 = Slot2, 2 = Slot3)
var active_slot_index: int = 0

# Индекс для циклической перезаписи заклинаний (0-2)
var overwrite_index: int = 0

func _ready() -> void:
	# При старте игры подсвечиваем самый первый слот
	update_selection_visual()

# Функция изменения активного слота (вызывается из игрока)
func change_active_slot(direction: int) -> void:
	active_slot_index += direction
	
	# Циклическое зацикливание индексов от 0 до 2
	if active_slot_index > 2:
		active_slot_index = 0
	elif active_slot_index < 0:
		active_slot_index = 2
		
	update_selection_visual()

# Обновление белой обводки
func update_selection_visual() -> void:
	for i in range(slots.size()):
		# Ищем ReferenceRect внутри SpellLabel каждого слота
		# Согласно твоей иерархии: Slot -> SpellLabel -> ReferenceRect
		var rect = slots[i].get_node("SpellLabel" + str(i + 1) + "/ReferenceRect")
		if rect:
			rect.visible = (i == active_slot_index)

# Метод получения кода заклинания из текущего выбранного слота
func get_active_spell_code() -> String:
	var current_slot = slots[active_slot_index]
	var label = current_slot.get_node("SpellLabel" + str(active_slot_index + 1))
	# Если в лейбле дефолтный текст или пусто — возвращаем пустую строку
	if label.text == "" or label.text == "---": 
		return ""
	return label.text
	# Поставить активный слот напрямую (для клавиш ALT + 1/2/3)
func set_active_slot(index: int) -> void:
	if index >= 0 and index < slots.size():
		active_slot_index = index
		update_selection_visual()
		
# Запись заклинания в хотбар по правилам (свободный слот или перезапись)
func add_spell_to_hotbar(code_string: String) -> void:
	# 1. Проверяем дубликаты. Если код уже есть в любом слоте — игнорируем добавление
	for i in range(slots.size()):
		var label = slots[i].get_node("SpellLabel" + str(i + 1))
		if label and label.text == code_string:
			print("ХОТБАР: Код ", code_string, " уже сохранен в слоте ", i + 1)
			return

	# 2. Ищем первый свободный слот
	for i in range(slots.size()):
		var label = slots[i].get_node("SpellLabel" + str(i + 1))
		if label and (label.text == "" or label.text == "---"):
			label.text = code_string
			print("ХОТБАР: Записано в свободный слот ", i + 1, " -> ", code_string)
			return

	# 3. Если все заняты — циклическая перезапись по индексу overwrite_index
	var target_label = slots[overwrite_index].get_node("SpellLabel" + str(overwrite_index + 1))
	if target_label:
		target_label.text = code_string
		print("ХОТБАР: Все слоты заняты. Перезаписан слот ", overwrite_index + 1, " -> ", code_string)
		
		# Сдвигаем индекс циклической перезаписи (0 -> 1 -> 2 -> 0)
		overwrite_index = (overwrite_index + 1) % 3

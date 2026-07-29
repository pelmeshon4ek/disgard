extends HBoxContainer

# Массив для быстрого доступа ко всем 6 слотам предметов
@onready var slots = [$Slot1, $Slot2, $Slot3, $Slot4, $Slot5, $Slot6]

# Текущий активный слот предмета (0 = Slot1 ... 5 = Slot6)
var active_item_index: int = 0

func _ready() -> void:
	# При старте игры подсвечиваем самый первый слот
	update_selection_visual()

# Функция изменения активного слота (вызывается из игрока)
func set_active_slot(index: int) -> void:
	if index >= 0 and index < slots.size():
		active_item_index = index
		update_selection_visual()

# Обновление белой обводки для предметов (строго под твою иерархию)
func update_selection_visual() -> void:
	for i in range(slots.size()):
		var slot_num = i + 1
		# Собираем точный путь: "ItemLabel1/SelectionBorder1", "ItemLabel2/SelectionBorder2" и т.д.
		var path = "ItemLabel" + str(slot_num) + "/SelectionBorder" + str(slot_num)
		var rect = slots[i].get_node_or_null(path)
		if rect:
			rect.visible = (i == active_item_index)

# Метод, который проверяет, какой предмет сейчас в руках
func get_active_item_id() -> String:
	var current_slot = slots[active_item_index]
	var slot_num = active_item_index + 1
	var label = current_slot.get_node("ItemLabel" + str(slot_num))
	if label.text == "" or label.text == "---": 
		return ""
	return label.text 

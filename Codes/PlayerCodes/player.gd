extends CharacterBody3D

# --- Ссылки на базовые узлы ---
@onready var head: Node3D = $Head
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var cam_1p: Camera3D = $Head/Camera3D
@onready var cam_3p: Camera3D = $Head/Camera3D_3P

@onready var system_menu_3d: SystemMenu3D = $HUD/SystemMenu3D# Укажи правильный путь к узлу

# --- Ссылка на Менеджер Магии ---
@onready var magic_manager: Node = $MagicManager
@onready var magic_hotbar = $HUD/UI_Root/MagicHotbar
@onready var normal_hotbar = $HUD/UI_Root/NormalHotbar
@onready var book_read_menu = $HUD/UI_Root/BookReadMenu

var current_code_string: String = ""  # Строка, куда собираются цифры заклинаний
var is_casting_magic: bool = false    # Блокировка движения на время каста

# --- Ссылки на узлы интерфейса ---
@onready var health_bar: ProgressBar = $HUD/UI_Root/StatsContainer/HealthBar
@onready var mana_bar: ProgressBar = $HUD/UI_Root/StatsContainer/ManaBar
@onready var eat_bar: ProgressBar = $HUD/UI_Root/StatsContainer2/EatBar
@onready var stamina_bar: ProgressBar = $HUD/UI_Root/StatsContainer2/StaminaBar
@onready var cast_bar: ProgressBar = $HUD/UI_Root/CastBar
@onready var flamethrower_particles: CPUParticles3D = $Head/CastPoint/FlamethrowerParticles
@onready var flamethrower_area: Area3D = $Head/FlamethrowerArea

@onready var health_text: Label = $HUD/UI_Root/StatsContainer/HealthBar/HealthText
@onready var mana_text: Label = $HUD/UI_Root/StatsContainer/ManaBar/ManaText
@onready var stamina_text: Label = $HUD/UI_Root/StatsContainer2/StaminaBar/StaminaText
@onready var eat_text: Label = $HUD/UI_Root/StatsContainer2/EatBar/EatText

# --- Ссылки на меню смерти ---
@onready var death_menu: PanelContainer = $HUD/UI_Root/DeathMenu
@onready var respawn_button: Button = $HUD/UI_Root/DeathMenu/VBoxContainer/RespawnButton
@onready var spell_book_menu: PanelContainer = $HUD/UI_Root/SpellBookMenu
# --- Ссылки на меню характеристик (внутри 3D Меню Системы) ---
@onready var char_menu: Control = $SystemMenu3D/LeftPanel/SubViewport/LeftUI

# Ссылки на надписи и текст
@onready var name_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/NameRow/NameLabel
@onready var class_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/ClassRow/ClassLabel
@onready var exp_bar: ProgressBar = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/ExpRow/ExpBar
@onready var exp_text: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/ExpRow/ExpBar/ExpText
@onready var points_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/PointsLabel

# Метки характеристик
@onready var str_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/StrRow/StrLabel
@onready var per_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/PerRow/PerLabel
@onready var end_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/EndRow/EndLabel
@onready var cha_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/ChaRow/ChaLabel
@onready var int_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/IntRow/IntLabel
@onready var luk_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/LukRow/LukLabel
@onready var agi_label: Label = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/AgiRow/AgiLabel

# Кнопки прокачки характеристик (+)
@onready var str_button: Button = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/StrRow/StrButton
@onready var per_button: Button = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/PerRow/PerButton
@onready var end_button: Button = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/EndRow/EndButton
@onready var cha_button: Button = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/ChaRow/ChaButton
@onready var int_button: Button = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/IntRow/IntButton
@onready var luk_button: Button = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/LukRow/LukButton
@onready var agi_button: Button = $SystemMenu3D/LeftPanel/SubViewport/LeftUI/PanelContainer/MarginContainer/VBoxContainer/AgiRow/AgiButton

# --- НАСТРОЙКИ ПОЛЕТА ---
@export var can_fly: bool = true
var is_flying: bool = false
const FLY_SPEED = 12.0
const FLY_SPRINT_SPEED = 24.0
const FLY_ACCELERATION = 11.0
const FLY_LAUNCH_IMPULSE = 3.5

# Ссылка на объект тени
var shadow_caster: MeshInstance3D

# --- Константы мыши и физики ---
const MOUSE_SENSITIVITY = 0.002
const TOGGLE_SPEED = 10.0
const HEIGHT_STAND = 2.0
const HEIGHT_CROUCH = 1.0
const HEAD_Y_STAND = 2.4
const HEAD_Y_CROUCH = 0.6
const CROUCH_SPEED = 2.5
var cast_speed_modifier: float = 1.0

# --- Базовые параметры физики ---
const BASE_WALK_SPEED = 4.0
const BASE_SPRINT_SPEED = 5.5
const BASE_CROUCH_SPEED = 2.5
const BASE_JUMP_VELOCITY = 4.5

# --- Скорость падения голода и регенерации ---
const HUNGER_DEGRADATION_SPEED = 0.5
const STARVATION_DAMAGE_SPEED = 1.0
const MAX_HEALTH_REGEN_SPEED = 0.5

# --- СИСТЕМА УРОВНЕЙ И ХАРАКТЕРИСТИК ---
var current_level = 1
var character_class: String = "Без класса"

var current_exp: float = 0.0
var max_exp: float = 100.0
var attribute_points: int = 0

var stat_str = 1
var stat_per = 1
var stat_end = 1
var stat_cha = 1
var stat_int = 1
var stat_agi = 1
var stat_luk = 1

var health: float = 0.0
var mana: float = 0.0
var stamina: float = 0.0
var eat: float = 100.0

var max_health: float = 5.0
var max_mana: float = 10.0
var max_stamina: float = 10.0
var max_eat: float = 100.0

const JUMP_STAMINA_COST = 0.2
const MAGIC_STAMINA_COST = 0.1

var walk_speed = 4.0
var sprint_speed = 5.5
var crouch_speed = 2.5
var jump_velocity = 4.5

# 🏃 Настройки покачивания камеры
const BOB_FREQUENCY = 2.4
const BOB_AMPLITUDE = 0.020
var bob_time = 0.0
var current_blur_amount = 0.0

# 🍽 "Система Тарелки"
const HEAD_FREE_TURN_LIMIT = 0.5
var head_yaw = 0.0

# 🔄 Настройки наклона камеры
const LEAN_MAX_ANGLE = 0.05
const LEAN_SPEED = 10.0
var target_lean_z = 0.0

var speed = 4.0
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

# Состояния
var is_view_3rd_person: bool = false
var is_crouching = false
var is_sprinting = false
var is_menu_open = false
var is_spellbook_open = false
var is_exhausted = false
var is_dead = false
var is_book_open: bool = false
var is_deciphering: bool = false
var reading_progress: float = 0.0
var is_right_shoulder: bool = true
var is_ulting: bool = false

# --- СИСТЕМА ДИАЛОГОВ ---
var is_in_dialogue: bool = false
var is_transitioning_to_dialogue: bool = false 
var dialogue_transition_tween: Tween           
var dialogue_focus_pos: Vector3 = Vector3.ZERO
var dialogue_base_yaw: float = 0.0
var dialogue_base_pitch: float = 0.0

const COMPRESSION_LIMIT_Y = 1.57
const COMPRESSION_LIMIT_X_MIN = -0.87
const COMPRESSION_LIMIT_X_MAX = 0.78
const CAMERA_ELASTICITY = 0.35
const CAMERA_RETURN_SPEED = 9.0
const MAX_EXTRA_Y = 0.35
const MAX_EXTRA_X = 0.25

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if char_menu: char_menu.visible = false
	if death_menu: death_menu.visible = false
	if spell_book_menu: spell_book_menu.visible = false
	
	if health_bar: health_bar.show_percentage = false
	if mana_bar: mana_bar.show_percentage = false
	if stamina_bar: stamina_bar.show_percentage = false
	if eat_bar: eat_bar.show_percentage = false
	
	if respawn_button: respawn_button.pressed.connect(_on_respawn_button_pressed)
	
	if str_button: str_button.pressed.connect(func(): _upgrade_stat("str"))
	if per_button: per_button.pressed.connect(func(): _upgrade_stat("per"))
	if end_button: end_button.pressed.connect(func(): _upgrade_stat("end"))
	if cha_button: cha_button.pressed.connect(func(): _upgrade_stat("cha"))
	if int_button: int_button.pressed.connect(func(): _upgrade_stat("int"))
	if agi_button: agi_button.pressed.connect(func(): _upgrade_stat("agi"))
	if luk_button: luk_button.pressed.connect(func(): _upgrade_stat("luk"))
		
	calculate_stats_from_attributes()
	
	health = max_health
	mana = max_mana
	stamina = max_stamina
	update_ui()
	if head:
		head.rotation.y = PI

	# 👥 СОЗДАНИЕ ЕДИНОЙ ТОНКОЙ ТЕНИ
	_setup_capsule_shadow()

func _setup_capsule_shadow():
	var visuals_node = get_node_or_null("Visuals")
	if visuals_node:
		# Рекурсивно отключаем тени у ВСЕХ мешей в модели
		_disable_shadows_recursive(visuals_node)

	shadow_caster = MeshInstance3D.new()
	var cap = CapsuleMesh.new()
	cap.radius = 0.22 # Тонкая аккуратная капсула
	cap.height = 1.70
	shadow_caster.mesh = cap
	shadow_caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	shadow_caster.position.y = 0.85
	
	if visuals_node:
		visuals_node.add_child(shadow_caster)
	else:
		add_child(shadow_caster)

func _disable_shadows_recursive(node: Node):
	if node is GeometryInstance3D and node != shadow_caster:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)

func calculate_stats_from_attributes():
	max_health = stat_str * 5.0
	max_stamina = 10.0 + (stat_end * 2.0)
	max_mana = 10.0 + (stat_int * 3.0)

	var agi_factor = sqrt(stat_agi - 1) if stat_agi > 1 else 0.0
	walk_speed = BASE_WALK_SPEED + (agi_factor * 0.3)
	sprint_speed = BASE_SPRINT_SPEED + (agi_factor * 0.4)
	crouch_speed = BASE_CROUCH_SPEED + (agi_factor * 0.15)
	jump_velocity = BASE_JUMP_VELOCITY + (agi_factor * 0.15)

	if health_bar: health_bar.max_value = max_health
	if mana_bar: mana_bar.max_value = max_mana
	if stamina_bar: stamina_bar.max_value = max_stamina
	if eat_bar: eat_bar.max_value = max_eat

func update_text_menu():
	if name_label: name_label.text = "???, человек %d-го уровня" % current_level
	if class_label: class_label.text = "Класс: %s" % character_class
	
	if str_label: str_label.text = "Сила: %d" % stat_str
	if per_label: per_label.text = "Восприятие: %d" % stat_per
	if end_label: end_label.text = "Выносливость: %d" % stat_end
	if cha_label: cha_label.text = "Харизма: %d" % stat_cha
	if int_label: int_label.text = "Интеллект: %d" % stat_int
	if agi_label: agi_label.text = "Ловкость: %d" % stat_agi
	if luk_label: luk_label.text = "Удача: %d" % stat_luk
	
	if points_label: points_label.text = "Свободных очков: %d" % attribute_points
	
	var show_buttons = attribute_points > 0
	if str_button: str_button.visible = show_buttons
	if per_button: per_button.visible = show_buttons
	if end_button: end_button.visible = show_buttons
	if cha_button: cha_button.visible = show_buttons
	if int_button: int_button.visible = show_buttons
	if agi_button: agi_button.visible = show_buttons
	if luk_button: luk_button.visible = show_buttons

	if exp_bar:
		exp_bar.max_value = max_exp
		exp_bar.value = current_exp
	if exp_text:
		exp_text.text = "Опыт: %d / %d" % [int(current_exp), int(max_exp)]

func _upgrade_stat(stat_name: String):
	if attribute_points <= 0: return
	attribute_points -= 1
	
	match stat_name:
		"str": stat_str += 1
		"per": stat_per += 1
		"end": stat_end += 1
		"cha": stat_cha += 1
		"int": stat_int += 1
		"agi": stat_agi += 1
		"luk": stat_luk += 1
		
	calculate_stats_from_attributes()
	update_text_menu()
	update_ui()

func level_up():
	current_level += 1
	attribute_points += 5
	max_exp = 100.0 + (current_level * 50.0)
	current_exp = 0.0
	calculate_stats_from_attributes()
	health = max_health
	mana = max_mana
	stamina = max_stamina

func _input(event):
	if is_dead: return
	
	# --- ПЕРЕКЛЮЧЕНИЕ ПОЛЕТА НА КНОПКУ Y ---
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Y and can_fly and not is_menu_open and not is_in_dialogue:
			is_flying = !is_flying
			if is_flying and is_on_floor():
				velocity.y = FLY_LAUNCH_IMPULSE

	# Вращение мыши (МЕХАНИКА «ЯБЛОКА НА ТАРЕЛКЕ» РАБОТАЕТ ВЕЗДЕ)
	if event is InputEventMouseMotion and not is_menu_open and not is_spellbook_open and not is_book_open:
		if is_transitioning_to_dialogue:
			return

		var mouse_move_x = -event.relative.x * MOUSE_SENSITIVITY
		var mouse_move_y = -event.relative.y * MOUSE_SENSITIVITY
			
		target_lean_z = clamp(event.relative.x * 0.005, -LEAN_MAX_ANGLE, LEAN_MAX_ANGLE)
			
		if head:
			head.rotate_x(mouse_move_y)
			
			if is_in_dialogue:
				var max_offset = 0.55
				head_yaw += mouse_move_x
				head_yaw = clamp(head_yaw, dialogue_base_yaw - max_offset, dialogue_base_yaw + max_offset)
				head.rotation.x = clamp(head.rotation.x, dialogue_base_pitch - max_offset, dialogue_base_pitch + max_offset)
			else:
				var min_look_angle = -0.5 if is_crouching else -0.9
				head.rotation.x = clamp(head.rotation.x, min_look_angle, 1.2)

				head_yaw += mouse_move_x
				if abs(head_yaw) > HEAD_FREE_TURN_LIMIT:
					var overflow = head_yaw - (HEAD_FREE_TURN_LIMIT * sign(head_yaw))
					rotate_y(overflow)
					head_yaw = HEAD_FREE_TURN_LIMIT * sign(head_yaw)
				
			head.rotation.y = head_yaw
			head.rotation.z = 0.0
	
	if not is_spellbook_open and not is_menu_open and not is_in_dialogue:
		if Input.is_key_pressed(KEY_ALT):
			if event is InputEventMouseButton and event.is_pressed():
				if event.button_index == MOUSE_BUTTON_WHEEL_UP and magic_hotbar: magic_hotbar.change_active_slot(-1)
				elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and magic_hotbar: magic_hotbar.change_active_slot(1)
				get_viewport().set_input_as_handled()
			
			if event is InputEventKey and event.pressed and magic_hotbar:
				match event.keycode:
					KEY_1: magic_hotbar.set_active_slot(0)
					KEY_2: magic_hotbar.set_active_slot(1)
					KEY_3: magic_hotbar.set_active_slot(2)
		else:
			if event is InputEventMouseButton and event.is_pressed() and normal_hotbar:
				if event.button_index == MOUSE_BUTTON_WHEEL_UP:
					var next_slot = (normal_hotbar.active_item_index - 1)
					if next_slot < 0: next_slot = 5
					normal_hotbar.set_active_slot(next_slot)
					get_viewport().set_input_as_handled()
				elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					var next_slot = (normal_hotbar.active_item_index + 1) % 6
					normal_hotbar.set_active_slot(next_slot)
					get_viewport().set_input_as_handled()
			
			if event is InputEventKey and event.pressed and normal_hotbar:
				match event.keycode:
					KEY_1: normal_hotbar.set_active_slot(0)
					KEY_2: normal_hotbar.set_active_slot(1)
					KEY_3: normal_hotbar.set_active_slot(2)
					KEY_4: normal_hotbar.set_active_slot(3)
					KEY_5: normal_hotbar.set_active_slot(4)
					KEY_6: normal_hotbar.set_active_slot(5)

	if is_spellbook_open and magic_manager:
		for action in ["code_1", "code_2", "code_3", "code_4", "code_enter", "code_backspace"]:
			if event.is_action_pressed(action):
				magic_manager.process_magic_input(action)
			
		if Input.is_action_just_pressed("change_shoulder") and not is_menu_open and not is_dead:
			is_view_3rd_person = !is_view_3rd_person
			if is_view_3rd_person and cam_3p:
				cam_3p.make_current()
			elif cam_1p:
				cam_1p.make_current()

func _process(_delta):
	if is_dead: return
	
	if Input.is_action_just_pressed("toggle_character_menu") and not is_in_dialogue:
		# Закрываем другие меню, если они были открыты
		if is_spellbook_open:
			is_spellbook_open = false
			if spell_book_menu: spell_book_menu.visible = false
		if is_book_open:
			is_book_open = false
			if book_read_menu: book_read_menu.visible = false
			
		# Открываем / Закрываем наше 3D Меню Системы
		if system_menu_3d:
			system_menu_3d.toggle(cam_1p)
			if system_menu_3d.is_open:
				update_text_menu() # Обновляем статы, если нужно
		
	if Input.is_action_just_pressed("interact") and not is_dead and not is_in_dialogue and normal_hotbar:
		if not is_menu_open and not is_sprinting and not is_spellbook_open:
			var active_item = normal_hotbar.get_active_item_id()
			if active_item != "" and active_item != "---":
				is_book_open = !is_book_open
				if book_read_menu:
					book_read_menu.visible = is_book_open
					if is_book_open:
						book_read_menu.open_book("rookie_chronicles")
				_update_mouse_mode_for_menus()

	if Input.is_action_just_pressed("toggle_spellbook") and not is_book_open and not is_in_dialogue:
		if is_menu_open:
			is_menu_open = false
			if char_menu: char_menu.visible = false
		is_spellbook_open = !is_spellbook_open
		if spell_book_menu: spell_book_menu.visible = is_spellbook_open
		if not is_spellbook_open and magic_manager:
			magic_manager.reset_input()
		_update_mouse_mode_for_menus()
				
	if is_book_open and Input.is_action_just_pressed("ui_cancel"):
		is_book_open = false
		is_deciphering = false
		reading_progress = 0.0
		if book_read_menu: book_read_menu.visible = false
		_update_mouse_mode_for_menus()

	if is_book_open and not is_dead and book_read_menu:
		if Input.is_key_pressed(KEY_F) and book_read_menu.current_side != "":
			is_deciphering = true
			var speed_modifier = 11.0 - current_level
			reading_progress += speed_modifier * _delta * 10.0
			reading_progress = clamp(reading_progress, 0.0, 100.0)
			
			var active_bar = book_read_menu.get_current_progress_bar()
			if active_bar: active_bar.value = reading_progress
			
			if reading_progress >= 100.0:
				var last_page = book_read_menu.current_page_num
				var last_side = book_read_menu.current_side
				var page_key = str(last_page) + "_" + last_side
				
				if not book_read_menu.learned_pages.has(page_key):
					book_read_menu.learned_pages.append(page_key)
				
				is_deciphering = false
				reading_progress = 0.0
				
				if last_page == 3 and last_side == "right":
					is_book_open = false
					if book_read_menu: book_read_menu.visible = false
					_update_mouse_mode_for_menus()
				else:
					book_read_menu._update_current_study_target()
					book_read_menu._update_tab_locks()
		else:
			if is_deciphering:
				is_deciphering = false
				reading_progress = 0.0
				var active_bar = book_read_menu.get_current_progress_bar()
				if active_bar: active_bar.value = 0.0

func _update_mouse_mode_for_menus():
	if is_menu_open or is_book_open:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta):
	if is_in_dialogue or is_dead:
		if is_flying: is_flying = false
		
		# ЖЕСТКО ОБНУЛЯЕМ СКОРОСТЬ, чтобы игрок не взлетал и не скользил
		velocity = Vector3.ZERO 
		
		# Всегда обновляем поворот головы во время диалога
		if head:
			head.rotation.y = head_yaw

		if not is_on_floor(): 
			velocity.y -= gravity * delta
			
		move_and_slide()
		update_ui()
		return

	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")

	# 🦀 УБИРАЕМ ХОДЬБУ КРАБОМ: При нажатии WASD тело плавно поворачивается в сторону движения!
	if input_dir.length() > 0 and abs(head_yaw) > 0.01:
		var yaw_step = head_yaw * delta * 8.0
		rotate_y(yaw_step)
		head_yaw -= yaw_step
		if head:
			head.rotation.y = head_yaw

	# 🙈 Сдвиг туловища назад от 1-го лица при взгляде вниз, чтобы моделька не заслоняла обзор
	var visuals_node = get_node_or_null("Visuals")
	if visuals_node and not is_view_3rd_person and head:
		var look_down_factor = clamp(head.rotation.x, 0.0, 1.2)
		var target_z_offset = -look_down_factor * 0.55
		visuals_node.position.z = move_toward(visuals_node.position.z, target_z_offset, delta * 8.0)
	elif visuals_node:
		visuals_node.position.z = move_toward(visuals_node.position.z, 0.0, delta * 8.0)

	# ==========================================
	# 🚀 РЕЖИМ ПОЛЕТА
	# ==========================================
	if is_flying:
		var fly_dir = Vector3.ZERO
		
		var cam_basis = cam_1p.global_transform.basis if cam_1p else (head.global_transform.basis if head else global_transform.basis)
		fly_dir += cam_basis.x * input_dir.x
		fly_dir += cam_basis.z * input_dir.y
		
		if Input.is_action_pressed("jump"):
			fly_dir += Vector3.UP

		if Input.is_action_pressed("crouch"):
			fly_dir += Vector3.DOWN
			if is_on_floor():
				is_flying = false # Приземление

		if fly_dir.length_squared() > 0:
			fly_dir = fly_dir.normalized()

		var is_sprinting_fly = Input.is_action_pressed("sprint") and fly_dir.length() > 0
		var current_fly_speed = FLY_SPRINT_SPEED if is_sprinting_fly else FLY_SPEED
		
		var target_velocity = fly_dir * current_fly_speed
		velocity = velocity.lerp(target_velocity, delta * FLY_ACCELERATION)
		move_and_slide()

		# 💥 СМЕРТЬ ОТ ВРЕЗАНИЯ НА ВЫСОКОЙ СКОРОСТИ
		if get_slide_collision_count() > 0 and Input.is_action_pressed("sprint"):
			var impact_speed = velocity.length()
			if impact_speed > 13.0:
				take_damage((impact_speed - 10.0) * 3.0)

		# 🛸 НАКЛОН ИГРОКА ПРИ ПОЛЕТЕ
		var target_player_tilt_x = input_dir.y * deg_to_rad(5.0)
		var target_player_tilt_z = -input_dir.x * deg_to_rad(5.0)

		rotation.x = lerp_angle(rotation.x, target_player_tilt_x, delta * 4.0)
		rotation.z = lerp_angle(rotation.z, target_player_tilt_z, delta * 4.0)

		# 🎥 🚀 РАБОЧИЙ FOV ПРЯМО В ПОЛЕТЕ
		var my_camera = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
		if my_camera:
			var target_fov = 105.0 if is_sprinting_fly else 80.0
			my_camera.fov = lerp(my_camera.fov, target_fov, 6.0 * delta)

		update_ui()
		return # Пропускаем ходьбу

	# Выравнивание игрока обратно вертикально при приземлении
	if rotation.x != 0.0 or rotation.z != 0.0:
		rotation.x = lerp_angle(rotation.x, 0.0, delta * 8.0)
		rotation.z = lerp_angle(rotation.z, 0.0, delta * 8.0)

	# ==========================================
	# 🚶 СТАНДАРТНАЯ ФИЗИКА (ХОДЬБА)
	# ==========================================
	if Input.get_vector("move_left", "move_right", "move_forward", "move_backward").length() == 0:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	if is_book_open:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)

	if not is_on_floor():
		velocity.y -= gravity * delta
		
	var target_height = HEIGHT_CROUCH if is_crouching else HEIGHT_STAND
	if collision_shape and collision_shape.shape:
		collision_shape.shape.height = move_toward(collision_shape.shape.height, target_height, delta * TOGGLE_SPEED)
	
	var main_cam = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
	
	var camera_target_crouch_y = -0.4 if is_crouching else 0.0
	var visuals_target_crouch_y = -0.4 if is_crouching else 0.0
	
	if main_cam:
		main_cam.position.y = move_toward(main_cam.position.y, camera_target_crouch_y, delta * TOGGLE_SPEED)
	if visuals_node:
		visuals_node.position.y = move_toward(visuals_node.position.y, visuals_target_crouch_y, delta * TOGGLE_SPEED)

	if Input.is_action_pressed("crouch") and is_on_floor() and not is_menu_open:
		is_crouching = true
		speed = CROUCH_SPEED
	else:
		is_crouching = false

	var direction = Vector3.ZERO
	if head:
		direction = (head.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		direction.y = 0

	if eat > 0: eat -= HUNGER_DEGRADATION_SPEED * delta
	eat = clamp(eat, 0, max_eat)

	var hunger_ratio = eat / max_eat
	var hunger_speed_modifier = remap(hunger_ratio, 0.0, 1.0, 0.5, 1.0)
	
	var active_walk = walk_speed * hunger_speed_modifier * cast_speed_modifier
	var active_sprint = sprint_speed * hunger_speed_modifier * cast_speed_modifier
	var active_crouch = crouch_speed * hunger_speed_modifier * cast_speed_modifier

	if eat <= 0.01:
		health -= STARVATION_DAMAGE_SPEED * delta
	elif eat > 80.0:
		var regen_efficiency = remap(eat, 80.0, 100.0, 0.1, 1.0)
		health += (MAX_HEALTH_REGEN_SPEED * regen_efficiency) * delta
	health = clamp(health, 0, max_health)

	if stamina <= 0.01 and not is_exhausted: is_exhausted = true
	if is_exhausted and stamina >= max_stamina: is_exhausted = false

	var wants_to_sprint = Input.is_action_pressed("sprint") and direction.length() > 0 and is_on_floor() and not is_crouching and not is_exhausted

	var stamina_time_factor = max_stamina / 8.0
	if wants_to_sprint and stamina > 0:
		is_sprinting = true
		speed = active_sprint
		stamina -= (max_stamina / 5.0) * delta
	else:
		is_sprinting = false
		speed = active_crouch if is_crouching else active_walk
		if stamina < max_stamina and is_on_floor():
			stamina += stamina_time_factor * delta

	if mana < max_mana: mana += (max_mana / 10.0) * delta

	stamina = clamp(stamina, 0, max_stamina)
	mana = clamp(mana, 0, max_mana)

	if Input.is_action_just_pressed("jump") and is_on_floor() and not is_crouching:
		if stamina >= JUMP_STAMINA_COST:
			var active_jump_force = jump_velocity if not is_exhausted else (jump_velocity / 2.0)
			velocity.y = active_jump_force
			stamina -= JUMP_STAMINA_COST

	if direction and not is_menu_open:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		
	if Input.is_action_just_pressed("code_enter") and not is_spellbook_open and not is_menu_open and not is_book_open and not is_dead and magic_hotbar:
		var active_code = magic_hotbar.get_active_spell_code()
		if active_code != "":
			var code_len = active_code.length()
			cast_speed_modifier = clamp(1.0 - (code_len * 0.1), 0.1, 1.0)
			is_casting_magic = true
 		
			var cast_duration = (code_len * 0.416) - 0.333
			cast_duration = max(cast_duration, 0.5)
 		
			if cast_bar:
				cast_bar.max_value = cast_duration
				cast_bar.value = 0.0
				cast_bar.visible = true
 			
				var cast_tween = create_tween()
				cast_tween.tween_property(cast_bar, "value", cast_duration, cast_duration)
 		
			await get_tree().create_timer(cast_duration).timeout
 		
			if cast_bar:
				cast_bar.visible = false
 		
			if magic_manager:
				magic_manager.cast_spell_by_code(active_code)
 		
			cast_speed_modifier = 1.0
			is_casting_magic = false
		
	if main_cam:
		if is_on_floor() and velocity.length() > 0.1:
			bob_time += delta * velocity.length()
			var wave_y = sin(bob_time * BOB_FREQUENCY) * BOB_AMPLITUDE
			var wave_x = cos(bob_time * BOB_FREQUENCY * 0.5) * (BOB_AMPLITUDE * 0.5)
			main_cam.position.y = wave_y
			main_cam.position.x = wave_x
			main_cam.position.z = -0.05
		else:
			main_cam.position.y = lerp(main_cam.position.y, 0.0, delta * 10.0)
			main_cam.position.x = lerp(main_cam.position.x, 0.0, delta * 10.0)
			main_cam.position.z = lerp(main_cam.position.z, 0.0, delta * 10.0)
			
	if main_cam and not is_flying:
		main_cam.rotation.z = lerp(main_cam.rotation.z, target_lean_z, delta * LEAN_SPEED)
		target_lean_z = lerp(target_lean_z, 0.0, delta * LEAN_SPEED)

	var motion_blur_rect = get_node_or_null("Head/ColorRect")
	if motion_blur_rect and motion_blur_rect.material:
		var target_blur = abs(target_lean_z) * 0.09
		current_blur_amount = lerp(current_blur_amount, target_blur, delta * 15.0)
		motion_blur_rect.material.set_shader_parameter("blur_amount", current_blur_amount)

	move_and_slide()

	var my_camera = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
	if my_camera:
		var target_fov = 75.0
		if not is_on_floor():
			target_fov = my_camera.fov
		else:
			if is_sprinting and velocity.length() > 0.1:
				target_fov = 85.0
		my_camera.fov = lerp(my_camera.fov, target_fov, 8.0 * delta)
	
	if Input.is_key_pressed(KEY_L): level_up()
	if health <= 0.0: trigger_death()
	
	if Input.is_action_just_pressed("change_shoulder"):
		is_view_3rd_person = !is_view_3rd_person
		if is_view_3rd_person and cam_3p:
			cam_3p.make_current()
		elif cam_1p:
			cam_1p.make_current()

# --- ЕДИНЫЙ РЕЙКАСТ ПРИЦЕЛА ДЛЯ 3D-ИНТЕРФЕЙСОВ (ДИАЛОГИ И МЕНЮ СИСТЕМЫ) ---
	var active_cam = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
	if active_cam:
		var space_state = get_world_3d().direct_space_state
		var ray_origin = active_cam.global_position
		var ray_end = ray_origin - active_cam.global_transform.basis.z * 6.0
		var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		var result = space_state.intersect_ray(query)
		
		if result and result.collider:
			var collider = result.collider
			var parent_board = collider.get_parent()
			
			# 1. Если целимся в диалог с НПС
			if parent_board is DialogueBoard3D:
				var is_clicking = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_just_pressed("interact")
				parent_board.handle_crosshair_aim(result.position, is_clicking)
			
			# 2. Если целимся в 3D Меню Системы (когда оно открыто)
			elif system_menu_3d and system_menu_3d.is_open:
				var click_pressed = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_just_pressed("interact")
				var click_released = Input.is_action_just_released("interact")
				system_menu_3d.handle_crosshair_aim(collider, result.position, click_pressed, click_released)

	update_ui()

func trigger_death():
	if is_dead: return
	is_dead = true
	is_flying = false
	health = 0.0
	target_lean_z = 0.4
	
	is_menu_open = false
	is_spellbook_open = false
	is_in_dialogue = false
	if char_menu: char_menu.visible = false
	if spell_book_menu: spell_book_menu.visible = false
	
	update_ui()
	if death_menu: death_menu.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	velocity = Vector3.ZERO

func _on_respawn_button_pressed():
	is_dead = false
	is_flying = false
	calculate_stats_from_attributes()
	health = max_health
	stamina = max_stamina
	mana = max_mana
	eat = max_eat
	is_exhausted = false
	is_crouching = false
	is_in_dialogue = false
	global_position = Vector3(0.0, 2.0, 0.0)
	velocity = Vector3.ZERO
	if death_menu: death_menu.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	update_ui()

func update_ui():
	var safe_health = clamp(health, 0.0, max_health)
	if health_bar: health_bar.value = safe_health
	if mana_bar: mana_bar.value = mana
	if stamina_bar: stamina_bar.value = stamina
	if eat_bar: eat_bar.value = eat
	
	if health_text: health_text.text = "%.1f / %.1f" % [safe_health, max_health]
	if mana_text: mana_text.text = "%.1f / %.1f" % [safe_health, max_mana]
	if stamina_text: stamina_text.text = "%.1f / %.1f" % [stamina, max_stamina]
	if eat_text: eat_text.text = "%d / %d" % [int(eat), int(max_eat)]

func take_damage(amount: float) -> void:
	if is_dead: return
	health -= amount
	target_lean_z = randf_range(-0.1, 0.1)
	if health <= 0.0:
		trigger_death()

func apply_knockback(push_vector: Vector3) -> void:
	velocity.x = push_vector.x
	velocity.z = push_vector.z
	velocity.y = 3.5

# --- УПРАВЛЕНИЕ КАМЕРОЙ В ДИАЛОГАХ ---
func lock_camera_to(target_pos: Vector3) -> void:
	is_in_dialogue = true
	is_flying = false
	velocity = Vector3.ZERO # Мгновенно гасим любую скорость при входе в диалог!
	is_transitioning_to_dialogue = true
	dialogue_focus_pos = target_pos
	
	if head:
		var dir_xz = Vector3(target_pos.x - global_position.x, 0.0, target_pos.z - global_position.z)
		
		if dir_xz.length_squared() > 0.001:
			dir_xz = dir_xz.normalized()
			
			var current_body_yaw = rotation.y
			var target_body_yaw = atan2(-dir_xz.x, -dir_xz.z)
			var shortest_body_yaw = current_body_yaw + wrapf(target_body_yaw - current_body_yaw, -PI, PI)

			var dir_full = (target_pos - head.global_position).normalized()
			var target_head_pitch = asin(clamp(dir_full.y, -1.0, 1.0))

			if dialogue_transition_tween:
				dialogue_transition_tween.kill()

			dialogue_transition_tween = create_tween().set_parallel(true)

			dialogue_transition_tween.tween_property(self, "rotation:y", shortest_body_yaw, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			dialogue_transition_tween.tween_property(self, "head_yaw", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			dialogue_transition_tween.tween_property(head, "rotation:x", target_head_pitch, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

			dialogue_transition_tween.finished.connect(func():
				dialogue_base_yaw = 0.0
				dialogue_base_pitch = head.rotation.x
				is_transitioning_to_dialogue = false
			)

	_update_mouse_mode_for_menus()

func unlock_camera() -> void:
	is_in_dialogue = false
	is_transitioning_to_dialogue = false
	if dialogue_transition_tween:
		dialogue_transition_tween.kill()
	_update_mouse_mode_for_menus()

extends CharacterBody3D

# ===================================================
# 🎭 РЕЖИМЫ ИГРОКА (Меняются в Инспекторе или кодом)
# ===================================================
enum PlayerMode {
	PEACEFUL,        # Мирный (город, квартира, без оружия и магии)
	MELEE_DESTROYER, # Разрушитель / Мечник (Меч + Прицельная линия)
	CONSOLE_MAGE     # Консольный Маг (Ввод цифр 1-8, магия)
}

@export var current_mode: PlayerMode = PlayerMode.CONSOLE_MAGE:
	set(val):
		current_mode = val
		if is_inside_tree():
			_update_mode_visuals()

# --- Ссылки на базовые узлы ---
@onready var head: Node3D = $Head
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var cam_1p: Camera3D = $Head/Camera3D
@onready var cam_3p: Camera3D = $Head/Camera3D_3P

@onready var system_menu_3d: SystemMenu3D = $SystemMenu3D

# --- Ссылка на Все, что связано с мечом ---
@onready var sword_pivot: Node3D = $Head/Camera3D/WeaponSocket/SwordPivot
var _swing_side: bool = false # Флаг чередования удара (слева-направо / справа-налево)
var _is_attacking: bool = false # Защита от спама кнопкой во время удара

# --- Ссылка на Менеджер Магии ---
@onready var magic_manager: Node = $MagicManager
@onready var magic_hotbar = $HUD/UI_Root/MagicHotbar
@onready var normal_hotbar = $HUD/UI_Root/NormalHotbar
@onready var book_read_menu = $HUD/UI_Root/BookReadMenu

var current_code_string: String = ""  # Строка, куда собираются цифры заклинаний
var is_casting_magic: bool = false    # Блокировка движения на время каста
@onready var magic_menu: MagicMenu = $MagicMenu

@onready var cast_bar: ProgressBar = $HUD/UI_Root/CastBar
@onready var flamethrower_particles: CPUParticles3D = $Head/CastPoint/FlamethrowerParticles
@onready var flamethrower_area: Area3D = $Head/FlamethrowerArea

# --- Ссылки на 2D элементы UI ---
@onready var health_bar = $HUD/UI_Root/StatsContainer1/HealthBar
@onready var health_text: Label = $HUD/UI_Root/StatsContainer1/HealthBar/HealthText

@onready var mana_bar = $HUD/UI_Root/StatsContainer1/ManaBar
@onready var mana_text: Label = $HUD/UI_Root/StatsContainer1/ManaBar/ManaText

@onready var stamina_bar = $HUD/UI_Root/StatsContainer2/StaminaBar
@onready var stamina_text: Label = $HUD/UI_Root/StatsContainer2/StaminaBar/StaminaText

@onready var eat_bar = $HUD/UI_Root/StatsContainer2/EatBar
@onready var eat_text: Label = $HUD/UI_Root/StatsContainer2/EatBar/EatText

# --- Ссылки на меню смерти ---
@onready var death_menu: PanelContainer = $HUD/UI_Root/DeathMenu
@onready var respawn_button: Button = $HUD/UI_Root/DeathMenu/VBoxContainer/RespawnButton
@onready var spell_book_menu: PanelContainer = get_node_or_null("HUD/UI_Root/SpellBookMenu") as PanelContainer

# --- Визуальные узлы ---
@onready var level_up_light: OmniLight3D = $LevelUpLight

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
const HEAD_FREE_TURN_LIMIT = 0.6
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
var _prev_lmb_pressed: bool = false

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

# ⚔️ ПЕРЕМЕННЫЕ ВЕКТОРНОГО ФЕХТОВАНИЯ
var _flick_vector: Vector2 = Vector2.ZERO
const FLICK_THRESHOLD: float = 35.0 # Порог длины рывка мыши
var _is_guarding_active: bool = false
var _last_mouse_delta: Vector2 = Vector2.ZERO

@export var attack_range: float = 4.0 # Дистанция атаки меча в метрах (поставь 4.0, 5.0 или сколько хочешь!)
var targeting_decal: Decal # Проектор линии из SAO!
var last_hit_point: Vector3 = Vector3.ZERO
var is_targeting_enemy: bool = false
var current_target_enemy: Node3D = null

# ===================================================
# 🎥 ИМПУЛЬС ИНЕРЦИИ КАМЕРЫ ОТ УДАРА МЕЧА
# ===================================================
var cam_impulse_rot: Vector3 = Vector3.ZERO

func apply_strike_camera_impulse(rot_offset: Vector3, duration: float) -> void:
	var tw = create_tween()
	# Быстрый наклон головы за мечом
	tw.tween_property(self, "cam_impulse_rot", rot_offset, duration * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# Плавное возвращение
	tw.tween_property(self, "cam_impulse_rot", Vector3.ZERO, duration * 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if death_menu: death_menu.visible = false
	if spell_book_menu: spell_book_menu.visible = false
	
	if respawn_button: respawn_button.pressed.connect(_on_respawn_button_pressed)
	if system_menu_3d: system_menu_3d.stat_upgrade_requested.connect(_upgrade_stat)
	
	calculate_stats_from_attributes()
	
	health = max_health
	mana = max_mana
	stamina = max_stamina
	update_ui()
	
	if head:
		head.rotation.y = PI

	# Внутри _ready():
	var ray = get_node_or_null("Head/Camera3D/RayCast3D") as RayCast3D
	if ray:
		ray.add_exception(self) # 🛡️ ИГРОК ИСКЛЮЧЕН! Луч физически не видит твою капсулу!

	# 👥 СОЗДАНИЕ ЕДИНОЙ ТОНКОЙ ТЕНИ
	_setup_capsule_shadow()
	_setup_targeting_line()
	_update_mode_visuals()

func _setup_targeting_line() -> void:
	targeting_decal = Decal.new()
	
	# 🟢 Делаем глубину проекции тонкой (0.15m)! Теперь она не достает до меча!
	targeting_decal.size = Vector3(0.8, 0.04, 0.15)
	
	# 🟢 Игнорируем оружие и игрока (Проецируем ТОЛЬКО на Слой 1):
	targeting_decal.cull_mask = 1
	
	var grad_tex = GradientTexture2D.new()
	grad_tex.width = 256
	grad_tex.height = 32
	var grad = Gradient.new()
	grad.colors = [Color(0,0,0,0), Color(0.0, 0.9, 1.0, 1.0), Color(0,0,0,0)]
	grad_tex.gradient = grad
	
	targeting_decal.texture_emission = grad_tex
	targeting_decal.emission_energy = 8.0
	targeting_decal.visible = false
	get_tree().root.add_child.call_deferred(targeting_decal)

func _update_mode_visuals() -> void:
	var weapon_socket = get_node_or_null("Head/Camera3D/WeaponSocket")
	
	match current_mode:
		PlayerMode.PEACEFUL:
			# === F3: РЕАЛЬНЫЙ МИР / ПУСТОТА (Без HUD, Без Магии, Без Меча) ===
			if normal_hotbar: normal_hotbar.visible = false
			if magic_hotbar: magic_hotbar.visible = false
			if weapon_socket: weapon_socket.visible = false

		PlayerMode.MELEE_DESTROYER:
			# === F2: МЕЧНИК (Обычный хотбар + Меч) ===
			if normal_hotbar: normal_hotbar.visible = true
			if magic_hotbar: magic_hotbar.visible = false
			if weapon_socket: weapon_socket.visible = true

		PlayerMode.CONSOLE_MAGE:
			# === F1: КОНСОЛЬНЫЙ МАГ (Обычный хотбар + Магический хотбар) ===
			if normal_hotbar: normal_hotbar.visible = true
			if magic_hotbar: magic_hotbar.visible = true
			if weapon_socket: weapon_socket.visible = false

	print("🔄 Режим игрока обновлен на: ", current_mode)

func _setup_capsule_shadow():
	var visuals_node = get_node_or_null("Visuals")
	if visuals_node:
		_disable_shadows_recursive(visuals_node)

	shadow_caster = MeshInstance3D.new()
	var cap = CapsuleMesh.new()
	cap.radius = 0.22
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

	update_ui()

func sync_stats_to_menu():
	if not system_menu_3d:
		return

	var calculated_damage = stat_str * 3 + 10
	var calculated_speed_bonus = int((walk_speed - BASE_WALK_SPEED) * 10)
	var calculated_crit = stat_luk * 2 + 5
	
	var stats_data = {
		"name": "???",
		"class": character_class,
		"title": "Первооткрыватель",
		"level": current_level,
		"exp": int(current_exp),
		"max_exp": int(max_exp),
		"free_points": attribute_points,
		
		"str": stat_str,
		"per": stat_per,
		"end": stat_end,
		"cha": stat_cha,
		"int": stat_int,
		"agi": stat_agi,
		"luk": stat_luk,
		
		"hp_regen": MAX_HEALTH_REGEN_SPEED,
		"base_damage": calculated_damage,
		"speed_bonus": calculated_speed_bonus,
		"crit_chance": calculated_crit,
		
		"gold": 3,
		"silver": 2,
		"copper": 1,
		
		"achievements": $AchievementTracker.get_unlocked_achievements() if has_node("AchievementTracker") else []
	}

	var left_ui = system_menu_3d.find_child("LeftUI")
	if left_ui:
		left_ui.update_stats_ui(stats_data)

func _upgrade_stat(stat_name: String):
	print("3. Прокачка игрока: ", stat_name)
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
	sync_stats_to_menu()
	update_ui()
	
func add_exp(amount: float) -> void:
	current_exp += amount
	if current_exp >= max_exp:
		level_up()
	else:
		sync_stats_to_menu()

func level_up():
	current_level += 1
	attribute_points += 5
	max_exp = 100.0 + (current_level * 50.0)
	current_exp = 0.0

	calculate_stats_from_attributes()
	
	health = max_health
	mana = max_mana
	stamina = max_stamina # Восстановление выносливости
	if "max_eat" in self and "eat" in self:
		eat = max_eat
		
	update_ui()
	sync_stats_to_menu()
	
	if get_node_or_null("/root/SystemLog"):
		get_node_or_null("/root/SystemLog").log_system("Поздравляем! Вы достигли %d-го уровня! Доступно +5 очков характеристик." % current_level)
	
	_play_level_up_vfx()

func _play_level_up_vfx():
	var level_particles = get_node_or_null("LevelUpParticles") as GPUParticles3D
	if level_particles:
		level_particles.restart()


func _input(event):
	if is_dead: return

	# --- ТЕСТОВЫЕ КЛАВИШИ ПЕРЕКЛЮЧЕНИЯ РЕЖИМОВ (F1, F2, F3) ---
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1:
			current_mode = PlayerMode.CONSOLE_MAGE
		elif event.keycode == KEY_F2:
			current_mode = PlayerMode.MELEE_DESTROYER
		elif event.keycode == KEY_F3:
			current_mode = PlayerMode.PEACEFUL

	# --- 1. КЛАВИША Q (Только если мы в режиме МАГА) ---
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q and not is_in_dialogue and current_mode == PlayerMode.CONSOLE_MAGE:
			if magic_menu:
				magic_menu.toggle(cam_1p)
				if magic_menu.is_open and magic_manager:
					magic_manager.reset_input()
			get_viewport().set_input_as_handled()
			return

		# --- 2. ВВОД ЦИФР И КАСТ НА F (ТОЛЬКО КОГДА МЕНЮ МАГИИ ОТКРЫТО) ---
		if magic_menu and magic_menu.is_open and magic_manager:
			var is_mod = Input.is_key_pressed(KEY_ALT) or Input.is_key_pressed(KEY_SHIFT)

			match event.keycode:
				KEY_1:
					magic_manager.process_magic_input("code_5" if is_mod else "code_1")
					get_viewport().set_input_as_handled()
					return
				KEY_2:
					magic_manager.process_magic_input("code_6" if is_mod else "code_2")
					get_viewport().set_input_as_handled()
					return
				KEY_3:
					magic_manager.process_magic_input("code_7" if is_mod else "code_3")
					get_viewport().set_input_as_handled()
					return
				KEY_4:
					magic_manager.process_magic_input("code_8" if is_mod else "code_4")
					get_viewport().set_input_as_handled()
					return
				KEY_SPACE:
					magic_manager.process_magic_input("code_space")
					get_viewport().set_input_as_handled()
					return
				KEY_F, KEY_ENTER, KEY_KP_ENTER:
					print("ИГРОК: Нажата F для каста! Код отправлен в Менеджер.")
					magic_manager.process_magic_input("code_enter")
					get_viewport().set_input_as_handled()
					return
				KEY_BACKSPACE:
					magic_manager.process_magic_input("code_backspace")
					get_viewport().set_input_as_handled()
					return

	# 🔥 ПРИОРИТЕТ #1: ЕСЛИ 3D-МЕНЮ ОТКРЫТО И ПРИЦЕЛ НА ПАНЕЛИ — СРАЗУ КРУТИМ МЕНЮ И ВЫХОДИМ!
	if system_menu_3d and system_menu_3d.is_open and system_menu_3d.is_aiming_at_panel:
		if event is InputEventMouseButton and event.is_pressed():
			if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				system_menu_3d.handle_scroll_input(event.button_index)
				get_viewport().set_input_as_handled()
				return
	
	# --- ПЕРЕКЛЮЧЕНИЕ ПОЛЕТА НА КНОПКУ Y ---
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Y and can_fly and not is_menu_open and not is_in_dialogue:
			is_flying = !is_flying
			if is_flying and is_on_floor():
				velocity.y = FLY_LAUNCH_IMPULSE

	# ===================================================
	# ⚔️ УПРАВЛЕНИЕ МЕЧОМ (WASD-Выбор атаки + SAO)
	# ===================================================
	if current_mode == PlayerMode.MELEE_DESTROYER and not is_menu_open and not is_in_dialogue:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var socket = get_node_or_null("Head/Camera3D/WeaponSocket")
			var current_weapon = socket.get_child(0) if (socket and socket.get_child_count() > 0) else null
			
			if current_weapon and current_weapon is Weapon:
				if event.pressed:
					current_weapon.start_charging()
				else:
					# Считываем нажатые клавиши движения для выбора типа удара!
					var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
					var attack_type = "auto"
					
					if input_dir.y < -0.3:
						attack_type = "thrust"      # W + ЛКМ -> Укол
					elif input_dir.y > 0.3:
						attack_type = "vertical"    # S + ЛКМ -> Вертикальный
					elif abs(input_dir.x) > 0.3:
						attack_type = "horizontal"  # A/D + ЛКМ -> Горизонтальный
					else:
						attack_type = "diagonal"    # Без клавиш -> Диагональ Цусимы
					
					var dist = cam_1p.global_position.distance_to(last_hit_point) if is_targeting_enemy else 0.0
					current_weapon.release_attack(last_hit_point, is_targeting_enemy, dist, attack_type)
					
					if is_targeting_enemy:
						var slash_rot = Vector3(deg_to_rad(90), 0, randf_range(-0.3, 0.3))
						_spawn_slash_mark(last_hit_point, slash_rot)

	# Вращение мыши (МЕХАНИКА «ЯБЛОКА НА ТАРЕЛКЕ»)
	if event is InputEventMouseMotion and not is_book_open:
		if is_transitioning_to_dialogue:
			return

		_last_mouse_delta = event.relative

		# 1. Прямой поворот без всяких замедлений при атаке!
		var mouse_move_x = -event.relative.x * MOUSE_SENSITIVITY
		var mouse_move_y = -event.relative.y * MOUSE_SENSITIVITY
			
		# 2. Легкий динамический наклон камеры при поворотах (roll)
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
				
	# --- ПЕРЕКЛЮЧЕНИЕ СЛОТОВ ХОТБАРА ПО ЦИФРАМ (1-6) ---
	if event is InputEventKey and event.pressed and normal_hotbar and (not magic_menu or not magic_menu.is_open):
		match event.keycode:
			KEY_1: normal_hotbar.set_active_slot(0)
			KEY_2: normal_hotbar.set_active_slot(1)
			KEY_3: normal_hotbar.set_active_slot(2)
			KEY_4: normal_hotbar.set_active_slot(3)
			KEY_5: normal_hotbar.set_active_slot(4)
			KEY_6: normal_hotbar.set_active_slot(5)

	# --- ЕДИНЫЙ ОБРАБОТЧИК СКРОЛЛА (МЕНЮ / МАГИЧЕСКИЙ ХОТБАР / ОБЫЧНЫЙ ХОТБАР) ---
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if system_menu_3d and system_menu_3d.is_open and system_menu_3d.is_aiming_at_panel:
				system_menu_3d.handle_scroll_input(event.button_index)
				get_viewport().set_input_as_handled()
				return
			
			if not is_spellbook_open and not is_in_dialogue:
				if Input.is_key_pressed(KEY_ALT):
					if event.button_index == MOUSE_BUTTON_WHEEL_UP and magic_hotbar:
						magic_hotbar.change_active_slot(-1)
					elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and magic_hotbar:
						magic_hotbar.change_active_slot(1)
					get_viewport().set_input_as_handled()
				else:
					if normal_hotbar:
						if event.button_index == MOUSE_BUTTON_WHEEL_UP:
							var next_slot = (normal_hotbar.active_item_index - 1)
							if next_slot < 0: next_slot = 5
							normal_hotbar.set_active_slot(next_slot)
							get_viewport().set_input_as_handled()
						elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
							var next_slot = (normal_hotbar.active_item_index + 1) % 6
							normal_hotbar.set_active_slot(next_slot)
							get_viewport().set_input_as_handled()
				
	# Одиночное нажатие клавиши L для теста уровня
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_L:
			level_up()
	
func _process(_delta):
	if is_dead: return
	
	if system_menu_3d and system_menu_3d.is_open:
		sync_stats_to_menu()
	
	if Input.is_action_just_pressed("toggle_character_menu") and not is_in_dialogue:
		if is_spellbook_open:
			is_spellbook_open = false
			if spell_book_menu: spell_book_menu.visible = false
		if is_book_open:
			is_book_open = false
			if book_read_menu: book_read_menu.visible = false
			
		if system_menu_3d:
			if abs(head_yaw) > 0.001:
				rotate_y(head_yaw)
				head_yaw = 0.0
				if head: head.rotation.y = 0.0
			
			target_lean_z = 0.0
			var active_cam = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
			if active_cam: active_cam.rotation.z = 0.0
			
			system_menu_3d.toggle(cam_1p)
			is_menu_open = system_menu_3d.is_open # Синхронизация флага!
			if system_menu_3d.is_open:
				sync_stats_to_menu()
		
	if Input.is_action_just_pressed("interact") and not is_dead and not is_in_dialogue and normal_hotbar:
		if not is_menu_open and not is_sprinting and not is_spellbook_open:
			var active_item = normal_hotbar.get_active_item_id()
			if active_item != "" and active_item != "---":
				is_book_open = !is_book_open
				if book_read_menu:
					book_read_menu.visible = is_book_open
					if is_book_open:
						book_read_menu.open_book("rookie_chronicles")

	if Input.is_action_just_pressed("toggle_spellbook") and not is_book_open and not is_in_dialogue:
		if is_menu_open:
			is_menu_open = false
			if system_menu_3d: system_menu_3d.close()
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
		velocity = Vector3.ZERO
		
		if head:
			head.rotation.y = head_yaw

		if not is_on_floor():
			velocity.y -= gravity * delta
			
		move_and_slide()
		update_ui()
		return
		
# ⚔️ Обновляем меч (заряд атаки или блок)
	
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")


	# Убираем ходьбу крабом
	if input_dir.length() > 0 and abs(head_yaw) > 0.01:
		var yaw_step = head_yaw * delta * 8.0
		rotate_y(yaw_step)
		head_yaw -= yaw_step
		if head:
			head.rotation.y = head_yaw

	# Сдвиг туловища назад при взгляде вниз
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
		
		if Input.is_action_pressed("jump"): fly_dir += Vector3.UP
		if Input.is_action_pressed("crouch"):
			fly_dir += Vector3.DOWN
			if is_on_floor(): is_flying = false

		if fly_dir.length_squared() > 0: fly_dir = fly_dir.normalized()

		var is_sprinting_fly = Input.is_action_pressed("sprint") and fly_dir.length() > 0
		var current_fly_speed = FLY_SPRINT_SPEED if is_sprinting_fly else FLY_SPEED
		
		var target_velocity = fly_dir * current_fly_speed
		velocity = velocity.lerp(target_velocity, delta * FLY_ACCELERATION)
		move_and_slide()

		if get_slide_collision_count() > 0 and Input.is_action_pressed("sprint"):
			var impact_speed = velocity.length()
			if impact_speed > 13.0: take_damage((impact_speed - 10.0) * 3.0)

		var target_player_tilt_x = input_dir.y * deg_to_rad(5.0)
		var target_player_tilt_z = -input_dir.x * deg_to_rad(5.0)

		rotation.x = lerp_angle(rotation.x, target_player_tilt_x, delta * 4.0)
		rotation.z = lerp_angle(rotation.z, target_player_tilt_z, delta * 4.0)

		var my_camera = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
		if my_camera:
			var target_fov = 105.0 if is_sprinting_fly else 80.0
			my_camera.fov = lerp(my_camera.fov, target_fov, 6.0 * delta)

		update_ui()
		return

	if rotation.x != 0.0 or rotation.z != 0.0:
		rotation.x = lerp_angle(rotation.x, 0.0, delta * 8.0)
		rotation.z = lerp_angle(rotation.z, 0.0, delta * 8.0)

	# ==========================================
	# 🚶 СТАНДАРТНАЯ ФИЗИКА (ХОДЬБА И ПРЫЖОК)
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
	
	if main_cam: main_cam.position.y = move_toward(main_cam.position.y, camera_target_crouch_y, delta * TOGGLE_SPEED)
	if visuals_node: visuals_node.position.y = move_toward(visuals_node.position.y, visuals_target_crouch_y, delta * TOGGLE_SPEED)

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

	# --- 🦘 ПРЫЖОК ---
	if Input.is_action_just_pressed("jump") and is_on_floor() and not is_crouching and not is_spellbook_open and not is_casting_magic and not is_menu_open and not is_book_open:
		if stamina >= JUMP_STAMINA_COST:
			var active_jump_force = jump_velocity if not is_exhausted else (jump_velocity / 2.0)
			velocity.y = active_jump_force
			stamina -= JUMP_STAMINA_COST

	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		
	# --- КАСТ МАКСИМАЛЬНОГО ЗАКЛИНАНИЯ ИЗ ХОТБАРА НА ENTER ---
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

			if cast_bar: cast_bar.visible = false
			if magic_manager: magic_manager.cast_spell_by_code(active_code)
	
			cast_speed_modifier = 1.0
			is_casting_magic = false
		
	# --- ПОКАЧИВАНИЕ И НАКЛОНЫ КАМЕРЫ ---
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
		# Базовый наклон камеры от ходьбы/мышки + НАКЛОН ОТ ИНЕРЦИИ МЕЧА
		var total_lean_z = target_lean_z + deg_to_rad(cam_impulse_rot.z)
		main_cam.rotation.z = lerp(main_cam.rotation.z, total_lean_z, delta * LEAN_SPEED)
		target_lean_z = lerp(target_lean_z, 0.0, delta * LEAN_SPEED)
		
		# Кивок головой Вниз/Вверх (X) и Влево/Вправо (Y) от замаха тяжелого меча
		main_cam.rotation_degrees.x = lerp(main_cam.rotation_degrees.x, cam_impulse_rot.x, delta * 15.0)
		main_cam.rotation_degrees.y = lerp(main_cam.rotation_degrees.y, cam_impulse_rot.y, delta * 15.0)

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
			
	if health <= 0.0: trigger_death()
	
	if Input.is_action_just_pressed("change_shoulder"):
		is_view_3rd_person = !is_view_3rd_person
		if is_view_3rd_person and cam_3p: cam_3p.make_current()
		elif cam_1p: cam_1p.make_current()

	# --- ЕДИНЫЙ РЕЙКАСТ ПРИЦЕЛА ДЛЯ 3D-ИНТЕРФЕЙСОВ ---
	var active_cam = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
	if active_cam:
		var space_state = get_world_3d().direct_space_state
		var ray_origin = active_cam.global_position
		var ray_end = ray_origin - active_cam.global_transform.basis.z * 6.0
		var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
		query.collision_mask = 4294967295
		var result = space_state.intersect_ray(query)
		
		var lmb_now = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var lmb_just_pressed = lmb_now and not _prev_lmb_pressed
		var lmb_just_released = not lmb_now and _prev_lmb_pressed
		_prev_lmb_pressed = lmb_now
		
		if result and result.collider:
			var collider = result.collider
			var parent_board = collider.get_parent()
			
			if collider is HoloPC3D or (parent_board and parent_board is HoloPC3D):
				var pc = collider if collider is HoloPC3D else parent_board
				var is_clicking = lmb_just_pressed or Input.is_action_just_pressed("interact")
				pc.handle_raycast_interaction(result.position, is_clicking)
			
			elif parent_board is DialogueBoard3D:
				var is_clicking = lmb_now or Input.is_action_just_pressed("interact")
				parent_board.handle_crosshair_aim(result.position, is_clicking)
			
			elif system_menu_3d and system_menu_3d.is_open:
				var click_pressed = Input.is_action_just_pressed("interact") or lmb_just_pressed
				var click_released = Input.is_action_just_released("interact") or lmb_just_released
				system_menu_3d.handle_crosshair_aim(collider, result.position, click_pressed, click_released)

			elif magic_menu and magic_menu.is_open:
				var is_ancient = collider.name.contains("AncientGestures") or (parent_board and parent_board.name.contains("AncientGestures"))
				if is_ancient:
					var click_pressed = lmb_just_pressed or Input.is_action_just_pressed("interact")
					var click_released = lmb_just_released or Input.is_action_just_released("interact")
					magic_menu.handle_ancient_gestures_aim(collider, result.position, click_pressed, click_released)
	
	update_ui()
	_update_sword_targeting() # 🟢 Вызов прицела мечника каждую физическую итерацию
	
func trigger_death():
	if is_dead: return
	is_dead = true
	is_flying = false
	health = 0.0
	target_lean_z = 0.4
	
	is_menu_open = false
	is_spellbook_open = false
	is_in_dialogue = false
	if system_menu_3d: system_menu_3d.close()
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
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = health
	if health_text:
		health_text.text = "%d / %d" % [ceil(health), max_health]

	if mana_bar:
		mana_bar.max_value = max_mana
		mana_bar.value = mana
	if mana_text:
		mana_text.text = "%d / %d" % [ceil(mana), max_mana]

	if stamina_bar:
		stamina_bar.max_value = max_stamina
		stamina_bar.value = stamina
	if stamina_text:
		stamina_text.text = "%d / %d" % [ceil(stamina), max_stamina]

	if eat_bar:
		eat_bar.max_value = max_eat
		eat_bar.value = eat
	if eat_text:
		eat_text.text = "%d / %d" % [ceil(eat), max_eat]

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
	velocity = Vector3.ZERO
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

func _spawn_slash_mark(pos: Vector3, rot: Vector3) -> void:
	var slash = Decal.new()
	# 🟢 Уменьшаем глубину Z до 0.20м, чтобы оранжевый разрез НЕ проецировался на меч!
	slash.size = Vector3(1.2, 0.08, 0.20)
	slash.cull_mask = 1 # Проецировать ТОЛЬКО на Слой 1 (Врагов и Мир)
	
	var grad_tex = GradientTexture2D.new()
	grad_tex.width = 256
	grad_tex.height = 32
	var grad = Gradient.new()
	grad.colors = [Color(0,0,0,0), Color(1.0, 0.3, 0.0, 1.0), Color(0,0,0,0)] # Огненно-оранжевый!
	grad_tex.gradient = grad
	
	slash.texture_emission = grad_tex
	slash.emission_energy = 12.0
	
	get_tree().root.add_child(slash)
	slash.global_position = pos
	slash.rotation = rot
	
	# Плавно гасим свечение разреза
	var tween = create_tween()
	tween.tween_property(slash, "emission_energy", 0.0, 0.3)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	slash.queue_free()

# ===================================================
# 🔄 УМНЫЙ ПРИЦЕЛ SAO: Меняет форму от типа атаки/дистанции!
# ===================================================
func _update_sword_targeting() -> void:
	if current_mode != PlayerMode.MELEE_DESTROYER:
		if targeting_decal: targeting_decal.visible = false
		is_targeting_enemy = false
		current_target_enemy = null
		return

	var cam = cam_1p if cam_1p else get_node_or_null("Head/Camera3D")
	if not cam: return

	# Берем дальность из меча или дефолтную 4.0м
	var socket = get_node_or_null("Head/Camera3D/WeaponSocket")
	var current_weapon = socket.get_child(0) if (socket and socket.get_child_count() > 0) else null
	var current_attack_range = current_weapon.attack_range if (current_weapon and "attack_range" in current_weapon) else attack_range

	var space_state = get_world_3d().direct_space_state
	var ray_origin = cam.global_position
	var ray_end = ray_origin - cam.global_transform.basis.z * current_attack_range
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.collision_mask = 4294967295
	var result = space_state.intersect_ray(query)

	if result and result.collider:
		var collider = result.collider
		var is_enemy = collider.is_in_group("enemy") or (collider.get_parent() and collider.get_parent().is_in_group("enemy"))

		if is_enemy:
			last_hit_point = result.position
			is_targeting_enemy = true
			current_target_enemy = collider as Node3D

			var distance = ray_origin.distance_to(last_hit_point)

			if targeting_decal:
				targeting_decal.visible = true
				targeting_decal.global_position = last_hit_point

				# Базовая ориентация прицела относительно поверхности врага
				var norm = result.normal
				var up = Vector3.UP if abs(norm.y) < 0.99 else Vector3.FORWARD
				targeting_decal.look_at(last_hit_point - norm, up)

				# 🎨 ДИНАМИЧЕСКАЯ ТРАНСФОРМАЦИЯ ПРИЦЕЛА SAO:
				if distance > 2.5:
					# 1. ДАЛЬНЯЯ ЗОНА (Укол) -> Точка / Круглый прицел
					targeting_decal.size = Vector3(0.25, 0.04, 0.25)
				elif distance < 1.3:
					# 2. БЛИЖНЯЯ ЗОНА (Вертикаль) -> Вертикальная линия
					targeting_decal.size = Vector3(0.12, 0.04, 0.8)
				else:
					# 3. СРЕДНЯЯ ЗОНА (Диагональ) -> Полоса под углом 45 градусов
					targeting_decal.size = Vector3(0.85, 0.04, 0.15)
					targeting_decal.rotate_object_local(Vector3.FORWARD, deg_to_rad(45))

				# Голубое неоновое свечение SAO (Здесь исправлено!)
				var grad_tex = targeting_decal.texture_emission as GradientTexture2D
				if grad_tex and grad_tex.gradient:
					grad_tex.gradient.colors = [Color(0,0,0,0), Color(0.0, 0.9, 1.0, 1.0), Color(0,0,0,0)]
					targeting_decal.emission_energy = 8.0

			return

	is_targeting_enemy = false
	current_target_enemy = null
	if targeting_decal: targeting_decal.visible = false

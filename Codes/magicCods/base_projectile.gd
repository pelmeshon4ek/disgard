extends Area3D
class_name BaseProjectile

@export var base_damage: float = 10.0
@export var base_speed: float = 15.0

var direction: Vector3 = Vector3.FORWARD

# Умное свойство: при смене типа стихии сразу обновляет визуал!
var element_type: String = "1":
	set(value):
		element_type = value
		if is_node_ready():
			_setup_visuals()
			
var can_hurt_caster: bool = false
var lifetime: float = 6.0

var sub_form: String = "41" # Переменная геометрии (41=Шар, 42=Куб, 43=Стена, 44=Диск)

var grace_period: float = 0.8 # 0.8 секунды иммунитета для игрока
var time_alive: float = 0.0   # Время жизни снаряда в секундах

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var light: OmniLight3D = get_node_or_null("OmniLight3D")

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
		
	_setup_visuals()

func _physics_process(delta: float) -> void:
	time_alive += delta # Считаем время от момента спавна
	
	var old_position = global_position
	global_position += direction * base_speed * delta

	# РЕЙКАСТ-ЗАЩИТА ОТ ПРОЛЕТА СКВОЗЬ СТЕНЫ
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(old_position, global_position)
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	if result:
		_handle_impact(result.collider)
		return

	lifetime -= delta
	if lifetime <= 0:
		queue_free()
		
func _on_body_entered(body: Node) -> void:
	if body == self: return

	# Игнорируем соприкосновение с ИГРОКОМ в первые 0.8 секунды жизни!
	var player = get_tree().get_nodes_in_group("player").front()
	if body == player and time_alive < grace_period:
		return # Снаряд просто пролетает сквозь игрока в начале!

	_handle_impact(body)

func _check_aoe_and_self_damage() -> void:
	# Если снаряд существовал меньше времени грации (0.8с) — ИГРОК ЗАЩИЩЕН ОТ ВЗРЫВА!
	if time_alive < grace_period:
		return

	var explosion_radius = scale.x * 2.2
	var player = get_tree().get_nodes_in_group("player").front()

	if player:
		var dist = global_position.distance_to(player.global_position)
		if dist <= explosion_radius or can_hurt_caster:
			var self_dmg = base_damage * 0.6
			print("💥 ВЗРЫВ! Самоурон мага: %.1f" % self_dmg)
			if player.has_method("take_damage"):
				player.take_damage(self_dmg)
				
# --- БОГАТАЯ ПАЛИТРА ЦВЕТОВ ПОД 8 СТИХИЙ ---
func _setup_visuals() -> void:
	if not mesh_instance: return

	# 🔥 И для 42 (Куб), и для 43 (Стена) используем угловатый BoxMesh!
	if sub_form in ["42", "43"]:
		mesh_instance.mesh = BoxMesh.new()
	elif sub_form == "44":
		mesh_instance.mesh = CylinderMesh.new() # Для Лезвия/Диска
	else:
		mesh_instance.mesh = SphereMesh.new() # Для шара (41)

	var mat = StandardMaterial3D.new()
	mat.emission_enabled = true
	
	var color: Color = Color.WHITE
	var emission_color: Color = Color.WHITE
	var emission_energy: float = 1.5

	match element_type:
		# === 8 ОСНОВНЫХ СТИХИЙ ===
		"1": color = Color(1.0, 0.35, 0.0) # Огонь
		"2": color = Color(0.0, 0.55, 1.0) # Вода
		"3": color = Color(0.4, 0.3, 0.25); mat.emission_enabled = false # Земля
		"4": color = Color(0.7, 0.95, 1.0, 0.4); mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA # Воздух
		"5": color = Color(1.0, 0.9, 0.4); emission_energy = 3.0 # Свет (Золотистый)
		"6": color = Color(0.15, 0.0, 0.2); emission_color = Color(0.5, 0.0, 0.6) # Тьма / Кровь (Фиолетово-черный)
		"7": color = Color(1.0, 1.0, 0.2); emission_energy = 4.0 # Энергия / Молния (Ярко-желтый)
		"8": color = Color(0.02, 0.0, 0.05); emission_color = Color(0.3, 0.0, 0.6); emission_energy = 5.0 # Пустота (Космос)

		# === ТУМАНЫ И ОБЛАКА ===
		"24", "42":
			color = Color(0.95, 0.95, 1.0, 0.35)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
		"234", "243":
			color = Color(0.2, 1.0, 0.2, 0.4)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA

		# === 8 СУПЕР-СПЕЛЛОВ (4 ОДИНАКОВЫЕ ЦИФРЫ) ===
		"1111": # ☠️ ФИОЛЕТОВОЕ / ЧЕРНОЕ ПЛАМЯ
			color = Color(0.05, 0.05, 0.05)
			emission_color = Color(0.8, 0.0, 0.3)
			emission_energy = 5.0
		"2222": color = Color(0.0, 0.8, 1.5) # ❄️ АБСОЛЮТНЫЙ НОЛЬ
		"3333": color = Color(1.2, 1.5, 1.8) # 💎 АБСОЛЮТНЫЙ АЛМАЗ
		"4444": color = Color(1.0, 0.8, 0.0) # ⚡ АБСОЛЮТНАЯ МОЛНИЯ
		"5555": color = Color(1.0, 1.0, 0.8); emission_energy = 8.0 # ☀️ АБСОЛЮТНЫЙ СВЕТ
		"6666": color = Color(0.01, 0.0, 0.02); emission_color = Color(0.6, 0.0, 0.8); emission_energy = 8.0 # 🕳️ АБСОЛЮТНАЯ БЕЗДНА
		"7777": color = Color(0.8, 1.0, 0.1); emission_energy = 8.0 # 🔋 АБСОЛЮТНЫЙ ИМПУЛЬС
		"8888": color = Color(0.0, 0.0, 0.0); emission_color = Color(0.5, 0.0, 1.0); emission_energy = 10.0 # 🌌 ЧЕРНАЯ ДЫРА

		# === АВТО-ОПРЕДЕЛЕНИЕ ДЛЯ СЛОЖНЫХ СИНТЕЗИРОВАННЫХ КОДОВ (1123, 8818 и т.д.) ===
		_:
			if element_type.length() > 0:
				match element_type[0]: # Красим по первой доминирующей цифре
					"1": color = Color(1.0, 0.4, 0.0)
					"2": color = Color(0.1, 0.5, 1.0)
					"3": color = Color(0.4, 0.3, 0.2); mat.emission_enabled = false
					"4": color = Color(0.7, 0.95, 1.0, 0.4); mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
					"5": color = Color(1.0, 0.9, 0.4); emission_energy = 3.0
					"6": color = Color(0.2, 0.0, 0.3); emission_color = Color(0.5, 0.0, 0.6)
					"7": color = Color(1.0, 1.0, 0.3); emission_energy = 4.0
					"8": color = Color(0.05, 0.0, 0.1); emission_color = Color(0.4, 0.0, 0.7); emission_energy = 5.0
					_: color = Color(0.9, 0.1, 0.4)

	mat.albedo_color = color
	if mat.emission_enabled:
		var final_emission = emission_color if emission_color != Color.WHITE else color
		mat.emission = final_emission * emission_energy

	mesh_instance.material_override = mat
	if light:
		light.light_color = color

# Обработчик попадания во врагов / стены
func _handle_impact(hit_object: Node) -> void:
	if hit_object == null: return

	print("СНАРЯД: Столкновение с '%s'" % hit_object.name)

	# Наносим урон врагу, если у него есть метод take_damage
	if hit_object.has_method("take_damage"):
		hit_object.take_damage(base_damage)

	# Проверяем возможный взрыв и самоурон
	_check_aoe_and_self_damage()

	# Удаляем снаряд из мира
	queue_free()

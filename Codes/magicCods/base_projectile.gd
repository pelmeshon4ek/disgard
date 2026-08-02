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
				
# --- БОГАТАЯ ПАЛИТРА ЦВЕТОВ ПОД ВСЕ ТВОИ СТИХИИ ---
func _setup_visuals() -> void:
	if not mesh_instance: return

	# 🔥 И для 42 (Куб), и для 43 (Стена) используем угловатый BoxMesh!
	if sub_form in ["42", "43"]:
		mesh_instance.mesh = BoxMesh.new()
	else:
		mesh_instance.mesh = SphereMesh.new() # Для шара (41) и диска (44)

	var mat = StandardMaterial3D.new()
	mat.emission_enabled = true
	# ... (весь оставшийся ваш код покраски остается неизменным!)
	
	var color: Color = Color.WHITE
	var emission_color: Color = Color.WHITE
	var emission_energy: float = 1.5

	match element_type:
		# === БАЗОВЫЕ СТИХИИ ===
		"1": color = Color(1.0, 0.35, 0.0) # Огонь
		"2": color = Color(0.0, 0.55, 1.0) # Вода
		"3": color = Color(0.4, 0.3, 0.25); mat.emission_enabled = false # Камень
		"4": color = Color(0.7, 0.95, 1.0, 0.4); mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA # Воздух

		# === ТУМАНЫ И ОБЛАКА (ПОЛУПРОЗРАЧНЫЕ) ===
		"24", "42": # Обычное Облако / Туман
			color = Color(0.95, 0.95, 1.0, 0.35)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
		"114", "141": # Горячий Туман (Пар с красным оттенком)
			color = Color(1.0, 0.5, 0.3, 0.4)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
		"124", "142": # Облако Кипятка (Ошпаривающий белый пар)
			color = Color(1.0, 0.9, 0.8, 0.45)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
		"224", "242": # Ледяное Облако (Морозный голубой пар)
			color = Color(0.5, 0.85, 1.0, 0.4)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
		"234", "243": # Ядовитый Воздух / Облако Яда (Густой ядовитый зеленый)
			color = Color(0.2, 1.0, 0.2, 0.4)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
		"244": # Грозовое Облако (Темно-грозовое с электричеством)
			color = Color(0.2, 0.2, 0.35, 0.65)
			emission_color = Color(0.5, 0.5, 1.0)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
		"2244": # Облако Абсолютного Холода
			color = Color(0.1, 0.8, 1.0, 0.5)
			mat.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA

		# === ОСТАЛЬНЫЕ ГИБРИДЫ ===
		"11": color = Color(0.0, 0.4, 1.0) # Синее пламя
		"12", "21": color = Color(0.8, 0.95, 1.0) # Кипяток
		"13", "31": color = Color(1.0, 0.2, 0.0) # Магма
		"22": color = Color(0.5, 0.85, 1.0) # Лёд
		"23", "32": color = Color(0.1, 1.0, 0.2) # Яд
		"33": color = Color(0.3, 0.3, 0.3); mat.emission_enabled = false # Камень
		"34", "43": color = Color(0.85, 0.7, 0.35); mat.emission_enabled = false # Песок
		"44": color = Color(0.9, 0.2, 1.0) # Энергия

		# === СУПЕР-СПЕЛЛЫ ===
		"1111": # ☠️ ЧЕРНОЕ ПЛАМЯ
			color = Color(0.05, 0.05, 0.05)
			emission_color = Color(0.8, 0.0, 0.3)
			emission_energy = 4.0
		"2222": color = Color(0.0, 0.8, 1.5) # ❄️ АБСОЛЮТНЫЙ НОЛЬ
		"3333": color = Color(1.2, 1.5, 1.8) # 💎 АБСОЛЮТНЫЙ АЛМАЗ
		"4444": color = Color(1.0, 0.8, 0.0) # ⚡ АБСОЛЮТНАЯ МОЛНИЯ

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

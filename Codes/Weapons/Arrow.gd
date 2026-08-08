extends Node3D
class_name Arrow

@export var damage: float = 35.0
@export var gravity: float = 9.8
@export var spin_speed: float = 30.0 # 🌀 Скорость вращения стрелы в полете (рад/сек)

var velocity: Vector3 = Vector3.ZERO
var is_flying: bool = false
var lifetime: float = 5.0
var current_roll: float = 0.0 # Накопленный угол вращения

func _ready() -> void:
	# 1. Если это пустой узел — собираем 3D-стрелу из 3-х частей кодом!
	if get_child_count() == 0:
		_build_procedural_3part_arrow(self)
		
	# 2. 🎨 Назначаем 3 уникальных материала каждому элементу!
	_apply_3part_materials(self)

# 🛠️ Сборка составной стрелы: Наконечник + Деревко + Перо
static func _build_procedural_3part_arrow(parent_node: Node3D) -> void:
	# A) Деревко (ShaftMesh)
	var shaft = MeshInstance3D.new()
	shaft.name = "ShaftMesh"
	var shaft_mesh = CylinderMesh.new()
	shaft_mesh.top_radius = 0.012
	shaft_mesh.bottom_radius = 0.012
	shaft_mesh.height = 0.6
	shaft.mesh = shaft_mesh
	shaft.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	parent_node.add_child(shaft)
	
	# B) Металлический Наконечник (TipMesh) - Впереди по осям -Z
	var tip = MeshInstance3D.new()
	tip.name = "TipMesh"
	var tip_mesh = CylinderMesh.new()
	tip_mesh.top_radius = 0.0
	tip_mesh.bottom_radius = 0.026
	tip_mesh.height = 0.12
	tip.mesh = tip_mesh
	tip.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	tip.position = Vector3(0.0, 0.0, -0.32)
	parent_node.add_child(tip)
	
	# C) Перышко с шумом (FeatherMesh) - Сзади по осям +Z
	var feather = MeshInstance3D.new()
	feather.name = "FeatherMesh"
	var feather_mesh = BoxMesh.new()
	feather_mesh.size = Vector3(0.004, 0.08, 0.08) # Твои точные размеры!
	feather.mesh = feather_mesh
	feather.position = Vector3(0.0, 0.0, 0.25)
	parent_node.add_child(feather)

# 🎨 Покраска трех частей + Генерация шума перьев
func _apply_3part_materials(node: Node) -> void:
	# 1. Металл наконечника
	var metal_mat = StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.72, 0.74, 0.78)
	metal_mat.metallic = 0.95
	metal_mat.roughness = 0.25
	
	# 2. Тёплое дерево
	var wood_mat = StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.75, 0.50, 0.25)
	wood_mat.roughness = 0.65
	
	# 3. 🪶 Процедурное перо с шумом волокон
	var feather_mat = StandardMaterial3D.new()
	feather_mat.albedo_color = Color(0.92, 0.92, 0.95)
	feather_mat.roughness = 0.85
	
	var noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.06
	noise.fractal_octaves = 3
	
	var noise_tex = NoiseTexture2D.new()
	noise_tex.noise = noise
	noise_tex.width = 128
	noise_tex.height = 128
	noise_tex.as_normal_map = true
	noise_tex.bump_strength = 10.0
	
	feather_mat.normal_enabled = true
	feather_mat.normal_texture = noise_tex
	feather_mat.uv1_scale = Vector3(16.0, 3.0, 1.0)
	
	_assign_materials_recursive(node, metal_mat, wood_mat, feather_mat)

func _assign_materials_recursive(n: Node, metal: Material, wood: Material, feather: Material) -> void:
	if n is MeshInstance3D:
		var lname = n.name.to_lower()
		if "tip" in lname or "head" in lname:
			n.material_override = metal
		elif "feather" in lname or "fletch" in lname:
			n.material_override = feather
		elif "shaft" in lname or "wood" in lname:
			n.material_override = wood
		else:
			n.material_override = wood
			
	for child in n.get_children():
		_assign_materials_recursive(child, metal, wood, feather)

func launch(start_pos: Vector3, launch_vel: Vector3, dmg: float) -> void:
	global_position = start_pos
	velocity = launch_vel
	damage = dmg
	is_flying = true
	current_roll = randf_range(0.0, TAU) # Начальный случайный поворот
	
	if velocity.length_squared() > 0.01:
		look_at(global_position + velocity)
		rotate_object_local(Vector3.FORWARD, current_roll)

func _physics_process(delta: float) -> void:
	if not is_flying: return
	
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
		
	# Гравитация и перемещение
	velocity.y -= gravity * delta
	var next_pos = global_position + velocity * delta
	
	# 🌀 Накопление закручивания стрелы
	current_roll += spin_speed * delta
	
	# Проверка столкновения
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(global_position, next_pos)
	query.collision_mask = 1 | 2
	
	var cam = get_viewport().get_camera_3d()
	if cam and cam.owner and cam.owner.has_method("get_rid"):
		query.exclude = [cam.owner.get_rid()]
		
	var result = space_state.intersect_ray(query)
	
	if result:
		global_position = result.position
		is_flying = false
		
		# Фиксируем наклон в момент втыкания в стену/врага
		if velocity.length_squared() > 0.01:
			look_at(global_position + velocity)
			rotate_object_local(Vector3.FORWARD, current_roll)
		
		var collider = result.collider
		if collider:
			var target = collider if collider.is_in_group("enemy") else collider.get_parent()
			if target and target.is_in_group("enemy"):
				if target.has_method("take_damage"):
					target.take_damage(damage)
				if target.has_method("apply_knockback"):
					target.apply_knockback(velocity.normalized() * 3.0)
					
		# Плавное исчезновение
		var tw = create_tween()
		tw.tween_interval(1.5)
		tw.tween_property(self, "scale", Vector3.ZERO, 0.2)
		await tw.finished
		queue_free()
	else:
		global_position = next_pos
		if velocity.length_squared() > 0.01:
			look_at(global_position + velocity)
			# 🌀 Поворачиваем вокруг продольной оси ПОСЛЕ ориентации курса!
			rotate_object_local(Vector3.FORWARD, current_roll)

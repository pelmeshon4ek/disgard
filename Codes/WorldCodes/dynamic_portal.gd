@tool
extends Area3D
class_name DynamicPortal

@export var portal_name: String = "Портал_1":
	set(value):
		portal_name = value
		notify_property_list_changed()

var target_portal_name: String = ""

func _get_property_list():
	var properties = []
	var other_portal_names = []
	
	# БЕЗОПАСНАЯ ПРОВЕРКА: проверяем, что нода в дереве сцены перед тем как брать get_tree()
	var root: Node = null
	if Engine.is_editor_hint() and is_inside_tree() and get_tree():
		root = get_tree().edited_scene_root
		
	if root:
		var all_portals = _find_portals_recursive(root)
		for p in all_portals:
			if p != self and p.portal_name != "":
				other_portal_names.append(p.portal_name)
				
	var enum_string = ",".join(other_portal_names)
	if enum_string == "":
		enum_string = "Нет доступных порталов"
		
	properties.append({
		"name": "target_portal_name",
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": enum_string,
		"usage": PROPERTY_USAGE_DEFAULT
	})
	
	return properties

func _find_portals_recursive(node: Node) -> Array:
	var result = []
	if node is DynamicPortal:
		result.append(node)
	for child in node.get_children():
		result.append_array(_find_portals_recursive(child))
	return result

# ================= ИГРОВАЯ ЛОГИКА =================

var can_teleport: bool = true

func _ready():
	if Engine.is_editor_hint():
		return
		
	add_to_group("all_portals")
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D):
	if not can_teleport:
		return
		
	if body.is_in_group("player"):
		var target = find_portal_by_name(target_portal_name)
		if target != null:
			target.can_teleport = false
			
			# Рассчитываем смещение: сохраняем относительную высоту и позиции
			var local_pos = to_local(body.global_position)
			body.global_position = target.to_global(local_pos)
			
			# Поворот направления игрока под угол целевого портала
			var y_rot_offset = target.global_rotation.y - global_rotation.y
			body.global_rotation.y += y_rot_offset
			
			# Если нужно развернуть скорость движения (для плавной переброски)
			if body is CharacterBody3D:
				body.velocity = body.velocity.rotated(Vector3.UP, y_rot_offset)

			if get_tree():
				get_tree().createtimer(0.3).timeout.connect(func(): target.can_teleport = true)

func find_portal_by_name(search_name: String) -> DynamicPortal:
	if not is_inside_tree() or not get_tree():
		return null
		
	for p in get_tree().get_nodes_in_group("all_portals"):
		if p is DynamicPortal and p.portal_name == search_name:
			return p
	return null

extends Node3D
class_name Weapon

# ===================================================
# ⚔️ ДВУРУЧНЫЙ МЕЧ ГАТСА / ЗАБУЗЫ (Полная боёвка)
# ===================================================

@export var weapon_name: String = "Убийца Драконов"
@export var damage: float = 60.0
@export var weight: float = 8.0
@export var attack_range: float = 4.0

var is_swinging: bool = false
var is_charging: bool = false
var charge_time: float = 0.0
var _alternate_side: bool = false

const HEAVY_CHARGE: float = 0.35

var default_pos: Vector3 = Vector3.ZERO
var default_rot: Vector3 = Vector3.ZERO
var default_quat: Quaternion
var _strike_cast: ShapeCast3D

signal hit_performed(target: Node3D, damage: float)

func _ready() -> void:
	default_pos = position
	default_rot = rotation_degrees
	default_quat = Quaternion.from_euler(Vector3(deg_to_rad(default_rot.x), deg_to_rad(default_rot.y), deg_to_rad(default_rot.z)))
	_setup_hitbox()

func _setup_hitbox() -> void:
	_strike_cast = ShapeCast3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(1.0, 2.0, 1.0)
	_strike_cast.shape = box
	_strike_cast.collision_mask = 1 | 2
	_strike_cast.enabled = false
	add_child(_strike_cast)

func _process(delta: float) -> void:
	if is_charging:
		charge_time += delta
		if charge_time >= HEAVY_CHARGE:
			position = default_pos + Vector3(
				randf_range(-0.002, 0.002),
				randf_range(-0.002, 0.002),
				randf_range(-0.002, 0.002)
			)

func start_charging() -> void:
	if is_swinging or is_charging: return
	is_charging = true
	charge_time = 0.0

# 🎯 ВЫЗОВ АТАКИ: Учитывает WASD или прицел SAO!
func release_attack(target_point: Vector3 = Vector3.ZERO, has_target: bool = false, distance: float = 0.0, attack_type: String = "auto") -> void:
	if not is_charging: return
	is_charging = false
	position = default_pos
	
	# Выбор типа удара по WASD или дистанции SAO
	if attack_type == "thrust":
		_perform_thrust()
	elif attack_type == "horizontal":
		_perform_horizontal_cleave(_alternate_side)
		_alternate_side = !_alternate_side
	elif attack_type == "vertical":
		_perform_vertical_slash()
	elif attack_type == "diagonal":
		_perform_diagonal_cleave(_alternate_side)
		_alternate_side = !_alternate_side
	else:
		# Авто-выбор по SAO прицелу
		if has_target:
			if distance > 2.5: _perform_thrust()
			elif distance < 1.3: _perform_vertical_slash()
			else: _perform_diagonal_cleave(_alternate_side)
		else:
			_perform_diagonal_cleave(_alternate_side)
			_alternate_side = !_alternate_side

# ---------------------------------------------------
# ⚔️ 1. ДИAГОНАЛЬНЫЙ СНОС ЦУСИМЫ (С прорезом "Конфетка")
# ---------------------------------------------------
func _perform_diagonal_cleave(from_left: bool = false) -> void:
	is_swinging = true
	var speed_mult = clamp(1.0 - (weight * 0.035), 0.5, 1.2)
	
	var windup_dur = 0.15 / speed_mult
	var strike_dur = 0.08 / speed_mult
	var slice_dur  = 0.05 / speed_mult
	var recover_dur = 0.35 / speed_mult
	
	var side_mult = -1.0 if from_left else 1.0
	
	var windup_pos = default_pos + Vector3(0.25 * side_mult, 0.32, 0.15)
	var strike_pos = default_pos + Vector3(-0.30 * side_mult, -0.20, -0.10)
	var slice_pos  = default_pos + Vector3(-0.38 * side_mult, -0.25, -0.22)
	
	var windup_q = _to_quat(Vector3(25.0, 10.0 * side_mult, -45.0 * side_mult))
	var strike_q = _to_quat(Vector3(-15.0, 10.0 * side_mult, -45.0 * side_mult))
	var slice_q  = _to_quat(Vector3(-22.0, 25.0 * side_mult, -45.0 * side_mult))
	
	var tw1 = create_tween().set_parallel(true)
	tw1.tween_property(self, "position", windup_pos, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw1.tween_property(self, "quaternion", windup_q, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw1.finished
	
	_trigger_camera_impulse(Vector3(-3.5, -2.5 * side_mult, -4.0), 0.14)
	
	var tw2 = create_tween().set_parallel(true)
	tw2.tween_property(self, "position", strike_pos, strike_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_property(self, "quaternion", strike_q, strike_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_check_hit(damage * 1.8, 1.4)
	await tw2.finished
	
	var tw_slice = create_tween().set_parallel(true)
	tw_slice.tween_property(self, "position", slice_pos, slice_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_slice.tween_property(self, "quaternion", slice_q, slice_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw_slice.finished
	
	_return_to_idle(recover_dur)

# ---------------------------------------------------
# 🪓 2. ГОРИЗОНТАЛЬНЫЙ РАЗРЕЗ (Ровно по горизонту!)
# ---------------------------------------------------
func _perform_horizontal_cleave(from_left: bool = false) -> void:
	is_swinging = true
	var speed_mult = clamp(1.0 - (weight * 0.035), 0.5, 1.2)
	
	var windup_dur = 0.14 / speed_mult
	var strike_dur = 0.08 / speed_mult
	var slice_dur  = 0.05 / speed_mult
	var recover_dur = 0.35 / speed_mult
	
	var side_mult = -1.0 if from_left else 1.0
	
	# Строго горизонтальный пронос на уровне груди
	var windup_pos = default_pos + Vector3(0.35 * side_mult, 0.0, 0.15)
	var strike_pos = default_pos + Vector3(-0.35 * side_mult, 0.0, -0.10)
	var slice_pos  = default_pos + Vector3(-0.42 * side_mult, 0.0, -0.22)
	
	# Z = -90.0 фиксирует меч идеально ГОРИЗОНТАЛЬНО!
	var windup_q = _to_quat(Vector3(10.0, 15.0 * side_mult, -90.0 * side_mult))
	var strike_q = _to_quat(Vector3(-10.0, 15.0 * side_mult, -90.0 * side_mult))
	var slice_q  = _to_quat(Vector3(-15.0, 30.0 * side_mult, -90.0 * side_mult))
	
	var tw1 = create_tween().set_parallel(true)
	tw1.tween_property(self, "position", windup_pos, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw1.tween_property(self, "quaternion", windup_q, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw1.finished
	
	_trigger_camera_impulse(Vector3(0.0, -3.5 * side_mult, -3.0), 0.12)
	
	var tw2 = create_tween().set_parallel(true)
	tw2.tween_property(self, "position", strike_pos, strike_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_property(self, "quaternion", strike_q, strike_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_check_hit(damage * 1.6, 1.3)
	await tw2.finished
	
	var tw_slice = create_tween().set_parallel(true)
	tw_slice.tween_property(self, "position", slice_pos, slice_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw_slice.tween_property(self, "quaternion", slice_q, slice_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw_slice.finished
	
	_return_to_idle(recover_dur)

# ---------------------------------------------------
# 🗡️ 3. КОЛЮЩИЙ ВЫПАД (Thrust)
# ---------------------------------------------------
func _perform_thrust() -> void:
	is_swinging = true
	var speed_mult = clamp(1.0 - (weight * 0.035), 0.5, 1.2)
	
	var windup_dur = 0.12 / speed_mult
	var strike_dur = 0.08 / speed_mult
	var recover_dur = 0.30 / speed_mult
	
	var windup_pos = default_pos + Vector3(0.0, -0.05, 0.18)
	var strike_pos = default_pos + Vector3(0.0, -0.05, -0.55)
	
	var windup_q = _to_quat(Vector3(-75.0, 0.0, 0.0))
	var strike_q = _to_quat(Vector3(-80.0, 0.0, 0.0))
	
	var tw1 = create_tween().set_parallel(true)
	tw1.tween_property(self, "position", windup_pos, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw1.tween_property(self, "quaternion", windup_q, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw1.finished
	
	_trigger_camera_impulse(Vector3(0.0, 0.0, -4.0), 0.10)
	var tw2 = create_tween().set_parallel(true)
	tw2.tween_property(self, "position", strike_pos, strike_dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw2.tween_property(self, "quaternion", strike_q, strike_dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	
	_check_hit(damage * 2.0, 1.6)
	await tw2.finished
	
	_return_to_idle(recover_dur)

# ---------------------------------------------------
# 💥 4. БЫСТРЫЙ ВЕРТИКАЛЬНЫЙ ВРУБ
# ---------------------------------------------------
func _perform_vertical_slash() -> void:
	is_swinging = true
	var speed_mult = clamp(1.0 - (weight * 0.035), 0.5, 1.2)
	
	var windup_dur = 0.12 / speed_mult
	var strike_dur = 0.08 / speed_mult
	var recover_dur = 0.28 / speed_mult
	
	var windup_pos = default_pos + Vector3(0.0, 0.35, 0.05)
	var strike_pos = default_pos + Vector3(0.0, -0.35, -0.20)
	
	var windup_q = _to_quat(Vector3(45.0, 0.0, 0.0))
	var strike_q = _to_quat(Vector3(-65.0, 0.0, 0.0))
	
	var tw1 = create_tween().set_parallel(true)
	tw1.tween_property(self, "position", windup_pos, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw1.tween_property(self, "quaternion", windup_q, windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw1.finished
	
	_trigger_camera_impulse(Vector3(-4.0, 0.0, 0.0), 0.12)
	var tw2 = create_tween().set_parallel(true)
	tw2.tween_property(self, "position", strike_pos, strike_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw2.tween_property(self, "quaternion", strike_q, strike_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	
	_check_hit(damage * 1.5, 1.0)
	await tw2.finished
	
	_return_to_idle(recover_dur)

# Плавный возврат в стойку (0,0,0)
func _return_to_idle(duration: float) -> void:
	var tw = create_tween().set_parallel(true)
	tw.tween_property(self, "position", default_pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "quaternion", default_quat, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	is_swinging = false

func _to_quat(rot_offset_deg: Vector3) -> Quaternion:
	var final_deg = default_rot + rot_offset_deg
	var rad = Vector3(deg_to_rad(final_deg.x), deg_to_rad(final_deg.y), deg_to_rad(final_deg.z))
	return Quaternion.from_euler(rad)

func _check_hit(dmg: float, range_mult: float) -> void:
	var forward = -global_transform.basis.z.normalized()
	_strike_cast.global_position = global_position + forward * (0.9 * range_mult)
	_strike_cast.enabled = true
	_strike_cast.force_shapecast_update()
	
	for i in _strike_cast.get_collision_count():
		var collider = _strike_cast.get_collider(i)
		if collider:
			var target = collider if collider.is_in_group("enemy") else collider.get_parent()
			if target and target.is_in_group("enemy"):
				if target.has_method("take_damage"):
					target.take_damage(dmg)
				if target.has_method("apply_knockback"):
					target.apply_knockback(forward * weight * range_mult * 2.5)
				hit_performed.emit(target, dmg)
				
	_strike_cast.enabled = false

func _trigger_camera_impulse(impulse: Vector3, duration: float) -> void:
	var p = owner
	if not p or not p.has_method("apply_strike_camera_impulse"):
		p = get_parent()
		while p and not p.has_method("apply_strike_camera_impulse"):
			p = p.get_parent()
	
	if p and p.has_method("apply_strike_camera_impulse"):
		p.apply_strike_camera_impulse(impulse, duration)

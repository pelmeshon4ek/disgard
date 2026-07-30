extends CharacterBody3D

enum Emotion { DEFAULT, TALKING, SURPRISE, DEAD, HAPPY, SAD, ANGRY, MMM }
enum State { GO_TO_TAVERN, WAITING, DIALOGUE }

@export_group("Movement")
@export var speed: float = 3.0
@export var target: Node3D

@export_group("Toy Story Animation")
@export var hop_height: float = 0.25
@export var wobble_angle: float = 0.15
@export var animation_speed: float = 12.0

@export_group("Faces")
@export var face_default: Texture2D
@export var face_talk: Texture2D
@export var face_surprise: Texture2D
@export var face_dead: Texture2D
@export var face_happy: Texture2D
@export var face_sad: Texture2D
@export var face_angry: Texture2D
@export var face_mmm: Texture2D

@export_group("Dialogue 3D Board")
@export var dialogue_board: DialogueBoard3D
@export var dialogue_file: Resource
@export var start_title: String = "start"
@export var max_dialogue_distance: float = 7.0
@export var exit_delay: float = 5.0 # Задержка перед закрытием диалога (5 секунд)

@onready var visuals: Node3D = $Visuals
@onready var face: Sprite3D = $Visuals/Face
@onready var interaction_area: Area3D = $InteractionArea

@onready var vision: RayCast3D = $Visuals/vision
@onready var vision_left: RayCast3D = $Visuals/vision_left
@onready var vision_right: RayCast3D = $Visuals/vision_right
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var current_state: State = State.GO_TO_TAVERN
var previous_state: State = State.GO_TO_TAVERN
var _wobble_time: float = 0.0

var _waiting_base_y_rot: float = 0.0 
var _target_look_angle: float = 0.0  
var _look_timer: float = 0.0         

var player_ref: Node3D = null
var _mouth_timer: float = 0.0
var _is_player_near: bool = false
var _out_of_range_timer: float = 0.0

func _ready() -> void:
	
	add_to_group("npcs") 
	
	set_emotion(Emotion.DEFAULT)
	
	if dialogue_board:
		var board_sb = dialogue_board.get_node_or_null("StaticBody3D")
		if board_sb:
			add_collision_exception_with(board_sb)

	if vision: vision.add_exception(self)
	if vision_left: vision_left.add_exception(self)
	if vision_right: vision_right.add_exception(self)

	if interaction_area:
		interaction_area.body_entered.connect(_on_interaction_area_body_entered)
		interaction_area.body_exited.connect(_on_interaction_area_body_exited)

func _exit_tree() -> void:
	if target and get_node_or_null("/root/NPCManager"):
		NPCManager.unregister_npc(target, self)

func _unhandled_input(event: InputEvent) -> void:
	if _is_player_near and current_state != State.DIALOGUE:
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and event.keycode == KEY_E):
			if player_ref:
				start_dialogue(player_ref)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Таймер задержки 5 секунд при выходе за дистанцию
	if player_ref and _is_player_near:
		var dist = global_position.distance_to(player_ref.global_position)
		if dist > max_dialogue_distance:
			_out_of_range_timer += delta
			if _out_of_range_timer >= exit_delay: # Ждём 5 секунд
				_is_player_near = false
				_out_of_range_timer = 0.0
				if dialogue_board:
					dialogue_board.hide()
				if current_state == State.DIALOGUE:
					stop_dialogue()
		else:
			_out_of_range_timer = 0.0 # Сбрасываем таймер, если игрок вернулся

	# Если игрок рядом или идет диалог — НПС стоит и ждет
	if _is_player_near or current_state == State.DIALOGUE:
		velocity.x = 0.0
		velocity.z = 0.0
		_logic_look_at_player(delta)
		move_and_slide()
		return

	match current_state:
		State.GO_TO_TAVERN:
			if not target: return
			_logic_go_to_tavern(delta)
			move_and_slide()
			
		State.WAITING:
			if not target: return
			_logic_waiting(delta)
			move_and_slide()

# ----------------- ЛОГИКА ВЗАИМОДЕЙСТВИЯ И ПОВОРОТА -----------------

func _logic_look_at_player(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_reset_wobble(delta)

	if player_ref:
		var dir_to_player = (player_ref.global_position - global_position)
		dir_to_player.y = 0
		if dir_to_player.length_squared() > 0.001:
			var target_rot = atan2(-dir_to_player.normalized().x, -dir_to_player.normalized().z)
			visuals.rotation.y = lerp_angle(visuals.rotation.y, target_rot, delta * 8.0)

	if current_state == State.DIALOGUE:
		if dialogue_board and dialogue_board.is_active:
			if dialogue_board.is_typing:
				_mouth_timer += delta * 12.0
				if int(_mouth_timer) % 2 == 0:
					set_emotion(Emotion.TALKING)
				else:
					set_emotion(Emotion.DEFAULT)
			else:
				set_emotion(Emotion.DEFAULT)
		else:
			stop_dialogue()

func _on_interaction_area_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_is_player_near = true
		_out_of_range_timer = 0.0
		player_ref = body
		velocity.x = 0.0
		velocity.z = 0.0
		if current_state != State.DIALOGUE and dialogue_board:
			dialogue_board.show_prompt("[ E ] Поговорить")

func _on_interaction_area_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		pass # За задержку в 5 секунд теперь отвечает _physics_process

func start_dialogue(player: Node3D) -> void:
	player_ref = player
	previous_state = current_state
	_out_of_range_timer = 0.0
	
	if dialogue_board:
		dialogue_board.start_dialogue(dialogue_file, start_title)
		current_state = State.DIALOGUE
	else:
		print("ОШИБКА: Забыли привязать DialogueBoard3D!")

func stop_dialogue() -> void:
	_out_of_range_timer = 0.0
	if dialogue_board and dialogue_board.is_active:
		dialogue_board._end_dialogue()
	current_state = previous_state
	set_emotion(Emotion.DEFAULT)

# ----------------- ЛОГИКА ДВИЖЕНИЯ И ТАВЕРНЫ -----------------

func _logic_go_to_tavern(delta: float) -> void:
	var is_pod = target is MetroPod3D or target.get("is_open") == null
	var tavern_is_open = is_pod or target.get("is_open") == true
	var destination = target.global_position
	
	if not tavern_is_open and get_node_or_null("/root/NPCManager"):
		destination = NPCManager.get_slot_position(target, self)

	var distance_to_dest = global_position.distance_to(destination)
	
	if tavern_is_open:
		set_emotion(Emotion.DEFAULT)
		_move_towards(destination, delta)
	else:
		if distance_to_dest <= 3.0:
			current_state = State.WAITING
			set_emotion(Emotion.SURPRISE)
			velocity.x = 0
			velocity.z = 0
			_waiting_base_y_rot = visuals.rotation.y
			_target_look_angle = _waiting_base_y_rot
			_look_timer = randf_range(2.0, 4.0)
		else:
			_move_towards(destination, delta)

func _logic_waiting(delta: float) -> void:
	if target.get("is_open") == true or target is MetroPod3D:
		current_state = State.GO_TO_TAVERN
		return

	velocity.x = 0
	velocity.z = 0
	_reset_wobble(delta)

	_look_timer -= delta
	if _look_timer <= 0.0:
		var random_offset = randf_range(-0.35, 0.35)
		_target_look_angle = _waiting_base_y_rot + random_offset
		_look_timer = randf_range(2.0, 4.0)

	visuals.rotation.y = lerp_angle(visuals.rotation.y, _target_look_angle, delta * 4.0)

func _move_towards(target_pos: Vector3, delta: float) -> void:
	var dist_to_target = global_position.distance_to(target_pos)
	if dist_to_target < 0.6:
		velocity.x = lerp(velocity.x, 0.0, delta * 8.0)
		velocity.z = lerp(velocity.z, 0.0, delta * 8.0)
		_reset_wobble(delta)
		return

	var nav_dir = Vector3.ZERO
	if nav_agent and nav_agent.is_target_reachable():
		nav_agent.target_position = target_pos
		var next_path_pos = nav_agent.get_next_path_position()
		nav_dir = (next_path_pos - global_position)
	else:
		nav_dir = (target_pos - global_position)
	
	nav_dir.y = 0
	if nav_dir.length_squared() > 0.001:
		nav_dir = nav_dir.normalized()

	var ray_weight = clamp((dist_to_target - 1.5) / 3.0, 0.0, 1.0)
	var avoidance_offset = Vector3.ZERO
	var local_right = visuals.global_transform.basis.x

	if vision_left and vision_left.is_colliding() and vision_left.get_collider() != target:
		avoidance_offset += local_right * 0.6
	if vision_right and vision_right.is_colliding() and vision_right.get_collider() != target:
		avoidance_offset -= local_right * 0.6
	if vision and vision.is_colliding() and vision.get_collider() != target:
		avoidance_offset -= visuals.global_transform.basis.z * 0.8

	var final_dir = (nav_dir + avoidance_offset * ray_weight)
	if final_dir.length_squared() > 0.001:
		final_dir = final_dir.normalized()

	velocity.x = lerp(velocity.x, final_dir.x * speed, delta * 6.0)
	velocity.z = lerp(velocity.z, final_dir.z * speed, delta * 6.0)

	if final_dir.length_squared() > 0.01:
		var target_rotation = atan2(-final_dir.x, -final_dir.z)
		visuals.rotation.y = lerp_angle(visuals.rotation.y, target_rotation, delta * 5.0)
		_animate_wobble(delta)
	else:
		_reset_wobble(delta)

func _animate_wobble(delta: float) -> void:
	_wobble_time += delta * animation_speed
	visuals.position.y = abs(sin(_wobble_time)) * hop_height
	visuals.rotation.z = sin(_wobble_time) * wobble_angle
	visuals.rotation.x = lerp(visuals.rotation.x, -0.15, delta * 5.0)

func _reset_wobble(delta: float) -> void:
	_wobble_time = 0.0
	visuals.position.y = lerp(visuals.position.y, 0.0, delta * 15.0)
	visuals.rotation.z = lerp(visuals.rotation.z, 0.0, delta * 15.0)
	visuals.rotation.x = lerp(visuals.rotation.x, 0.0, delta * 15.0)

# Запоминает принудительную эмоцию ивента (-1 означает, что ивента нет)
var event_emotion_override: int = -1

## Назначение эмоции от Искина (держится на всё время ивента)
func apply_event_action(action_name: String) -> void:
	match action_name.to_upper():
		"HAPPY", "SHOPPING", "PARTY", "DRINKING":
			event_emotion_override = Emotion.HAPPY
		"ANGRY", "FIGHT":
			event_emotion_override = Emotion.ANGRY
		"SAD", "CRYING":
			event_emotion_override = Emotion.SAD
		"SURPRISE", "PRAYING":
			event_emotion_override = Emotion.SURPRISE
		"MMM":
			event_emotion_override = Emotion.MMM
		"DEAD":
			event_emotion_override = Emotion.DEAD
		_:
			event_emotion_override = -1

	if event_emotion_override != -1:
		set_emotion(event_emotion_override as Emotion)


## Сброс ивентовой эмоции обратно на дефолт
func clear_event_action() -> void:
	event_emotion_override = -1
	set_emotion(Emotion.DEFAULT)


## Главная функция установки эмоции (защищена от сброса во время ивента)
func set_emotion(emotion: Emotion) -> void:
	# Если идет ивент, а код движения пытается поставить DEFAULT — сохраняем эмоцию ивента!
	if event_emotion_override != -1 and emotion == Emotion.DEFAULT:
		emotion = event_emotion_override as Emotion

	match emotion:
		Emotion.DEFAULT:
			face.texture = face_default
		Emotion.TALKING:
			face.texture = face_talk if face_talk else face_default
		Emotion.SURPRISE:
			face.texture = face_surprise if face_surprise else face_default
		Emotion.DEAD:
			face.texture = face_dead if face_dead else face_default
		Emotion.HAPPY:
			face.texture = face_happy if face_happy else face_default
		Emotion.SAD:
			face.texture = face_sad if face_sad else face_default
		Emotion.ANGRY:
			face.texture = face_angry if face_angry else face_default
		Emotion.MMM:
			face.texture = face_mmm if face_mmm else face_default

extends CharacterBody2D

enum State {
	IDLE,
	RUN,
	ATTACK,
	DEAD
}

@export_category("Stats")
@export var speed: int = 400
@export var attack_speed: float = 0.6
@export var attack_damage: int = 60
@export var max_hitpoints: int = 150

var hitpoints: int = max_hitpoints
var state: State = State.IDLE
var move_direction: Vector2 = Vector2.ZERO

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_playback: AnimationNodeStateMachinePlayback = $AnimationTree["parameters/playback"]
@onready var progress_bar: ProgressBar = $CanvasLayer/ProgressBar
@onready var label: Label = $CanvasLayer/Label

func _ready() -> void:
	animation_tree.set_active(true)
	progress_bar.max_value = max_hitpoints
	progress_bar.value = hitpoints
	label.text = "Health" + str(hitpoints)


# TIP TO SELF
# this input means it wasnt handled by a user interface or something
# such as inventory
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		attack()


func _physics_process(delta: float) -> void:
	if state != State.ATTACK:
		movement_loop()


func movement_loop():
	move_direction.x = int(Input.is_action_pressed("right")) - int(Input.is_action_pressed("left"))
	move_direction.y = int(Input.is_action_pressed("down")) - int(Input.is_action_pressed("up"))
	var motion: Vector2 = move_direction.normalized() * speed
	set_velocity(motion)
	move_and_slide()

	if state == State.IDLE or State.RUN:
		if move_direction.x < -0.01:
			$Sprite2D.flip_h = true
		elif move_direction.x > 0.01:
			$Sprite2D.flip_h = false
	
	if motion != Vector2.ZERO and state == State.IDLE:
		state = State.RUN
		update_animation()
	elif motion == Vector2.ZERO and state == State.RUN:
		state = State.IDLE
		update_animation()


func attack():
	if state == State.ATTACK:
		return
	state = State.ATTACK
	
	# find direction
	var mouse_pos: Vector2 = get_global_mouse_position()
	var attack_dir: Vector2 = (mouse_pos - global_position).normalized()
	$Sprite2D.flip_h = attack_dir.x < 0 and abs(attack_dir.x) >= abs(attack_dir.y)
	animation_tree.set("parameters/attack/BlendSpace2D/blend_position", attack_dir)
	update_animation()
	
	# back to idle
	await get_tree().create_timer(attack_speed).timeout
	state = State.IDLE


func update_animation():
	match state:
		State.IDLE:
			animation_playback.travel("idle")
		State.RUN:
			animation_playback.travel("run")
		State.ATTACK:
			animation_playback.travel("attack")


func take_damage(damage_taken: int) -> void:
	hitpoints -= damage_taken
	progress_bar.value = hitpoints
	label.text = "Health" + str(hitpoints)
	if hitpoints <= 0:
		death()


func death() -> void:
	# TODO: death logic
	get_tree().reload_current_scene()


func _on_hit_box_area_entered(area: Area2D) -> void:
	area.owner.take_damage(attack_damage)

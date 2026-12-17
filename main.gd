
extends Control

var current_leaf = 0
var task_name = ""
var remaining_seconds = 0
var current_progress = 0

@onready var cat = $CatAnimated
@onready var flower = $FlowerAnimated
@onready var cat_start_position = $CatAnimated.position


func _ready():
	$WelcomePanel.show()
	$TaskPanel.hide()
	$TimerSetupPanel.hide()
	$FocusPanel.hide()
	$ProgressPanel.hide()
	$NextSessionPanel.hide()
	$CelebrationPanel.hide()
	$MuteButton.toggled.connect(toggle_mute)
	$BackgroundMusic.finished.connect($BackgroundMusic.play)

	# Start cat idle animation
	cat.show()
	cat.z_index = 1
	cat.play("idle")

	# Start with closed flower bud
	flower.show()
	flower.z_index = 0
	flower.animation = "bloom"
	flower.stop()
	flower.frame = 0

	$Sun.hide()
	$Confetti.emitting = false
	$Confetti.hide()

	# Connect buttons and timer
	$WelcomePanel/StartButton.pressed.connect(start_task)
	$TaskPanel/ContinueButton.pressed.connect(setup_timer)
	$TimerSetupPanel/StartTimerButton.pressed.connect(start_timer)
	$FocusTimer.timeout.connect(countdown)
	$ProgressPanel/ConfirmProgressButton.pressed.connect(confirm_progress)
	$NextSessionPanel/ContinueWorkingButton.pressed.connect(continue_working)
	$CelebrationPanel/NewTaskButton.pressed.connect(new_task)

	$WelcomePanel/StartButton.pressed.connect($ClickSound.play)
	$TaskPanel/ContinueButton.pressed.connect($ClickSound.play)
	$TimerSetupPanel/StartTimerButton.pressed.connect($ClickSound.play)
	$ProgressPanel/ConfirmProgressButton.pressed.connect($ClickSound.play)
	$NextSessionPanel/ContinueWorkingButton.pressed.connect($ClickSound.play)
	$CelebrationPanel/NewTaskButton.pressed.connect($ClickSound.play)

# CLOUD MOVEMENT

func _process(delta):
	move_cloud($Cloud1, 8, delta)
	move_cloud($Cloud2, 12, delta)
	move_cloud($Cloud3, 6, delta)


func move_cloud(cloud, speed, delta):
	cloud.position.x += speed * delta

	if cloud.position.x > 480:
		cloud.position.x = -cloud.size.x


# TASK SETUP

func start_task():
	$WelcomePanel.hide()
	$TaskPanel.show()


func setup_timer():
	task_name = $TaskPanel/TaskInput.text.strip_edges()

	if task_name == "":
		return

	$TaskPanel.hide()
	$TimerSetupPanel.show()


# FOCUS TIMER

func start_timer():
	remaining_seconds = int($TimerSetupPanel/MinutesInput.value) * 60

	$TimerSetupPanel.hide()
	$FocusPanel.show()

	$FocusPanel/CurrentTaskLabel.text = task_name

	update_countdown()
	$FocusTimer.start()


func countdown():
	remaining_seconds -= 1
	update_countdown()

	if remaining_seconds <= 0:
		$FocusTimer.stop()
		play_alarm()
		$FocusPanel.hide()
		$ProgressPanel/ProgressInput.min_value = current_progress
		$ProgressPanel/ProgressInput.value = current_progress
		$ProgressPanel.show()


func update_countdown():
	var minutes = int(remaining_seconds / 60.0)
	var seconds = remaining_seconds % 60

	$FocusPanel/CountdownLabel.text = "%02d:%02d" % [minutes, seconds]


# TASK PROGRESS

func confirm_progress():
	current_progress = int($ProgressPanel/ProgressInput.value)

	$ProgressPanel.hide()

	await climb_to_progress(current_progress)

	if current_progress < 100:
		$NextSessionPanel/CompletionLabel.text = "You're %d%% complete" % current_progress
		$NextSessionPanel.show()
	else:
		await celebrate()


func continue_working():
	$NextSessionPanel.hide()
	$TimerSetupPanel.show()


# CAT CLIMBING ANIMATION

func climb_to_progress(percent):
	var target_leaf = int(percent / 10.0)

	while current_leaf < target_leaf:
		current_leaf += 1
		await jump_to_leaf(current_leaf)


func jump_to_leaf(leaf_number):
	var leaf = get_node("Leaf" + str(leaf_number))
	var target = leaf.position + Vector2(37, -82)

	if leaf.position.x < 180:
		target.x += 15
	else:
		target.x += 5

	await fly_to(target)


func fly_to(target):
	# Choose flying direction
	if target.x > cat.position.x:
		cat.play("fly_right")
	elif target.x < cat.position.x:
		cat.play("fly_left")
	else:
		cat.play("fly_right")

	# Create an arched flying movement
	var peak = (cat.position + target) / 2
	peak.y = min(cat.position.y, target.y) - 30

	var tween = create_tween()

	tween.tween_property(cat, "position", peak, 0.3)
	tween.tween_property(cat, "position", target, 0.3)

	await tween.finished

	# Return to standing and blinking
	cat.play("idle")


# CELEBRATION

func celebrate():
	# Bloom the flower
	flower.stop()
	flower.frame = 0
	flower.play("bloom")

	# Gradually reveal the sun
	$Sun.modulate.a = 0
	$Sun.show()

	var sun_tween = create_tween()
	sun_tween.tween_property($Sun, "modulate:a", 1.0, 1.5)

	await flower.animation_finished
	play_victory()

	# Release confetti
	$Confetti.show()
	$Confetti.restart()
	$Confetti.emitting = true

	# Make the cat celebrate with two little jumps
	var original_position = cat.position
	var cat_tween = create_tween()

	for i in range(2):
		cat_tween.tween_property(cat, "position", original_position + Vector2(0, -25), 0.25)
		cat_tween.tween_property(cat, "position", original_position, 0.25)

	await cat_tween.finished

	cat.play("idle")

	$CelebrationPanel.show()


# RESET AND RETURN TO GROUND

func new_task():
	$CelebrationPanel.hide()
	$Confetti.emitting = false
	$Confetti.hide()

	# Fly back down through the leaves
	while current_leaf > 1:
		current_leaf -= 1
		await jump_to_leaf(current_leaf)

	# Fly back to the original ground position
	await fly_to(cat_start_position)

	# Reset task variables
	current_leaf = 0
	current_progress = 0
	task_name = ""
	remaining_seconds = 0

	# Reset timer and inputs
	$FocusTimer.stop()
	$TaskPanel/TaskInput.text = ""
	$ProgressPanel/ProgressInput.min_value = 0
	$ProgressPanel/ProgressInput.value = 0
	$TimerSetupPanel/MinutesInput.value = 25

	# Reset flower to closed bud
	flower.stop()
	flower.frame = 0

	# Hide sun
	$Sun.hide()

	# Begin a new task
	$TaskPanel.show()
	
func toggle_mute(is_muted):
	AudioServer.set_bus_mute(0, is_muted)
	
func play_alarm():
	var fade = create_tween()
	fade.tween_property($BackgroundMusic, "volume_db", -60.0, 0.3)
	await fade.finished

	$TimerEndSound.play()
	await $TimerEndSound.finished

	var resume = create_tween()
	resume.tween_property($BackgroundMusic, "volume_db", -20.0, 1.0)

func play_victory():
	var fade = create_tween()
	fade.tween_property($BackgroundMusic, "volume_db", -60.0, 0.3)
	await fade.finished

	$VictorySound.play()
	await $VictorySound.finished

	var resume = create_tween()
	resume.tween_property($BackgroundMusic, "volume_db", -20.0, 1.0)

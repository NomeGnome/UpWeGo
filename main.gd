extends Control

var current_leaf = 0
var task_name = ""
var remaining_seconds = 0
var current_progress = 0

@onready var cat_start_position = $Cat.position

func _ready():
	$WelcomePanel.show()
	$TaskPanel.hide()
	$TimerSetupPanel.hide()
	$FocusPanel.hide()
	$ProgressPanel.hide()
	$NextSessionPanel.hide()
	$CelebrationPanel.hide()
	$Flower.hide()
	$Sun.hide()
	$Confetti.emitting = false

	$WelcomePanel/StartButton.pressed.connect(start_task)
	$TaskPanel/ContinueButton.pressed.connect(setup_timer)
	$TimerSetupPanel/StartTimerButton.pressed.connect(start_timer)
	$FocusTimer.timeout.connect(countdown)
	$ProgressPanel/ConfirmProgressButton.pressed.connect(confirm_progress)
	$NextSessionPanel/ContinueWorkingButton.pressed.connect(continue_working)
	$CelebrationPanel/NewTaskButton.pressed.connect(new_task)

func _process(delta):
	move_cloud($Cloud1, 8, delta)
	move_cloud($Cloud2, 12, delta)
	move_cloud($Cloud3, 6, delta)

func move_cloud(cloud, speed, delta):
	cloud.position.x += speed * delta

	if cloud.position.x > 480:
		cloud.position.x = -cloud.size.x

func start_task():
	$WelcomePanel.hide()
	$TaskPanel.show()

func setup_timer():
	task_name = $TaskPanel/TaskInput.text.strip_edges()

	if task_name == "":
		return

	$TaskPanel.hide()
	$TimerSetupPanel.show()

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
		$FocusPanel.hide()
		$ProgressPanel/ProgressInput.min_value = current_progress
		$ProgressPanel/ProgressInput.value = current_progress
		$ProgressPanel.show()

func update_countdown():
	var minutes = int(remaining_seconds / 60.0)
	var seconds = remaining_seconds % 60

	$FocusPanel/CountdownLabel.text = "%02d:%02d" % [minutes, seconds]

func confirm_progress():
	current_progress = int($ProgressPanel/ProgressInput.value)

	$ProgressPanel.hide()

	await climb_to_progress(current_progress)

	if current_progress < 100:
		$NextSessionPanel/CompletionLabel.text = "You're %d%% complete!" % current_progress
		$NextSessionPanel.show()
	else:
		celebrate()

func continue_working():
	$NextSessionPanel.hide()
	$TimerSetupPanel.show()

func climb_to_progress(percent):
	var target_leaf = int(percent / 10.0)

	while current_leaf < target_leaf:
		current_leaf += 1
		await jump_to_leaf(current_leaf)

func jump_to_leaf(leaf_number):
	var leaf = get_node("Leaf" + str(leaf_number))

	var target = leaf.position + Vector2(37, -36)

	var peak = ($Cat.position + target) / 2
	peak.y = target.y - 50

	var tween = create_tween()

	tween.tween_property($Cat, "position", peak, 0.3)
	tween.tween_property($Cat, "position", target, 0.3)

	await tween.finished

func celebrate():
	# Make the flower bloom
	$Flower.scale = Vector2(0, 0)
	$Flower.show()

	var flower_tween = create_tween()
	flower_tween.tween_property($Flower, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Make the sun gradually appear
	$Sun.modulate.a = 0
	$Sun.scale = Vector2(0.8, 0.8)
	$Sun.show()

	var sun_tween = create_tween()
	sun_tween.set_parallel(true)
	sun_tween.tween_property($Sun, "modulate:a", 1.0, 1.5)
	sun_tween.tween_property($Sun, "scale", Vector2.ONE, 1.5)

	await flower_tween.finished

	# Release confetti
	$Confetti.show()
	$Confetti.restart()
	$Confetti.emitting = true

	# Make the cat celebrate
	var original_position = $Cat.position
	var cat_tween = create_tween()

	for i in range(2):
		cat_tween.tween_property($Cat, "position", original_position + Vector2(0, -25), 0.25)
		cat_tween.tween_property($Cat, "position", original_position, 0.25)

	await cat_tween.finished

	$CelebrationPanel.show()

func new_task():
	current_leaf = 0
	current_progress = 0
	task_name = ""
	remaining_seconds = 0

	$Cat.position = cat_start_position

	$FocusTimer.stop()
	$TaskPanel/TaskInput.text = ""
	$ProgressPanel/ProgressInput.min_value = 0
	$ProgressPanel/ProgressInput.value = 0
	$TimerSetupPanel/MinutesInput.value = 25

	$Flower.hide()
	$Sun.hide()
	$Confetti.emitting = false
	$Confetti.hide()
	$CelebrationPanel.hide()

	$TaskPanel.show()

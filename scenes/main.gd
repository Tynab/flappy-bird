## Điều khiển logic chính của game Flappy Bird.
## Quản lý vòng đời game: khởi tạo, cuộn nền, sinh ống nước, tính điểm và kết thúc.
extends Node

# --- Trạng thái ---
## Các trạng thái của một ván chơi.
enum State {
	READY,  ## Chờ người chơi bấm lần đầu.
	PLAYING,  ## Đang chơi: nền cuộn, ống di chuyển.
	DYING,  ## Chim đã va chạm và đang rơi xuống đất.
	OVER,  ## Chim đã chạm đất, hiện màn hình Game Over.
}

# --- Hằng số ---
## Tốc độ cuộn nền và di chuyển ống (pixel/giây), không phụ thuộc frame-rate.
const SCROLL_SPEED: float = 240.0
## Khoảng cách thêm khi sinh ống nước so với mép phải màn hình (pixel).
const PIPE_DELAY: int = 100
## Biên dao động ngẫu nhiên theo trục Y khi sinh ống nước (pixel).
const PIPE_RANGE: int = 200

# --- Thuộc tính export ---
## Scene ống nước, gán từ Inspector trong editor.
@export var pipe_scene: PackedScene

# --- Biến trạng thái ---
## Trạng thái hiện tại của ván chơi.
var state: State = State.READY
## Kích thước viewport, dùng để tính vị trí sinh ống.
var screen_size: Vector2
## Chiều cao texture mặt đất, dùng để tính toạ độ Y ống nước.
var ground_height: float
## Giá trị cuộn mặt đất hiện tại (pixel).
var scroll: float = 0.0
## Điểm số hiện tại.
var score: int = 0

# --- Tham chiếu node ---
## Tham chiếu đến node chim.
@onready var bird: Bird = $Bird
## Tham chiếu đến node mặt đất.
@onready var ground: Area2D = $Ground
## Node chứa toàn bộ ống nước đang có trên màn hình.
@onready var pipes_node: Node2D = $Pipes
## Tham chiếu đến label hiển thị điểm số.
@onready var score_label: Label = $ScoreLabel
## Tham chiếu đến màn hình Game Over.
@onready var game_over_screen: GameOver = $GameOver
## Tham chiếu đến Timer sinh ống nước.
@onready var pipe_timer: Timer = $PipeTimer


## Khởi tạo: lấy kích thước màn hình, chiều cao mặt đất và bắt đầu ván mới.
func _ready() -> void:
	screen_size = Vector2(get_tree().root.content_scale_size)
	ground_height = ground.get_node("Sprite2D").texture.get_height()
	new_game()


## Xử lý input chưa được UI dùng: action "flap" để bắt đầu game hoặc vỗ cánh.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("flap"):
		return
	if state == State.READY:
		start_game()
	elif state == State.PLAYING:
		bird.flap()


## Mỗi tick vật lý: cuộn mặt đất, di chuyển ống và xoá ống đã ra khỏi màn hình.
func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	var distance := SCROLL_SPEED * delta
	scroll = fmod(scroll + distance, screen_size.x)
	ground.position.x = -scroll
	for child in pipes_node.get_children():
		var pipe := child as Pipe
		pipe.position.x -= distance
		if pipe.position.x < -Pipe.WIDTH:
			pipe.queue_free()


## Khởi tạo ván mới: reset trạng thái, xoá ống cũ, sinh ống đầu tiên.
func new_game() -> void:
	state = State.READY
	score = 0
	scroll = 0.0
	ground.position.x = 0.0
	_update_score_label()
	game_over_screen.hide()
	pipe_timer.stop()
	for pipe in pipes_node.get_children():
		pipe.queue_free()
	bird.reset()
	generate_pipes()


## Bắt đầu ván: chim bay lên và Timer bắt đầu sinh ống.
func start_game() -> void:
	state = State.PLAYING
	bird.start()
	pipe_timer.start()


## Sinh một cặp ống nước mới tại vị trí Y ngẫu nhiên.
func generate_pipes() -> void:
	var pipe: Pipe = pipe_scene.instantiate()
	pipe.position.x = screen_size.x + PIPE_DELAY
	var center_y := (screen_size.y - ground_height) / 2.0
	pipe.position.y = center_y + randi_range(-PIPE_RANGE, PIPE_RANGE)
	pipe.hit.connect(_on_bird_crashed)
	pipe.scored.connect(_on_pipe_scored)
	pipes_node.add_child(pipe)


## Callback Timer: sinh ống nước mới theo chu kỳ.
func _on_pipe_timer_timeout() -> void:
	generate_pipes()


## Chim va chạm ống hoặc mép trên: dừng cuộn và cho chim rơi xuống.
func _on_bird_crashed() -> void:
	if state != State.PLAYING:
		return
	state = State.DYING
	pipe_timer.stop()
	bird.die()


## Chim chạm đất (đang bay hoặc đang rơi): kết thúc ván, hiện Game Over.
func _on_ground_hit() -> void:
	if state != State.PLAYING and state != State.DYING:
		return
	state = State.OVER
	pipe_timer.stop()
	bird.land()
	game_over_screen.open()


## Chim bay qua khe giữa hai ống: cộng điểm (chỉ khi đang chơi).
func _on_pipe_scored() -> void:
	if state != State.PLAYING:
		return
	score += 1
	_update_score_label()


## Callback nút Restart trên màn hình Game Over: bắt đầu ván mới.
func _on_game_over_restart() -> void:
	new_game()


## Cập nhật label điểm số.
func _update_score_label() -> void:
	score_label.text = "SCORE: %d" % score

## Điều khiển chuyển động và vật lý của chim.
## Xử lý trọng lực, vỗ cánh, xoay góc theo vận tốc, animation và va chạm mép trên màn hình.
class_name Bird
extends CharacterBody2D

# --- Tín hiệu ---
## Phát ra khi chim đang bay chạm mép trên màn hình.
signal hit_ceiling

# --- Trạng thái ---
## Trạng thái chuyển động của chim.
enum State {
	IDLE,  ## Đứng yên (chờ bắt đầu hoặc đã chạm đất).
	FLYING,  ## Đang bay, phản hồi vỗ cánh.
	FALLING,  ## Đã va chạm, rơi thẳng xuống.
}

# --- Hằng số vật lý ---
## Gia tốc trọng lực kéo chim xuống (pixel/giây²).
const GRAVITY: float = 1000.0
## Vận tốc rơi tối đa (pixel/giây).
const MAX_VEL: float = 600.0
## Vận tốc vỗ cánh (âm = hướng lên, pixel/giây).
const FLAP_SPEED: float = -500.0
## Vị trí xuất phát của chim trên màn hình.
const START_POS := Vector2(100, 400)
## Hệ số chuyển đổi vận tốc sang góc xoay khi đang bay (độ trên mỗi pixel/giây).
const ROTATION_FACTOR: float = 0.05

# --- Biến trạng thái ---
## Trạng thái hiện tại của chim.
var state: State = State.IDLE

## Nửa chiều cao hitbox khi chim bay ngang, lấy từ CollisionShape2D.
var _half_height: float = 0.0

# --- Tham chiếu node ---
## Sprite animation vỗ cánh của chim.
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
## Hitbox của chim.
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


## Khởi tạo: đọc kích thước hitbox và đặt chim về trạng thái ban đầu.
func _ready() -> void:
	# Capsule được xoay 90°, nên nửa chiều cao theo trục Y chính là bán kính.
	_half_height = (collision_shape.shape as CapsuleShape2D).radius
	reset()


## Cập nhật vật lý mỗi tick: trọng lực, xoay góc, di chuyển, kiểm tra mép trên.
func _physics_process(delta: float) -> void:
	if state == State.IDLE:
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_VEL)
	if state == State.FLYING:
		# Chúi đầu lên khi bay lên, xuống khi rơi
		rotation = deg_to_rad(velocity.y * ROTATION_FACTOR)
	# Mọi vật cản đều là Area2D (chỉ phát hiện, không chặn),
	# nên chỉ cần cập nhật vị trí, không cần move_and_collide().
	position += velocity * delta
	if state == State.FLYING and get_top() < 0.0:
		hit_ceiling.emit()


## Toạ độ Y của mép trên hitbox.
func get_top() -> float:
	return position.y - _half_height


## Khôi phục vị trí và trạng thái ban đầu (khi bắt đầu ván mới).
func reset() -> void:
	state = State.IDLE
	position = START_POS
	velocity = Vector2.ZERO
	rotation = 0.0
	anim_sprite.stop()


## Bắt đầu bay: bật animation và vỗ cánh lần đầu.
func start() -> void:
	state = State.FLYING
	anim_sprite.play()
	flap()


## Vỗ cánh: đặt vận tốc hướng lên. Chỉ có tác dụng khi đang bay.
func flap() -> void:
	if state == State.FLYING:
		velocity.y = FLAP_SPEED


## Va chạm: quay đầu thẳng xuống và rơi tự do.
func die() -> void:
	state = State.FALLING
	rotation = PI / 2
	anim_sprite.stop()


## Chạm đất: dừng mọi chuyển động.
func land() -> void:
	state = State.IDLE
	anim_sprite.stop()

## Quản lý ống nước (chướng ngại vật).
## Phát tín hiệu va chạm (hit) khi chim chạm thân ống,
## và tín hiệu ghi điểm (scored) khi chim bay qua khe giữa hai ống.
class_name Pipe
extends Area2D

# --- Tín hiệu ---
## Phát ra khi chim va chạm vào thân ống.
signal hit
## Phát ra khi chim bay qua vùng ghi điểm giữa hai ống.
signal scored

# --- Hằng số ---
## Chiều rộng ống (bằng chiều rộng texture), dùng để biết khi nào ống ra khỏi màn hình.
const WIDTH: float = 78.0
## Chiều cao phần đầu ống trong texture (pixel).
const HEAD_HEIGHT: float = 36.0

# --- Thuộc tính export ---
## Chiều cao khe hở giữa hai ống (pixel). Collision và vùng ghi điểm được tính theo giá trị này.
@export var gap: float = 200.0

# --- Tham chiếu node ---
@onready var lower_sprite: Sprite2D = $Lower
@onready var upper_sprite: Sprite2D = $Upper
@onready var lower_head: CollisionShape2D = $LowerHead
@onready var lower_body: CollisionShape2D = $LowerBody
@onready var upper_head: CollisionShape2D = $UpperHead
@onready var upper_body: CollisionShape2D = $UpperBody
@onready var score_shape: CollisionShape2D = $ScoreArea/CollisionShape2D


## Khởi tạo: sắp xếp sprite và collision theo độ rộng khe hở.
func _ready() -> void:
	_layout()


## Đặt vị trí hai ống, collision và vùng ghi điểm đối xứng quanh tâm khe hở.
func _layout() -> void:
	var half_gap := gap / 2.0
	var half_texture := lower_sprite.texture.get_height() / 2.0
	lower_sprite.offset.y = half_gap + half_texture
	upper_sprite.offset.y = -lower_sprite.offset.y
	lower_head.position.y = half_gap + HEAD_HEIGHT / 2.0
	upper_head.position.y = -lower_head.position.y
	var body_height := (lower_body.shape as RectangleShape2D).size.y
	lower_body.position.y = half_gap + HEAD_HEIGHT + body_height / 2.0
	upper_body.position.y = -lower_body.position.y
	var score_rect := score_shape.shape as RectangleShape2D
	if not is_equal_approx(score_rect.size.y, gap):
		# Tạo bản riêng để không ảnh hưởng các ống khác dùng chung resource.
		score_rect = score_rect.duplicate()
		score_rect.size.y = gap
		score_shape.shape = score_rect


## Xử lý va chạm thân ống: phát tín hiệu hit.
func _on_body_entered(_body: Node2D) -> void:
	hit.emit()


## Xử lý khi chim bay qua vùng ghi điểm: phát tín hiệu scored.
func _on_score_area_body_entered(_body: Node2D) -> void:
	scored.emit()

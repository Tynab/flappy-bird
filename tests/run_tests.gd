## Kiểm thử tự động cho logic game, chạy headless:
##   godot --headless --import
##   godot --headless --script res://tests/run_tests.gd
## Thoát với mã 1 nếu có kiểm thử thất bại.
extends SceneTree

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const PIPE_SCENE: PackedScene = preload("res://scenes/pipe.tscn")

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	# Trong _initialize() root chưa vào scene tree nên _ready()/@onready chưa chạy.
	# Đợi frame đầu tiên rồi mới chạy kiểm thử.
	process_frame.connect(_run_all, CONNECT_ONE_SHOT)


func _run_all() -> void:
	_test_flap_action_exists()
	_test_input_starts_and_flaps()
	_test_scroll_is_frame_rate_independent()
	_test_offscreen_pipes_are_freed()
	_test_ceiling_ends_round()
	_test_score_only_while_playing()
	_test_ground_ends_round_and_restart()
	_test_pipe_layout()
	print("%d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + message)


## Tạo scene main và tắt xử lý vật lý tự động để kiểm thử gọi tay từng tick.
func _new_main() -> Node:
	var main := MAIN_SCENE.instantiate()
	root.add_child(main)
	main.set_physics_process(false)
	assert(main.bird != null, "scene main phải sẵn sàng (_ready đã chạy)")
	main.bird.set_physics_process(false)
	return main


func _live_pipes(main: Node) -> Array[Node]:
	var result: Array[Node] = []
	for pipe in main.pipes_node.get_children():
		if not pipe.is_queued_for_deletion():
			result.append(pipe)
	return result


func _test_flap_action_exists() -> void:
	_check(InputMap.has_action("flap"), "action 'flap' phải có trong Input Map")
	if InputMap.has_action("flap"):
		_check(InputMap.action_get_events("flap").size() == 4, "action 'flap' phải có 4 phím")


func _test_input_starts_and_flaps() -> void:
	var main := _new_main()
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	main._unhandled_input(space)
	_check(main.state == main.State.PLAYING, "Space phải bắt đầu ván")
	_check(main.bird.state == Bird.State.FLYING, "chim phải bay sau khi bắt đầu")
	main.bird.velocity.y = 100.0
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	main._unhandled_input(click)
	_check(is_equal_approx(main.bird.velocity.y, Bird.FLAP_SPEED), "click chuột phải vỗ cánh")
	main.free()


func _test_scroll_is_frame_rate_independent() -> void:
	var positions: Array[float] = []
	for fps in [30, 60, 144]:
		var main := _new_main()
		main.start_game()
		var pipe: Node2D = main.pipes_node.get_child(0)
		var start_x := pipe.position.x
		for i in fps:
			main._physics_process(1.0 / fps)
		positions.append(start_x - pipe.position.x)
		main.free()
	for distance in positions:
		_check(
			absf(distance - 240.0) < 0.01, "ống phải đi 240 px/giây ở mọi fps, được %f" % distance
		)


func _test_offscreen_pipes_are_freed() -> void:
	var main := _new_main()
	main.start_game()
	var pipe: Node2D = main.pipes_node.get_child(0)
	pipe.position.x = -Pipe.WIDTH + 1.0
	main._physics_process(1.0 / 60.0)
	_check(pipe.is_queued_for_deletion(), "ống ra khỏi màn hình phải bị xoá")
	main.free()


func _test_ceiling_ends_round() -> void:
	var main := _new_main()
	main.start_game()
	main.bird.position.y = 20.0
	main.bird.velocity.y = Bird.FLAP_SPEED
	main.bird._physics_process(1.0 / 60.0)
	_check(main.state == main.State.DYING, "chim chạm mép trên phải kết thúc ván")
	_check(main.bird.state == Bird.State.FALLING, "chim chạm mép trên phải rơi xuống")
	main.free()


func _test_score_only_while_playing() -> void:
	var main := _new_main()
	main._on_pipe_scored()
	_check(main.score == 0, "không được cộng điểm trước khi bắt đầu")
	main.start_game()
	main._on_pipe_scored()
	_check(main.score == 1, "phải cộng điểm khi đang chơi")
	_check(main.score_label.text == "SCORE: 1", "label phải hiện điểm mới")
	main._on_bird_crashed()
	main._on_pipe_scored()
	_check(main.score == 1, "không được cộng điểm sau khi va chạm")
	main.free()


func _test_ground_ends_round_and_restart() -> void:
	var main := _new_main()
	main.start_game()
	main._on_bird_crashed()
	_check(not main.game_over_screen.visible, "Game Over chưa hiện khi chim còn đang rơi")
	main._on_ground_hit()
	_check(main.state == main.State.OVER, "chạm đất phải chuyển sang OVER")
	_check(main.game_over_screen.visible, "Game Over phải hiện khi chạm đất")
	_check(main.bird.state == Bird.State.IDLE, "chim phải dừng khi chạm đất")
	var flap := InputEventKey.new()
	flap.physical_keycode = KEY_SPACE
	flap.pressed = true
	main._unhandled_input(flap)
	_check(main.state == main.State.OVER, "vỗ cánh không được làm gì sau khi thua")
	main._on_game_over_restart()
	_check(main.state == main.State.READY, "Restart phải về trạng thái READY")
	_check(main.score == 0, "Restart phải đặt lại điểm")
	_check(not main.game_over_screen.visible, "Restart phải ẩn Game Over")
	_check(_live_pipes(main).size() == 1, "Restart phải chỉ còn một ống mới")
	_check(main.bird.position == Bird.START_POS, "Restart phải đưa chim về vị trí đầu")
	_check(main.bird.velocity == Vector2.ZERO, "Restart phải đặt lại vận tốc chim")
	main.free()


func _test_pipe_layout() -> void:
	var pipe: Pipe = PIPE_SCENE.instantiate()
	root.add_child(pipe)
	_check(
		is_equal_approx(Pipe.WIDTH, pipe.lower_sprite.texture.get_width()),
		"Pipe.WIDTH phải bằng chiều rộng texture"
	)
	# Khe mặc định 200 px phải giữ nguyên bố cục đã thiết kế trong scene
	_check(is_equal_approx(pipe.lower_sprite.offset.y, 380.0), "sprite dưới lệch")
	_check(is_equal_approx(pipe.lower_head.position.y, 118.0), "đầu ống dưới lệch")
	_check(is_equal_approx(pipe.lower_body.position.y, 398.0), "thân ống dưới lệch")
	_check(is_equal_approx(pipe.upper_body.position.y, -398.0), "thân ống trên lệch")
	pipe.free()
	var wide: Pipe = PIPE_SCENE.instantiate()
	wide.gap = 300.0
	root.add_child(wide)
	_check(is_equal_approx(wide.lower_head.position.y, 168.0), "khe 300 px: đầu ống dưới lệch")
	_check(is_equal_approx(wide.upper_head.position.y, -168.0), "khe 300 px: đầu ống trên lệch")
	var score_rect := wide.score_shape.shape as RectangleShape2D
	_check(is_equal_approx(score_rect.size.y, 300.0), "khe 300 px: vùng ghi điểm phải cao 300")
	wide.free()
	var normal: Pipe = PIPE_SCENE.instantiate()
	root.add_child(normal)
	var normal_rect := normal.score_shape.shape as RectangleShape2D
	_check(
		is_equal_approx(normal_rect.size.y, 200.0), "đổi khe một ống không được ảnh hưởng ống khác"
	)
	normal.free()

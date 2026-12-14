## Màn hình kết thúc game (Game Over).
## Chứa nút Restart và phát tín hiệu để yêu cầu bắt đầu ván mới.
class_name GameOver
extends CanvasLayer

# --- Tín hiệu ---
## Phát ra khi người chơi nhấn nút Restart để chơi lại.
signal restart

# --- Tham chiếu node ---
## Nút chơi lại.
@onready var restart_button: Button = $RestartButton


## Hiện màn hình và đưa focus vào nút Restart để bấm được bằng bàn phím (Enter/Space).
func open() -> void:
	show()
	restart_button.grab_focus()


## Callback nút Restart: phát tín hiệu restart về main.gd.
func _on_restart_button_pressed() -> void:
	restart.emit()

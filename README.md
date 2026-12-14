# FLAPPY BIRD GAME

Dự án game Flappy Bird được xây dựng bằng **Godot Engine 4.2**, sử dụng **GDScript** và renderer **GL Compatibility**. Phù hợp cho cả người chơi lẫn nhà phát triển muốn học lập trình game 2D.

## DEMO TRỰC TUYẾN

<div align='center'>

[Nhấn vào đây để chơi game](https://tynab.github.io/Flappy-Bird/build)

</div>

## HÌNH ẢNH MINH HỌA

<p align='center'>
<img src='pic/0.jpg'></img>
</p>

## CẤU TRÚC DỰ ÁN

```
flappy-bird/
├── assets/                # Tài nguyên đồ hoạ (sprite chim, ống nước, nền, mặt đất, nút restart)
├── .github/workflows/     # CI: lint, test, export web và deploy GitHub Pages
├── pic/                   # Ảnh minh hoạ cho README (Godot bỏ qua nhờ .gdignore)
├── scenes/                # Các scene (.tscn) và script GDScript (.gd)
│   ├── main.gd / .tscn    # Logic chính: trạng thái ván, cuộn nền, sinh/xoá ống, tính điểm
│   ├── bird.gd / .tscn    # Vật lý chim: trọng lực, vỗ cánh, xoay góc, chạm mép trên
│   ├── pipe.gd / .tscn    # Ống nước: phát tín hiệu va chạm và ghi điểm, khe hở cấu hình được
│   ├── ground.gd / .tscn  # Mặt đất: phát tín hiệu khi chim chạm đất
│   └── game_over.gd/.tscn # Màn hình kết thúc: nút Restart
├── tests/                 # Kiểm thử headless cho logic game
├── export_presets.cfg     # Preset export Web (single-thread) dùng cho CI
├── project.godot          # Cấu hình project Godot (gồm Input Map action "flap")
├── icon.png               # Biểu tượng ứng dụng
└── README.md
```

## ĐIỂM NỔI BẬT KỸ THUẬT

### Kiến trúc tổng quan

Dự án sử dụng kiến trúc **scene-based** của Godot 4.2 với viewport `864×936` pixel, chế độ stretch `viewport` và renderer `GL Compatibility` để tương thích rộng rãi trên nhiều nền tảng.

### Các kỹ thuật chính

- **Máy trạng thái**: `main.gd` dùng `enum State { READY, PLAYING, DYING, OVER }`, `bird.gd` dùng `enum State { IDLE, FLYING, FALLING }`. Mọi callback va chạm và ghi điểm chỉ có tác dụng ở đúng trạng thái, nên không cộng điểm hay kết thúc ván hai lần.

- **CharacterBody2D** (`bird.gd`): Mô phỏng vật lý chim với trọng lực (`1000 px/s²`), vận tốc vỗ cánh (`-500 px/s`), giới hạn tốc độ rơi (`600 px/s`). Xoay góc tỷ lệ với vận tốc khi bay (`velocity.y * 0.05`), xoay thẳng đứng (`PI/2`) khi rơi. Mọi vật cản là `Area2D` nên chim chỉ cần cập nhật `position += velocity * delta`; mỗi tick vật lý chim kiểm tra mép trên hitbox và phát tín hiệu `hit_ceiling` khi chạm mép trên màn hình.

- **Area2D** (`pipe.gd`, `ground.gd`): Ống nước và mặt đất đều là `Area2D` với tín hiệu `body_entered` để phát hiện va chạm với chim (`CharacterBody2D`). Ống nước có thêm `ScoreArea` (Area2D con) để xác định vùng ghi điểm khi chim bay qua khe giữa.

- **Signal (tín hiệu)**: Giao tiếp lỏng lẻo (loose coupling) giữa các node — ống nước phát `hit`/`scored`, mặt đất phát `hit`, chim phát `hit_ceiling`, màn hình Game Over phát `restart`, tất cả được kết nối về `main.gd` để xử lý tập trung.

- **Input Map**: action `flap` gồm chuột trái (và chạm trên điện thoại), phím Space, phím mũi tên lên và nút A của tay cầm. `main.gd` đọc action này trong `_unhandled_input`, nên click vào UI không bị tính là vỗ cánh.

- **Timer** (`main.tscn`): Sử dụng `Timer` node (chu kỳ `1.5s`, chạy theo tick vật lý) để sinh ống nước mới đều đặn.

- **Cuộn mặt đất** (`main.gd`): Mặt đất và ống nước di chuyển trong `_physics_process` với `SCROLL_SPEED = 240 px/giây` nhân `delta`, nên tốc độ và khoảng cách giữa các ống (360 px) như nhau trên màn hình 60 Hz, 120 Hz hay 144 Hz.

- **Quản lý ống nước** (`main.gd`): Ống được sinh động (dynamically instantiated) từ `PackedScene` export vào node chứa `Pipes`, vị trí Y ngẫu nhiên trong biên `±200px`. Ống ra khỏi mép trái được `queue_free()` ngay, nên số node không tăng theo thời gian chơi.

- **Collision hình dạng** (`bird.tscn`, `pipe.tscn`, `ground.tscn`): Chim sử dụng `CapsuleShape2D`, ống nước dùng nhiều `RectangleShape2D` (đầu và thân ống), mặt đất dùng `RectangleShape2D` rộng bao phủ toàn bộ chiều ngang. Độ rộng khe hở là `@export var gap` trong `pipe.gd`; collision và vùng ghi điểm được tính lại từ giá trị này.

### Đoạn code mẫu — Sinh ống nước

```gdscript
## Sinh một cặp ống nước mới tại vị trí Y ngẫu nhiên.
func generate_pipes() -> void:
    var pipe: Pipe = pipe_scene.instantiate()
    pipe.position.x = screen_size.x + PIPE_DELAY
    var center_y := (screen_size.y - ground_height) / 2.0
    pipe.position.y = center_y + randi_range(-PIPE_RANGE, PIPE_RANGE)
    pipe.hit.connect(_on_bird_crashed)
    pipe.scored.connect(_on_pipe_scored)
    pipes_node.add_child(pipe)
```

## CÁCH CHẠY DỰ ÁN

1. Cài đặt [Godot Engine 4.2+](https://godotengine.org/download).
2. Clone repository:
   ```bash
   git clone https://github.com/Tynab/Flappy-Bird.git
   ```
3. Mở project bằng Godot Editor → chọn `project.godot`.
4. Nhấn **F5** hoặc nút **Play** để chạy game.

### Kiểm thử và lint

```bash
godot --headless --import
godot --headless --script res://tests/run_tests.gd
pip install gdtoolkit==4.8.0 && gdlint scenes tests && gdformat --check scenes tests
```

### Bản web

Bản web không còn được commit vào repo. Mỗi lần push lên nhánh `develop`, GitHub Actions chạy lint và test, export bản web bằng Godot 4.3 (single-thread, không cần service worker) rồi deploy lên nhánh `gh-pages`. Pull request cũng được lint, test và export để kiểm tra, nhưng không deploy.

## CÁCH CHƠI

- **Click chuột trái**, **chạm màn hình**, **Space**, **mũi tên lên** hoặc **nút A** trên tay cầm để bắt đầu game và vỗ cánh.
- Tránh va chạm vào ống nước và mặt đất.
- Nếu chim chạm mép trên màn hình cũng sẽ thua.
- Mỗi lần bay qua khe ống sẽ được **+1 điểm**.
- Khi thua, nhấn nút **Restart** (hoặc **Enter**/**Space**) để chơi lại.
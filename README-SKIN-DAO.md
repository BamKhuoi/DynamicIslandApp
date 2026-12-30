# Thư viện Skin Đảo

Thêm mục **Thư viện Skin Đảo** vào DynamicIslandApp, lấy ý tưởng từ ảnh
thư viện giao diện đảo mà Linh gửi. Họa tiết vẽ hoàn toàn bằng SwiftUI,
không dùng ảnh hay code của app trong ảnh.

## Skin có sẵn

- Mặc định: nền kính như trước
- Hố Đen: vòng xoáy sao đen trắng
- Sét Nứt: tia sét trắng trên nền đen
- Tím Neon: ánh tím phát sáng từ đáy
- Chấm Magenta: chấm hồng tím dạng sóng
- Mưa Code: dòng mã xanh lá
- Viền Gradient: viền chuyển màu cam hồng

Chạm vào một skin để chọn, bấm **Bật / Cập nhật Dynamic Island** để áp.
Skin được lưu trong preset và cấu hình lần cuối như các tùy chọn khác.

## Skin áp vào đâu, giới hạn thật

App trong ảnh (Eagle) đổi giao diện đảo ở cấp hệ thống bằng exploit sửa
file hệ thống, nên nó cần máy có Dynamic Island thật và đúng phiên bản iOS
mà exploit hỗ trợ. DynamicIslandApp dùng Live Activity chính thống nên
không làm được kiểu đó, và bản này không chứa exploit.

Trong giới hạn Live Activity, skin áp vào:

- Nền tấm dưới của đảo mở rộng, cụm trái/phải camera, viền keyline.
- Nền nhỏ sau icon và chỉ số ở đảo thu gọn. Phần thân đen giữa đảo thu
  gọn là của hệ thống, app không đổi được.
- Nền Live Activity trên màn hình khóa. Máy không có Dynamic Island như
  iPhone 13 mini xem skin ở màn hình khóa và preview trong app.

## Gộp kèm fix giao diện Hệ thống

Bản source này gộp luôn fix giao diện chế độ Hệ thống ngày 28/12
(lưới hai hàng không bị cắt, viên pin gọn icon + phần trăm) vì bản fix đó
chưa được đẩy lên `main`. Đẩy bản này một lần là có cả hai.
Workflow trong zip đã để sẵn `runs-on: macos-15`.

## File đã sửa

- `Shared/IslandSkin.swift` (mới): định nghĩa skin, nền họa tiết, ô xem trước
- `Shared/MyIslandAttributes.swift`: thêm trường `skin` vào ContentState
- `Shared/SystemInfo.swift`: ô ngày theo skin, kèm fix lưới Hệ thống
- `DynamicIslandWidget/DynamicIslandWidget.swift`: áp skin lên đảo mở rộng,
  thu gọn và màn hình khóa, kèm fix giao diện Hệ thống
- `DynamicIslandApp/ContentView.swift`: mục Thư viện Skin Đảo, preview theo skin

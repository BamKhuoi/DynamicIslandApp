# Chế độ "Hệ thống" cho Dynamic Island

Thêm chế độ hiển thị **Hệ thống** (preset nhanh cũng có sẵn nút "Hệ thống"),
đưa các thông tin trong ảnh widget lên Dynamic Island ở dạng nén 4x2,
vì đảo mở rộng thấp hơn widget rất nhiều nên không bê nguyên lưới widget lên được.

Mọi số liệu đều đọc từ chính máy đang chạy app. Ảnh mô phỏng gửi kèm khi bàn giao
dùng số liệu của ảnh widget mẫu chỉ để minh họa bố cục, không có số nào trong ảnh
mẫu bị ghi cứng vào code.

## Bố cục khi chạm giữ đảo (mở rộng)

- Cụm trái: ô ngày `Dec / 28 / Mon`
- Cụm phải: viên pin xanh `Battery:85%` + nút làm mới + nút đổi chế độ
- Mặt dưới, lưới 4x2:
  - Hàng 1: `Time` (giờ đếm trực tiếp) · `Wi-Fi On/Off` · `BT On/Off` · `Cell On/Off`
  - Hàng 2: `Light 50%` · `Disk 96.2/253GB` + thanh dung lượng · `iPhone 17 / A19` · `iOS 27.2.1`
- Thu gọn: icon bên trái, `85%` xanh bên phải
- Màn hình khóa: tiêu đề + pin + cùng lưới 4x2 + nút Cập nhật / đổi chế độ

Ở chế độ này Checklist, Phím tắt App và Counter tự ẩn để nhường chỗ cho lưới
và tiết kiệm payload 4KB của Live Activity.

## Số liệu lấy từ đâu, giới hạn của iOS

| Mục | Nguồn | Ghi chú |
|---|---|---|
| Pin, đang sạc | `UIDevice` (BatteryHelper sẵn có) | |
| Giờ, ngày | Đồng hồ máy, đếm trực tiếp | Ngày cập nhật khi đảo được làm mới |
| Độ sáng | `UIScreen.main.brightness` | |
| Disk | `FileManager` systemSize/systemFreeSize | GB thập phân như Cài đặt |
| Tên máy + chip | Mã máy của chính máy đang chạy app, tra bảng iPhone 13 – 18 Pro/Duo | Máy mới chưa có trong bảng thì hiện mã máy và sửa tay trong app được; bản sửa tay được giữ khi làm mới |
| iOS | `UIDevice.systemVersion` | |
| Bluetooth | `CBCentralManager.state` | Cần cấp quyền Bluetooth lần đầu trong app; chưa cấp thì ô BT hiện `—` |
| Wi-Fi / Cell | Interface mạng đang hoạt động (`en0` / `pdp_ip*`) | iOS không cho app thường biết công tắc Wi-Fi/Dữ liệu di động trong Cài đặt. `On` nghĩa là **đang kết nối** mạng đó; bật Wi-Fi nhưng chưa nối mạng nào sẽ hiện `Off` |

Số liệu **không tự cập nhật nền liên tục** (Live Activity không cho app thường
chạy nền để đẩy dữ liệu mãi). Làm mới bằng một trong ba cách:
bấm **Bật / Cập nhật Dynamic Island** trong app, bấm nút làm mới trên đảo,
hoặc bấm nút đổi chế độ vòng qua các chế độ.

## Cách dùng

1. Mở app, chọn chế độ **Hệ thống** (hoặc preset nhanh "Hệ thống").
   Lần đầu máy sẽ hỏi quyền Bluetooth, bấm Cho phép để ô BT hiện On/Off.
2. Kiểm tra tên máy/chip, sửa tay nếu cần.
3. Bấm **Bật / Cập nhật Dynamic Island**, rồi chạm giữ đảo để xem lưới.

## Build IPA

Đẩy code lên nhánh `main` của repo, GitHub Actions (`.github/workflows/build.yml`)
sẽ build và cho tải `DynamicIslandApp-IPA` ở mục Artifacts, rồi sideload như cũ.
Bản này chưa được build thử bằng Xcode ở phía người sửa (máy sửa không có Xcode),
nên nếu Actions báo lỗi, gửi log lỗi để sửa tiếp.

## File đã sửa

- `Shared/SystemInfo.swift` (mới): đọc thông tin máy + lưới 4x2 + ô ngày
- `Shared/MyIslandAttributes.swift`: thêm mode `.system`, các trường thông tin máy
  (Optional nên preset cũ vẫn đọc được), preset "Hệ thống", tối ưu payload
- `Shared/IslandIntents.swift`: nút làm mới / đổi chế độ đọc lại cả thông tin máy
- `DynamicIslandWidget/DynamicIslandWidget.swift`: bố cục đảo mở rộng, thu gọn, màn hình khóa
- `DynamicIslandApp/ContentView.swift`: mục cấu hình Hệ thống, preview, tự đọc lại khi cập nhật
- `project.yml`: thêm `NSBluetoothAlwaysUsageDescription`

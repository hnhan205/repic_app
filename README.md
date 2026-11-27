# Repic App

Ứng dụng di động giúp chụp, phân loại và nhận diện ảnh nhanh bằng cách gắn ngữ cảnh (Category + viền màu) và lưu trữ cục bộ (SQLite + File Storage).

## Tính năng chính (MVP)
- Chụp ảnh theo **Session** với 2 chế độ: **Batch Mode** (chụp trước, gán category sau) và **Pre-selected Mode** (chọn category trước khi chụp).
- Hồi phục Session đang mở dở khi khởi động lại app (`Continue` / `End Session` / `Discard`).
- Hiển thị ảnh dạng lưới (Grid) với **viền màu đại diện cho Category**.
- Lọc ảnh theo Category, đổi Category cho từng ảnh (Mixed Rule), và xóa ảnh (xóa cả file và record SQLite).

## Cấu trúc thư mục (`lib/`)
- `app/`: Khởi tạo ứng dụng, routes, theme
- `screens/`: Các màn hình (`gallery/`, `camera/`, `session/`)
- `widgets/`: Các thành phần UI tái sử dụng
- `providers/`: Quản lý trạng thái (`SessionProvider`, `PhotoProvider`, `CategoryProvider`)
- `services/`: Nghiệp vụ cốt lõi (`CameraService`, `SessionService`, `PhotoService`, `StorageService`, `CategoryService`)
- `repositories/`: Truy xuất SQLite (`PhotoRepository`, `SessionRepository`, `CategoryRepository`)
- `models/`: Định nghĩa dữ liệu (`Photo`, `Session`, `Category`)
- `database/`: Khởi tạo và migration SQLite (`repic.db`)
- `storage/`: Thao tác lưu/xóa file ảnh trên thiết bị
- `constants/`: Hằng số, danh mục và màu mặc định

## Yêu cầu môi trường
- Flutter SDK (>= 3.4.0)
- Android SDK / Xcode (tùy nền tảng build)

```bash
flutter pub get
flutter test
flutter run
```

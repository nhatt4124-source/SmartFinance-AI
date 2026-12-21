# SmartFinance AI — Ứng dụng Quản lý Tài chính Cá nhân Thông minh

Đồ án môn **Lập trình trên thiết bị di động** (Flutter & Dart — Android).

## 1. Giới thiệu
**SmartFinance AI** là ứng dụng quản lý tài chính cá nhân hoạt động **Offline-first** với cơ sở dữ liệu quan hệ **SQLite**, hỗ trợ theo dõi thu chi, lập ngân sách tháng, quản lý mục tiêu tiết kiệm, trực quan hóa biểu đồ (`fl_chart`) và tích hợp module phân tích tài chính thông minh (`SmartFinance AI Engine`).

## 2. Công nghệ sử dụng
- **Framework:** Flutter 3.x & Dart
- **Cơ sở dữ liệu:** SQLite (`sqflite`, `path`)
- **Quản lý trạng thái:** Provider (`provider`)
- **Biểu đồ:** `fl_chart`
- **Định dạng & Lưu cấu hình:** `intl`, `shared_preferences`
- **Bảo mật:** Salted SHA-256 Password Hashing (`crypto`)

## 3. Hướng dẫn cài đặt và chạy dự án (Cho thành viên nhóm)

```bash
# 1. Clone dự án về máy
git clone https://github.com/nhatt4124-source/SmartFinance-AI.git
cd SmartFinance-AI

# 2. Tải thư viện
flutter pub get

# 3. Kiểm tra phân tích mã nguồn & chạy unit test
flutter analyze
flutter test

# 4. Khởi chạy trên máy ảo Android / thiết bị thật
flutter run
```

> **Mẹo demo nhanh:** Tại màn hình Đăng nhập, chọn **"Trải nghiệm nhanh (Tài khoản mẫu)"**, sau đó vào tab **Cá nhân** → **"Nạp dữ liệu mẫu thử nghiệm"** để tạo sẵn giao dịch, ngân sách và mục tiêu tiết kiệm.

## 4. Phân chia công việc & Quy ước làm việc nhóm (4 thành viên)

| Thành viên | Nhánh Git (`branch`) | Phạm vi phụ trách gợi ý |
| :--- | :--- | :--- |
| **Thành viên 1 (Nhóm trưởng)** | `main` / `feat/core-auth-db` | Kiến trúc dự án, SQLite (`database_helper.dart`), Đăng nhập/Đăng ký, Merge PR |
| **Thành viên 2** | `feat/transactions-dashboard` | Màn hình Trang chủ (Dashboard), CRUD Giao dịch, Tìm kiếm & Lọc |
| **Thành viên 3** | `feat/budget-savings` | Quản lý Ngân sách tháng, Cảnh báo ngưỡng 80%/100%, Mục tiêu tiết kiệm |
| **Thành viên 4** | `feat/statistics-ai-profile` | Biểu đồ thống kê (`fl_chart`), Module SmartFinance AI, Cá nhân & Sao lưu |

### Quy trình làm việc với Git (tránh xung đột code):
1. Luôn kéo code mới nhất từ `main` trước khi làm:
   ```bash
   git checkout main
   git pull origin main
   ```
2. Tạo nhánh riêng cho tính năng của mình (không push trực tiếp lên `main`):
   ```bash
   git checkout -b feat/ten-tinh-nang
   ```
3. Commit và đẩy nhánh lên GitHub:
   ```bash
   git add .
   git commit -m "feat: mo ta ngan gon thay doi"
   git push -u origin feat/ten-tinh-nang
   ```
4. Lên GitHub tạo **Pull Request (PR)** vào nhánh `main` để nhóm trưởng review và merge.

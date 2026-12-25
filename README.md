# SmartFinance AI — Ứng dụng Quản lý Tài chính Cá nhân Thông minh

Đồ án môn **Lập trình trên thiết bị di động** (Flutter & Dart — Android + Supabase).

## 1. Giới thiệu
**SmartFinance AI** là ứng dụng quản lý tài chính cá nhân tích hợp đám mây với **Supabase (PostgreSQL + Auth + Row Level Security)**, hỗ trợ theo dõi thu chi, lập ngân sách tháng, quản lý mục tiêu tiết kiệm, trực quan hóa biểu đồ (`fl_chart`) và tích hợp module phân tích tài chính thông minh (`SmartFinance AI Engine`).

## 2. Công nghệ sử dụng
- **Framework:** Flutter 3.x & Dart
- **Backend & Cơ sở dữ liệu:** **Supabase** (`supabase_flutter`) — PostgreSQL 6 bảng quan hệ, Triggers tự động & Row Level Security (RLS)
- **Xác thực người dùng:** Supabase Authentication (Email/Password, JWT Session)
- **Quản lý trạng thái:** Provider (`provider`)
- **Biểu đồ:** `fl_chart`
- **Định dạng & Lưu cấu hình:** `intl`, `shared_preferences`

## 3. Phân công công việc & Các hạng mục đã hoàn thành (4 thành viên)

Xem chi tiết từng file và checklist công việc tại [PHAN_CONG_CONG_VIEC.md](PHAN_CONG_CONG_VIEC.md).

| Thành viên | Nhánh Git | Hạng mục đã hoàn thành | Trạng thái |
| :--- | :--- | :--- | :-: |
| **1. Nguyễn Nhật Tân** (`2380602005` — Nhóm trưởng) | `feat/core-auth-db` | Kiến trúc dự án, Material 3 (Light/Dark), Thiết kế PostgreSQL 6 bảng + RLS (`supabase_schema.sql`), Supabase Auth (Đăng nhập/Đăng ký/Phiên), Navigation 5 tab, Widgets dùng chung & Widget Test | ✅ 100% |
| **2. Lê Văn Huy** (`2380600380`) | `feat/transactions-dashboard` | Tiện ích tiền tệ VNĐ & ngày tháng, Dashboard tổng quan, CRUD Giao dịch trên Supabase (thêm/sửa/xóa/tìm kiếm/lọc/sắp xếp), Quản lý danh mục thu/chi, Unit Test định dạng | ✅ 100% |
| **3. Lê Huy Bảo** (`2380600139`) | `feat/budget-savings` | Quản lý Ngân sách theo tháng/danh mục trên Supabase, Cảnh báo ngưỡng 80% & vượt 100%, Mục tiêu tiết kiệm, Trigger Postgres đồng bộ góp tiền & Lịch sử đóng góp, Unit Test nghiệp vụ | ✅ 100% |
| **4. Nguyễn Xuân Phát** (`2380601641`) | `feat/statistics-ai-profile` | Biểu đồ `fl_chart` (Tròn/Cột/Đường), SmartFinance AI Engine (dự báo cuối tháng, phát hiện bất thường, điểm sức khỏe tài chính, quy tắc 50/30/20), Cá nhân, Sao lưu JSON & Dữ liệu mẫu, Unit Test AI | ✅ 100% |

## 4. Hướng dẫn cài đặt và chạy dự án

```bash
# 1. Clone dự án về máy
git clone https://github.com/nhatt4124-source/SmartFinance-AI.git
cd SmartFinance-AI

# 2. Tải thư viện
flutter pub get

# 3. Kiểm tra phân tích mã nguồn & chạy unit/widget tests
flutter analyze
flutter test

# 4. Khởi chạy trên máy ảo Android / thiết bị thật (cần có Internet)
flutter run
```

> **Cấu hình CSDL Supabase:** Chạy toàn bộ file [`supabase_schema.sql`](supabase_schema.sql) trong **Supabase Dashboard → SQL Editor** để khởi tạo 6 bảng, Trigger và chính sách RLS.
>
> **Mẹo demo nhanh:** Tại màn hình Đăng nhập, chọn **"Trải nghiệm nhanh (Tài khoản mẫu)"**, sau đó vào tab **Cá nhân** → **"Nạp dữ liệu mẫu thử nghiệm"** để tạo sẵn giao dịch, ngân sách và mục tiêu tiết kiệm trên Supabase.

## 5. Quy trình làm việc với Git cho nhóm
1. Kéo code mới nhất từ `main`:
   ```bash
   git checkout main
   git pull origin main
   ```
2. Chuyển sang nhánh công việc được phân công:
   ```bash
   git checkout feat/<ten-nhanh-cua-ban>
   ```
3. Commit và đẩy nhánh lên GitHub:
   ```bash
   git add .
   git commit -m "feat: mo ta ngan gon thay doi"
   git push origin feat/<ten-nhanh-cua-ban>
   ```
4. Tạo **Pull Request (PR)** vào nhánh `main` trên GitHub để Nhóm trưởng review và merge.

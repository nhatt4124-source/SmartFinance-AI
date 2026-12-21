# PHÂN CÔNG CÔNG VIỆC NHÓM (4 THÀNH VIÊN) — DỰ ÁN SMARTFINANCE AI

**Môn học:** Lập trình trên thiết bị di động  
**Đề tài:** Xây dựng ứng dụng quản lý tài chính cá nhân thông minh tích hợp AI trên nền tảng Flutter (**SmartFinance AI**)  
**Repository:** https://github.com/nhatt4124-source/SmartFinance-AI  

---

## 1. Bảng tổng hợp phân công & tiến độ

| STT | Thành viên | MSSV | Vai trò | Nhánh Git | Phần việc chính | Tiến độ |
| :-: | :--- | :--- | :--- | :--- | :--- | :-: |
| 1 | **Nguyễn Nhật Tân** | `2380602005` | Nhóm trưởng | `feat/core-auth-db` | Kiến trúc dự án, SQLite 6 bảng, Bảo mật & Đăng nhập/Đăng ký | 100% ✅ |
| 2 | **Lê Văn Huy** | `2380600830` | Thành viên | `feat/transactions-dashboard` | Trang chủ (Dashboard), Quản lý Giao dịch Thu/Chi & Danh mục | 100% ✅ |
| 3 | **Lê Huy Bảo** | `2380600139` | Thành viên | `feat/budget-savings` | Quản lý Ngân sách tháng, Cảnh báo ngưỡng & Mục tiêu tiết kiệm | 100% ✅ |
| 4 | **Nguyễn Xuân Phát** | `2380601641` | Thành viên | `feat/statistics-ai-profile` | Biểu đồ thống kê (`fl_chart`), SmartFinance AI Engine, Cá nhân & Sao lưu | 100% ✅ |

---

## 2. Chi tiết các đầu việc đã hoàn thành của từng thành viên

### Thành viên 1 — Nguyễn Nhật Tân (`2380602005`) — Nhóm trưởng
**Nhánh Git:** `feat/core-auth-db` (và quản lý nhánh `main`)

**Công việc đã hoàn thành:**
- [x] Khởi tạo kiến trúc dự án Flutter theo mô hình Feature-first kết hợp Repository Pattern và Provider (`pubspec.yaml`, `lib/main.dart`).
- [x] Thiết kế hệ thống giao diện Material Design 3 hỗ trợ Light Mode / Dark Mode (`lib/core/theme/app_theme.dart`, `lib/core/constants/app_colors.dart`, `lib/core/constants/app_constants.dart`).
- [x] Thiết kế và xây dựng cơ sở dữ liệu SQLite offline gồm 6 bảng quan hệ (`users`, `categories`, `transactions`, `budgets`, `savings_goals`, `savings_contributions`), bật `PRAGMA foreign_keys = ON`, thiết lập ràng buộc `CHECK`/`UNIQUE`, tạo Index và seed 14 danh mục mặc định (`lib/core/database/database_helper.dart`, `lib/core/constants/default_categories.dart`).
- [x] Xây dựng cơ chế băm mật khẩu SHA-256 kèm Salt bảo mật (`lib/core/utils/password_hasher.dart`).
- [x] Xây dựng luồng tài khoản: Đăng ký, Đăng nhập, duy trì phiên đăng nhập bằng `SharedPreferences`, Đăng xuất (`lib/models/user_model.dart`, `lib/repositories/user_repository.dart`, `lib/providers/auth_provider.dart`, `lib/providers/theme_provider.dart`).
- [x] Xây dựng màn hình Splash, Đăng nhập (kèm nút trải nghiệm nhanh), Đăng ký, Thanh điều hướng 5 tab + FAB (`lib/screens/splash_screen.dart`, `lib/screens/auth/login_screen.dart`, `lib/screens/auth/register_screen.dart`, `lib/screens/main_navigation_screen.dart`).
- [x] Xây dựng bộ Widget dùng chung (`lib/widgets/custom_card.dart`, `lib/widgets/empty_state_view.dart`, `lib/widgets/confirm_dialog.dart`).
- [x] Viết kiểm thử băm mật khẩu & khởi chạy ứng dụng (`test/unit/password_hasher_test.dart`, `test/widget_test.dart`).

---

### Thành viên 2 — Lê Văn Huy (`2380600830`)
**Nhánh Git:** `feat/transactions-dashboard`  
**GitHub cá nhân:** https://github.com/huy262005h-byte  
**Xác nhận hoàn thành:** Đã hoàn thành module Trang chủ (Dashboard), Quản lý Giao dịch Thu/Chi & Danh mục; xác nhận tiến độ lúc 08:28 ngày 21/12/2026 (`flutter analyze`: 0 lỗi, `flutter test`: 17/17 passed).

**Công việc đã hoàn thành:**
- [x] Xây dựng tiện ích định dạng tiền tệ VNĐ (đầy đủ, rút gọn K/Tr/Tỷ, parse chuỗi số) và định dạng ngày tháng tiếng Việt thân thiện (`lib/core/utils/currency_format.dart`, `lib/core/utils/date_formatters.dart`).
- [x] Xây dựng Widget nhập số tiền tự động phân cách hàng nghìn và bộ chọn icon/màu sắc danh mục (`lib/widgets/amount_text_field.dart`, `lib/widgets/category_icon_picker.dart`).
- [x] Xây dựng Model, Repository và Provider cho Giao dịch và Danh mục (`lib/models/category_model.dart`, `lib/models/transaction_model.dart`, `lib/repositories/category_repository.dart`, `lib/repositories/transaction_repository.dart`, `lib/providers/category_provider.dart`, `lib/providers/transaction_provider.dart`).
- [x] Xây dựng màn hình Trang chủ — Dashboard (`lib/screens/home/dashboard_screen.dart`): hiển thị lời chào, tổng số dư (có ẩn/hiện), thu/chi trong tháng, số tiền còn lại, nút thêm nhanh, cảnh báo ngân sách, tiến độ ngân sách tháng và 5 giao dịch gần nhất.
- [x] Xây dựng đầy đủ nghiệp vụ Quản lý giao dịch (`lib/screens/transactions/transaction_list_screen.dart`, `lib/screens/transactions/add_edit_transaction_screen.dart`, `lib/screens/transactions/transaction_detail_screen.dart`): thêm, sửa, xóa có xác nhận, xem chi tiết, tìm kiếm theo ghi chú, lọc theo loại/danh mục và sắp xếp.
- [x] Xây dựng màn hình Quản lý danh mục thu/chi cá nhân (`lib/screens/profile/category_management_screen.dart`).
- [x] Viết Unit Test cho định dạng tiền tệ & ngày tháng (`test/unit/currency_and_date_test.dart`).

---

### Thành viên 3 — Lê Huy Bảo (`2380600139`)
**Nhánh Git:** `feat/budget-savings`

**Công việc đã hoàn thành:**
- [x] Xây dựng Model, Repository và Provider cho Ngân sách (`lib/models/budget_model.dart`, `lib/repositories/budget_repository.dart`, `lib/providers/budget_provider.dart`), tự động tính số tiền đã sử dụng thực tế từ bảng `transactions`.
- [x] Xây dựng màn hình Quản lý ngân sách theo tháng (`lib/screens/budget/budget_screen.dart`, `lib/screens/budget/add_edit_budget_dialog.dart`): chuyển đổi tháng/năm, thiết lập/sửa/xóa hạn mức từng danh mục, hiển thị % đã dùng, số tiền còn lại và cảnh báo màu vàng ($\ge 80\%$) / đỏ ($\ge 100\%$).
- [x] Xây dựng Model, Repository và Provider cho Mục tiêu tiết kiệm và Lịch sử đóng góp (`lib/models/savings_goal_model.dart`, `lib/models/savings_contribution_model.dart`, `lib/repositories/savings_repository.dart`, `lib/providers/savings_provider.dart`) sử dụng SQLite Transaction đảm bảo đồng bộ số tiền đã tích lũy và tự động đánh dấu hoàn thành.
- [x] Xây dựng màn hình Mục tiêu tiết kiệm (`lib/screens/savings/savings_screen.dart`, `lib/screens/savings/add_edit_savings_goal_screen.dart`, `lib/screens/savings/add_contribution_dialog.dart`): phân tab Đang thực hiện / Đã hoàn thành, thanh Progress Bar, ghi nhận đóng góp và xem lịch sử đóng góp riêng.
- [x] Viết Unit Test cho logic tính toán ngân sách, mục tiêu tiết kiệm và loại giao dịch (`test/unit/budget_and_savings_model_test.dart`).

---

### Thành viên 4 — Nguyễn Xuân Phát (`2380601641`)
**Nhánh Git:** `feat/statistics-ai-profile`

**Công việc đã hoàn thành:**
- [x] Xây dựng Module Phân tích tài chính thông minh hoạt động Offline (`lib/models/ai_insight_model.dart`, `lib/services/smart_finance_ai_engine.dart`, `lib/providers/ai_analytics_provider.dart`):
  - Dự báo tổng chi tiêu cuối tháng theo tốc độ chi tiêu hàng ngày.
  - Phát hiện danh mục chi tiêu tăng bất thường ($\ge 25\%$) so với tháng trước.
  - Cảnh báo ngân sách chạm 80% và vượt 100%.
  - Chấm điểm Sức khỏe Tài chính (0–100) và gợi ý tiết kiệm theo quy tắc 50/30/20.
- [x] Xây dựng màn hình Báo cáo & Thống kê trực quan với `fl_chart` (`lib/screens/statistics/statistics_screen.dart`): Biểu đồ tròn tỷ lệ chi tiêu theo danh mục, Biểu đồ cột so sánh Thu – Chi 12 tháng, Biểu đồ đường biến động chi tiêu theo ngày và Tab Phân tích AI.
- [x] Xây dựng dịch vụ Sao lưu & Khôi phục dữ liệu JSON an toàn (không xuất mật khẩu) và dịch vụ tạo dữ liệu mẫu kiểm thử (`lib/services/backup_service.dart`, `lib/services/demo_data_service.dart`).
- [x] Xây dựng màn hình Cá nhân, Cài đặt & Giới thiệu ứng dụng (`lib/screens/profile/profile_screen.dart`, `lib/screens/profile/about_app_screen.dart`): sửa họ tên, đổi mật khẩu, bật/tắt Dark Mode, sao lưu/khôi phục, nạp dữ liệu mẫu và xóa dữ liệu tài chính có xác nhận.
- [x] Viết Unit Test cho các thuật toán dự báo và phân tích của SmartFinance AI (`test/unit/smart_finance_ai_test.dart`).

---

## 3. Hướng dẫn cho 3 thành viên cập nhật đóng góp lên GitHub

Mỗi thành viên chỉ cần thực hiện 4 bước sau để ghi nhận tên và đóng góp trên GitHub:
1. Clone repo và chuyển sang nhánh phần việc của mình:
   ```bash
   git clone https://github.com/nhatt4124-source/SmartFinance-AI.git
   cd SmartFinance-AI
   git checkout feat/<ten-nhanh-cua-ban>
   ```
2. Điền **Họ tên & MSSV** của mình vào file `PHAN_CONG_CONG_VIEC.md` và `README.md` (hoặc bổ sung ghi chú/test cho module phụ trách).
3. Commit và push lên nhánh của mình:
   ```bash
   git add .
   git commit -m "docs: cap nhat thong tin thanh vien va xac nhan hoan thanh module"
   git push origin feat/<ten-nhanh-cua-ban>
   ```
4. Tạo **Pull Request (PR)** vào nhánh `main` trên GitHub để Nhóm trưởng duyệt và Merge.

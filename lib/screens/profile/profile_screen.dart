import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/database/database_helper.dart';
import '../../core/utils/date_formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/budget_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../services/backup_service.dart';
import '../../services/demo_data_service.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/custom_card.dart';
import '../auth/login_screen.dart';
import 'about_app_screen.dart';
import 'category_management_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showEditProfileDialog(BuildContext context, AuthProvider auth) {
    final nameController = TextEditingController(text: auth.currentUser?.fullName ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cập nhật họ tên'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Họ và tên',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isEmpty) return;

              final success = await auth.updateProfile(newName);
              if (context.mounted && success) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã cập nhật họ tên thành công!'),
                    backgroundColor: AppColors.income,
                  ),
                );
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog(BuildContext context, AuthProvider auth) {
    final oldPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Đổi mật khẩu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: oldPassController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu hiện tại',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPassController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Mật khẩu mới (ít nhất 6 ký tự)',
                  prefixIcon: Icon(Icons.lock_reset),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPassController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Xác nhận mật khẩu mới',
                  prefixIcon: Icon(Icons.check_circle_outline),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (newPassController.text.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mật khẩu mới phải có ít nhất 6 ký tự.'),
                    backgroundColor: AppColors.warning,
                  ),
                );
                return;
              }
              if (newPassController.text != confirmPassController.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Mật khẩu xác nhận không khớp.'),
                    backgroundColor: AppColors.warning,
                  ),
                );
                return;
              }

              final success = await auth.changePassword(
                oldPassController.text,
                newPassController.text,
              );

              if (context.mounted) {
                if (success) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đổi mật khẩu thành công!'),
                      backgroundColor: AppColors.income,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(auth.errorMessage ?? 'Đổi mật khẩu thất bại.'),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              }
            },
            child: const Text('Đổi mật khẩu'),
          ),
        ],
      ),
    );
  }

  void _handleBackupData(BuildContext context, int userId) async {
    try {
      final json = await BackupService().exportUserDataToJson(userId);
      await Clipboard.setData(ClipboardData(text: json));

      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Sao lưu dữ liệu'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Dữ liệu đã được xuất thành chuỗi JSON bảo mật và tự động sao chép vào bộ nhớ tạm (Clipboard).'),
              SizedBox(height: 10),
              Text(
                'Lưu ý: Dữ liệu sao lưu hoàn toàn không bao gồm mật khẩu tài khoản.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đã hiểu'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi sao lưu: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  void _handleRestoreData(BuildContext context, int userId) {
    final textController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Khôi phục dữ liệu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Dán mã JSON sao lưu của bạn vào ô dưới đây:'),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: '{"app":"SmartFinance AI",...}',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final json = textController.text.trim();
              if (json.isEmpty) return;

              try {
                await BackupService().restoreUserDataFromJson(userId, json);
                if (context.mounted) {
                  Navigator.pop(ctx);
                  Provider.of<TransactionProvider>(context, listen: false).loadDashboardData(userId);
                  Provider.of<BudgetProvider>(context, listen: false).loadBudgets(userId);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Khôi phục dữ liệu thành công!'),
                      backgroundColor: AppColors.income,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Dữ liệu không hợp lệ: $e'), backgroundColor: AppColors.danger),
                  );
                }
              }
            },
            child: const Text('Khôi phục'),
          ),
        ],
      ),
    );
  }

  void _handleSeedDemoData(BuildContext context, int userId) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Nạp dữ liệu mẫu thử nghiệm',
      content: 'Hệ thống sẽ thêm một bộ dữ liệu tài chính mẫu sinh động (thu, chi, ngân sách, mục tiêu) để phục vụ chấm điểm đồ án.',
      confirmText: 'Nạp ngay',
    );

    if (!confirmed || !context.mounted) return;

    try {
      await DemoDataService().seedDemoData(userId);
      if (context.mounted) {
        Provider.of<TransactionProvider>(context, listen: false).loadDashboardData(userId);
        Provider.of<BudgetProvider>(context, listen: false).loadBudgets(userId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã nạp dữ liệu mẫu thử nghiệm thành công!'),
            backgroundColor: AppColors.income,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi nạp dữ liệu: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  void _handleClearData(BuildContext context, int userId) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Xóa toàn bộ dữ liệu tài chính',
      content: 'CẢNH BÁO: Tất cả giao dịch, ngân sách và mục tiêu tiết kiệm của bạn sẽ bị xóa vĩnh viễn và không thể khôi phục. Bạn có chắc chắn muốn xóa?',
      confirmText: 'Xác nhận xóa sạch',
      isDestructive: true,
    );

    if (!confirmed || !context.mounted) return;

    try {
      await DatabaseHelper.instance.clearUserData(userId);
      if (context.mounted) {
        Provider.of<TransactionProvider>(context, listen: false).loadDashboardData(userId);
        Provider.of<BudgetProvider>(context, listen: false).loadBudgets(userId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã xóa toàn bộ dữ liệu tài chính của tài khoản.'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  void _handleLogout(BuildContext context, AuthProvider auth) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Đăng xuất',
      content: 'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản?',
      confirmText: 'Đăng xuất',
      isDestructive: true,
    );

    if (!confirmed || !context.mounted) return;

    await auth.logout();
    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final user = auth.currentUser;
    final userId = auth.currentUserId;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cá nhân & Cài đặt'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            // Card Thông tin cá nhân
            CustomCard(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.primary.withOpacity(0.15),
                    child: Text(
                      user?.fullName.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? 'Người dùng',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user?.email ?? '',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tham gia: ${user?.createdAt.isNotEmpty == true ? DateFormatters.formatFriendlyDate(DateFormatters.parseIso(user!.createdAt)) : "Hôm nay"}',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                    onPressed: () => _showEditProfileDialog(context, auth),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Nhóm Cài đặt Ứng dụng
            _buildSectionHeader('Giao diện & Cài đặt'),
            CustomCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Chế độ tối (Dark Mode)'),
                    subtitle: const Text('Chuyển đổi giao diện sáng hoặc tối'),
                    secondary: Icon(
                      themeProvider.isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                      color: AppColors.primary,
                    ),
                    value: themeProvider.isDarkMode,
                    onChanged: (val) => themeProvider.toggleTheme(),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.category_outlined, color: AppColors.primary),
                    title: const Text('Quản lý danh mục'),
                    subtitle: const Text('Thêm và quản lý danh mục thu/chi'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CategoryManagementScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.currency_exchange_rounded, color: AppColors.primary),
                    title: const Text('Đơn vị tiền tệ'),
                    trailing: const Text(
                      'VNĐ (Việt Nam)',
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Nhóm Dữ liệu & Đồ án
            _buildSectionHeader('Dữ liệu & Kiểm thử Đồ án'),
            CustomCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.auto_awesome, color: AppColors.primary),
                    title: const Text('Nạp dữ liệu mẫu thử nghiệm'),
                    subtitle: const Text('Tạo nhanh các giao dịch và ngân sách để demo đồ án'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: userId != null ? () => _handleSeedDemoData(context, userId) : null,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.backup_outlined, color: AppColors.secondary),
                    title: const Text('Sao lưu dữ liệu'),
                    subtitle: const Text('Xuất dữ liệu tài chính dạng JSON'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: userId != null ? () => _handleBackupData(context, userId) : null,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.restore_page_outlined, color: AppColors.income),
                    title: const Text('Khôi phục dữ liệu'),
                    subtitle: const Text('Nhập lại dữ liệu từ chuỗi JSON'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: userId != null ? () => _handleRestoreData(context, userId) : null,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
                    title: const Text('Xóa sạch dữ liệu tài chính', style: TextStyle(color: AppColors.danger)),
                    subtitle: const Text('Xóa toàn bộ thu chi, ngân sách và mục tiêu'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: userId != null ? () => _handleClearData(context, userId) : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Nhóm Tài khoản & Thông tin
            _buildSectionHeader('Tài khoản & Giới thiệu'),
            CustomCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.lock_reset, color: AppColors.primary),
                    title: const Text('Đổi mật khẩu'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showChangePasswordDialog(context, auth),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.info_outline, color: AppColors.primary),
                    title: const Text('Thông tin đồ án & Ứng dụng'),
                    subtitle: const Text('SmartFinance AI v1.0.0'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AboutAppScreen()),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.danger),
                    title: const Text('Đăng xuất', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)),
                    onTap: () => _handleLogout(context, auth),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
        ),
      ),
    );
  }
}


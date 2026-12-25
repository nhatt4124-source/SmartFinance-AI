import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/utils/date_formatters.dart';
import '../models/user_model.dart';

class UserRepository {
  SupabaseClient get _client => Supabase.instance.client;

  /// Đăng ký tài khoản mới qua Supabase Auth + bảng profiles
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanFullName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanFullName.isEmpty) {
      throw Exception('Vui lòng nhập họ và tên.');
    }
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Email không hợp lệ.');
    }
    if (password.length < 6) {
      throw Exception('Mật khẩu phải có ít nhất 6 ký tự.');
    }

    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'full_name': cleanFullName},
      );

      final authUser = response.user;
      if (authUser == null) {
        throw Exception('Không thể tạo tài khoản. Vui lòng thử lại.');
      }

      if (response.session == null) {
        throw Exception(
          'Tài khoản đã được tạo nhưng cần xác thực email. '
          'Vui lòng kiểm tra hộp thư hoặc tắt "Confirm email" trên Supabase Dashboard.',
        );
      }

      // Đảm bảo bản ghi profile tồn tại
      final nowIso = DateFormatters.toIsoString(DateTime.now());
      await _client.from('profiles').upsert({
        'id': authUser.id,
        'full_name': cleanFullName,
        'email': cleanEmail,
      });

      return UserModel(
        id: authUser.id,
        fullName: cleanFullName,
        email: cleanEmail,
        createdAt: authUser.createdAt.isNotEmpty ? authUser.createdAt : nowIso,
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    }
  }

  /// Đăng nhập bằng Email và Mật khẩu qua Supabase Auth
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      throw Exception('Vui lòng nhập đầy đủ Email và Mật khẩu.');
    }

    try {
      final response = await _client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );

      final authUser = response.user;
      if (authUser == null) {
        throw Exception('Email hoặc mật khẩu không chính xác.');
      }

      final profile = await getUserById(authUser.id);
      if (profile != null) {
        return profile;
      }

      final fallbackName =
          (authUser.userMetadata?['full_name'] as String?) ??
          cleanEmail.split('@').first;
      await _client.from('profiles').upsert({
        'id': authUser.id,
        'full_name': fallbackName,
        'email': cleanEmail,
      });

      return UserModel(
        id: authUser.id,
        fullName: fallbackName,
        email: cleanEmail,
        createdAt: authUser.createdAt,
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    }
  }

  /// Lấy thông tin phiên đăng nhập hiện tại
  Future<UserModel?> getCurrentUser() async {
    final authUser = _client.auth.currentUser;
    if (authUser == null) return null;

    final profile = await getUserById(authUser.id);
    if (profile != null) return profile;

    return UserModel(
      id: authUser.id,
      fullName:
          (authUser.userMetadata?['full_name'] as String?) ??
          (authUser.email?.split('@').first ?? 'Người dùng'),
      email: authUser.email ?? '',
      createdAt: authUser.createdAt,
    );
  }

  /// Lấy thông tin người dùng theo UUID từ bảng profiles
  Future<UserModel?> getUserById(String id) async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();

    if (data == null) return null;
    return UserModel.fromMap(data);
  }

  /// Cập nhật họ tên người dùng
  Future<void> updateProfile({
    required String userId,
    required String fullName,
  }) async {
    final cleanFullName = fullName.trim();
    if (cleanFullName.isEmpty) {
      throw Exception('Họ tên không được để trống.');
    }

    await _client
        .from('profiles')
        .update({'full_name': cleanFullName})
        .eq('id', userId);

    await _client.auth.updateUser(
      UserAttributes(data: {'full_name': cleanFullName}),
    );
  }

  /// Đổi mật khẩu (xác thực mật khẩu cũ trước khi cập nhật)
  Future<void> changePassword({
    required String email,
    required String oldPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      throw Exception('Mật khẩu mới phải có ít nhất 6 ký tự.');
    }

    try {
      // Xác thực mật khẩu hiện tại
      await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: oldPassword,
      );

      // Cập nhật mật khẩu mới
      await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } on AuthException catch (e) {
      throw Exception(_mapAuthError(e.message));
    }
  }

  /// Đăng xuất khỏi Supabase Auth
  Future<void> logout() async {
    await _client.auth.signOut();
  }

  String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email hoặc mật khẩu không chính xác.';
    }
    if (lower.contains('user already registered') || lower.contains('already exists')) {
      return 'Email này đã được đăng ký tài khoản. Vui lòng đăng nhập.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email chưa được xác thực. Vui lòng kiểm tra hộp thư hoặc tắt Confirm email trên Supabase.';
    }
    if (lower.contains('password should be at least')) {
      return 'Mật khẩu phải có ít nhất 6 ký tự.';
    }
    if (lower.contains('rate limit')) {
      return 'Thao tác quá nhanh. Vui lòng đợi một lát rồi thử lại.';
    }
    return message;
  }
}

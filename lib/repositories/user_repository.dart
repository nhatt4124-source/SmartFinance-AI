import '../core/database/database_helper.dart';
import '../core/utils/date_formatters.dart';
import '../core/utils/password_hasher.dart';
import '../models/user_model.dart';

class UserRepository {
  final DatabaseHelper _dbHelper;

  UserRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  /// Đăng ký tài khoản mới
  /// Ném ngoại lệ có thông báo tiếng Việt nếu email đã tồn tại hoặc dữ liệu không hợp lệ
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

    final db = await _dbHelper.database;

    // Kiểm tra trùng email
    final existing = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw Exception('Email này đã được đăng ký tài khoản. Vui lòng đăng nhập.');
    }

    // Băm mật khẩu có Salt
    final salt = PasswordHasher.generateSalt();
    final passwordHash = PasswordHasher.hashPassword(password, salt);
    final nowIso = DateFormatters.toIsoString(DateTime.now());

    final user = UserModel(
      fullName: cleanFullName,
      email: cleanEmail,
      passwordHash: passwordHash,
      salt: salt,
      createdAt: nowIso,
    );

    final id = await db.insert('users', user.toMap());
    return user.copyWith(id: id);
  }

  /// Đăng nhập bằng Email và Mật khẩu
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      throw Exception('Vui lòng nhập đầy đủ Email và Mật khẩu.');
    }

    final db = await _dbHelper.database;
    final results = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    if (results.isEmpty) {
      throw Exception('Email hoặc mật khẩu không chính xác.');
    }

    final user = UserModel.fromMap(results.first);
    final isValid = PasswordHasher.verifyPassword(password, user.salt, user.passwordHash);

    if (!isValid) {
      throw Exception('Email hoặc mật khẩu không chính xác.');
    }

    return user;
  }

  /// Lấy thông tin người dùng theo ID
  Future<UserModel?> getUserById(int id) async {
    final db = await _dbHelper.database;
    final results = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (results.isEmpty) return null;
    return UserModel.fromMap(results.first);
  }

  /// Cập nhật họ tên người dùng
  Future<void> updateProfile({required int userId, required String fullName}) async {
    final cleanFullName = fullName.trim();
    if (cleanFullName.isEmpty) {
      throw Exception('Họ tên không được để trống.');
    }

    final db = await _dbHelper.database;
    await db.update(
      'users',
      {'full_name': cleanFullName},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  /// Đổi mật khẩu có xác thực mật khẩu cũ
  Future<void> changePassword({
    required int userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      throw Exception('Mật khẩu mới phải có ít nhất 6 ký tự.');
    }

    final user = await getUserById(userId);
    if (user == null) {
      throw Exception('Không tìm thấy thông tin người dùng.');
    }

    final isOldValid = PasswordHasher.verifyPassword(oldPassword, user.salt, user.passwordHash);
    if (!isOldValid) {
      throw Exception('Mật khẩu hiện tại không chính xác.');
    }

    final newSalt = PasswordHasher.generateSalt();
    final newHash = PasswordHasher.hashPassword(newPassword, newSalt);

    final db = await _dbHelper.database;
    await db.update(
      'users',
      {
        'password_hash': newHash,
        'salt': newSalt,
      },
      where: 'id = ?',
      whereArgs: [userId],
    );
  }
}


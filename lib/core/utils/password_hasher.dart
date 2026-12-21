import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class PasswordHasher {
  /// Sinh chuỗi salt ngẫu nhiên bảo mật 16 bytes (32 hex characters)
  static String generateSalt() {
    final random = Random.secure();
    final values = List<int>.generate(16, (i) => random.nextInt(256));
    return values.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Băm mật khẩu kèm salt sử dụng thuật toán SHA-256
  static String hashPassword(String password, String salt) {
    final saltedPassword = '$password::$salt';
    final bytes = utf8.encode(saltedPassword);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Kiểm tra mật khẩu nhập vào có khớp với hash đã lưu hay không
  static bool verifyPassword(String inputPassword, String salt, String storedHash) {
    final inputHash = hashPassword(inputPassword, salt);
    return inputHash == storedHash;
  }
}


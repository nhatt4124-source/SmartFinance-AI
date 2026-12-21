import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance_ai/core/utils/password_hasher.dart';

void main() {
  group('PasswordHasher Tests', () {
    test('generateSalt returns 32 hex characters', () {
      final salt1 = PasswordHasher.generateSalt();
      final salt2 = PasswordHasher.generateSalt();

      expect(salt1.length, 32);
      expect(salt2.length, 32);
      expect(salt1, isNot(equals(salt2))); // Tính ngẫu nhiên
    });

    test('hashPassword produces consistent SHA-256 hash for same input and salt', () {
      const password = 'mySecretPassword123';
      const salt = 'a1b2c3d4e5f60718293a4b5c6d7e8f90';

      final hash1 = PasswordHasher.hashPassword(password, salt);
      final hash2 = PasswordHasher.hashPassword(password, salt);

      expect(hash1, equals(hash2));
      expect(hash1.length, 64); // SHA-256 produces 64 hex characters
    });

    test('verifyPassword correctly validates matching and mismatched passwords', () {
      const password = 'CorrectPassword@2026';
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword(password, salt);

      expect(PasswordHasher.verifyPassword(password, salt, hash), isTrue);
      expect(PasswordHasher.verifyPassword('WrongPassword', salt, hash), isFalse);
      expect(PasswordHasher.verifyPassword(password.toLowerCase(), salt, hash), isFalse);
    });
  });
}


import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';

class BackupService {
  SupabaseClient get _client => Supabase.instance.client;

  /// Xuất toàn bộ dữ liệu tài chính của người dùng thành chuỗi JSON bảo mật
  /// (Không bao gồm mật khẩu hay thông tin nhạy cảm)
  Future<String> exportUserDataToJson(String userId) async {
    final results = await Future.wait([
      _client.from('categories').select().eq('user_id', userId),
      _client.from('transactions').select().eq('user_id', userId),
      _client.from('budgets').select().eq('user_id', userId),
      _client.from('savings_goals').select().eq('user_id', userId),
      _client.from('savings_contributions').select().eq('user_id', userId),
    ]);

    final backupPayload = {
      'app': 'SmartFinance AI',
      'backend': 'Supabase PostgreSQL',
      'version': '2.0.0',
      'export_date': DateTime.now().toIso8601String(),
      'categories': results[0],
      'transactions': results[1],
      'budgets': results[2],
      'savings_goals': results[3],
      'savings_contributions': results[4],
    };

    return jsonEncode(backupPayload);
  }

  /// Khôi phục dữ liệu người dùng từ chuỗi JSON
  Future<void> restoreUserDataFromJson(String userId, String jsonString) async {
    final Map<String, dynamic> data = jsonDecode(jsonString);

    if (data['categories'] is List) {
      for (final item in data['categories']) {
        final catMap = Map<String, dynamic>.from(item);
        catMap['user_id'] = userId;
        catMap.remove('id');
        await _client.from('categories').insert(catMap);
      }
    }

    if (data['transactions'] is List) {
      final List<Map<String, dynamic>> txRows = [];
      for (final item in data['transactions']) {
        final txMap = Map<String, dynamic>.from(item);
        txMap['user_id'] = userId;
        txMap.remove('id');
        txRows.add(txMap);
      }
      if (txRows.isNotEmpty) {
        await _client.from('transactions').insert(txRows);
      }
    }

    if (data['budgets'] is List) {
      for (final item in data['budgets']) {
        final bMap = Map<String, dynamic>.from(item);
        bMap['user_id'] = userId;
        bMap.remove('id');
        await _client
            .from('budgets')
            .upsert(bMap, onConflict: 'user_id,category_id,month,year');
      }
    }

    if (data['savings_goals'] is List) {
      final List<Map<String, dynamic>> goalRows = [];
      for (final item in data['savings_goals']) {
        final gMap = Map<String, dynamic>.from(item);
        gMap['user_id'] = userId;
        gMap.remove('id');
        goalRows.add(gMap);
      }
      if (goalRows.isNotEmpty) {
        await _client.from('savings_goals').insert(goalRows);
      }
    }
  }

  /// Xóa toàn bộ dữ liệu tài chính của một người dùng cụ thể trên Supabase
  Future<void> clearUserData(String userId) async {
    await _client.from('transactions').delete().eq('user_id', userId);
    await _client.from('budgets').delete().eq('user_id', userId);
    await _client.from('savings_contributions').delete().eq('user_id', userId);
    await _client.from('savings_goals').delete().eq('user_id', userId);
    await _client.from('categories').delete().eq('user_id', userId);
  }
}

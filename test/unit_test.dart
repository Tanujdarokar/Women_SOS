import 'package:flutter_test/flutter_test.dart';
import 'package:women_sos/models/user_model.dart';
import 'package:women_sos/models/history_model.dart';
import 'package:women_sos/providers/language_provider.dart';

void main() {
  group('UserModel Tests', () {
    test('UserModel JSON serialization and deserialization', () {
      final jsonInput = {
        '_id': '123',
        'fullName': 'Test Admin',
        'email': 'admin@test.com',
        'phone': '+91 9876543210',
        'role': 'Admin',
      };

      final fromJsonUser = UserModel.fromJson(jsonInput);
      expect(fromJsonUser.id, '123');
      expect(fromJsonUser.fullName, 'Test Admin');
      expect(fromJsonUser.role, 'Admin');

      final userMap = fromJsonUser.toJson();
      expect(userMap['fullName'], 'Test Admin');
      expect(userMap['email'], 'admin@test.com');
    });
  });

  group('HistoryModel Tests', () {
    test('HistoryItem Map conversion', () {
      final item = HistoryItem(
        id: 'hist_1',
        title: 'Emergency SOS Sent',
        description: 'Location shared with contacts',
        timestamp: DateTime(2026, 3, 2, 10, 0),
        type: HistoryType.sosAlert,
      );

      final map = item.toMap();
      expect(map['id'], 'hist_1');
      expect(map['title'], 'Emergency SOS Sent');

      final fromMapItem = HistoryItem.fromMap(map);
      expect(fromMapItem.title, 'Emergency SOS Sent');
      expect(fromMapItem.type, HistoryType.sosAlert);
    });
  });

  group('AppLanguage Enum Tests', () {
    test('Verify all 4 supported languages', () {
      expect(AppLanguage.values.length, 4);
      expect(AppLanguage.english.code, 'en');
      expect(AppLanguage.hindi.code, 'hi');
      expect(AppLanguage.marathi.code, 'mr');
      expect(AppLanguage.gujarati.code, 'gu');
    });
  });
}

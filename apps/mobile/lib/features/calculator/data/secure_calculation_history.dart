import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:student_mobile/features/calculator/domain/calculation_history_entry.dart';

abstract interface class CalculationHistoryStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

final class _PlatformHistoryStorage implements CalculationHistoryStorage {
  const _PlatformHistoryStorage();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// On-device, account-scoped history. Ordinary calculations never go to the API.
final class SecureCalculationHistory {
  SecureCalculationHistory({CalculationHistoryStorage? storage})
      : _storage = storage ?? const _PlatformHistoryStorage();

  final CalculationHistoryStorage _storage;
  Future<void> _pending = Future<void>.value();

  Future<List<CalculationHistoryEntry>> read(String userId) async {
    await _pending;
    return (await _readNow(userId)).entries;
  }

  /// Counts successful calculations saved since progress tracking was enabled.
  Future<int> readUsageCount(String userId) async {
    await _pending;
    return (await _readNow(userId)).usageCount;
  }

  Future<_StoredHistory> _readNow(String userId) async {
    final raw = await _storage.read(_key(userId));
    if (raw == null) return const _StoredHistory([], 0);
    try {
      final decoded = jsonDecode(raw);
      // Phase 11 stored only a bounded list. Its lifetime count cannot be
      // recovered, so the counter starts at zero when this format is migrated.
      final items = decoded is List<Object?>
          ? decoded
          : decoded is Map<String, dynamic>
              ? decoded['entries']
              : null;
      if (items is! List<Object?>) return const _StoredHistory([], 0);
      final count =
          decoded is Map<String, dynamic> ? decoded['usage_count'] : 0;
      final entries = items
          .whereType<Map<String, dynamic>>()
          .map((item) {
            final expression = item['expression'];
            final result = item['result'];
            if (expression is! String || result is! String) {
              throw const FormatException('Invalid calculation history.');
            }
            return CalculationHistoryEntry(
                expression: expression, result: result);
          })
          .take(100)
          .toList(growable: false);
      return _StoredHistory(entries, count is int && count >= 0 ? count : 0);
    } on FormatException {
      return const _StoredHistory([], 0);
    }
  }

  Future<List<CalculationHistoryEntry>> add(
    String userId,
    String expression,
    String result,
  ) async {
    final operation = _pending.then((_) async {
      final existing = await _readNow(userId);
      final updated = [
        CalculationHistoryEntry(expression: expression, result: result),
        ...existing.entries,
      ].take(100).toList(growable: false);
      await _storage.write(
        _key(userId),
        jsonEncode({
          'usage_count': existing.usageCount + 1,
          'entries': [
            for (final item in updated)
              {'expression': item.expression, 'result': item.result},
          ],
        }),
      );
      return updated;
    });
    _pending = operation.then<void>((_) {}, onError: (Object _) {});
    return operation;
  }

  Future<void> clear(String userId) async {
    final operation = _pending.then((_) async {
      final existing = await _readNow(userId);
      await _storage.write(
        _key(userId),
        jsonEncode({
          'usage_count': existing.usageCount,
          'entries': <Map<String, String>>[]
        }),
      );
    });
    _pending = operation.then<void>((_) {}, onError: (Object _) {});
    await operation;
  }

  String _key(String userId) => 'calculator_history_$userId';
}

final class _StoredHistory {
  const _StoredHistory(this.entries, this.usageCount);
  final List<CalculationHistoryEntry> entries;
  final int usageCount;
}

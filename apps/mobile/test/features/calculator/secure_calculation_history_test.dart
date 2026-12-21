import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/calculator/data/secure_calculation_history.dart';

void main() {
  test('history persists per account, is bounded, and can be cleared',
      () async {
    final storage = _MemoryStorage();
    final history = SecureCalculationHistory(storage: storage);

    await Future.wait([
      history.add('student-a', '1+1', '2'),
      history.add('student-a', '2+2', '4'),
    ]);
    await history.add('student-b', '9+9', '18');
    expect((await history.read('student-a')).map((entry) => entry.expression),
        ['2+2', '1+1']);
    expect((await history.read('student-b')).single.expression, '9+9');

    for (var index = 0; index < 110; index++) {
      await history.add('student-a', '$index+1', '${index + 1}');
    }
    expect((await history.read('student-a')).length, 100);
    expect((await history.read('student-a')).first.expression, '109+1');
    expect(await history.readUsageCount('student-a'), 112);
    expect(await history.readUsageCount('student-b'), 1);
    await history.clear('student-a');
    expect(await history.read('student-a'), isEmpty);
    expect(await history.readUsageCount('student-a'), 112);
    expect((await history.read('student-b')).single.expression, '9+9');
  });

  test('legacy bounded history is preserved without inventing old usage',
      () async {
    final storage = _MemoryStorage();
    storage.values['calculator_history_student-a'] =
        '[{"expression":"1+1","result":"2"}]';
    final history = SecureCalculationHistory(storage: storage);
    expect((await history.read('student-a')).single.expression, '1+1');
    expect(await history.readUsageCount('student-a'), 0);
    await history.add('student-a', '2+2', '4');
    expect(await history.readUsageCount('student-a'), 1);
    expect((await history.read('student-a')).length, 2);
  });
}

final class _MemoryStorage implements CalculationHistoryStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

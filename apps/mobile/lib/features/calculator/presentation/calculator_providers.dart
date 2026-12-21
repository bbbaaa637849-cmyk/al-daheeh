import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/calculator/data/api_calculator_repository.dart';
import 'package:student_mobile/features/calculator/data/secure_calculation_history.dart';
import 'package:student_mobile/features/calculator/domain/calculation_history_entry.dart';
import 'package:student_mobile/features/calculator/domain/calculator_repository.dart';

final calculatorRepositoryProvider = Provider<CalculatorRepository>((ref) {
  return ApiCalculatorRepository(ref.watch(apiClientProvider));
});

final calculationHistoryStoreProvider =
    Provider<SecureCalculationHistory>((ref) {
  return SecureCalculationHistory();
});

final calculationHistoryProvider =
    FutureProvider.family<List<CalculationHistoryEntry>, String>((ref, userId) {
  return ref.watch(calculationHistoryStoreProvider).read(userId);
});

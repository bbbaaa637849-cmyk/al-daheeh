import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  throw StateError(
    'ApiClient must be provided by the application composition root.',
  );
});

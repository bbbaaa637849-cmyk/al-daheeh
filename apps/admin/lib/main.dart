import 'package:api_client/api_client.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/browser_client.dart';
import 'package:student_admin/app/admin_app.dart';
import 'package:student_admin/core/api_providers.dart';
import 'package:student_admin/core/preferences/admin_locale_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final browserClient = BrowserClient()..withCredentials = true;
  final baseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api/v1',
  );
  final apiClient = ApiClient(
    baseUri: Uri.parse(baseUrl),
    httpClient: browserClient,
  );
  String? savedLocale;
  try {
    savedLocale = readAdminLocale();
  } on Object {
    // Private browsing may block local storage; Arabic remains the default.
  }
  runApp(
    ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(apiClient)],
      child: AdminApp(initialLocaleCode: savedLocale),
    ),
  );
}

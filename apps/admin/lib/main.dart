import 'package:api_client/api_client.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/browser_client.dart';
import 'package:student_admin/app/admin_app.dart';
import 'package:student_admin/core/api_providers.dart';
import 'package:student_admin/core/preferences/admin_locale_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final browserClient = BrowserClient()..withCredentials = true;
  const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  final baseUri = configuredBaseUrl.isNotEmpty
      ? Uri.parse(configuredBaseUrl)
      : (kIsWeb &&
              Uri.base.host.isNotEmpty &&
              Uri.base.host != 'localhost' &&
              Uri.base.host != '127.0.0.1'
          ? Uri.base.resolve('/api/v1')
          : Uri.parse('http://127.0.0.1:8000/api/v1'));
  final apiClient = ApiClient(
    baseUri: baseUri,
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

import 'package:web/web.dart' as web;

String? readAdminLocale(String key) => web.window.localStorage.getItem(key);

void writeAdminLocale(String key, String localeCode) {
  web.window.localStorage.setItem(key, localeCode);
}

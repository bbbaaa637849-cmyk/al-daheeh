import 'admin_locale_storage_stub.dart'
    if (dart.library.js_interop) 'admin_locale_storage_web.dart'
    as platform;

const adminLocaleStorageKey = 'student_learning_admin_locale';

String? readAdminLocale() {
  final value = platform.readAdminLocale(adminLocaleStorageKey);
  return value == 'ar' || value == 'en' ? value : null;
}

void writeAdminLocale(String localeCode) {
  if (localeCode != 'ar' && localeCode != 'en') {
    throw ArgumentError.value(localeCode, 'localeCode');
  }
  platform.writeAdminLocale(adminLocaleStorageKey, localeCode);
}

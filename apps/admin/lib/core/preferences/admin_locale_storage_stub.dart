String? _savedLocale;

String? readAdminLocale(String key) => _savedLocale;

void writeAdminLocale(String key, String localeCode) {
  _savedLocale = localeCode;
}

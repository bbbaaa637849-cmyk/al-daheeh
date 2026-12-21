import 'package:web/web.dart' as web;

void setBrowserLocale(String localeCode) {
  final root = web.document.documentElement;
  if (root == null) return;
  root.setAttribute('lang', localeCode);
  root.setAttribute('dir', localeCode == 'en' ? 'ltr' : 'rtl');
}
